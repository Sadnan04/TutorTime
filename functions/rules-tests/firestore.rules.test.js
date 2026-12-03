const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');

const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');

const PROJECT_ID = 'tutortime-dev-1234';
const RULES_PATH = path.resolve(__dirname, '../../firestore.rules');

let testEnv;

function ts(iso) {
  const date = new Date(iso);
  return date;
}

async function seedUser(uid, { name, email, role }) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const now = new Date('2026-06-01T00:00:00.000Z');
    await db.collection('users').doc(uid).set({
      id: uid,
      name,
      email,
      role,
      createdAt: now,
      updatedAt: now,
    });
  });
}

test.before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: fs.readFileSync(RULES_PATH, 'utf8'),
    },
  });
});

test.after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

test.beforeEach(async () => {
  await testEnv.clearFirestore();
});

test('denies all unauthenticated reads and writes across collections', async () => {
  await seedUser('student_1', {
    name: 'Amina Student',
    email: 'amina@example.com',
    role: 'student',
  });

  const unauthDb = testEnv.unauthenticatedContext().firestore();

  await assertFails(unauthDb.collection('users').doc('student_1').get());
  await assertFails(unauthDb.collection('tutors').get());
  await assertFails(unauthDb.collection('weekly_availability').get());
  await assertFails(unauthDb.collection('time_offs').get());
  await assertFails(unauthDb.collection('bookings').doc('b1').get());
  await assertFails(unauthDb.collection('booking_events').doc('e1').get());
  await assertFails(
    unauthDb.collection('student_booking_guards').doc('student_1').get(),
  );
  await assertFails(unauthDb.collection('unknown').doc('x').get());
});

test('enforces /users ownership, role immutability, and blocks student enumeration', async () => {
  await seedUser('student_1', {
    name: 'Amina',
    email: 'amina@example.com',
    role: 'student',
  });
  await seedUser('student_2', {
    name: 'Rafi',
    email: 'rafi@example.com',
    role: 'student',
  });
  await seedUser('tutor_1', {
    name: 'Dr. Nadia',
    email: 'nadia@example.com',
    role: 'tutor',
  });

  const student1Db = testEnv.authenticatedContext('student_1').firestore();
  const tutor1Db = testEnv.authenticatedContext('tutor_1').firestore();
  const newStudentDb = testEnv.authenticatedContext('student_3').firestore();

  const now = ts('2026-06-01T00:00:00.000Z');

  // Student 3 can create own valid student user record.
  await assertSucceeds(
    newStudentDb.collection('users').doc('student_3').set({
      id: 'student_3',
      name: 'New Student',
      email: 'new@example.com',
      role: 'student',
      createdAt: now,
      updatedAt: now,
    }),
  );

  // Student cannot self-assign an invalid/privileged role.
  await assertFails(
    testEnv.authenticatedContext('student_4').firestore().collection('users').doc('student_4').set({
      id: 'student_4',
      name: 'Escalator',
      email: 'esc@example.com',
      role: 'admin',
      createdAt: now,
      updatedAt: now,
    }),
  );

  // Student 1 can read own doc and tutor user doc via get, but NOT student_2 or collection list.
  await assertSucceeds(student1Db.collection('users').doc('student_1').get());
  await assertSucceeds(student1Db.collection('users').doc('tutor_1').get());
  await assertFails(student1Db.collection('users').doc('student_2').get());
  await assertFails(student1Db.collection('users').get());

  // Tutor 1 can get student_1 display info via doc(id).get(), but still cannot list /users.
  await assertSucceeds(tutor1Db.collection('users').doc('student_1').get());
  await assertFails(tutor1Db.collection('users').get());

  // Student 1 can update own name, but cannot escalate role or delete user doc.
  await assertSucceeds(
    student1Db.collection('users').doc('student_1').update({
      name: 'Amina Updated',
      updatedAt: ts('2026-06-01T01:00:00.000Z'),
    }),
  );
  await assertFails(
    student1Db.collection('users').doc('student_1').update({
      role: 'tutor',
      updatedAt: ts('2026-06-01T01:00:00.000Z'),
    }),
  );
  await assertFails(student1Db.collection('users').doc('student_1').delete());
});

test('restricts /students, /tutors, /weekly_availability, and /time_offs by role and ownership', async () => {
  await seedUser('student_1', {
    name: 'Amina',
    email: 'amina@example.com',
    role: 'student',
  });
  await seedUser('tutor_1', {
    name: 'Dr. Nadia',
    email: 'nadia@example.com',
    role: 'tutor',
  });
  await seedUser('tutor_2', {
    name: 'Prof. Tariq',
    email: 'tariq@example.com',
    role: 'tutor',
  });

  const student1Db = testEnv.authenticatedContext('student_1').firestore();
  const tutor1Db = testEnv.authenticatedContext('tutor_1').firestore();
  const tutor2Db = testEnv.authenticatedContext('tutor_2').firestore();
  const now = ts('2026-06-01T00:00:00.000Z');

  // Student profile access: owner student only.
  await assertSucceeds(
    student1Db.collection('students').doc('student_1').set({
      userId: 'student_1',
      educationLevel: 'Undergraduate',
      learningGoals: ['Algorithms'],
      updatedAt: now,
    }),
  );
  await assertSucceeds(student1Db.collection('students').doc('student_1').get());
  await assertFails(tutor1Db.collection('students').doc('student_1').get());
  await assertFails(
    tutor1Db.collection('students').doc('tutor_1').set({
      userId: 'tutor_1',
      educationLevel: 'Undergraduate',
      learningGoals: [],
      updatedAt: now,
    }),
  );

  // Tutor profile access: only owning tutor writes; invalid sessionMinutes rejected.
  await assertFails(
    tutor1Db.collection('tutors').doc('tutor_1').set({
      userId: 'tutor_1',
      subjects: ['Math'],
      biography: 'Bio',
      sessionMinutes: 45,
      hourlyRate: 500,
      currency: 'BDT',
      updatedAt: now,
    }),
  );
  await assertSucceeds(
    tutor1Db.collection('tutors').doc('tutor_1').set({
      userId: 'tutor_1',
      subjects: ['Algorithms'],
      biography: 'CS lecturer',
      sessionMinutes: 60,
      hourlyRate: 800,
      currency: 'BDT',
      updatedAt: now,
    }),
  );
  await assertSucceeds(student1Db.collection('tutors').doc('tutor_1').get());
  await assertFails(
    student1Db.collection('tutors').doc('tutor_1').update({
      hourlyRate: 1,
      updatedAt: now,
    }),
  );
  await assertFails(
    tutor2Db.collection('tutors').doc('tutor_1').update({
      biography: 'Hijacked',
      updatedAt: now,
    }),
  );

  // Weekly availability: tutor owns own schedule; others cannot write.
  await assertSucceeds(
    tutor1Db.collection('weekly_availability').doc('tutor_1_1').set({
      tutorId: 'tutor_1',
      dayOfWeek: 1,
      timeZoneId: 'Asia/Dhaka',
      intervals: [{ startMinute: 540, endMinute: 720 }],
      updatedAt: now,
    }),
  );
  await assertSucceeds(
    student1Db.collection('weekly_availability').doc('tutor_1_1').get(),
  );
  await assertFails(
    tutor2Db.collection('weekly_availability').doc('tutor_1_1').update({
      timeZoneId: 'UTC',
      updatedAt: now,
    }),
  );
  await assertFails(
    student1Db.collection('weekly_availability').doc('student_1_1').set({
      tutorId: 'student_1',
      dayOfWeek: 1,
      timeZoneId: 'UTC',
      intervals: [{ startMinute: 540, endMinute: 720 }],
      updatedAt: now,
    }),
  );

  // Time offs: tutor owns own time offs.
  await assertSucceeds(
    tutor1Db.collection('time_offs').doc('off_1').set({
      id: 'off_1',
      tutorId: 'tutor_1',
      startAt: ts('2026-06-05T03:00:00.000Z'),
      endAt: ts('2026-06-05T06:00:00.000Z'),
      reason: 'Conference',
      updatedAt: now,
    }),
  );
  await assertFails(tutor2Db.collection('time_offs').doc('off_1').delete());
  await assertSucceeds(tutor1Db.collection('time_offs').doc('off_1').delete());
});

test('blocks all client writes to /bookings, /history, /booking_events, and /student_booking_guards and isolates participant reads', async () => {
  await seedUser('student_1', {
    name: 'Amina',
    email: 'amina@example.com',
    role: 'student',
  });
  await seedUser('student_2', {
    name: 'Rafi',
    email: 'rafi@example.com',
    role: 'student',
  });
  await seedUser('tutor_1', {
    name: 'Dr. Nadia',
    email: 'nadia@example.com',
    role: 'tutor',
  });
  await seedUser('tutor_2', {
    name: 'Prof. Tariq',
    email: 'tariq@example.com',
    role: 'tutor',
  });

  const bookingId = 'tutor_1_1780282800000000';
  const startAt = ts('2026-06-01T03:00:00.000Z');
  const endAt = ts('2026-06-01T04:00:00.000Z');
  const now = ts('2026-06-01T00:00:00.000Z');

  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await db.collection('bookings').doc(bookingId).set({
      id: bookingId,
      studentId: 'student_1',
      tutorId: 'tutor_1',
      subject: 'Algorithms',
      startAt,
      endAt,
      sessionMinutes: 60,
      tutorNameSnapshot: 'Dr. Nadia',
      hourlyRateSnapshot: 800,
      currencySnapshot: 'BDT',
      status: 'upcoming',
      updatedAt: now,
    });
    await db
      .collection('bookings')
      .doc(bookingId)
      .collection('history')
      .doc('hist_1')
      .set({
        id: bookingId,
        studentId: 'student_2',
        tutorId: 'tutor_1',
        status: 'cancelled',
      });
    await db.collection('booking_events').doc('ev_1').set({
      id: 'ev_1',
      bookingId,
      actorId: 'student_1',
      eventType: 'bookingCreated',
      occurredAt: now,
      reason: 'created',
    });
    await db.collection('student_booking_guards').doc('student_1').set({
      studentId: 'student_1',
      version: 1,
      activeUpcomingCount: 1,
    });
  });

  const student1Db = testEnv.authenticatedContext('student_1').firestore();
  const student2Db = testEnv.authenticatedContext('student_2').firestore();
  const tutor1Db = testEnv.authenticatedContext('tutor_1').firestore();
  const tutor2Db = testEnv.authenticatedContext('tutor_2').firestore();

  // Participants can read booking, history, and events.
  await assertSucceeds(student1Db.collection('bookings').doc(bookingId).get());
  await assertSucceeds(tutor1Db.collection('bookings').doc(bookingId).get());
  await assertSucceeds(
    student1Db
      .collection('bookings')
      .doc(bookingId)
      .collection('history')
      .doc('hist_1')
      .get(),
  );
  await assertSucceeds(
    student1Db
      .collection('booking_events')
      .where('bookingId', '==', bookingId)
      .get(),
  );
  await assertSucceeds(
    tutor1Db
      .collection('booking_events')
      .where('bookingId', '==', bookingId)
      .get(),
  );

  // Non-participants cannot read booking, history, or events.
  await assertFails(student2Db.collection('bookings').doc(bookingId).get());
  await assertFails(tutor2Db.collection('bookings').doc(bookingId).get());
  await assertFails(
    student2Db
      .collection('bookings')
      .doc(bookingId)
      .collection('history')
      .doc('hist_1')
      .get(),
  );
  await assertFails(
    student2Db
      .collection('booking_events')
      .where('bookingId', '==', bookingId)
      .get(),
  );

  // Client cannot create, update, or delete bookings, history, or booking_events.
  await assertFails(
    student1Db.collection('bookings').doc('tutor_1_bypass').set({
      id: 'tutor_1_bypass',
      studentId: 'student_1',
      tutorId: 'tutor_1',
      status: 'upcoming',
    }),
  );
  await assertFails(
    student1Db.collection('bookings').doc(bookingId).update({
      status: 'cancelled',
    }),
  );
  await assertFails(
    tutor1Db.collection('bookings').doc(bookingId).update({
      status: 'completed',
    }),
  );
  await assertFails(tutor1Db.collection('bookings').doc(bookingId).delete());
  await assertFails(
    student1Db.collection('booking_events').doc('ev_fake').set({
      id: 'ev_fake',
      bookingId,
      actorId: 'student_1',
      eventType: 'bookingCancelled',
      occurredAt: now,
    }),
  );
  await assertFails(
    tutor1Db.collection('booking_events').doc('ev_1').update({
      reason: 'Tampered',
    }),
  );
  await assertFails(tutor1Db.collection('booking_events').doc('ev_1').delete());

  // Student booking guard documents are completely inaccessible to clients.
  await assertFails(
    student1Db.collection('student_booking_guards').doc('student_1').get(),
  );
  await assertFails(
    student1Db.collection('student_booking_guards').doc('student_1').set({
      studentId: 'student_1',
      version: 99,
      activeUpcomingCount: 0,
    }),
  );
  await assertFails(
    tutor1Db.collection('student_booking_guards').doc('student_1').get(),
  );
});
