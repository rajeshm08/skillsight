import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { randomUUID } from 'node:crypto';
import { after, before, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  collectionGroup,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  Timestamp,
  where,
  writeBatch,
} from 'firebase/firestore';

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
  const visibleNoResultsId = `rules-visible-empty-${runId}`;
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
    await setDoc(doc(db, 'users', visibleNoResultsId), {
      role: 'student',
      hrVisible: true,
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
  await assertSucceeds(
    getDocs(
      query(collection(hrDb, 'testResults'), where('uid', 'in', [
        studentId,
        visibleNoResultsId,
      ])),
    ),
  );
  await assertFails(
    getDocs(
      query(
        collection(hrDb, 'testResults'),
        where('uid', 'in', [studentId, hiddenStudentId]),
      ),
    ),
  );
});

test('project posts and interest are restricted to HR and visible students', async () => {
  const runId = randomUUID();
  const hrId = `projects-hr-${runId}`;
  const otherHrId = `projects-other-hr-${runId}`;
  const visibleStudentId = `projects-visible-${runId}`;
  const hiddenStudentId = `projects-hidden-${runId}`;
  const projectId = `project-${runId}`;
  const legacyProjectId = `legacy-project-${runId}`;
  const deadline = Timestamp.fromDate(
    new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
  );

  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users', hrId), { role: 'hr' });
    await setDoc(doc(db, 'users', otherHrId), { role: 'hr' });
    await setDoc(doc(db, 'users', visibleStudentId), {
      role: 'student',
      hrVisible: true,
    });

    await setDoc(doc(db, 'users', hiddenStudentId), {
      role: 'student',
      hrVisible: false,
    });
    await setDoc(doc(db, 'projects', projectId), {
      hrId,
      title: 'Data dashboard',
      description: 'Build a practical dashboard.',
      requiredSkills: ['Python', 'SQL'],
      deadline,
      createdAt: Timestamp.now(),
    });
    await setDoc(doc(db, 'projects', legacyProjectId), {
      title: 'Legacy listing',
      description: 'A prior public listing without an HR owner.',
      requiredSkills: ['Python'],
      deadline,
      createdAt: Timestamp.now(),
    });
  });

  const hrDb = environment.authenticatedContext(hrId).firestore();
  const otherHrDb = environment.authenticatedContext(otherHrId).firestore();
  const visibleDb = environment.authenticatedContext(visibleStudentId).firestore();
  const hiddenDb = environment.authenticatedContext(hiddenStudentId).firestore();
  const postedProject = doc(hrDb, 'projects', `posted-${runId}`);

  await assertSucceeds(
    setDoc(postedProject, {
      hrId,
      title: 'A new project',
      description: 'A valid HR project posting.',
      requiredSkills: ['Python'],
      deadline,
      createdAt: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(visibleDb, 'projects', `student-project-${runId}`), {
      hrId: visibleStudentId,
      title: 'Student post',
      description: 'Students cannot post projects.',
      requiredSkills: ['Python'],
      deadline,
      createdAt: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(hrDb, 'projects', `invalid-${runId}`), {
      hrId,
      title: '',
      description: 'Missing title.',
      requiredSkills: [],
      deadline,
      createdAt: serverTimestamp(),
    }),
  );
  await assertSucceeds(getDoc(doc(visibleDb, 'projects', projectId)));
  await assertSucceeds(getDoc(doc(visibleDb, 'projects', legacyProjectId)));
  await assertSucceeds(getDocs(collection(visibleDb, 'projects')));
  await assertSucceeds(
    getDocs(query(collection(hrDb, 'projects'), where('hrId', '==', hrId))),
  );
  await assertFails(getDocs(collection(hrDb, 'projects')));
  await assertFails(getDoc(doc(otherHrDb, 'projects', projectId)));
  await assertFails(getDoc(doc(hrDb, 'projects', legacyProjectId)));

  const visibleInterest = doc(
    visibleDb,
    'projects',
    projectId,
    'interests',
    visibleStudentId,
  );
  await assertSucceeds(getDoc(visibleInterest));
  await assertSucceeds(
    setDoc(visibleInterest, {
      studentId: visibleStudentId,
      studentVisible: true,
      createdAt: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(visibleInterest, {
      studentId: visibleStudentId,
      studentVisible: true,
      createdAt: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(
      doc(
        hiddenDb,
        'projects',
        projectId,
        'interests',
        hiddenStudentId,
      ),
      {
        studentId: hiddenStudentId,
        studentVisible: true,
        createdAt: serverTimestamp(),
      },
    ),
  );
  await assertFails(
    setDoc(
      doc(
        visibleDb,
        'projects',
        projectId,
        'interests',
        `another-${visibleStudentId}`,
      ),
      {
        studentId: visibleStudentId,
        studentVisible: true,
        createdAt: serverTimestamp(),
      },
    ),
  );

  const hrInterest = doc(
    hrDb,
    'projects',
    projectId,
    'interests',
    visibleStudentId,
  );
  await assertSucceeds(getDoc(hrInterest));
  await assertSucceeds(
    getDocs(
      query(
        collection(hrDb, 'projects', projectId, 'interests'),
        where('studentVisible', '==', true),
      ),
    ),
  );
  await assertFails(
    getDoc(
      doc(
        otherHrDb,
        'projects',
        projectId,
        'interests',
        visibleStudentId,
      ),
    ),
  );
  await assertSucceeds(
    getDocs(
      query(
        collectionGroup(visibleDb, 'interests'),
        where('studentId', '==', visibleStudentId),
      ),
    ),
  );
  await assertSucceeds(deleteDoc(visibleInterest));
  await assertFails(deleteDoc(hrInterest));
});

test('public Proof Cards allow only public get and owner create or delete', async () => {
  const runId = randomUUID();
  const ownerUid = `proof-owner-${runId}`;
  const otherUid = `proof-other-${runId}`;
  const proofId = randomUUID().replaceAll('-', '');
  const resultId = `${ownerUid}_python`;
  const proofData = {
    name: 'Ada Student',
    skill: 'Python',
    score: 82,
    level: 'Strong',
    method: 'practical',
    testDate: Timestamp.fromDate(new Date('2026-12-28T10:30:00.000Z')),
    proctoringMode: 'camera_and_tab',
    proctorWarnings: 1,
    insights: [
      'Solved in 2 attempts, 1 min.',
      'Errors: Fixed a syntax error in the next run.',
      'Where stuck: no increase for 2 runs, 2 min.',
      'Next to improve: a failing test case remains.',
    ],
  };

  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users', ownerUid), {
      name: proofData.name,
      role: 'student',
    });
    await setDoc(doc(db, 'users', otherUid), {
      name: 'Other HR',
      role: 'hr',
    });
    await setDoc(doc(db, 'testResults', resultId), {
      uid: ownerUid,
      skill: proofData.skill,
      total: proofData.score,
      level: proofData.level,
      method: proofData.method,
      createdAt: proofData.testDate,
      proctoringMode: proofData.proctoringMode,
      proctorWarnings: proofData.proctorWarnings,
    });
    await setDoc(doc(db, 'testResults', `${otherUid}_python`), {
      uid: otherUid,
      skill: proofData.skill,
      total: proofData.score,
      level: proofData.level,
    });
  });

  const ownerDb = environment.authenticatedContext(ownerUid).firestore();
  const otherDb = environment.authenticatedContext(otherUid).firestore();
  const publicDb = environment.unauthenticatedContext().firestore();
  const proofRef = doc(ownerDb, 'publicProofs', proofId);
  const ownerRef = doc(
    ownerDb,
    'publicProofOwners',
    ownerUid,
    'proofs',
    proofId,
  );
  const createBatch = writeBatch(ownerDb);
  createBatch.set(ownerRef, { resultId });
  createBatch.set(proofRef, proofData);
  await assertSucceeds(createBatch.commit());

  await assertFails(
    setDoc(
      doc(ownerDb, 'publicProofs', randomUUID().replaceAll('-', '')),
      proofData,
    ),
  );
  const publicSnapshot = await assertSucceeds(
    getDoc(doc(publicDb, 'publicProofs', proofId)),
  );
  assert.deepEqual(
    Object.keys(publicSnapshot.data()).sort(),
    [
      'insights',
      'level',
      'method',
      'name',
      'proctorWarnings',
      'proctoringMode',
      'score',
      'skill',
      'testDate',
    ],
  );
  assert.equal(publicSnapshot.data().method, 'practical');
  assert.equal(
    publicSnapshot.data().testDate.toMillis(),
    proofData.testDate.toMillis(),
  );
  assert.equal(publicSnapshot.data().proctoringMode, 'camera_and_tab');
  assert.equal(publicSnapshot.data().proctorWarnings, 1);
  await assertSucceeds(
    getDocs(collection(ownerDb, 'publicProofOwners', ownerUid, 'proofs')),
  );
  await assertFails(getDocs(collection(ownerDb, 'publicProofs')));
  await assertFails(getDocs(collection(publicDb, 'publicProofs')));
  await assertFails(
    getDocs(collection(otherDb, 'publicProofOwners', ownerUid, 'proofs')),
  );
  await assertFails(
    getDocs(collection(publicDb, 'publicProofOwners', ownerUid, 'proofs')),
  );

  const forgedId = randomUUID().replaceAll('-', '');
  const forgedBatch = writeBatch(otherDb);
  forgedBatch.set(
    doc(otherDb, 'publicProofOwners', otherUid, 'proofs', forgedId),
    { resultId },
  );
  forgedBatch.set(doc(otherDb, 'publicProofs', forgedId), proofData);
  await assertFails(forgedBatch.commit());

  const hrShareId = randomUUID().replaceAll('-', '');
  const hrShareBatch = writeBatch(otherDb);
  hrShareBatch.set(
    doc(otherDb, 'publicProofOwners', otherUid, 'proofs', hrShareId),
    { resultId: `${otherUid}_python` },
  );
  hrShareBatch.set(doc(otherDb, 'publicProofs', hrShareId), {
    ...proofData,
    name: 'Other HR',
  });
  await assertFails(hrShareBatch.commit());

  const extraFieldId = randomUUID().replaceAll('-', '');
  const extraFieldBatch = writeBatch(ownerDb);
  extraFieldBatch.set(
    doc(ownerDb, 'publicProofOwners', ownerUid, 'proofs', extraFieldId),
    { resultId },
  );
  extraFieldBatch.set(doc(ownerDb, 'publicProofs', extraFieldId), {
    ...proofData,
    email: 'private@example.com',
  });
  await assertFails(extraFieldBatch.commit());

  const mismatchedMetadataId = randomUUID().replaceAll('-', '');
  const mismatchedMetadataBatch = writeBatch(ownerDb);
  mismatchedMetadataBatch.set(
    doc(ownerDb, 'publicProofOwners', ownerUid, 'proofs', mismatchedMetadataId),
    { resultId },
  );
  mismatchedMetadataBatch.set(
    doc(ownerDb, 'publicProofs', mismatchedMetadataId),
    { ...proofData, method: 'mcq' },
  );
  await assertFails(mismatchedMetadataBatch.commit());

  const unsafeInsightId = randomUUID().replaceAll('-', '');
  const unsafeInsightBatch = writeBatch(ownerDb);
  unsafeInsightBatch.set(
    doc(ownerDb, 'publicProofOwners', ownerUid, 'proofs', unsafeInsightId),
    { resultId },
  );
  unsafeInsightBatch.set(doc(ownerDb, 'publicProofs', unsafeInsightId), {
    ...proofData,
    insights: ['print(secret_code)'],
  });
  await assertFails(unsafeInsightBatch.commit());

  const otherDeleteBatch = writeBatch(otherDb);
  otherDeleteBatch.delete(doc(otherDb, 'publicProofs', proofId));
  otherDeleteBatch.delete(
    doc(otherDb, 'publicProofOwners', ownerUid, 'proofs', proofId),
  );
  await assertFails(otherDeleteBatch.commit());
  await assertFails(deleteDoc(proofRef));

  const deleteBatch = writeBatch(ownerDb);
  deleteBatch.delete(proofRef);
  deleteBatch.delete(ownerRef);
  await assertSucceeds(deleteBatch.commit());
  const deletedSnapshot = await assertSucceeds(
    getDoc(doc(publicDb, 'publicProofs', proofId)),
  );
  assert.equal(deletedSnapshot.exists(), false);

  const noRunsId = randomUUID().replaceAll('-', '');
  const noRunsBatch = writeBatch(ownerDb);
  noRunsBatch.set(
    doc(ownerDb, 'publicProofOwners', ownerUid, 'proofs', noRunsId),
    { resultId },
  );
  noRunsBatch.set(doc(ownerDb, 'publicProofs', noRunsId), {
    ...proofData,
    insights: ['Not enough saved runs for insights yet.'],
  });
  await assertSucceeds(noRunsBatch.commit());

  const legacyProofId = randomUUID().replaceAll('-', '');
  const legacyProofData = {
    name: proofData.name,
    skill: proofData.skill,
    score: proofData.score,
    level: proofData.level,
    insights: ['Not enough saved runs for insights yet.'],
  };
  const legacyBatch = writeBatch(ownerDb);
  legacyBatch.set(
    doc(ownerDb, 'publicProofOwners', ownerUid, 'proofs', legacyProofId),
    { resultId },
  );
  legacyBatch.set(
    doc(ownerDb, 'publicProofs', legacyProofId),
    legacyProofData,
  );
  await assertSucceeds(legacyBatch.commit());
  const legacySnapshot = await assertSucceeds(
    getDoc(doc(publicDb, 'publicProofs', legacyProofId)),
  );
  assert.deepEqual(legacySnapshot.data(), legacyProofData);
});
