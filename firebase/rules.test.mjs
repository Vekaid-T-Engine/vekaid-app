// Firestore rules tests on the local emulator only (project "demo-vekaid": no account, no cloud).
// Run: npx firebase emulators:exec --only firestore --project demo-vekaid "node --test rules.test.mjs"
import { test, before, after, beforeEach } from 'node:test';
import { readFileSync } from 'node:fs';
import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, deleteDoc, collection, getDocs, serverTimestamp, Timestamp } from 'firebase/firestore';

let env;
const provider = (p) => ({ firebase: { sign_in_provider: p } });
const ada = () => env.authenticatedContext('ada', provider('google.com')).firestore();
const bob = () => env.authenticatedContext('bob', provider('apple.com')).firestore();
const guest = () => env.authenticatedContext('anon', provider('anonymous')).firestore();
const nobody = () => env.unauthenticatedContext().firestore();
const profile = { displayName: 'Ada', profile: 'developer', locale: 'fr', goals: ['skills'], schemaVersion: 1 };
const mission = { title: 'Réviser AZ-900', completed: false, opId: 'op-1' };

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-vekaid',
    firestore: { rules: readFileSync(new URL('./firestore.rules', import.meta.url), 'utf8'), host: '127.0.0.1', port: 8085 },
  });
});
after(async () => env?.cleanup());
beforeEach(async () => env.clearFirestore());

test('A user creates and reads their own profile, stamped by the server clock', async () => {
  await assertSucceeds(setDoc(doc(ada(), 'users/ada'), { ...profile, updatedAt: serverTimestamp() }));
  await assertSucceeds(getDoc(doc(ada(), 'users/ada')));
  await assertFails(setDoc(doc(ada(), 'users/ada'), { ...profile, updatedAt: Timestamp.fromMillis(0) }));
});

test('Isolation: another user can neither read nor write nor delete it', async () => {
  await assertSucceeds(setDoc(doc(ada(), 'users/ada'), { ...profile, updatedAt: serverTimestamp() }));
  await assertSucceeds(setDoc(doc(ada(), 'users/ada/missions/m1'), { ...mission, updatedAt: serverTimestamp() }));
  await assertFails(getDoc(doc(bob(), 'users/ada')));
  await assertFails(getDoc(doc(bob(), 'users/ada/missions/m1')));
  await assertFails(getDocs(collection(bob(), 'users/ada/missions')));
  await assertFails(setDoc(doc(bob(), 'users/ada/missions/m2'), { ...mission, updatedAt: serverTimestamp() }));
  await assertFails(deleteDoc(doc(bob(), 'users/ada/missions/m1')));
  await assertFails(deleteDoc(doc(bob(), 'users/ada')));
});

test('Nobody enumerates accounts; signed-out and anonymous users get nothing', async () => {
  await assertSucceeds(setDoc(doc(ada(), 'users/ada'), { ...profile, updatedAt: serverTimestamp() }));
  await assertFails(getDocs(collection(ada(), 'users')));
  await assertFails(getDoc(doc(nobody(), 'users/ada')));
  await assertFails(setDoc(doc(guest(), 'users/anon'), { ...profile, updatedAt: serverTimestamp() }));
});

test('Shapes and sizes are enforced', async () => {
  await assertFails(setDoc(doc(ada(), 'users/ada'), { ...profile, profile: 'admin', updatedAt: serverTimestamp() }));
  await assertFails(setDoc(doc(ada(), 'users/ada'), { ...profile, locale: 'xx', updatedAt: serverTimestamp() }));
  await assertFails(setDoc(doc(ada(), 'users/ada'), { ...profile, role: 'owner', updatedAt: serverTimestamp() }));
  await assertFails(setDoc(doc(ada(), 'users/ada/missions/m1'), { ...mission, title: '', updatedAt: serverTimestamp() }));
  await assertFails(setDoc(doc(ada(), 'users/ada/missions/m1'), { ...mission, title: 'x'.repeat(201), updatedAt: serverTimestamp() }));
  await assertFails(setDoc(doc(ada(), 'users/ada/academy/r1'), { lesson: 'az900', score: 101, reviewedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  await assertSucceeds(setDoc(doc(ada(), 'users/ada/academy/r1'), { lesson: 'az900', score: 80, reviewedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
});

test('No credential can be stored, even in the user\'s own space', async () => {
  await assertFails(setDoc(doc(ada(), 'users/ada/integrations/github'), { login: 'ada', selectedRepositories: 2, token: 'ghu_x', updatedAt: serverTimestamp() }));
  await assertFails(setDoc(doc(ada(), 'users/ada/missions/m1'), { ...mission, refreshToken: 'ghr_x', updatedAt: serverTimestamp() }));
  await assertSucceeds(setDoc(doc(ada(), 'users/ada/integrations/github'), { login: 'ada', selectedRepositories: 2, updatedAt: serverTimestamp() }));
  await assertFails(setDoc(doc(ada(), 'users/ada/integrations/slack'), { login: 'ada', selectedRepositories: 0, updatedAt: serverTimestamp() }));
});

test('Idempotent replay of the same operation leaves one mission', async () => {
  const write = () => setDoc(doc(ada(), 'users/ada/missions/op-1'), { ...mission, updatedAt: serverTimestamp() });
  await assertSucceeds(write());
  await assertSucceeds(write());
  const all = await getDocs(collection(ada(), 'users/ada/missions'));
  if (all.size !== 1) throw new Error(`expected 1 mission, got ${all.size}`);
});

test('Account deletion: the owner deletes their documents', async () => {
  await assertSucceeds(setDoc(doc(ada(), 'users/ada'), { ...profile, updatedAt: serverTimestamp() }));
  await assertSucceeds(setDoc(doc(ada(), 'users/ada/missions/m1'), { ...mission, updatedAt: serverTimestamp() }));
  await assertSucceeds(deleteDoc(doc(ada(), 'users/ada/missions/m1')));
  await assertSucceeds(deleteDoc(doc(ada(), 'users/ada')));
});

test('Anything outside users/{uid} is closed', async () => {
  await assertFails(setDoc(doc(ada(), 'public/briefing'), { x: 1 }));
  await assertFails(getDoc(doc(ada(), 'admin/config')));
});
