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
  updateDoc,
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

test('changed-requirement attempts are separate, immutable, and visibility-gated', async () => {
  const runId = randomUUID();
  const studentId = `changed-student-${runId}`;
  const hiddenStudentId = `changed-hidden-${runId}`;
  const hrId = `changed-hr-${runId}`;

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
  });

  const studentDb = environment.authenticatedContext(studentId).firestore();
  const attempt = doc(
    studentDb,
    'whatChanged',
    studentId,
    'attempts',
    `attempt-${runId}`,
  );
  await assertSucceeds(
    setDoc(attempt, {
      passed: true,
      attempts: 2,
      seconds: 75,
      passedCount: 8,
      testCount: 8,
      date: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(
      doc(
        studentDb,
        'whatChanged',
        studentId,
        'attempts',
        `invalid-${runId}`,
      ),
      {
        passed: true,
        attempts: 1,
        seconds: 12,
        passedCount: 7,
        testCount: 8,
        date: serverTimestamp(),
      },
    ),
  );
  await assertFails(
    setDoc(
      doc(
        studentDb,
        'whatChanged',
        studentId,
        'attempts',
        `with-code-${runId}`,
      ),
      {
        passed: true,
        attempts: 1,
        seconds: 12,
        passedCount: 8,
        testCount: 8,
        date: serverTimestamp(),
        code: 'function solve() {}',
      },
    ),
  );

  const hrDb = environment.authenticatedContext(hrId).firestore();
  await assertSucceeds(
    getDoc(
      doc(hrDb, 'whatChanged', studentId, 'attempts', `attempt-${runId}`),
    ),
  );
  await assertFails(
    getDoc(
      doc(
        hrDb,
        'whatChanged',
        hiddenStudentId,
        'attempts',
        `attempt-${runId}`,
      ),
    ),
  );
  await assertFails(updateDoc(attempt, { passed: false }));
  await assertFails(deleteDoc(attempt));
});

test('Reverse Viva records are private to the owner or visible-student HR', async () => {
  const runId = randomUUID();
  const studentId = `reverse-student-${runId}`;
  const hiddenStudentId = `reverse-hidden-${runId}`;
  const hrId = `reverse-hr-${runId}`;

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
  });

  const studentDb = environment.authenticatedContext(studentId).firestore();
  const record = doc(
    studentDb,
    'reverseViva',
    studentId,
    'attempts',
    `attempt-${runId}`,
  );
  await assertSucceeds(
    setDoc(record, {
      score: 80,
      lineCorrectCount: 4,
      reasonCorrectCount: 4,
      date: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(
      doc(
        studentDb,
        'reverseViva',
        studentId,
        'attempts',
        `invalid-${runId}`,
      ),
      {
        score: 101,
        lineCorrectCount: 5,
        reasonCorrectCount: 5,
        date: serverTimestamp(),
        extra: 'not allowed',
      },
    ),
  );

  const hrDb = environment.authenticatedContext(hrId).firestore();
  await assertSucceeds(
    getDoc(doc(hrDb, 'reverseViva', studentId, 'attempts', `attempt-${runId}`)),
  );
  await assertFails(
    getDoc(
      doc(
        hrDb,
        'reverseViva',
        hiddenStudentId,
        'attempts',
        `attempt-${runId}`,
      ),
    ),
  );
  await assertFails(
    updateDoc(record, { score: 100 }),
  );
  await assertFails(
    deleteDoc(record),
  );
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

test('learning activity is owner-written, retry-safe, and visible only to opted-in HR', async () => {
  const runId = randomUUID();
  const studentId = `activity-student-${runId}`;
  const hiddenStudentId = `activity-hidden-${runId}`;
  const otherStudentId = `activity-other-${runId}`;
  const hrId = `activity-hr-${runId}`;
  const dayId = new Date().toISOString().slice(0, 10);
  const eventId = `studyPractice_${runId}`;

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
  const otherDb = environment.authenticatedContext(otherStudentId).firestore();
  const hrDb = environment.authenticatedContext(hrId).firestore();
  const dayRef = doc(
    studentDb,
    'users',
    studentId,
    'learningActivity',
    dayId,
  );
  const eventRef = doc(dayRef, 'events', eventId);
  const initialDay = {
    date: dayId,
    studyPractice: 1,
    skillTest: 0,
    reverseViva: 0,
    beyondCoding: 0,
    projectViva: 0,
    lastEventIds: {
      studyPractice: eventId,
      skillTest: '',
      reverseViva: '',
      beyondCoding: '',
      projectViva: '',
    },
    updatedAt: serverTimestamp(),
  };
  const firstWrite = writeBatch(studentDb);
  firstWrite.set(eventRef, {
    type: 'studyPractice',
    createdAt: serverTimestamp(),
  });
  firstWrite.set(dayRef, initialDay);
  await assertSucceeds(firstWrite.commit());
  await assertSucceeds(getDoc(dayRef));
  await assertSucceeds(getDocs(collection(studentDb, 'users', studentId, 'learningActivity')));

  const retakeId = `skillTest_${runId}`;
  const retake = writeBatch(studentDb);
  retake.set(doc(dayRef, 'events', retakeId), {
    type: 'skillTest',
    createdAt: serverTimestamp(),
  });
  retake.update(dayRef, {
    skillTest: 1,
    lastEventIds: {
      studyPractice: eventId,
      skillTest: retakeId,
      reverseViva: '',
      beyondCoding: '',
      projectViva: '',
    },
    updatedAt: serverTimestamp(),
  });
  await assertSucceeds(retake.commit());

  const invalidDirectWrite = writeBatch(studentDb);
  invalidDirectWrite.update(dayRef, {
    studyPractice: 2,
    updatedAt: serverTimestamp(),
  });
  await assertFails(invalidDirectWrite.commit());
  await assertFails(
    setDoc(doc(dayRef, 'events', `orphan_${runId}`), {
      type: 'reverseViva',
      createdAt: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(dayRef, 'events', eventId), {
      type: 'studyPractice',
      createdAt: serverTimestamp(),
    }),
  );
  await assertFails(
    getDoc(
      doc(
        otherDb,
        'users',
        studentId,
        'learningActivity',
        dayId,
      ),
    ),
  );
  await assertSucceeds(
    getDocs(collection(hrDb, 'users', studentId, 'learningActivity')),
  );
  await assertSucceeds(
    getDoc(
      doc(
        hrDb,
        'users',
        studentId,
        'learningActivity',
        dayId,
        'events',
        eventId,
      ),
    ),
  );
  await assertSucceeds(
    getDocs(
      collection(
        hrDb,
        'users',
        studentId,
        'learningActivity',
        dayId,
        'events',
      ),
    ),
  );
  await assertFails(
    getDocs(
      collection(hrDb, 'users', hiddenStudentId, 'learningActivity'),
    ),
  );
  await assertFails(
    getDocs(
      collection(
        hrDb,
        'users',
        hiddenStudentId,
        'learningActivity',
        dayId,
        'events',
      ),
    ),
  );
  await assertFails(deleteDoc(dayRef));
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

test('Company Challenge submissions are one-time and HR-reviewed', async () => {
  const runId = randomUUID();
  const hrId = `challenge-hr-${runId}`;
  const otherHrId = `challenge-other-hr-${runId}`;
  const studentId = `challenge-student-${runId}`;
  const hiddenStudentId = `challenge-hidden-${runId}`;
  const projectId = `challenge-project-${runId}`;
  const deadline = Timestamp.fromDate(
    new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
  );

  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users', hrId), { role: 'hr' });
    await setDoc(doc(db, 'users', otherHrId), { role: 'hr' });
    await setDoc(doc(db, 'users', studentId), {
      role: 'student',
      hrVisible: true,
    });
    await setDoc(doc(db, 'users', hiddenStudentId), {
      role: 'student',
      hrVisible: false,
    });
    await setDoc(doc(db, 'projects', projectId), {
      hrId,
      title: 'Challenge project',
      description: 'Design and implement a useful feature.',
      requiredSkills: ['JavaScript'],
      deadline,
      createdAt: Timestamp.now(),
      isChallenge: true,
    });
  });

  const hrDb = environment.authenticatedContext(hrId).firestore();
  const otherHrDb = environment.authenticatedContext(otherHrId).firestore();
  const studentDb = environment.authenticatedContext(studentId).firestore();
  const hiddenDb = environment.authenticatedContext(hiddenStudentId).firestore();
  const hrProject = doc(hrDb, 'projects', projectId);
  await assertSucceeds(updateDoc(hrProject, { isChallenge: false }));
  await assertFails(
    updateDoc(doc(otherHrDb, 'projects', projectId), { isChallenge: false }),
  );
  await assertFails(updateDoc(hrProject, { title: 'Unauthorized title edit' }));
  await assertSucceeds(updateDoc(hrProject, { isChallenge: true }));
  const submission = doc(
    studentDb,
    'projects',
    projectId,
    'challengeSubmissions',
    studentId,
  );
  const submissionData = {
    studentId,
    studentVisible: true,
    explanation: 'I would build a validated, accessible project dashboard.',
    repoLink: 'https://github.com/student/challenge-project',
    createdAt: serverTimestamp(),
  };
  await assertSucceeds(setDoc(submission, submissionData));
  await assertFails(setDoc(submission, submissionData));
  await assertFails(
    setDoc(
      doc(
        hiddenDb,
        'projects',
        projectId,
        'challengeSubmissions',
        hiddenStudentId,
      ),
      {
        studentId: hiddenStudentId,
        studentVisible: true,
        explanation: 'I would build a validated, accessible project dashboard.',
        repoLink: 'https://github.com/hidden/challenge-project',
        createdAt: serverTimestamp(),
      },
    ),
  );

  await assertSucceeds(getDoc(submission));
  const hrSubmission = doc(
    hrDb,
    'projects',
    projectId,
    'challengeSubmissions',
    studentId,
  );
  await assertSucceeds(getDoc(hrSubmission));
  await assertFails(
    getDoc(
      doc(
        otherHrDb,
        'projects',
        projectId,
        'challengeSubmissions',
        studentId,
      ),
    ),
  );
  await assertSucceeds(
    updateDoc(hrSubmission, {
      reviewStatus: 'Reviewed',
      reviewedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(hrSubmission, {
      explanation: 'Changed after submission.',
      reviewStatus: 'Shortlisted',
      reviewedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(submission, {
      reviewStatus: 'Shortlisted',
      reviewedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(
      doc(
        otherHrDb,
        'projects',
        projectId,
        'challengeSubmissions',
        studentId,
      ),
      {
        reviewStatus: 'Shortlisted',
        reviewedAt: serverTimestamp(),
      },
    ),
  );
  await assertFails(
    setDoc(
      doc(studentDb, 'projects', projectId, 'interests', studentId),
      {
        studentId,
        studentVisible: true,
        explanation: 'I would build a validated, accessible project dashboard.',
        repoLink: 'https://github.com/student/challenge-project',
        createdAt: serverTimestamp(),
      },
      { merge: true },
    ),
  );

  await environment.withSecurityRulesDisabled(async (context) => {
    await updateDoc(doc(context.firestore(), 'users', studentId), {
      hrVisible: false,
    });
  });
  await assertSucceeds(getDoc(submission));
  await assertFails(getDoc(hrSubmission));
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
    setDoc(
      doc(otherDb, 'publicProofOwners', otherUid, 'proofs', proofId),
      { resultId: `${otherUid}_python` },
    ),
  );
  const claimBatch = writeBatch(otherDb);
  claimBatch.set(
    doc(otherDb, 'publicProofOwners', otherUid, 'proofs', proofId),
    { resultId: `${otherUid}_python` },
  );
  claimBatch.delete(doc(otherDb, 'publicProofs', proofId));
  await assertFails(claimBatch.commit());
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

test('public Skill Passports expose only selected, source-backed sections', async () => {
  const runId = randomUUID().replaceAll('-', '');
  const ownerUid = `passport-owner-${runId}`;
  const otherUid = `passport-other-${runId}`;
  const passportId = runId.slice(0, 20);
  const resultId = `${ownerUid}_python`;
  const vivaId = randomUUID().replaceAll('-', '').slice(0, 20);
  const achievementId = randomUUID().replaceAll('-', '').slice(0, 20);
  const growthId = randomUUID().replaceAll('-', '').slice(0, 20);
  const date = Timestamp.fromDate(new Date('2026-03-01T10:00:00.000Z'));
  const sections = ['skills', 'projects', 'achievements', 'growth'];

  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users', ownerUid), {
      name: 'Passport Student',
      role: 'student',
      verifiedSkills: {
        Python: { score: 82, level: 'Strong', method: 'mcq' },
      },
    });
    await setDoc(doc(db, 'users', otherUid), {
      name: 'Other Student',
      role: 'student',
      verifiedSkills: {},
    });
    await setDoc(doc(db, 'testResults', resultId), {
      uid: ownerUid,
      skill: 'Python',
      total: 82,
      level: 'Strong',
      method: 'mcq',
    });
    await setDoc(
      doc(db, 'projectVivas', ownerUid, 'attempts', vivaId),
      {
        projectLink: 'https://github.com/student/project',
        score: 90,
        date,
      },
    );
    await setDoc(
      doc(db, 'achievementProofs', ownerUid, 'items', achievementId),
      {
        name: 'Campus Hackathon',
        date,
        certificateLink: 'https://example.test/certificate/1',
        whatIDid: 'Built the reporting view.',
      },
    );
    await setDoc(
      doc(db, 'skillGrowth', ownerUid, 'attempts', growthId),
      { skill: 'Python', score: 82, date },
    );
  });

  const ownerDb = environment.authenticatedContext(ownerUid).firestore();
  const otherDb = environment.authenticatedContext(otherUid).firestore();
  const publicDb = environment.unauthenticatedContext().firestore();
  const passportRef = doc(ownerDb, 'publicPassports', passportId);
  const ownerRef = doc(
    ownerDb,
    'publicPassportOwners',
    ownerUid,
    'passports',
    passportId,
  );
  const createBatch = writeBatch(ownerDb);
  createBatch.set(passportRef, { name: 'Passport Student', sections });
  createBatch.set(ownerRef, { sections });
  await assertSucceeds(createBatch.commit());

  const itemRefs = [
    doc(ownerDb, 'publicPassports', passportId, 'items', 'python-result'),
    doc(ownerDb, 'publicPassports', passportId, 'items', 'project-viva'),
    doc(ownerDb, 'publicPassports', passportId, 'items', 'achievement-proof'),
    doc(ownerDb, 'publicPassports', passportId, 'items', 'growth-attempt'),
  ];
  await assertSucceeds(
    setDoc(itemRefs[0], {
      section: 'skills',
      sourceId: 'python',
      skill: 'Python',
      score: 82,
      level: 'Strong',
      method: 'mcq',
    }),
  );
  await assertSucceeds(
    setDoc(itemRefs[1], {
      section: 'projects',
      sourceId: vivaId,
      link: 'https://github.com/student/project',
      score: 90,
    }),
  );
  await assertSucceeds(
    setDoc(itemRefs[2], {
      section: 'achievements',
      sourceId: achievementId,
      name: 'Campus Hackathon',
      date,
    }),
  );
  await assertSucceeds(
    setDoc(itemRefs[3], {
      section: 'growth',
      sourceId: growthId,
      skill: 'Python',
      score: 82,
      date,
    }),
  );

  const publicPassport = await assertSucceeds(
    getDoc(doc(publicDb, 'publicPassports', passportId)),
  );
  assert.deepEqual(publicPassport.data(), {
    name: 'Passport Student',
    sections,
  });
  const publicItems = await assertSucceeds(
    getDocs(
      query(
        collection(publicDb, 'publicPassports', passportId, 'items'),
        where('section', 'in', sections),
      ),
    ),
  );
  assert.equal(publicItems.size, 4);
  await assertFails(
    setDoc(
      doc(otherDb, 'publicPassportOwners', otherUid, 'passports', passportId),
      { sections },
    ),
  );
  const claimPassportBatch = writeBatch(otherDb);
  claimPassportBatch.set(
    doc(otherDb, 'publicPassportOwners', otherUid, 'passports', passportId),
    { sections },
  );
  claimPassportBatch.delete(doc(otherDb, 'publicPassports', passportId));
  await assertFails(claimPassportBatch.commit());
  const publicSkillItem = publicItems.docs.find(
    (item) => item.data().section === 'skills',
  );
  assert.equal(publicSkillItem.data().sourceId, 'python');
  assert.equal(publicSkillItem.data().sourceId.includes(ownerUid), false);
  assert.equal(
    publicItems.docs.some((item) =>
      Object.keys(item.data()).some((key) =>
        ['email', 'phone', 'code', 'answers'].includes(key),
      ),
    ),
    false,
  );
  await assertFails(getDocs(collection(publicDb, 'publicPassports')));

  await assertFails(
    setDoc(
      doc(otherDb, 'publicPassports', passportId, 'items', 'forged-score'),
      {
        section: 'skills',
        sourceId: resultId,
        skill: 'Python',
        score: 99,
        level: 'Strong',
        method: 'mcq',
      },
    ),
  );
  await assertFails(
    setDoc(
      doc(ownerDb, 'publicPassports', passportId, 'items', 'private-field'),
      {
        section: 'achievements',
        sourceId: achievementId,
        name: 'Campus Hackathon',
        date,
        whatIDid: 'Must not be published.',
      },
    ),
  );
  const restrictedId = randomUUID().replaceAll('-', '').slice(0, 20);
  const restrictedRef = doc(ownerDb, 'publicPassports', restrictedId);
  const restrictedOwnerRef = doc(
    ownerDb,
    'publicPassportOwners',
    ownerUid,
    'passports',
    restrictedId,
  );
  const restrictedBatch = writeBatch(ownerDb);
  restrictedBatch.set(restrictedRef, {
    name: 'Passport Student',
    sections: ['skills'],
  });
  restrictedBatch.set(restrictedOwnerRef, { sections: ['skills'] });
  await assertSucceeds(restrictedBatch.commit());
  await assertFails(
    setDoc(
      doc(ownerDb, 'publicPassports', restrictedId, 'items', 'unselected'),
      {
        section: 'projects',
        sourceId: vivaId,
        link: 'https://github.com/student/project',
        score: 90,
      },
    ),
  );
  const restrictedDeleteBatch = writeBatch(ownerDb);
  restrictedDeleteBatch.delete(restrictedRef);
  restrictedDeleteBatch.delete(restrictedOwnerRef);
  await assertSucceeds(restrictedDeleteBatch.commit());

  const deleteBatch = writeBatch(ownerDb);
  for (const itemRef of itemRefs) {
    deleteBatch.delete(itemRef);
  }
  deleteBatch.delete(passportRef);
  deleteBatch.delete(ownerRef);
  await assertSucceeds(deleteBatch.commit());
  const deletedPassport = await assertSucceeds(
    getDoc(doc(publicDb, 'publicPassports', passportId)),
  );
  assert.equal(deletedPassport.exists(), false);
});
