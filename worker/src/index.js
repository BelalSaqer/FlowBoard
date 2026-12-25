import { DurableObject } from "cloudflare:workers";
import { handle } from "./handle.js";
import { count, nextDay } from "./limits.js";
import { tokenChecker } from "./token.js";

// Google's keys, kept for as long as Google says. Nothing about a person is.
let check;

export default {
  fetch(request, env) {
    check ??= tokenChecker({ project: env.FIREBASE_PROJECT });
    return handle(request, {
      check,
      take: (uid) => env.LIMITS.getByName("everyone").take(uid),
      run: (model, input) => env.AI.run(model, input),
    });
  },
};

/**
 * Counts today's suggestions. There is one object for everyone, because the
 * daily total is one number; a hundred requests a day is nothing for it.
 */
export class Limits extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    ctx.storage.sql.exec("CREATE TABLE IF NOT EXISTS used (day TEXT, uid TEXT, n INTEGER, PRIMARY KEY (day, uid))");
  }

  /** Null if there is one left, which is then used. Otherwise whose limit it is. */
  async take(uid) {
    const now = new Date();
    const refused = count(this.ctx.storage.sql, uid, now, {
      perPerson: this.env.PER_PERSON,
      perDay: this.env.PER_DAY,
    });
    // Tomorrow the names of today are of no use.
    if (!refused && !(await this.ctx.storage.getAlarm())) await this.ctx.storage.setAlarm(nextDay(now));
    return refused;
  }

  alarm() {
    this.ctx.storage.sql.exec("DELETE FROM used WHERE day < ?", new Date().toISOString().slice(0, 10));
  }
}
