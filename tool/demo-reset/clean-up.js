// Deletes the demo boards that guests left behind. How to run it: README.md.
//
//   node clean-up.js               dry run: reads only, prints what it would do
//   node clean-up.js --apply       does it
//   node clean-up.js --one-time    the clean-up after the release of 2.3.0,
//                                  also a dry run without --apply
//
// It uses the Firebase Admin SDK, which is not bound by firestore.rules. The
// log of the workflow is public, so it prints numbers and never a name, an
// address or an id.

const admin = require('firebase-admin');

const DAYS = 30;

/** Splits a list into parts of at most `size`. */
function inParts(list, size) {
  const parts = [];
  for (let i = 0; i < list.length; i += size) parts.push(list.slice(i, i + size));
  return parts;
}

/**
 * Which of these people nobody would miss: guests who haven't been here for
 * DAYS days, and ids without an account, such as the people of the demo.
 *
 * Only Firebase Authentication knows this. If it doesn't answer, this throws,
 * and nothing has been deleted yet.
 */
async function whoIsGone(auth, uids, now) {
  const gone = new Set(uids);
  // People write the member lists themselves, and one entry that can't be an
  // id would fail the whole request.
  const ids = [...uids].filter((uid) => typeof uid === 'string' && uid.length > 0 && uid.length <= 128);
  for (const part of inParts(ids, 100)) {
    const { users } = await auth.getUsers(part.map((uid) => ({ uid })));
    for (const user of users) {
      const isGuest = user.providerData.length === 0 && !user.email && !user.phoneNumber;
      const { creationTime, lastSignInTime, lastRefreshTime } = user.metadata;
      const seen = Math.max(...[creationTime, lastSignInTime, lastRefreshTime].map((t) => Date.parse(t) || 0));
      if (!isGuest || seen > now - DAYS * 24 * 60 * 60 * 1000) gone.delete(user.uid);
    }
  }
  return gone;
}

/**
 * The weekly job. Deletes a copy of the demo boards when everyone on it is
 * gone, and what else a guest who is gone left: profile, notifications and
 * username. Boards that a guest made by hand stay.
 */
async function deleteOldCopies({ db, auth, apply, now = Date.now(), log = console.log }) {
  // Sorting by a field finds the documents that have it.
  const copies = (await db.collection('boards').orderBy('guestCopy').select('ownerId', 'memberIds').get()).docs.map(
    (board) => {
      const { ownerId, memberIds } = board.data();
      return { ref: board.ref, people: [ownerId, ...(Array.isArray(memberIds) ? memberIds : [])] };
    },
  );
  const profiles = (await db.collection('users').orderBy('demoCopy').select().get()).docs;

  const gone = await whoIsGone(
    auth,
    new Set([...copies.flatMap((copy) => copy.people), ...profiles.map((profile) => profile.id)]),
    now,
  );
  const oldCopies = copies.filter((copy) => copy.people.every((uid) => gone.has(uid)));
  const oldGuests = profiles.filter((profile) => gone.has(profile.id));
  const usernames = [];
  for (const part of inParts(oldGuests, 30)) {
    const uids = part.map((profile) => profile.id);
    usernames.push(...(await db.collection('usernames').where('uid', 'in', uids).get()).docs);
  }

  log(`Demo boards of guests: ${copies.length}, of which ${oldCopies.length} are old`);
  log(`Guests: ${profiles.length}, of whom ${oldGuests.length} are gone, with ${usernames.length} usernames`);
  if (!apply) return;

  const writer = failingWriter(db);
  for (const { ref } of oldCopies) await db.recursiveDelete(ref, writer);
  for (const username of usernames) writer.delete(username.ref);
  // Last: a run that is interrupted finds the rest by the profile.
  await writer.flush();
  for (const profile of oldGuests) await db.recursiveDelete(profile.ref, writer);
  await finish(writer);
}

/**
 * Once, after the release of 2.3.0. Email addresses move from the profiles to
 * the lookup, and what the shared demo boards left behind goes.
 */
async function cleanUpOnce({ db, auth, apply, log = console.log }) {
  const withEmail = (await db.collection('users').orderBy('email').select().get()).docs;

  const verified = [];
  let page;
  do {
    page = await auth.listUsers(1000, page?.pageToken);
    // The app doesn't look up an address with a slash either.
    verified.push(...page.users.filter((user) => user.emailVerified && user.email && !user.email.includes('/')));
  } while (page.pageToken);
  const missing = [];
  for (const part of inParts(verified, 100)) {
    const refs = part.map((user) => db.collection('emails').doc(user.email.toLowerCase()));
    const entries = await db.getAll(...refs);
    entries.forEach((entry, i) => {
      if (entry.data()?.uid !== part[i].uid) missing.push([entry.ref, { uid: part[i].uid }]);
    });
  }

  // The four boards that all guests shared, and the inboxes of the people on
  // them. Nobody could sign in as these people.
  const sharedBoards = ['b1', 'b2', 'b3', 'b4'].map((id) => db.collection('boards').doc(id));
  const inboxes = ['ar', 'ms', 'jl', 'rk', 'tc'].map((id) => db.collection('users').doc(id).collection('notifications'));
  const count = async (collection) => (await collection.count().get()).data().count;
  const sum = async (collections) => (await Promise.all(collections.map(count))).reduce((a, b) => a + b, 0);

  log(`Profiles with an email address in them: ${withEmail.length}`);
  log(`Verified addresses: ${verified.length}, of which ${missing.length} are missing in the lookup`);
  log(
    `Shared demo boards: ${(await db.getAll(...sharedBoards)).filter((board) => board.exists).length}, ` +
      `with ${await sum(sharedBoards.map((board) => board.collection('tasks')))} tasks`,
  );
  log(`Notifications of the people on them: ${await sum(inboxes)}`);
  if (!apply) return;

  const writer = failingWriter(db);
  for (const [ref, entry] of missing) writer.set(ref, entry);
  for (const profile of withEmail) writer.update(profile.ref, { email: admin.firestore.FieldValue.delete() });
  for (const ref of [...sharedBoards, ...inboxes]) await db.recursiveDelete(ref, writer);
  await finish(writer);
}

/** A bulk writer that remembers whether a write failed for good. */
function failingWriter(db) {
  const writer = db.bulkWriter();
  writer.failures = 0;
  writer.onWriteError((error) => {
    if (error.failedAttempts < 5) return true;
    writer.failures += 1;
    return false;
  });
  return writer;
}

async function finish(writer) {
  await writer.close();
  if (writer.failures > 0) throw new Error(`${writer.failures} changes failed. Run it again.`);
}

async function main() {
  const apply = process.argv.includes('--apply');
  const oneTime = process.argv.includes('--one-time');
  const app = admin.initializeApp({
    projectId: process.env.FLOWBOARD_PROJECT || 'flowboard-app-7539',
    credential: admin.credential.applicationDefault(),
  });
  console.log(`${oneTime ? 'One-time clean-up' : 'Weekly clean-up'}, ${apply ? 'for real' : 'dry run'}\n`);
  await (oneTime ? cleanUpOnce : deleteOldCopies)({ db: app.firestore(), auth: app.auth(), apply });
  console.log(apply ? '\nDone.' : '\nNothing was changed. Run it with --apply to do this.');
}

if (require.main === module) {
  main().catch((error) => {
    // Only the code: a message can name a document, and the log is public.
    console.error(`Stopped: ${error.code ?? error.message}`);
    if (error.codePrefix === 'auth' || String(error.code).startsWith('auth/')) {
      console.error('Nothing was deleted. Does the service account have the role "Firebase Authentication Viewer"?');
    }
    process.exit(1);
  });
}

module.exports = { deleteOldCopies, cleanUpOnce };
