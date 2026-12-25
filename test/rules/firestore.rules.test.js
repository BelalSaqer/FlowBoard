// What firestore.rules lets each kind of person do. Runs on the Firestore
// emulator under the project id "demo-flowboard": Firebase treats ids starting
// with "demo-" as offline only, so nothing here can reach the live project.
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';

import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import {
  arrayUnion,
  collection,
  deleteDoc,
  deleteField,
  disableNetwork,
  doc,
  enableNetwork,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  setLogLevel,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

// Refusals are what most of these tests are about, so don't log each one.
setLogLevel('silent');

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-flowboard',
    firestore: { rules: readFileSync('../../firestore.rules', 'utf8') },
  });
});
after(() => env.cleanup());

const account = (uid, token) => env.authenticatedContext(uid, token).firestore();
const guest = (uid = 'guest') =>
  env.authenticatedContext(uid, { firebase: { sign_in_provider: 'anonymous' } }).firestore();
const signedOut = () => env.unauthenticatedContext().firestore();

const person = (id) => ({ id, name: id, initials: 'XX', color: 1 });
const board = (extra = {}) => ({
  name: 'Launch',
  ownerId: 'owner',
  memberIds: ['owner', 'editor', 'viewer'],
  members: [person('owner'), person('editor'), person('viewer')],
  roles: { owner: 'owner', editor: 'editor', viewer: 'viewer' },
  ...extra,
});
// What the app writes to add someone, be it the owner or the person joining.
const adding = (uid) => ({
  members: arrayUnion(person(uid)),
  memberIds: arrayUnion(uid),
  [`roles.${uid}`]: 'editor',
});
const taskBy = (uid, title = 'Task') => ({ title, updatedBy: person(uid) });

// launch: a private board. open: the same with its invite link on.
// demo: somebody's demo board. `isDemo` once opened it to every guest.
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'boards/launch'), board());
    await setDoc(doc(db, 'boards/open'), board({ linkJoinEnabled: true }));
    await setDoc(doc(db, 'boards/demo'), board({ isDemo: true, guestCopy: 'b1' }));
    for (const id of ['launch', 'open', 'demo']) {
      await setDoc(doc(db, `boards/${id}/tasks/t`), taskBy('owner'));
    }
    await setDoc(doc(db, 'users/owner'), person('owner'));
    await setDoc(doc(db, 'users/owner/notifications/n'), { read: false });
    await setDoc(doc(db, 'usernames/taken'), { uid: 'owner' });
  });
});

describe('a private board', () => {
  test('members read it, nobody else does', async () => {
    for (const uid of ['owner', 'editor', 'viewer']) {
      await assertSucceeds(getDoc(doc(account(uid), 'boards/launch')));
      await assertSucceeds(getDoc(doc(account(uid), 'boards/launch/tasks/t')));
    }
    for (const db of [account('stranger'), guest(), signedOut()]) {
      await assertFails(getDoc(doc(db, 'boards/launch')));
      await assertFails(getDoc(doc(db, 'boards/launch/tasks/t')));
    }
  });

  test('editors change the board and its tasks, viewers do not', async () => {
    const editor = account('editor');
    await assertSucceeds(updateDoc(doc(editor, 'boards/launch'), { name: 'Liftoff' }));
    await assertSucceeds(setDoc(doc(editor, 'boards/launch/tasks/new'), taskBy('editor')));
    await assertSucceeds(deleteDoc(doc(editor, 'boards/launch/tasks/new')));

    const viewer = account('viewer');
    await assertFails(updateDoc(doc(viewer, 'boards/launch'), { name: 'Mine' }));
    await assertFails(setDoc(doc(viewer, 'boards/launch/tasks/new'), taskBy('viewer')));
    await assertFails(updateDoc(doc(viewer, 'boards/launch/tasks/t'), taskBy('viewer')));
    await assertFails(deleteDoc(doc(viewer, 'boards/launch/tasks/t')));
  });

  test('only the owner changes roles or deletes the board', async () => {
    const roles = { owner: 'owner', editor: 'editor', viewer: 'editor' };
    for (const uid of ['viewer', 'editor', 'stranger']) {
      await assertFails(updateDoc(doc(account(uid), 'boards/launch'), { roles }));
      await assertFails(deleteDoc(doc(account(uid), 'boards/launch')));
    }
    await assertSucceeds(updateDoc(doc(account('owner'), 'boards/launch'), { roles }));
    await assertSucceeds(deleteDoc(doc(account('owner'), 'boards/launch')));
  });

  test('a task cannot be written in someone else\'s name', async () => {
    const editor = account('editor');
    await assertFails(setDoc(doc(editor, 'boards/launch/tasks/new'), taskBy('owner')));
    await assertFails(updateDoc(doc(editor, 'boards/launch/tasks/t'), { title: 'Changed' }));
    await assertSucceeds(updateDoc(doc(editor, 'boards/launch/tasks/t'), taskBy('editor', 'Changed')));
  });

  test('a board and its tasks written offline arrive in that order', async () => {
    const db = account('owner');
    await disableNetwork(db);
    const mine = board({ memberIds: ['owner'], members: [person('owner')], roles: { owner: 'owner' } });
    const created = setDoc(doc(db, 'boards/new'), mine);
    const tasks = writeBatch(db);
    tasks.set(doc(db, 'boards/new/tasks/t'), taskBy('owner'));
    const added = tasks.commit();
    await enableNetwork(db);
    await assertSucceeds(Promise.all([created, added]));
  });

  test('a new board belongs to whoever creates it', async () => {
    const mine = board({ ownerId: 'stranger', memberIds: ['stranger'] });
    await assertSucceeds(setDoc(doc(account('stranger'), 'boards/new'), mine));
    await assertFails(setDoc(doc(account('stranger'), 'boards/new2'), { ...mine, ownerId: 'owner' }));
    await assertFails(setDoc(doc(account('stranger'), 'boards/new3'), { ...mine, memberIds: ['owner'] }));
  });
});

describe('joining by link', () => {
  const join = (uid, role = 'editor', extra = {}) => ({
    memberIds: ['owner', 'editor', 'viewer', uid],
    members: [...board().members, person(uid)],
    roles: { ...board().roles, [uid]: role },
    ...extra,
  });

  test('works while the link is on', async () => {
    const db = account('stranger');
    await assertSucceeds(getDoc(doc(db, 'boards/open')));
    await assertFails(getDoc(doc(db, 'boards/open/tasks/t')));
    await assertSucceeds(updateDoc(doc(db, 'boards/open'), join('stranger')));
    await assertSucceeds(getDoc(doc(db, 'boards/open/tasks/t')));
  });

  test('is refused while it is off', async () => {
    await assertFails(updateDoc(doc(account('stranger'), 'boards/launch'), join('stranger')));
  });

  test('adds only yourself, only as an editor, and changes nothing else', async () => {
    const ref = doc(account('stranger'), 'boards/open');
    await assertFails(updateDoc(ref, join('someone-else')));
    await assertFails(updateDoc(ref, join('stranger', 'owner')));
    await assertFails(updateDoc(ref, join('stranger', 'editor', { name: 'Mine' })));
    await assertFails(updateDoc(ref, { ...join('stranger'), memberIds: ['stranger'] }));
  });
});

describe('demo boards', () => {
  test('a guest writes their own copy: the boards, then the tasks', async () => {
    const db = guest();
    const mine = (id) =>
      board({
        ownerId: 'guest',
        memberIds: ['guest', 'demo-ms'],
        members: [person('guest'), person('demo-ms')],
        roles: { guest: 'owner' },
        guestCopy: id,
      });
    await assertSucceeds(setDoc(doc(db, 'users/guest'), person('guest')));
    const boards = writeBatch(db);
    for (const id of ['b1', 'b2', 'b3', 'b4']) boards.set(doc(db, `boards/copy-${id}`), mine(id));
    boards.update(doc(db, 'users/guest'), { demoCopy: 'boards' });
    await assertSucceeds(boards.commit());

    const tasks = writeBatch(db);
    for (const id of ['t1', 't2']) tasks.set(doc(db, `boards/copy-b1/tasks/${id}`), taskBy('guest'));
    tasks.update(doc(db, 'users/guest'), { demoCopy: 'complete' });
    await assertSucceeds(tasks.commit());

    await assertSucceeds(updateDoc(doc(db, 'boards/copy-b1'), { ...adding('friend'), name: 'Mine' }));
    await assertSucceeds(deleteDoc(doc(db, 'boards/copy-b1/tasks/t1')));
    await assertSucceeds(deleteDoc(doc(db, 'boards/copy-b1')));
  });

  test('are closed to everyone who isn\'t on them, guests too', async () => {
    for (const db of [guest(), account('stranger')]) {
      await assertFails(getDoc(doc(db, 'boards/demo')));
      await assertFails(updateDoc(doc(db, 'boards/demo'), { name: 'Mine' }));
      await assertFails(getDoc(doc(db, 'boards/demo/tasks/t')));
      await assertFails(deleteDoc(doc(db, 'boards/demo/tasks/t')));
    }
    await assertFails(setDoc(doc(guest(), 'boards/demo/tasks/new'), taskBy('guest')));
  });

  test('only the owner says whether a board is one', async () => {
    const demo = (uid) => doc(account(uid), 'boards/demo');
    await assertFails(updateDoc(demo('editor'), { guestCopy: deleteField() }));
    await assertFails(updateDoc(doc(account('editor'), 'boards/launch'), { guestCopy: 'b1' }));
    await assertFails(updateDoc(doc(account('stranger'), 'boards/open'), { ...adding('stranger'), guestCopy: 'b1' }));
    await assertSucceeds(updateDoc(demo('owner'), { guestCopy: deleteField() }));
  });
});

describe('who is on a board', () => {
  const seen = (db, id, uid) => doc(db, `boards/${id}/presence/${uid}`);

  test('only members see it, also while the link is on', async () => {
    for (const id of ['launch', 'open']) {
      for (const uid of ['owner', 'editor', 'viewer']) {
        await assertSucceeds(getDocs(collection(account(uid), `boards/${id}/presence`)));
      }
      for (const db of [account('stranger'), guest(), signedOut()]) {
        await assertFails(getDocs(collection(db, `boards/${id}/presence`)));
        await assertFails(getDoc(seen(db, id, 'owner')));
      }
    }
  });

  test('members say it of themselves, and nobody else does', async () => {
    const viewer = account('viewer');
    await assertSucceeds(setDoc(seen(viewer, 'launch', 'viewer'), person('viewer')));
    await assertFails(setDoc(seen(viewer, 'launch', 'viewer'), person('owner')));
    await assertFails(setDoc(seen(viewer, 'launch', 'owner'), person('owner')));
    for (const id of ['launch', 'open']) {
      await assertFails(setDoc(seen(account('stranger'), id, 'stranger'), person('stranger')));
    }
  });

  test('you can always take yourself away, also from a board you are no longer on', async () => {
    await env.withSecurityRulesDisabled(async (context) => {
      for (const uid of ['editor', 'former']) await setDoc(seen(context.firestore(), 'launch', uid), person(uid));
    });
    await assertFails(deleteDoc(seen(account('viewer'), 'launch', 'editor')));
    await assertSucceeds(deleteDoc(seen(account('editor'), 'launch', 'editor')));
    await assertSucceeds(deleteDoc(seen(account('former'), 'launch', 'former')));
  });
});

test('what no rule names is closed', async () => {
  for (const path of ['meta/anything', 'boards/launch/other/x', 'users/owner/other/x']) {
    for (const db of [account('owner'), guest()]) {
      await assertFails(getDoc(doc(db, path)));
      await assertFails(setDoc(doc(db, path), { x: 1 }));
    }
  }
});

describe('people', () => {
  test('you write only your own profile', async () => {
    const db = account('editor');
    await assertSucceeds(setDoc(doc(db, 'users/editor'), person('editor')));
    await assertFails(setDoc(doc(db, 'users/owner'), person('editor')));
    await assertFails(getDoc(doc(signedOut(), 'users/owner')));
  });

  test('a username goes to whoever is first, and only they can give it up', async () => {
    const db = account('editor');
    await assertSucceeds(setDoc(doc(db, 'usernames/free_1'), { uid: 'editor' }));
    await assertFails(setDoc(doc(db, 'usernames/taken'), { uid: 'editor' }));
    await assertFails(deleteDoc(doc(db, 'usernames/taken')));
    await assertSucceeds(deleteDoc(doc(account('owner'), 'usernames/taken')));
  });

  test('anyone looks up a username, and lists only their own', async () => {
    const mine = (uid) => query(collection(account(uid), 'usernames'), where('uid', '==', uid));
    await assertSucceeds(getDoc(doc(guest(), 'usernames/taken')));
    await assertSucceeds(getDocs(mine('owner')));
    await assertSucceeds(getDocs(mine('editor')));
    await assertFails(getDocs(collection(account('editor'), 'usernames')));
    await assertFails(getDocs(query(collection(account('editor'), 'usernames'), where('uid', '==', 'owner'))));
  });

  test('deleting an account takes the profile, the username and the address in one write', async () => {
    const mine = env.authenticatedContext('owner', { email: 'owner@example.com', email_verified: true }).firestore();
    await setDoc(doc(mine, 'emails/owner@example.com'), { uid: 'owner' });
    const all = (db) => {
      const batch = writeBatch(db);
      for (const path of ['users/owner', 'usernames/taken', 'emails/owner@example.com']) batch.delete(doc(db, path));
      return batch.commit();
    };
    await assertFails(all(account('stranger')));
    await assertSucceeds(all(mine));
  });

  test('a username, the profile and the old name change in one write', async () => {
    const db = account('owner');
    const change = (name) => {
      const batch = writeBatch(db);
      batch.set(doc(db, 'users/owner'), { username: name }, { merge: true });
      batch.set(doc(db, `usernames/${name}`), { uid: 'owner' });
      batch.delete(doc(db, 'usernames/taken'));
      return batch.commit();
    };
    await env.withSecurityRulesDisabled((context) => setDoc(doc(context.firestore(), 'usernames/theirs'), { uid: 'editor' }));
    await assertFails(change('theirs'));
    await assertSucceeds(getDoc(doc(db, 'usernames/taken')));
    await assertSucceeds(change('mine'));
  });

  test('a username must be well formed, and claimed for yourself', async () => {
    const db = account('editor');
    for (const name of ['ab', 'Upper', 'has-dash', 'x'.repeat(21)]) {
      await assertFails(setDoc(doc(db, `usernames/${name}`), { uid: 'editor' }));
    }
    await assertFails(setDoc(doc(db, 'usernames/fine'), { uid: 'owner' }));
    await assertFails(setDoc(doc(db, 'usernames/fine'), { uid: 'editor', extra: 1 }));
  });

});

describe('notifications', () => {
  // What the app writes.
  const about = (uid, extra = {}) => ({
    type: 'assigned',
    actor: person(uid),
    boardId: 'launch',
    taskId: 't',
    taskTitle: 'Task',
    read: false,
    createdAt: serverTimestamp(),
    ...extra,
  });
  const send = (db, to, data) => setDoc(doc(collection(db, `users/${to}/notifications`)), data);

  beforeEach(() => env.withSecurityRulesDisabled(async (context) => {
    for (const uid of ['editor', 'viewer', 'stranger']) {
      await setDoc(doc(context.firestore(), `users/${uid}`), person(uid));
    }
  }));

  test('go between two members of the board they are about', async () => {
    for (const type of ['assigned', 'comment', 'mention']) {
      await assertSucceeds(send(account('editor'), 'owner', about('editor', { type })));
    }
    await assertSucceeds(send(account('owner'), 'viewer', about('owner', { taskTitle: 'x'.repeat(200) })));
  });

  test('do not reach or come from anyone else', async () => {
    await assertFails(send(account('stranger'), 'owner', about('stranger')));
    await assertFails(send(account('stranger'), 'owner', about('stranger', { boardId: 'open' })));
    await assertFails(send(account('owner'), 'stranger', about('owner')));
    await assertFails(send(account('editor'), 'owner', about('editor', { boardId: 'nope' })));
    await assertFails(send(signedOut(), 'owner', about('editor')));
  });

  test("carry the sender's own name", async () => {
    const editor = account('editor');
    await assertFails(send(editor, 'owner', about('viewer')));
    for (const change of [{ name: 'FlowBoard' }, { initials: 'FB' }, { photo: 'x' }]) {
      await assertFails(send(editor, 'owner', about('editor', { actor: { ...person('editor'), ...change } })));
    }
  });

  test('hold what the app writes and nothing else', async () => {
    const editor = account('editor');
    for (const change of [
      { taskTitle: 'x'.repeat(201) },
      { taskTitle: 7 },
      { taskId: 'x'.repeat(129) },
      { type: 'prize' },
      { link: 'https://example.com' },
      { read: true },
      { createdAt: new Date(2100, 0, 1) },
    ]) {
      await assertFails(send(editor, 'owner', about('editor', change)));
    }
  });

  test('are read, marked as read and deleted only by whoever got them', async () => {
    const mine = (db) => doc(db, 'users/owner/notifications/n');
    const other = account('editor');
    await assertFails(getDoc(mine(other)));
    await assertFails(updateDoc(mine(other), { read: true }));
    await assertFails(deleteDoc(mine(other)));
    const owner = account('owner');
    await assertSucceeds(updateDoc(mine(owner), { read: true }));
    await assertFails(updateDoc(mine(owner), { taskTitle: 'Other' }));
    await assertSucceeds(getDocs(collection(owner, 'users/owner/notifications')));
    await assertSucceeds(deleteDoc(mine(owner)));
  });
});

describe('taking over a board', () => {
  const launch = (uid) => doc(account(uid), 'boards/launch');

  test('an editor cannot make themselves the owner', async () => {
    await assertFails(updateDoc(launch('editor'), { ownerId: 'editor' }));
    await assertFails(updateDoc(launch('editor'), { name: 'Liftoff', ownerId: 'editor' }));
  });

  test('an editor cannot add, remove or rewrite members', async () => {
    await assertFails(updateDoc(launch('editor'), { memberIds: ['editor'] }));
    await assertFails(updateDoc(launch('editor'), { members: [person('editor')] }));
    await assertFails(updateDoc(launch('editor'), { memberIds: arrayUnion('friend') }));
    await assertFails(updateDoc(launch('editor'), adding('friend')));
  });

  test('someone who joined by link gets no further', async () => {
    const ref = doc(account('stranger'), 'boards/open');
    await assertSucceeds(updateDoc(ref, adding('stranger')));
    await assertSucceeds(updateDoc(ref, { name: 'Ours' }));
    await assertFails(updateDoc(ref, { ownerId: 'stranger' }));
    await assertFails(updateDoc(ref, { 'roles.stranger': 'owner' }));
    await assertFails(deleteDoc(ref));
  });

  test('an editor still renames, recolours, archives and switches the link', async () => {
    const change = { name: 'Liftoff', color: 2, archived: true, linkJoinEnabled: true };
    await assertSucceeds(updateDoc(launch('editor'), change));
  });

  test('the owner still adds people and sets their roles', async () => {
    await assertSucceeds(updateDoc(launch('owner'), adding('friend')));
    await assertSucceeds(updateDoc(launch('owner'), { 'roles.friend': 'viewer' }));
  });

  test('a guest gets no further than anyone else', async () => {
    const ref = doc(guest(), 'boards/open');
    await assertSucceeds(updateDoc(ref, adding('guest')));
    await assertFails(updateDoc(ref, { ownerId: 'guest' }));
    await assertFails(updateDoc(ref, { memberIds: ['guest'] }));
    await assertFails(updateDoc(ref, { 'roles.guest': 'owner' }));
  });
});

// Only the oldest boards. The app shows their first member as the owner.
test('a board without an owner belongs to its first member', async () => {
  const { ownerId: _, ...old } = board();
  await env.withSecurityRulesDisabled((context) => setDoc(doc(context.firestore(), 'boards/launch'), old));
  await assertFails(deleteDoc(doc(account('editor'), 'boards/launch')));
  await assertSucceeds(deleteDoc(doc(account('owner'), 'boards/launch')));
});

describe('leaving a board', () => {
  const launch = (uid) => doc(account(uid), 'boards/launch');
  // What the app writes, with [uid] taken out.
  const without = (uid, extra = {}) => ({
    members: board().members.filter((m) => m.id !== uid),
    memberIds: board().memberIds.filter((id) => id !== uid),
    [`roles.${uid}`]: deleteField(),
    updatedAt: serverTimestamp(),
    ...extra,
  });

  test('editors and viewers take themselves out', async () => {
    for (const uid of ['editor', 'viewer']) {
      await env.withSecurityRulesDisabled((context) => setDoc(doc(context.firestore(), 'boards/launch'), board()));
      await assertSucceeds(updateDoc(launch(uid), without(uid)));
      await assertFails(getDoc(launch(uid)));
      await assertFails(getDoc(doc(account(uid), 'boards/launch/tasks/t')));
    }
  });

  test('works on a board without roles', async () => {
    const { roles: _, ...old } = board();
    await env.withSecurityRulesDisabled((context) => setDoc(doc(context.firestore(), 'boards/launch'), old));
    const { 'roles.editor': __, ...change } = without('editor');
    await assertSucceeds(updateDoc(launch('editor'), change));
  });

  test('takes nobody else along and changes nothing else', async () => {
    await assertFails(updateDoc(launch('editor'), without('viewer')));
    await assertFails(updateDoc(launch('viewer'), without('editor')));
    await assertFails(updateDoc(launch('viewer'), without('viewer', { name: 'Mine' })));
    await assertFails(updateDoc(launch('viewer'), without('viewer', { ownerId: 'editor' })));
    await assertFails(updateDoc(launch('viewer'), without('viewer', { 'roles.editor': 'viewer' })));
    await assertFails(updateDoc(launch('viewer'), without('viewer', { memberIds: ['owner'] })));
    await assertFails(updateDoc(launch('viewer'), without('viewer', { members: [person('owner')] })));
    await assertFails(
      updateDoc(launch('viewer'), without('viewer', { members: [person('owner'), { ...person('editor'), name: 'Fool' }] })),
    );
    await assertFails(updateDoc(launch('viewer'), { memberIds: ['owner', 'editor'] }));
    await assertFails(updateDoc(launch('viewer'), without('viewer', { 'roles.viewer': 'viewer' })));
  });

  test('is not for the owner, nor for a stranger', async () => {
    await assertFails(updateDoc(launch('stranger'), without('viewer')));
  });

  test('the owner takes someone out, and an editor does not', async () => {
    await assertFails(updateDoc(launch('editor'), without('viewer')));
    await assertSucceeds(updateDoc(launch('owner'), without('viewer')));
    await assertFails(getDoc(launch('viewer')));
  });
});

test('joining by link leaves the other members as they were', async () => {
  const ref = doc(account('stranger'), 'boards/open');
  const renamed = { ...person('owner'), name: 'Fool' };
  const others = board().members.slice(1);
  const join = adding('stranger');
  await assertFails(updateDoc(ref, { ...join, members: [renamed, ...others, person('stranger')] }));
  await assertFails(updateDoc(ref, { ...join, members: [person('stranger')] }));
  await assertFails(updateDoc(ref, { ...join, members: arrayUnion(person('someone-else')) }));
  await assertFails(updateDoc(ref, { ...join, members: arrayUnion(person('stranger'), person('x')) }));
  await assertSucceeds(updateDoc(ref, join));
});

describe('listing boards', () => {
  const list = (db, ...filters) => getDocs(query(collection(db, 'boards'), ...filters));

  test('finds your own boards, archived ones too', async () => {
    const mine = where('memberIds', 'array-contains', 'editor');
    await assertSucceeds(list(account('editor'), mine));
    await assertSucceeds(list(account('editor'), mine, where('archived', '==', true)));
  });

  test('never finds a board because its link is on', async () => {
    const open = where('linkJoinEnabled', '==', true);
    for (const db of [account('stranger'), account('editor'), guest(), signedOut()]) {
      await assertFails(list(db, open));
      await assertFails(list(db));
    }
    await assertFails(list(account('stranger'), where('memberIds', 'array-contains', 'owner')));
  });

  test('never finds other people\'s demo boards', async () => {
    for (const db of [guest(), account('stranger')]) {
      await assertFails(list(db, where('isDemo', '==', true)));
      await assertFails(list(db, where('guestCopy', '==', 'b1')));
    }
  });
});

describe('email addresses', () => {
  const EMAIL = 'editor@example.com';
  const verified = (uid, email = EMAIL) => account(uid, { email, email_verified: true });

  beforeEach(() => env.withSecurityRulesDisabled(async (context) => {
    // From a version that kept the address in the profile.
    await setDoc(doc(context.firestore(), 'users/editor'), { ...person('editor'), email: EMAIL });
    await setDoc(doc(context.firestore(), 'emails/owner@example.com'), { uid: 'owner' });
  }));

  test('nobody lists profiles or addresses', async () => {
    for (const db of [verified('editor'), guest()]) {
      await assertFails(getDocs(collection(db, 'users')));
      await assertFails(getDocs(query(collection(db, 'users'), where('email', '==', EMAIL))));
      await assertFails(getDocs(collection(db, 'emails')));
    }
  });

  test('a profile with an address in it opens only for its owner', async () => {
    await assertFails(getDoc(doc(account('owner'), 'users/editor')));
    await assertFails(getDoc(doc(guest(), 'users/editor')));
    await assertSucceeds(getDoc(doc(account('editor'), 'users/editor')));
    await assertSucceeds(getDoc(doc(guest(), 'users/owner')));
    await assertSucceeds(getDoc(doc(guest(), 'users/nobody')));
  });

  test('an old address can leave a profile, and none gets in', async () => {
    const mine = doc(verified('editor'), 'users/editor');
    await assertSucceeds(updateDoc(mine, { bio: 'Hello' }));
    await assertFails(updateDoc(mine, { email: 'new@example.com' }));
    await assertSucceeds(updateDoc(mine, { email: deleteField() }));
    await assertFails(updateDoc(mine, { email: EMAIL }));
    await assertFails(setDoc(doc(verified('new', 'new@example.com'), 'users/new'), { ...person('new'), email: 'new@example.com' }));
    await assertSucceeds(setDoc(doc(verified('new', 'new@example.com'), 'users/new'), person('new')));
  });

  test('anyone signed in can look one up that they know', async () => {
    await assertSucceeds(getDoc(doc(guest(), 'emails/owner@example.com')));
    await assertSucceeds(getDoc(doc(guest(), 'emails/nobody@example.com')));
    await assertFails(getDoc(doc(signedOut(), 'emails/owner@example.com')));
  });

  test('only a verified address gets into the lookup, by its owner', async () => {
    const entry = (db, address = EMAIL) => doc(db, `emails/${address}`);
    await assertFails(setDoc(entry(account('editor', { email: EMAIL, email_verified: false })), { uid: 'editor' }));
    await assertFails(setDoc(entry(guest('editor')), { uid: 'editor' }));
    await assertFails(setDoc(entry(verified('editor'), 'owner@example.com'), { uid: 'editor' }));
    await assertFails(setDoc(entry(verified('editor')), { uid: 'owner' }));
    await assertFails(setDoc(entry(verified('editor')), { uid: 'editor', name: 'x' }));
    await assertSucceeds(setDoc(entry(verified('editor', 'Editor@Example.com')), { uid: 'editor' }));
    // A new account with the address of one that is gone.
    await assertSucceeds(setDoc(entry(verified('viewer')), { uid: 'viewer' }));
    await assertFails(deleteDoc(entry(verified('editor'))));
    await assertSucceeds(deleteDoc(entry(verified('viewer'))));
  });

  test('you can delete your own profile, and nobody else\'s', async () => {
    await assertFails(deleteDoc(doc(account('viewer'), 'users/owner')));
    await assertSucceeds(deleteDoc(doc(account('owner'), 'users/owner')));
  });
});
