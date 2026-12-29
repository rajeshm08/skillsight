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

test('growth history is immutable and visible only to its owner or visible-student HR', async () => {
  const runId = randomUUID();
  const studentId = `growth-student-${runId}`;
  const hiddenStudentId = `growth-hidden-${runId}`;
  const otherStudentId = `growth-other-${runId}`;
  const hrId = `growth-hr-${runId}`;
  const date = serverTimestamp();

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
    await setDoc(doc(db, 'users', otherStudentId), {
      role: 'student',
      hrVisible: true,
    });
    await setDoc(doc(db, 'users', hrId), { role: 'hr' });
  });

  const studentDb = environment.authenticatedContext(studentId).firestore();
  const hiddenDb = environment.authenticatedContext(hiddenStudentId).firestore();
  const otherDb = environment.authenticatedContext(otherStudentId).firestore();
  const hrDb = environment.authenticatedContext(hrId).firestore();
  const attemptRef = doc(
    studentDb,
    'skillGrowth',
    studentId,
    'attempts',
    randomUUID(),
  );

  await assertSucceeds(
    setDoc(attemptRef, {
      skill: 'Python',
      score: 75,
      date,
    }),
  );
  await assertSucceeds(getDoc(attemptRef));
  await assertSucceeds(
    getDocs(collection(studentDb, 'skillGrowth', studentId, 'attempts')),
  );
  await assertSucceeds(getDoc(doc(hrDb, 'skillGrowth', studentId, 'attempts', attemptRef.id)));
  await assertSucceeds(
    getDocs(collection(hrDb, 'skillGrowth', studentId, 'attempts')),
  );
  await assertFails(
    getDocs(collection(hrDb, 'skillGrowth', hiddenStudentId, 'attempts')),
  );
  await assertFails(
    setDoc(
      doc(otherDb, 'skillGrowth', studentId, 'attempts', randomUUID()),
      { skill: 'Python', score: 75, date: serverTimestamp() },
    ),
  );
  await assertFails(
    setDoc(
      doc(hiddenDb, 'skillGrowth', studentId, 'attempts', randomUUID()),
      { skill: 'Python', score: 75, date: serverTimestamp() },
    ),
  );
  await assertFails(
    setDoc(
      doc(studentDb, 'skillGrowth', studentId, 'attempts', randomUUID()),
      { skill: 'Python', score: 75, date: serverTimestamp(), notes: 'extra' },
    ),
  );
  await assertFails(deleteDoc(attemptRef));
});

test('Project Viva results contain only scores and are visible to opted-in HR', async () => {
  const runId = randomUUID();
  const studentId = `viva-student-${runId}`;
  const hiddenStudentId = `viva-hidden-${runId}`;
  const otherStudentId = `viva-other-${runId}`;
  const hrId = `viva-hr-${runId}`;
  const projectLink = 'https://github.com/octocat/hello-world';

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
    await setDoc(doc(db, 'users', otherStudentId), {
      role: 'student',
      hrVisible: true,
    });
    await setDoc(doc(db, 'users', hrId), { role: 'hr' });
  });

  const studentDb = environment.authenticatedContext(studentId).firestore();
  const hiddenDb = environment.authenticatedContext(hiddenStudentId).firestore();
  const otherDb = environment.authenticatedContext(otherStudentId).firestore();
  const hrDb = environment.authenticatedContext(hrId).firestore();
  const vivaRef = doc(
    studentDb,
    'projectVivas',
    studentId,
    'attempts',
    randomUUID(),
  );

  await assertSucceeds(
    setDoc(vivaRef, {
      projectLink,
      score: 76,
      date: serverTimestamp(),
    }),
  );
  await assertSucceeds(getDoc(vivaRef));
  await assertSucceeds(
    getDocs(collection(studentDb, 'projectVivas', studentId, 'attempts')),
  );
  await assertSucceeds(
    getDocs(collection(hrDb, 'projectVivas', studentId, 'attempts')),
  );
  await assertFails(
    getDocs(collection(hrDb, 'projectVivas', hiddenStudentId, 'attempts')),
  );
  await assertFails(
    setDoc(
      doc(otherDb, 'projectVivas', studentId, 'attempts', randomUUID()),
      { projectLink, score: 76, date: serverTimestamp() },
    ),
  );
  await assertFails(
    setDoc(
      doc(studentDb, 'projectVivas', studentId, 'attempts', randomUUID()),
      {
        projectLink: 'https://example.com/not-a-repository',
        score: 76,
        date: serverTimestamp(),
      },
    ),
  );
  await assertFails(
    setDoc(
      doc(studentDb, 'projectVivas', studentId, 'attempts', randomUUID()),
      {
        projectLink,
        score: 76,
        date: serverTimestamp(),
        answers: ['private answer'],
      },
    ),
  );
  await assertFails(deleteDoc(vivaRef));
});

test('Beyond Coding results are separate, owner-managed area scores', async () => {
  const runId = randomUUID();
  const studentId = `beyond-student-${runId}`;
  const hiddenStudentId = `beyond-hidden-${runId}`;
  const otherStudentId = `beyond-other-${runId}`;
  const hrId = `beyond-hr-${runId}`;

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
    await setDoc(doc(db, 'users', otherStudentId), {
      role: 'student',
      hrVisible: true,
    });
    await setDoc(doc(db, 'users', hrId), { role: 'hr' });
  });

  const studentDb = environment.authenticatedContext(studentId).firestore();
  const hiddenDb = environment.authenticatedContext(hiddenStudentId).firestore();
  const otherDb = environment.authenticatedContext(otherStudentId).firestore();
  const hrDb = environment.authenticatedContext(hrId).firestore();
  const resultRef = doc(
    studentDb,
    'beyondCoding',
    studentId,
    'results',
    'design',
  );

  await assertSucceeds(
    setDoc(resultRef, {
      area: 'design',
      score: 80,
      date: serverTimestamp(),
    }),
  );
  await assertSucceeds(
    setDoc(resultRef, {
      area: 'design',
      score: 60,
      date: serverTimestamp(),
    }),
  );
  await assertSucceeds(getDoc(resultRef));
  await assertSucceeds(
    getDocs(collection(hrDb, 'beyondCoding', studentId, 'results')),
  );
  await assertFails(
    getDocs(collection(hrDb, 'beyondCoding', hiddenStudentId, 'results')),
  );
  await assertFails(
    setDoc(
      doc(otherDb, 'beyondCoding', studentId, 'results', 'data'),
      { area: 'data', score: 80, date: serverTimestamp() },
    ),
  );
  await assertFails(
    setDoc(
      doc(studentDb, 'beyondCoding', studentId, 'results', 'design'),
      { area: 'communication', score: 80, date: serverTimestamp() },
    ),
  );
  await assertFails(deleteDoc(resultRef));
});

test('achievement proofs are self-reported and HR checks stay private per HR', async () => {
  const runId = randomUUID();
  const studentId = `achievement-student-${runId}`;
  const hiddenStudentId = `achievement-hidden-${runId}`;
  const otherStudentId = `achievement-other-${runId}`;
  const hrId = `achievement-hr-${runId}`;
  const otherHrId = `achievement-other-hr-${runId}`;
  const proofId = randomUUID();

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
    await setDoc(doc(db, 'users', otherStudentId), {
      role: 'student',
      hrVisible: true,
    });
    await setDoc(doc(db, 'users', hrId), { role: 'hr' });
    await setDoc(doc(db, 'users', otherHrId), { role: 'hr' });
  });

  const studentDb = environment.authenticatedContext(studentId).firestore();
  const hiddenDb = environment.authenticatedContext(hiddenStudentId).firestore();
  const otherDb = environment.authenticatedContext(otherStudentId).firestore();
  const hrDb = environment.authenticatedContext(hrId).firestore();
  const otherHrDb = environment.authenticatedContext(otherHrId).firestore();
  const proofRef = doc(
    studentDb,
    'achievementProofs',
    studentId,
    'items',
    proofId,
  );
  const hrProofRef = doc(
    hrDb,
    'achievementProofs',
    studentId,
    'items',
    proofId,
  );
  const proofData = {
    name: 'Regional Hackathon',
    date: Timestamp.fromDate(new Date('2026-10-03T00:00:00.000Z')),
    certificateLink: 'https://certificates.example.org/entry/123',
    whatIDid: 'Built the data import and validation flow.',
  };

  await assertSucceeds(setDoc(proofRef, proofData));
  await assertSucceeds(getDoc(proofRef));
  await assertSucceeds(
    getDocs(collection(studentDb, 'achievementProofs', studentId, 'items')),
  );
  await assertSucceeds(
    getDocs(collection(hrDb, 'achievementProofs', studentId, 'items')),
  );
  await assertFails(
    getDocs(
      collection(hrDb, 'achievementProofs', hiddenStudentId, 'items'),
    ),
  );
  await assertFails(
    setDoc(
      doc(otherDb, 'achievementProofs', studentId, 'items', randomUUID()),
      proofData,
    ),
  );
  await assertFails(
    setDoc(
      doc(
        studentDb,
        'achievementProofs',
        studentId,
        'items',
        randomUUID(),
      ),
      {
        ...proofData,
        certificateLink: 'http://certificates.example.org/123',
      },
    ),
  );
  await assertFails(
    setDoc(
      doc(
        studentDb,
        'achievementProofs',
        studentId,
        'items',
        randomUUID(),
      ),
      {
        ...proofData,
        certificateLink: 'https://user:password@certificates.example.org/123',
      },
    ),
  );
  await assertFails(
    setDoc(
      doc(
        studentDb,
        'achievementProofs',
        studentId,
        'items',
        randomUUID(),
      ),
      {
        ...proofData,
        certificateLink: 'https://certificates.example.org',
      },
    ),
  );
  await assertFails(
    setDoc(
      doc(
        studentDb,
        'achievementProofs',
        studentId,
        'items',
        randomUUID(),
      ),
      {
        ...proofData,
        email: 'private@example.org',
      },
    ),
  );
  await assertFails(
    setDoc(proofRef, { ...proofData, name: 'Changed entry' }),
  );
  await assertFails(deleteDoc(proofRef));

  const reviewId = `${studentId}_${proofId}`;
  const hrReviewRef = doc(
    hrDb,
    'achievementReviews',
    hrId,
    'items',
    reviewId,
  );
  await assertSucceeds(
    setDoc(hrReviewRef, {
      studentUid: studentId,
      achievementId: proofId,
      checkedAt: serverTimestamp(),
    }),
  );
  await assertSucceeds(getDoc(hrReviewRef));
  await assertFails(getDoc(doc(studentDb, 'achievementReviews', hrId, 'items', reviewId)));
  await assertFails(
    getDoc(
      doc(otherHrDb, 'achievementReviews', hrId, 'items', reviewId),
    ),
  );
  await assertFails(
    setDoc(
      doc(
        otherDb,
        'achievementReviews',
        otherStudentId,
        'items',
        `${studentId}_${proofId}`,
      ),
      {
        studentUid: studentId,
        achievementId: proofId,
        checkedAt: serverTimestamp(),
      },
    ),
  );

  const otherHrReview = doc(
    otherHrDb,
    'achievementReviews',
    otherHrId,
    'items',
    reviewId,
  );
  await assertSucceeds(
    setDoc(otherHrReview, {
      studentUid: studentId,
      achievementId: proofId,
      checkedAt: serverTimestamp(),
    }),
  );
  await environment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'users', studentId), {
      role: 'student',
      hrVisible: false,
    });
  });
  await assertFails(getDoc(hrProofRef));
  await assertFails(getDoc(hrReviewRef));
  await assertFails(getDoc(otherHrReview));
  await assertFails(
    setDoc(
      doc(
        hrDb,
        'achievementReviews',
        hrId,
        'items',
        `${hiddenStudentId}_${proofId}`,
      ),
      {
        studentUid: hiddenStudentId,
        achievementId: proofId,
        checkedAt: serverTimestamp(),
      },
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
