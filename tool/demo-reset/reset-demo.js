// Puts FlowBoard's shared demo boards (b1 to b4) back to the app's demo data.
// How to run it: README.md in this folder.
//
//   node reset-demo.js            dry run: reads only, prints every change
//   node reset-demo.js --apply    makes exactly the changes the dry run printed
//
// It uses the Firebase Admin SDK, which is not bound by firestore.rules. The
// app can't do this itself: the rules refuse writing a board you don't own.
//
// seed.json is the only copy of the demo data. Its dates count from the day of
// the reset, so that the demo doesn't grow old in the file: `{"__day": 3}` is
// the start of the day in three days, `{"__day": -1, "__time": "14:20"}` is
// yesterday at 14:20, and "__serverTimestamp" is the time of writing.

const admin = require('firebase-admin');
const seed = require('./seed.json');

const PROJECT_ID = process.env.FLOWBOARD_PROJECT || 'flowboard-app-7539';
const DEMO_BOARD_IDS = Object.keys(seed.boards); // b1, b2, b3, b4
// The seed members' fixed ids. No one can sign in as them, so anything in
// users/{id}/notifications was created by test activity (comments and
// assignments notify the task's assignee) and is not part of the seed.
const PERSONA_UIDS = ['ar', 'ms', 'jl', 'rk', 'tc'];

const apply = process.argv.includes('--apply');

admin.initializeApp({ projectId: PROJECT_ID, credential: admin.credential.applicationDefault() });
const db = admin.firestore();

const now = new Date();

function dateFrom({ __day: day, __time: time = '00:00' }) {
  const [hours, minutes] = time.split(':').map(Number);
  return new Date(now.getFullYear(), now.getMonth(), now.getDate() + day, hours, minutes);
}

function decode(v) {
  if (v === '__serverTimestamp') return admin.firestore.FieldValue.serverTimestamp();
  if (Array.isArray(v)) return v.map(decode);
  if (v && typeof v === 'object') {
    if (typeof v.__day === 'number') return admin.firestore.Timestamp.fromDate(dateFrom(v));
    return Object.fromEntries(Object.entries(v).map(([k, x]) => [k, decode(x)]));
  }
  return v;
}

const len = (a) => (Array.isArray(a) ? a.length : 0);
const dayOf = (timestamp) => timestamp?.toDate().toDateString() ?? 'none';

async function main() {
  console.log(`Project: ${PROJECT_ID}   Mode: ${apply ? 'APPLY (writes)' : 'DRY RUN (read only)'}\n`);
  const deletes = [];
  const sets = [];

  for (const boardId of DEMO_BOARD_IDS) {
    const want = seed.boards[boardId];
    const ref = db.collection('boards').doc(boardId);
    const snap = await ref.get();
    const have = snap.exists ? snap.data() : null;

    console.log(`boards/${boardId}  "${want.doc.name}"`);
    if (!have) {
      console.log('  board document missing: will be CREATED from the seed');
    } else {
      const names = (m) => (m || []).map((x) => x.name).join(', ');
      console.log(`  board document: OVERWRITE with the seed (no merge)`);
      console.log(`    members now: [${names(have.members)}]  ->  seed: [${names(want.doc.members)}]`);
      const extra = Object.keys(have).filter((k) => !(k in want.doc));
      if (extra.length) console.log(`    fields removed: ${extra.join(', ')}`);
    }
    sets.push([ref, decode(want.doc), `boards/${boardId}`]);

    const tasks = await ref.collection('tasks').get();
    const seen = new Set();
    for (const t of tasks.docs) {
      const d = t.data();
      const s = want.tasks[t.id];
      if (!s) {
        console.log(`  DELETE  tasks/${t.id}  "${d.title}"  (${d.column}, not in the seed)`);
        deletes.push([t.ref, `boards/${boardId}/tasks/${t.id}`]);
      } else {
        seen.add(t.id);
        console.log(
          `  RESET   tasks/${t.id}  "${s.title}"  column ${d.column} -> ${s.column}, ` +
            `due ${dayOf(d.dueDate)} -> ${dayOf(decode(s.dueDate))}, ` +
            `subtasks ${len(d.subtasks)} -> ${len(s.subtasks)}, comments ${len(d.comments)} -> ${len(s.comments)}, ` +
            `activity ${len(d.activity)} -> ${len(s.activity)}`,
        );
        sets.push([t.ref, decode(s), `boards/${boardId}/tasks/${t.id}`]);
      }
    }
    for (const [id, s] of Object.entries(want.tasks)) {
      if (seen.has(id)) continue;
      console.log(`  CREATE  tasks/${id}  "${s.title}"  (missing, recreated from the seed)`);
      sets.push([ref.collection('tasks').doc(id), decode(s), `boards/${boardId}/tasks/${id}`]);
    }

    const presence = await ref.collection('presence').get();
    for (const p of presence.docs) {
      console.log(`  DELETE  presence/${p.id}  "${p.data().name ?? ''}"  (viewer heartbeat)`);
      deletes.push([p.ref, `boards/${boardId}/presence/${p.id}`]);
    }
    console.log('');
  }

  for (const uid of PERSONA_UIDS) {
    const notes = await db.collection('users').doc(uid).collection('notifications').get();
    for (const n of notes.docs) {
      const d = n.data();
      console.log(`DELETE  users/${uid}/notifications/${n.id}  (${d.type} by ${d.actor?.name ?? '?'} on "${d.taskTitle ?? ''}")`);
      deletes.push([n.ref, `users/${uid}/notifications/${n.id}`]);
    }
  }

  const others = await db.collection('boards').where('isDemo', '==', true).get();
  const extraDemo = others.docs.filter((d) => !DEMO_BOARD_IDS.includes(d.id));
  if (extraDemo.length) console.log(`Other isDemo boards (NOT touched): ${extraDemo.map((d) => d.id).join(', ')}`);

  console.log(`\nTotal: ${deletes.length} documents deleted, ${sets.length} documents written.`);
  if (!apply) {
    console.log('Dry run only. Nothing was changed. Re-run with --apply to make these changes.');
    return;
  }

  const writer = db.bulkWriter();
  for (const [ref] of deletes) writer.delete(ref);
  for (const [ref, data] of sets) writer.set(ref, data);
  await writer.close();
  console.log('Done.');
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
