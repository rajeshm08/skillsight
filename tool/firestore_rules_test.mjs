import { readFile } from 'node:fs/promises';
import { randomUUID } from 'node:crypto';
import { after, before, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc } from 'firebase/firestore';

const projectId = process.env.GCLOUD_PROJECT ?? 'skillsight-52938';
const [host, port] = (
  process.env.FIRESTORE_EMULATOR_HOST ?? '127.0.0.1:8080'
).split(':');
let environment;

before(async () => {
  environment = await initializeTestEnvironment({
    projectId,
    firestore: {
      host,
      port: Number(port),
      rules: await readFile(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

after(async () => {
  await environment.cleanup();
});

test('result ownership, skill IDs, and HR visibility are enforced', async () => {
  const runId = randomUUID();
  const studentId = `rules-student-${runId}`;
  const hiddenStudentId = `rules-hidden-${runId}`;
  const hrId = `rules-hr-${runId}`;

  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users', studentId), {
      role: 'student',
      hrVisible: true,
    });
    await setDoc(doc(db, 'users', hiddenStudentId), {
      role: 'student',
      hrVisible: false,
    });
    await setDoc(doc(db, 'users', hrId), { role: 'hr' });
    await setDoc(doc(db, 'testResults', `${hiddenStudentId}_python`), {
      uid: hiddenStudentId,
      skill: 'Python',
      total: 75,
    });
  });

  const studentDb = environment.authenticatedContext(studentId).firestore();
  const validSkills = new Map([
    ['JavaScript', 'javascript'],
    ['HTML & CSS', 'html_css'],
    ['Python', 'python'],
    ['Flutter/Dart', 'Flutter_Dart'],
    ['SQL', 'sql'],
  ]);

  for (const [skill, suffix] of validSkills) {
    const result = doc(
      studentDb,
      'testResults',
      `${studentId}_${suffix}`,
    );
    await assertSucceeds(
      setDoc(result, { uid: studentId, skill, total: 100 }),
    );
    await assertSucceeds(
      setDoc(result, { uid: studentId, skill, total: 0 }),
    );
  }

  await assertFails(
    setDoc(doc(studentDb, 'testResults', `${studentId}_Flutter_Dart`), {
      uid: studentId,
      skill: 'JavaScript',
      total: 90,
    }),
  );
  await assertFails(
    setDoc(doc(studentDb, 'testResults', `${studentId}_sql`), {
      uid: hiddenStudentId,
      skill: 'SQL',
      total: 90,
    }),
  );
  await assertFails(
    setDoc(doc(studentDb, 'users', studentId), { role: 'hr' }, { merge: true }),
  );
  await assertFails(
    getDoc(doc(studentDb, 'testResults', `${hiddenStudentId}_python`)),
  );

  const hrDb = environment.authenticatedContext(hrId).firestore();
  await assertSucceeds(getDoc(doc(hrDb, 'users', studentId)));
  await assertFails(getDoc(doc(hrDb, 'users', hiddenStudentId)));
  await assertSucceeds(
    getDoc(doc(hrDb, 'testResults', `${studentId}_Flutter_Dart`)),
  );
  await assertFails(
    getDoc(doc(hrDb, 'testResults', `${hiddenStudentId}_python`)),
  );
});
