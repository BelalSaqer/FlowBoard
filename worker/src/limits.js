/** Midnight UTC, when Cloudflare's free allowance starts again too. */
export const nextDay = (now) => Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() + 1);

/**
 * Takes one of today's suggestions for `uid`. Returns null, or "person" or "day"
 * when that limit is reached. Nothing here waits, so two requests can't both
 * take the last one. One that fails later still counts: it may have cost.
 */
export function count(sql, uid, now, { perPerson, perDay }) {
  const day = now.toISOString().slice(0, 10);
  const { mine, everyone } = sql
    .exec(
      `SELECT coalesce(sum(n), 0) AS everyone, coalesce(sum(n) FILTER (WHERE uid = ?), 0) AS mine
       FROM used WHERE day = ?`,
      uid,
      day,
    )
    .one();
  if (mine >= perPerson) return "person";
  if (everyone >= perDay) return "day";
  sql.exec("INSERT INTO used VALUES (?, ?, 1) ON CONFLICT DO UPDATE SET n = n + 1", day, uid);
  return null;
}
