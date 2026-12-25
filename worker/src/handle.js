import { stepsFor } from "./steps.js";

const SITES = new Set(["https://flowboard-app.web.app", "https://flowboard-app.firebaseapp.com"]);
/** The app on the web during development. */
const LOCAL = /^http:\/\/localhost:\d+$/;
const MAX_BODY = 16_384;
const LANGUAGES = new Set(["ar", "en", null]);

/**
 * POST /subtasks {title, description, language} with a Firebase ID token gives
 * {subtasks: [...]}. Every refusal is {error: "..."}: the app then uses its own
 * general list.
 */
export async function handle(request, { check, take, run }) {
  const origin = request.headers.get("origin");
  const known = origin === null || SITES.has(origin) || LOCAL.test(origin);
  const cors = origin !== null && known ? { "access-control-allow-origin": origin, vary: "origin" } : { vary: "origin" };
  const answer = (status, body) => Response.json(body, { status, headers: { ...cors, "cache-control": "no-store" } });
  const refuse = (status, error) => answer(status, { error });

  if (new URL(request.url).pathname !== "/subtasks") return refuse(404, "not-found");
  // Other sites get nothing. An app that isn't a site sends no origin.
  if (!known) return refuse(403, "origin");
  if (request.method === "OPTIONS") {
    const allowed = {
      "access-control-allow-methods": "POST",
      "access-control-allow-headers": "authorization, content-type",
      "access-control-max-age": "86400",
    };
    return new Response(null, { status: 204, headers: { ...cors, ...allowed } });
  }
  if (request.method !== "POST") return refuse(405, "method");

  try {
    const token = /^Bearer (\S{1,4096})$/.exec(request.headers.get("authorization") ?? "")?.[1];
    const uid = token ? await check(token) : null;
    if (!uid) return refuse(401, "signed-out");

    const text = await smallBody(request);
    if (text === null) return refuse(413, "too-large");
    const task = taskIn(text);
    if (!task) return refuse(400, "task");

    const refused = await take(uid);
    if (refused) return refuse(429, refused);

    const subtasks = await stepsFor(task, run);
    return subtasks.length > 0 ? answer(200, { subtasks }) : refuse(502, "no-answer");
  } catch (e) {
    // The message only: neither the task nor who asked belongs in a log.
    console.error(JSON.stringify({ failed: e instanceof Error ? e.message : "unknown" }));
    return refuse(502, "failed");
  }
}

/** The body, or null as soon as it is longer than a task can be. */
async function smallBody(request) {
  if (!request.body) return "";
  const decoder = new TextDecoder();
  let size = 0;
  let text = "";
  for await (const chunk of request.body) {
    size += chunk.byteLength;
    if (size > MAX_BODY) return null;
    text += decoder.decode(chunk, { stream: true });
  }
  return text + decoder.decode();
}

function taskIn(text) {
  let body;
  try {
    body = JSON.parse(text);
  } catch {
    return null;
  }
  const { title, description = "", language = null } = body ?? {};
  if (typeof title !== "string" || typeof description !== "string" || !LANGUAGES.has(language)) return null;
  return title.trim() ? { title: title.trim(), description: description.trim(), language } : null;
}
