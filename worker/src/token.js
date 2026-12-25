// Checks a Firebase ID token the way Firebase describes for servers without its SDK:
// https://firebase.google.com/docs/auth/admin/verify-id-tokens

const KEYS = "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";
const RS256 = { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" };
/** Clocks differ a little. In seconds. */
const LEEWAY = 60;

const bytes = (part) => Uint8Array.from(atob(part.replaceAll("-", "+").replaceAll("_", "/")), (c) => c.charCodeAt(0));
const json = (part) => JSON.parse(new TextDecoder().decode(bytes(part)));

/** Returns a function from a token to the user id, or null if the token isn't good. */
export function tokenChecker({ project, load = fetch, now = Date.now }) {
  let keys = new Map();
  let goodUntil = 0;
  let askedAt = -Infinity;

  async function keyFor(id) {
    // A new key can appear early. An invented id must not send us to Google each time.
    const missing = !keys.has(id) && now() - askedAt > 60_000;
    if (now() >= goodUntil || missing) {
      askedAt = now();
      const response = await load(KEYS);
      if (!response.ok) throw new Error(`Google's keys: ${response.status}`);
      const found = await response.json();
      keys = new Map(found.keys.map((key) => [key.kid, key]));
      const seconds = Number(/max-age=(\d+)/.exec(response.headers.get("cache-control") ?? "")?.[1] ?? 300);
      goodUntil = now() + seconds * 1000;
    }
    const key = keys.get(id);
    return key && crypto.subtle.importKey("jwk", key, RS256, false, ["verify"]);
  }

  return async function check(token) {
    const parts = token.split(".");
    if (parts.length !== 3) return null;
    let header, claims, signature;
    try {
      [header, claims, signature] = [json(parts[0]), json(parts[1]), bytes(parts[2])];
    } catch {
      return null;
    }
    const time = now() / 1000;
    const good =
      header?.alg === "RS256" &&
      typeof header.kid === "string" &&
      claims?.aud === project &&
      claims.iss === `https://securetoken.google.com/${project}` &&
      claims.exp > time - LEEWAY &&
      claims.iat <= time + LEEWAY &&
      claims.auth_time <= time + LEEWAY &&
      typeof claims.sub === "string" &&
      claims.sub.length > 0 &&
      claims.sub.length <= 128;
    if (!good) return null;
    const key = await keyFor(header.kid);
    if (!key) return null;
    const signed = new TextEncoder().encode(`${parts[0]}.${parts[1]}`);
    return (await crypto.subtle.verify(RS256, key, signature, signed)) ? claims.sub : null;
  };
}
