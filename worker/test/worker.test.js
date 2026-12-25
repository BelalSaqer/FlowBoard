import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import { before, test } from "node:test";
import { handle } from "../src/handle.js";
import { count, nextDay } from "../src/limits.js";
import { MODEL, linesOf } from "../src/steps.js";
import { tokenChecker } from "../src/token.js";

const PROJECT = "demo-project";
const NOW = Date.UTC(2026, 11, 25, 12);
const RS256 = { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" };
const SITE = "https://flowboard-app.web.app";
let google, stranger;

const pair = () =>
  crypto.subtle.generateKey({ ...RS256, modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]) }, true, ["sign", "verify"]);
before(async () => {
  [google, stranger] = await Promise.all([pair(), pair()]);
});

const part = (value) => Buffer.from(typeof value === "string" ? value : JSON.stringify(value)).toString("base64url");
async function token({ key = google, header = {}, ...claims } = {}) {
  const t = NOW / 1000;
  const body = { aud: PROJECT, iss: `https://securetoken.google.com/${PROJECT}`, sub: "ada", iat: t - 10, auth_time: t - 99, exp: t + 3600, ...claims };
  const signed = `${part({ alg: "RS256", kid: "k1", ...header })}.${part(body)}`;
  const signature = await crypto.subtle.sign(RS256, key.privateKey, new TextEncoder().encode(signed));
  return `${signed}.${Buffer.from(signature).toString("base64url")}`;
}

function checker({ now = () => NOW } = {}) {
  const asked = [];
  const load = async (url) => {
    asked.push(url);
    const jwk = await crypto.subtle.exportKey("jwk", google.publicKey);
    return Response.json({ keys: [{ ...jwk, kid: "k1" }] }, { headers: { "cache-control": "public, max-age=3600" } });
  };
  return { check: tokenChecker({ project: PROJECT, load, now }), asked };
}

test("a token from Firebase gives the user id", async () => {
  assert.equal(await checker().check(await token()), "ada");
});

test("every other token is refused", async () => {
  const { check } = checker();
  const t = NOW / 1000;
  const [head, , signature] = (await token()).split(".");
  const bad = {
    "signed by someone else": await token({ key: stranger }),
    "changed after signing": `${head}.${part({ aud: PROJECT, iss: `https://securetoken.google.com/${PROJECT}`, sub: "bob", iat: t, auth_time: t, exp: t + 9 })}.${signature}`,
    "no signature, like the emulator's": await token({ header: { alg: "none" } }),
    "another algorithm": await token({ header: { alg: "HS256" } }),
    "an unknown key": await token({ header: { kid: "k9" } }),
    "of another project": await token({ aud: "other" }),
    "from another issuer": await token({ iss: "https://securetoken.google.com/other" }),
    "too old": await token({ exp: t - 61 }),
    "from the future": await token({ iat: t + 61 }),
    "without a user": await token({ sub: "" }),
    "without an end": await token({ exp: undefined }),
    "not a token": "a.b.c",
    "half a token": "abc",
  };
  for (const [why, value] of Object.entries(bad)) assert.equal(await check(value), null, why);
});

test("Google's keys are fetched once while they are good, and an invented key id doesn't change that", async () => {
  let time = NOW;
  const { check, asked } = checker({ now: () => time });
  const good = await token({ exp: NOW / 1000 + 9999 });
  await check(good);
  for (let i = 0; i < 5; i++) await check(await token({ header: { kid: `x${i}` } }));
  assert.equal(asked.length, 1);
  time += 3_600_000;
  assert.equal(await check(good), "ada");
  assert.equal(asked.length, 2);
});

/** What the Durable Object's storage does with a query. */
function table() {
  const db = new DatabaseSync(":memory:");
  db.exec("CREATE TABLE used (day TEXT, uid TEXT, n INTEGER, PRIMARY KEY (day, uid))");
  return {
    exec(query, ...values) {
      const rows = db.prepare(query).all(...values);
      return { toArray: () => rows, one: () => rows[0] };
    },
  };
}

test("a person, then the whole day, runs out, and both start again at midnight UTC", () => {
  const sql = table();
  const limits = { perPerson: 2, perDay: 3 };
  const take = (uid, at = NOW) => count(sql, uid, new Date(at), limits);
  assert.deepEqual([take("ada"), take("ada"), take("ada")], [null, null, "person"]);
  assert.deepEqual([take("bob"), take("bob"), take("cy")], [null, "day", "day"]);
  assert.equal(nextDay(new Date(NOW)), Date.UTC(2026, 11, 26));
  assert.equal(take("ada", nextDay(new Date(NOW)) - 1), "person");
  assert.equal(take("ada", nextDay(new Date(NOW))), null);
});

function app({ refused = null, answer = "Write copy\nReview it\nShip" } = {}) {
  const log = { taken: [], inputs: [] };
  const deps = {
    check: async (t) => (t === "good" ? "ada" : null),
    take: async (uid) => (log.taken.push(uid), refused),
    run: async (model, input) => {
      log.inputs.push({ model, ...input });
      if (answer instanceof Error) throw answer;
      return { choices: [{ message: { content: answer } }] };
    },
  };
  const send = async ({ path = "/subtasks", method = "POST", auth = "Bearer good", origin = SITE, body = { title: "Launch" } } = {}) => {
    const headers = { ...(auth && { authorization: auth }), ...(origin && { origin }) };
    const text = typeof body === "string" ? body : JSON.stringify(body);
    const response = await handle(new Request(`https://x.dev${path}`, { method, headers, body: method === "POST" ? text : undefined }), deps);
    return { status: response.status, headers: response.headers, body: response.status === 204 ? null : await response.json() };
  };
  return { send, log };
}

test("a signed-in person gets steps for the task", async () => {
  const { send, log } = app();
  const { status, body, headers } = await send({ body: { title: " إطلاق ", description: "في مايو", language: "ar" } });
  assert.deepEqual([status, body], [200, { subtasks: ["Write copy", "Review it", "Ship"] }]);
  assert.equal(headers.get("access-control-allow-origin"), SITE);
  assert.deepEqual(log.taken, ["ada"]);
  const [input] = log.inputs;
  assert.equal(input.model, MODEL);
  assert.match(input.messages[0].content, /Modern Standard Arabic/);
  assert.match(input.messages[1].content, /^Task: إطلاق\nDescription: في مايو$/);
  assert.equal(input.chat_template_kwargs.enable_thinking, false);
});

test("whoever may not ask, or asks for nothing, costs nothing", async () => {
  const { send, log } = app();
  const refused = [
    [{ auth: null }, 401],
    [{ auth: "Bearer bad" }, 401],
    [{ auth: "good" }, 401],
    [{ origin: "https://example.com" }, 403],
    [{ origin: "https://flowboard-app.web.app.example.com" }, 403],
    [{ path: "/" }, 404],
    [{ method: "GET" }, 405],
    [{ body: "{" }, 400],
    [{ body: "null" }, 400],
    [{ body: { title: "  " } }, 400],
    [{ body: { title: 5 } }, 400],
    [{ body: { title: "Launch", language: "de" } }, 400],
    [{ body: { title: "x".repeat(20_000) } }, 413],
  ];
  for (const [request, status] of refused) assert.equal((await send(request)).status, status, JSON.stringify(request).slice(0, 80));
  assert.deepEqual(log, { taken: [], inputs: [] });
});

test("a reached limit is a 429 that says whose it is, and doesn't ask the model", async () => {
  for (const refused of ["person", "day"]) {
    const { send, log } = app({ refused });
    const { status, body, headers } = await send();
    assert.deepEqual([status, body], [429, { error: refused }]);
    assert.equal(headers.get("access-control-allow-origin"), SITE);
    assert.equal(log.inputs.length, 0);
  }
});

test("a model that fails or says nothing is a 502 without its reason", async (t) => {
  const logged = t.mock.method(console, "error", () => {});
  const { status, body } = await app({ answer: new Error("out of neurons") }).send({ body: { title: "Secret plan" } });
  assert.deepEqual([status, body], [502, { error: "failed" }]);
  assert.doesNotMatch(logged.mock.calls[0].arguments[0], /Secret/);
  assert.equal((await app({ answer: "\n \n" }).send()).status, 502);
});

test("browsers may ask from the site and from a local run; the Android app has no origin", async () => {
  const { send } = app();
  const preflight = await send({ method: "OPTIONS", auth: null });
  assert.equal(preflight.status, 204);
  assert.match(preflight.headers.get("access-control-allow-headers"), /authorization/);
  assert.equal((await send({ origin: "http://localhost:5000" })).status, 200);
  assert.equal((await send({ origin: null })).status, 200);
});

test("a long task is cut, so one suggestion has a highest price", async () => {
  const { send, log } = app();
  await send({ body: { title: "t".repeat(900), description: "d".repeat(9000) } });
  assert.ok(log.inputs[0].messages[1].content.length < 1250);
  assert.equal(log.inputs[0].max_completion_tokens, 300);
});

test("one step per line, without bullets, numbers or bold, at most five", () => {
  assert.deepEqual(linesOf("1. Write copy\n- **Review** it\n\n* Ship\n٢. اختبار النسخة\n3 people sign off\n6) Six"), [
    "Write copy",
    "Review it",
    "Ship",
    "اختبار النسخة",
    "3 people sign off",
  ]);
  assert.deepEqual(linesOf("x".repeat(121)), []);
});
