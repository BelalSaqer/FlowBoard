// Runs clean-up.js on the Auth and Firestore emulators, with invented people.
const assert = require('node:assert/strict');
const http = require('node:http');
const { after, beforeEach, test } = require('node:test');
const admin = require('firebase-admin');

const { cleanUpOnce, deleteOldCopies } = require('./clean-up.js');

const PROJECT = 'demo-clean-up';
assert.ok(process.env.FIRESTORE_EMULATOR_HOST && process.env.FIREBASE_AUTH_EMULATOR_HOST, 'Start it with "npm test".');

const app = admin.initializeApp({ projectId: PROJECT });
const db = app.firestore();
const auth = app.auth();

const lines = [];
const run = (job, options = {}) => job({ db, auth, apply: true, log: (line) => lines.push(line), ...options });

const daysAgo = (days) => new Date(Date.now() - days * 24 * 60 * 60 * 1000).toUTCString();

async function person(uid, { seen, account = {} }) {
  const { errors } = await auth.importUsers([
    { uid, ...account, metadata: { creationTime: daysAgo(seen + 1), lastSignInTime: daysAgo(seen) } },
  ]);
  assert.deepEqual(errors, []);
}

const google = (uid) => ({
  email: `${uid}@example.com`,
  emailVerified: true,
  providerData: [{ uid: `google-${uid}`, providerId: 'google.com', email: `${uid}@example.com` }],
});

/** A guest's profile, inbox, username and one demo board with a task. */
async function guestData(uid, { others = [], copy = 'b1' } = {}) {
  await db.doc(`users/${uid}`).set({ name: 'Guest', demoCopy: 'complete', username: `name_${uid}` });
  await db.doc(`users/${uid}/notifications/n1`).set({ type: 'comment' });
  await db.doc(`usernames/name_${uid}`).set({ uid });
  await board(`copy-${uid}`, uid, { others: ['demo-ar', ...others], guestCopy: copy });
}

async function board(id, ownerId, { others = [], ...fields } = {}) {
  await db.doc(`boards/${id}`).set({ ownerId, memberIds: [ownerId, ...others], ...fields });
  await db.doc(`boards/${id}/tasks/t1`).set({ title: 'A task' });
  await db.doc(`boards/${id}/presence/${ownerId}`).set({ id: ownerId });
}

/** The paths of all documents, also below documents that are gone. */
async function everything() {
  const paths = [];
  const walk = async (collections) => {
    for (const collection of collections) {
      for (const ref of await collection.listDocuments()) {
        if ((await ref.get()).exists) paths.push(ref.path);
        await walk(await ref.listCollections());
      }
    }
  };
  await walk(await db.listCollections());
  return paths.sort();
}

const of = (uid) =>
  [
    `boards/copy-${uid}`,
    `boards/copy-${uid}/presence/${uid}`,
    `boards/copy-${uid}/tasks/t1`,
    `usernames/name_${uid}`,
    `users/${uid}`,
    `users/${uid}/notifications/n1`,
  ].sort();

const clear = (host, path) => fetch(`http://${host}/${path}`, { method: 'DELETE' });

beforeEach(async () => {
  lines.length = 0;
  await clear(process.env.FIRESTORE_EMULATOR_HOST, `emulator/v1/projects/${PROJECT}/databases/(default)/documents`);
  await clear(process.env.FIREBASE_AUTH_EMULATOR_HOST, `emulator/v1/projects/${PROJECT}/accounts`);
});

after(() => app.delete());

test('a guest who was here lately keeps everything', async () => {
  await person('new', { seen: 29 });
  await guestData('new');
  await run(deleteOldCopies);
  assert.deepEqual(await everything(), of('new'));
});

test('a guest who has been away for 30 days leaves nothing behind', async () => {
  await person('old', { seen: 31 });
  await guestData('old');
  await run(deleteOldCopies);
  assert.deepEqual(await everything(), []);
});

test('so does a guest who is no longer in Firebase Authentication', async () => {
  await guestData('deleted');
  await run(deleteOldCopies);
  assert.deepEqual(await everything(), []);
});

test('an old guest who has an account now keeps everything', async () => {
  // The app was closed before it could turn the copies into ordinary boards.
  await person('linked', { seen: 90, account: google('linked') });
  await guestData('linked');
  await person('mail', { seen: 90, account: { email: 'mail@example.com' } });
  await guestData('mail');
  await run(deleteOldCopies);
  assert.deepEqual(await everything(), [...of('linked'), ...of('mail')].sort());
});

test('a copy stays while someone else is on it', async () => {
  await person('old', { seen: 40 });
  await person('friend', { seen: 90, account: google('friend') });
  await guestData('old', { others: ['friend'] });
  await person('other', { seen: 40 });
  await person('visitor', { seen: 2 });
  await guestData('other', { others: ['visitor'] });
  await run(deleteOldCopies);
  const boards = (await everything()).filter((path) => /^boards\/[^/]+$/.test(path));
  assert.deepEqual(boards, ['boards/copy-old', 'boards/copy-other']);
});

test('other boards stay, whoever made them', async () => {
  await person('old', { seen: 40 });
  await guestData('old');
  await board('by-hand', 'old');
  await person('friend', { seen: 90, account: google('friend') });
  await board('ordinary', 'friend');
  const before = (await everything()).filter((path) => !of('old').includes(path));
  await run(deleteOldCopies);
  assert.deepEqual(await everything(), before);
});

test('a member list with nonsense in it stops nothing', async () => {
  await person('old', { seen: 40 });
  await guestData('old', { others: ['x'.repeat(200), '', 7] });
  await run(deleteOldCopies);
  assert.deepEqual(await everything(), []);
});

test('more people than fit into one request', async () => {
  for (let i = 0; i < 105; i++) await db.doc(`users/g${i}`).set({ demoCopy: 'complete' });
  await person('g104', { seen: 1 });
  await run(deleteOldCopies);
  assert.deepEqual(await everything(), ['users/g104']);
});

test('without the role nothing is deleted', async () => {
  await guestData('deleted');
  const before = await everything();
  const refuses = http.createServer((_, response) => {
    response.writeHead(403, { 'content-type': 'application/json' });
    response.end(JSON.stringify({ error: { code: 403, message: 'PERMISSION_DENIED', status: 'PERMISSION_DENIED' } }));
  });
  await new Promise((resolve) => refuses.listen(0, '127.0.0.1', resolve));
  const emulator = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  process.env.FIREBASE_AUTH_EMULATOR_HOST = `127.0.0.1:${refuses.address().port}`;
  const withoutRole = admin.initializeApp({ projectId: PROJECT }, 'without-role');
  try {
    await assert.rejects(run(deleteOldCopies, { auth: withoutRole.auth() }), /auth|PERMISSION/i);
    await assert.rejects(run(cleanUpOnce, { auth: withoutRole.auth() }), /auth|PERMISSION/i);
  } finally {
    process.env.FIREBASE_AUTH_EMULATOR_HOST = emulator;
    await withoutRole.delete();
    refuses.closeAllConnections();
    refuses.close();
  }
  assert.deepEqual(await everything(), before);
});

async function beforeTheRelease() {
  await person('anna', { seen: 3, account: google('anna') });
  await person('Bo', { seen: 3, account: { email: 'bo@example.com' } });
  await db.doc('users/anna').set({ name: 'Anna', email: 'anna@example.com', username: 'anna' });
  await db.doc('users/Bo').set({ name: 'Bo', email: 'bo@example.com' });
  for (const id of ['b1', 'b2', 'b3', 'b4']) await board(id, 'ar', { isDemo: true });
  await board('mine', 'anna');
  await db.doc('users/ar/notifications/n1').set({ type: 'comment' });
  await db.doc('users/anna/notifications/n1').set({ type: 'comment' });
}

test('the one-time clean-up moves the addresses and deletes the shared boards', async () => {
  await beforeTheRelease();
  await run(cleanUpOnce);
  assert.deepEqual(await everything(), [
    'boards/mine',
    'boards/mine/presence/anna',
    'boards/mine/tasks/t1',
    'emails/anna@example.com',
    'users/Bo',
    'users/anna',
    'users/anna/notifications/n1',
  ]);
  assert.deepEqual((await db.doc('users/anna').get()).data(), { name: 'Anna', username: 'anna' });
  assert.deepEqual((await db.doc('users/Bo').get()).data(), { name: 'Bo' });
  assert.deepEqual((await db.doc('emails/anna@example.com').get()).data(), { uid: 'anna' });

  // Again: nothing left to do.
  lines.length = 0;
  await run(cleanUpOnce, { apply: false });
  assert.match(lines.join('\n'), /in them: 0\n.*which 0 are missing.*\n.*boards: 0, with 0 tasks\n.*them: 0$/);
});

test('a dry run changes nothing, and the log names nobody', async () => {
  await beforeTheRelease();
  await person('old', { seen: 31 });
  await guestData('old');
  const before = await everything();
  await run(cleanUpOnce, { apply: false });
  await run(deleteOldCopies, { apply: false });
  assert.deepEqual(await everything(), before);
  assert.equal((await db.doc('users/anna').get()).data().email, 'anna@example.com');
  assert.doesNotMatch(lines.join('\n'), /anna|example|old\b.*@|name_/i);
  assert.match(lines.join('\n'), /Demo boards of guests: 1, of which 1 are old/);
});
