import assert from 'node:assert/strict';
import test from 'node:test';

import {
  BookingFunctionError,
  buildDeterministicBookingId,
  executeCancelBooking,
  executeCreateBooking,
  executeRescheduleBooking,
  executeUpdateBookingOutcome,
  type ActiveStudentBookingRecord,
  type BookingEventRecordPayload,
  type BookingRecordPayload,
  type BookingTransactionContext,
  type StudentBookingGuardPayload,
  type StudentBookingGuardRecord,
  type TimeOffRecord,
  type TransactionalBookingStore,
  type TutorRecord,
  type UserRecord,
  type WeeklyAvailabilityRecord,
} from '../bookingLogic';

interface StoredHistoryEntry {
  archivedOrder: number;
  data: Record<string, unknown>;
}

class InMemoryTransactionalBookingStore implements TransactionalBookingStore {
  users = new Map<string, UserRecord>();
  tutors = new Map<string, TutorRecord>();
  weeklyAvailability: WeeklyAvailabilityRecord[] = [];
  timeOffs: TimeOffRecord[] = [];
  bookings = new Map<string, Record<string, unknown>>();
  bookingHistory = new Map<string, StoredHistoryEntry[]>();
  bookingEvents = new Map<string, BookingEventRecordPayload>();
  studentGuards = new Map<string, StudentBookingGuardRecord>();
  guardReadCount = 0;
  failOnCreateEvent = false;
  readDelayMs = 0;

  private version = 0;

  async runTransaction<T>(
    updateFunction: (tx: BookingTransactionContext) => Promise<T>,
  ): Promise<T> {
    for (let attempt = 0; attempt < 10; attempt++) {
      const startVersion = this.version;
      const pendingHistory: Array<{
        bookingId: string;
        entry: StoredHistoryEntry;
      }> = [];
      const pendingBookings = new Map<string, BookingRecordPayload>();
      const pendingEvents = new Map<string, BookingEventRecordPayload>();
      const pendingGuards = new Map<string, StudentBookingGuardPayload>();

      const tx: BookingTransactionContext = {
        getStudentGuard: async (studentId) => {
          this.guardReadCount += 1;
          if (this.readDelayMs > 0) {
            await new Promise((resolve) => setTimeout(resolve, this.readDelayMs));
          }
          const guard = this.studentGuards.get(studentId);
          return guard ? { ...guard } : null;
        },
        getActiveStudentBookings: async (studentId) => {
          const results: ActiveStudentBookingRecord[] = [];
          for (const raw of this.bookings.values()) {
            if (raw.studentId === studentId && raw.status === 'upcoming') {
              results.push({
                id: String(raw.id),
                studentId: String(raw.studentId),
                tutorId: String(raw.tutorId),
                startAt: new Date(String(raw.startAt)),
                endAt: new Date(String(raw.endAt)),
                status: String(raw.status),
              });
            }
          }
          return results;
        },
        getUser: async (userId) => {
          if (this.readDelayMs > 0) {
            await new Promise((resolve) => setTimeout(resolve, this.readDelayMs));
          }
          return this.users.get(userId) ?? null;
        },
        getTutor: async (tutorId) => this.tutors.get(tutorId) ?? null,
        getWeeklyAvailability: async (tutorId) =>
          this.weeklyAvailability.filter((item) => item.tutorId === tutorId),
        getTimeOffs: async (tutorId) =>
          this.timeOffs.filter((item) => item.tutorId === tutorId),
        getBooking: async (bookingId) => {
          if (this.readDelayMs > 0) {
            await new Promise((resolve) => setTimeout(resolve, this.readDelayMs));
          }
          const existing = this.bookings.get(bookingId);
          return existing ? { ...existing } : null;
        },
        archiveCancelledBooking: (bookingId, previousData, archivedOrder) => {
          pendingHistory.push({
            bookingId,
            entry: {
              archivedOrder,
              data: { ...previousData },
            },
          });
        },
        setBooking: (bookingId, booking) => {
          pendingBookings.set(bookingId, booking);
        },
        createBookingEvent: (eventId, event) => {
          if (this.failOnCreateEvent) {
            throw new Error('Simulated event write failure.');
          }
          pendingEvents.set(eventId, event);
        },
        setStudentGuard: (studentId, guard) => {
          pendingGuards.set(studentId, guard);
        },
      };

      const result = await updateFunction(tx);

      if (this.version !== startVersion) {
        continue;
      }

      // Atomic commit of staged writes.
      this.version += 1;
      for (const item of pendingHistory) {
        const list = this.bookingHistory.get(item.bookingId) ?? [];
        list.push(item.entry);
        this.bookingHistory.set(item.bookingId, list);
      }
      for (const [bookingId, booking] of pendingBookings.entries()) {
        this.bookings.set(bookingId, {
          ...booking,
          startAt: booking.startAt.toISOString(),
          endAt: booking.endAt.toISOString(),
        });
      }
      for (const [eventId, event] of pendingEvents.entries()) {
        this.bookingEvents.set(eventId, event);
      }
      for (const [studentId, guard] of pendingGuards.entries()) {
        this.studentGuards.set(studentId, { ...guard });
      }
      return result;
    }

    throw new BookingFunctionError('already-exists', 'Just booked, pick another');
  }
}

function createSeededStore(): InMemoryTransactionalBookingStore {
  const store = new InMemoryTransactionalBookingStore();
  store.users.set('student_1', {
    id: 'student_1',
    name: 'Amina Student',
    role: 'student',
  });
  store.users.set('student_2', {
    id: 'student_2',
    name: 'Rafi Student',
    role: 'student',
  });
  store.users.set('tutor_1', {
    id: 'tutor_1',
    name: 'Dr. Nadia Rahman',
    role: 'tutor',
  });
  store.tutors.set('tutor_1', {
    userId: 'tutor_1',
    subjects: ['Algorithms', 'Data Structures'],
    sessionMinutes: 60,
    hourlyRate: 45,
    currency: 'USD',
  });
  // Monday 2026-06-01 in Asia/Dhaka (+06:00): 09:00-12:00 local = 03:00-06:00 UTC.
  store.weeklyAvailability.push({
    tutorId: 'tutor_1',
    dayOfWeek: 1,
    timeZoneId: 'Asia/Dhaka',
    intervals: [{ startMinute: 9 * 60, endMinute: 12 * 60 }],
  });
  return store;
}

test('rejects unauthenticated requests', async () => {
  const store = createSeededStore();

  await assert.rejects(
    () =>
      executeCreateBooking(
        store,
        {
          callerUid: undefined,
          tutorId: 'tutor_1',
          startAtIso: '2026-06-01T03:00:00.000Z',
        },
        () => new Date('2026-06-01T00:00:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError && err.code === 'unauthenticated',
  );
});

test('rejects non-student callers such as tutors', async () => {
  const store = createSeededStore();

  await assert.rejects(
    () =>
      executeCreateBooking(
        store,
        {
          callerUid: 'tutor_1',
          tutorId: 'tutor_1',
          startAtIso: '2026-06-01T03:00:00.000Z',
        },
        () => new Date('2026-06-01T00:00:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError && err.code === 'permission-denied',
  );
});

test('rejects slots starting less than 1 hour from now', async () => {
  const store = createSeededStore();

  await assert.rejects(
    () =>
      executeCreateBooking(
        store,
        {
          callerUid: 'student_1',
          tutorId: 'tutor_1',
          startAtIso: '2026-06-01T03:00:00.000Z',
        },
        () => new Date('2026-06-01T02:01:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError &&
      err.code === 'failed-precondition',
  );
});

test('rejects slots overlapping tutor time off or outside weekly schedule', async () => {
  const store = createSeededStore();
  store.timeOffs.push({
    id: 'off_1',
    tutorId: 'tutor_1',
    startAt: new Date('2026-06-01T04:00:00.000Z'),
    endAt: new Date('2026-06-01T05:00:00.000Z'),
  });

  await assert.rejects(
    () =>
      executeCreateBooking(
        store,
        {
          callerUid: 'student_1',
          tutorId: 'tutor_1',
          startAtIso: '2026-06-01T04:00:00.000Z',
        },
        () => new Date('2026-06-01T00:00:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError &&
      err.code === 'failed-precondition',
  );

  // Outside weekly schedule (Tuesday slot, only Monday configured)
  await assert.rejects(
    () =>
      executeCreateBooking(
        store,
        {
          callerUid: 'student_1',
          tutorId: 'tutor_1',
          startAtIso: '2026-06-02T03:00:00.000Z',
        },
        () => new Date('2026-06-01T00:00:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError &&
      err.code === 'failed-precondition',
  );
});

test('creates deterministic booking and bookingCreated event atomically', async () => {
  const store = createSeededStore();
  const startAt = new Date('2026-06-01T03:00:00.000Z');
  const now = new Date('2026-06-01T01:30:00.000Z');

  const response = await executeCreateBooking(
    store,
    {
      callerUid: 'student_1',
      tutorId: 'tutor_1',
      startAtIso: startAt.toISOString(),
      subject: 'Data Structures',
      note: 'Review balanced trees',
    },
    () => now,
  );

  const expectedId = buildDeterministicBookingId('tutor_1', startAt);
  assert.equal(response.booking.id, expectedId);
  assert.equal(response.booking.status, 'upcoming');
  assert.equal(response.booking.subject, 'Data Structures');
  assert.equal(response.booking.tutorNameSnapshot, 'Dr. Nadia Rahman');
  assert.equal(response.booking.note, 'Review balanced trees');
  assert.equal(response.rebooked, false);
  assert.equal(response.event.eventType, 'bookingCreated');
  assert.equal(response.event.lifecycleAction, 'created');
  assert.equal(store.bookings.size, 1);
  assert.equal(store.bookingEvents.size, 1);
});

test('handles concurrent bookings for the same slot with exactly one success and one conflict', async () => {
  const store = createSeededStore();
  store.readDelayMs = 15;
  const startAtIso = '2026-06-01T03:00:00.000Z';
  const clock = () => new Date('2026-06-01T01:00:00.000Z');

  const results = await Promise.allSettled([
    executeCreateBooking(
      store,
      { callerUid: 'student_1', tutorId: 'tutor_1', startAtIso },
      clock,
    ),
    executeCreateBooking(
      store,
      { callerUid: 'student_2', tutorId: 'tutor_1', startAtIso },
      clock,
    ),
  ]);

  const fulfilled = results.filter((r) => r.status === 'fulfilled');
  const rejected = results.filter((r) => r.status === 'rejected');

  assert.equal(fulfilled.length, 1);
  assert.equal(rejected.length, 1);
  const err = rejected[0].reason;
  assert.ok(err instanceof BookingFunctionError);
  assert.equal(err.code, 'already-exists');
  assert.equal(err.message, 'Just booked, pick another');
  assert.equal(store.bookings.size, 1);
  assert.equal(store.bookingEvents.size, 1);
});

test('allows rebooking when prior deterministic slot has status cancelled and archives history', async () => {
  const store = createSeededStore();
  const startAt = new Date('2026-06-01T03:00:00.000Z');
  const bookingId = buildDeterministicBookingId('tutor_1', startAt);
  store.bookings.set(bookingId, {
    id: bookingId,
    studentId: 'student_1',
    tutorId: 'tutor_1',
    subject: 'Algorithms',
    startAt: startAt.toISOString(),
    endAt: '2026-06-01T04:00:00.000Z',
    sessionMinutes: 60,
    tutorNameSnapshot: 'Dr. Nadia Rahman',
    hourlyRateSnapshot: 45,
    currencySnapshot: 'USD',
    status: 'cancelled',
  });

  const response = await executeCreateBooking(
    store,
    {
      callerUid: 'student_2',
      tutorId: 'tutor_1',
      startAtIso: startAt.toISOString(),
    },
    () => new Date('2026-06-01T01:00:00.000Z'),
  );

  assert.equal(response.booking.id, bookingId);
  assert.equal(response.booking.studentId, 'student_2');
  assert.equal(response.booking.status, 'upcoming');
  assert.equal(response.rebooked, true);
  assert.equal(response.event.eventType, 'bookingCreated');
  assert.equal(response.event.lifecycleAction, 'rebooked');
  assert.equal(response.event.rebooked, true);
  assert.equal(store.bookingHistory.get(bookingId)?.length, 1);
  assert.equal(store.bookingHistory.get(bookingId)?.[0].data.status, 'cancelled');
});

test('rejects rebooking when prior deterministic slot is completed', async () => {
  const store = createSeededStore();
  const startAt = new Date('2026-06-01T03:00:00.000Z');
  const bookingId = buildDeterministicBookingId('tutor_1', startAt);
  store.bookings.set(bookingId, {
    id: bookingId,
    studentId: 'student_1',
    tutorId: 'tutor_1',
    subject: 'Algorithms',
    startAt: startAt.toISOString(),
    endAt: '2026-06-01T04:00:00.000Z',
    sessionMinutes: 60,
    tutorNameSnapshot: 'Dr. Nadia Rahman',
    hourlyRateSnapshot: 45,
    currencySnapshot: 'USD',
    status: 'completed',
  });

  await assert.rejects(
    () =>
      executeCreateBooking(
        store,
        {
          callerUid: 'student_2',
          tutorId: 'tutor_1',
          startAtIso: startAt.toISOString(),
        },
        () => new Date('2026-06-01T01:00:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError &&
      err.code === 'already-exists' &&
      err.message === 'Just booked, pick another',
  );
});

test('rolls back booking commit if event creation fails', async () => {
  const store = createSeededStore();
  store.failOnCreateEvent = true;

  await assert.rejects(
    () =>
      executeCreateBooking(
        store,
        {
          callerUid: 'student_1',
          tutorId: 'tutor_1',
          startAtIso: '2026-06-01T03:00:00.000Z',
        },
        () => new Date('2026-06-01T01:00:00.000Z'),
      ),
    /Simulated event write failure/,
  );

  assert.equal(store.bookings.size, 0);
  assert.equal(store.bookingEvents.size, 0);
});

test('validates midnight-crossing intervals and DST spring-forward boundaries', async () => {
  const store = createSeededStore();
  // 2026-03-08 America/New_York springs forward 02:00 -> 03:00 EST->EDT.
  store.weeklyAvailability = [
    {
      tutorId: 'tutor_1',
      dayOfWeek: 7, // Sunday 2026-03-08
      timeZoneId: 'America/New_York',
      intervals: [
        { startMinute: 1 * 60, endMinute: 4 * 60 },
        { startMinute: 23 * 60 + 30, endMinute: 24 * 60 + 30 },
      ],
    },
  ];
  store.tutors.set('tutor_1', {
    userId: 'tutor_1',
    subjects: ['Algorithms'],
    sessionMinutes: 60,
    hourlyRate: 45,
    currency: 'USD',
  });

  // 2026-03-09 03:30Z == 2026-03-08 23:30 EDT (valid midnight-crossing slot)
  const midnightCrossing = await executeCreateBooking(
    store,
    {
      callerUid: 'student_1',
      tutorId: 'tutor_1',
      startAtIso: '2026-03-09T03:30:00.000Z',
    },
    () => new Date('2026-03-08T00:00:00.000Z'),
  );
  assert.equal(midnightCrossing.booking.status, 'upcoming');
});

function addSecondTutor(
  store: InMemoryTransactionalBookingStore,
  sessionMinutes = 60,
): void {
  store.users.set('tutor_2', {
    id: 'tutor_2',
    name: 'Prof. Tariq Hasan',
    role: 'tutor',
  });
  store.tutors.set('tutor_2', {
    userId: 'tutor_2',
    subjects: ['Physics'],
    sessionMinutes,
    hourlyRate: 50,
    currency: 'USD',
  });
  // Same Monday window plus Tuesday 09:00-14:00 Asia/Dhaka (03:00-08:00 UTC)
  store.weeklyAvailability.push(
    {
      tutorId: 'tutor_2',
      dayOfWeek: 1,
      timeZoneId: 'Asia/Dhaka',
      intervals: [{ startMinute: 9 * 60, endMinute: 14 * 60 }],
    },
    {
      tutorId: 'tutor_2',
      dayOfWeek: 2,
      timeZoneId: 'Asia/Dhaka',
      intervals: [{ startMinute: 9 * 60, endMinute: 14 * 60 }],
    },
  );
}

test('reads and updates student booking guard document atomically on booking creation', async () => {
  const store = createSeededStore();
  const clock = () => new Date('2026-06-01T00:00:00.000Z');

  const first = await executeCreateBooking(
    store,
    {
      callerUid: 'student_1',
      tutorId: 'tutor_1',
      startAtIso: '2026-06-01T03:00:00.000Z',
    },
    clock,
  );
  assert.ok(store.guardReadCount >= 1);
  assert.deepEqual(store.studentGuards.get('student_1'), {
    studentId: 'student_1',
    version: 1,
    activeUpcomingCount: 1,
    lastMutationBookingId: first.booking.id,
  });

  // Back-to-back session at 04:00 UTC succeeds and increments guard version/count.
  const second = await executeCreateBooking(
    store,
    {
      callerUid: 'student_1',
      tutorId: 'tutor_1',
      startAtIso: '2026-06-01T04:00:00.000Z',
    },
    clock,
  );
  assert.deepEqual(store.studentGuards.get('student_1'), {
    studentId: 'student_1',
    version: 2,
    activeUpcomingCount: 2,
    lastMutationBookingId: second.booking.id,
  });
});

test('does not update student guard on transaction rollback', async () => {
  const store = createSeededStore();
  store.failOnCreateEvent = true;

  await assert.rejects(() =>
    executeCreateBooking(
      store,
      {
        callerUid: 'student_1',
        tutorId: 'tutor_1',
        startAtIso: '2026-06-01T03:00:00.000Z',
      },
      () => new Date('2026-06-01T00:00:00.000Z'),
    ),
  );

  assert.equal(store.studentGuards.size, 0);
});

test('rejects overlapping sessions across different tutors and allows adjacent back-to-back sessions', async () => {
  const store = createSeededStore();
  addSecondTutor(store, 30);
  const clock = () => new Date('2026-06-01T00:00:00.000Z');

  // Student books 03:00-04:00 UTC with tutor_1.
  await executeCreateBooking(
    store,
    {
      callerUid: 'student_1',
      tutorId: 'tutor_1',
      startAtIso: '2026-06-01T03:00:00.000Z',
    },
    clock,
  );

  // Partial overlap 03:30-04:00 UTC with tutor_2 must be rejected.
  await assert.rejects(
    () =>
      executeCreateBooking(
        store,
        {
          callerUid: 'student_1',
          tutorId: 'tutor_2',
          startAtIso: '2026-06-01T03:30:00.000Z',
        },
        clock,
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError &&
      err.code === 'failed-precondition' &&
      err.message === 'You already have an overlapping session.',
  );

  // Exact adjacent boundary 04:00-04:30 UTC with tutor_2 succeeds.
  const adjacent = await executeCreateBooking(
    store,
    {
      callerUid: 'student_1',
      tutorId: 'tutor_2',
      startAtIso: '2026-06-01T04:00:00.000Z',
    },
    clock,
  );
  assert.equal(adjacent.booking.status, 'upcoming');
});

test('ignores cancelled and completed bookings for overlap and three-booking limit, rejecting fourth upcoming booking', async () => {
  const store = createSeededStore();
  addSecondTutor(store, 60);
  const now = new Date('2026-06-01T00:00:00.000Z');
  const clock = () => now;

  // Add non-counted bookings at 03:00 UTC: one cancelled, one completed, plus one past-start upcoming booking.
  store.bookings.set('past_completed', {
    id: 'past_completed',
    studentId: 'student_1',
    tutorId: 'tutor_2',
    subject: 'Physics',
    startAt: '2026-06-01T03:00:00.000Z',
    endAt: '2026-06-01T04:00:00.000Z',
    status: 'completed',
  });
  store.bookings.set('past_cancelled', {
    id: 'past_cancelled',
    studentId: 'student_1',
    tutorId: 'tutor_2',
    subject: 'Physics',
    startAt: '2026-06-01T03:00:00.000Z',
    endAt: '2026-06-01T04:00:00.000Z',
    status: 'cancelled',
  });
  store.bookings.set('past_unclosed', {
    id: 'past_unclosed',
    studentId: 'student_1',
    tutorId: 'tutor_2',
    subject: 'Physics',
    startAt: '2026-05-31T03:00:00.000Z',
    endAt: '2026-05-31T04:00:00.000Z',
    status: 'upcoming',
  });

  // Create 3 future upcoming bookings for student_1.
  await executeCreateBooking(
    store,
    { callerUid: 'student_1', tutorId: 'tutor_1', startAtIso: '2026-06-01T03:00:00.000Z' },
    clock,
  );
  await executeCreateBooking(
    store,
    { callerUid: 'student_1', tutorId: 'tutor_1', startAtIso: '2026-06-01T04:00:00.000Z' },
    clock,
  );
  await executeCreateBooking(
    store,
    { callerUid: 'student_1', tutorId: 'tutor_1', startAtIso: '2026-06-01T05:00:00.000Z' },
    clock,
  );

  assert.equal(store.studentGuards.get('student_1')?.activeUpcomingCount, 3);

  // Fourth future upcoming booking (with tutor_2 on Tuesday) is rejected.
  await assert.rejects(
    () =>
      executeCreateBooking(
        store,
        {
          callerUid: 'student_1',
          tutorId: 'tutor_2',
          startAtIso: '2026-06-02T03:00:00.000Z',
        },
        clock,
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError &&
      err.code === 'failed-precondition' &&
      err.message === 'You can have at most three upcoming bookings.',
  );
});

test('serializes simultaneous overlapping requests by the same student across different tutors', async () => {
  const store = createSeededStore();
  addSecondTutor(store, 60);
  store.readDelayMs = 10;
  const clock = () => new Date('2026-06-01T00:00:00.000Z');

  const results = await Promise.allSettled([
    executeCreateBooking(
      store,
      {
        callerUid: 'student_1',
        tutorId: 'tutor_1',
        startAtIso: '2026-06-01T03:00:00.000Z',
      },
      clock,
    ),
    executeCreateBooking(
      store,
      {
        callerUid: 'student_1',
        tutorId: 'tutor_2',
        startAtIso: '2026-06-01T03:00:00.000Z',
      },
      clock,
    ),
  ]);

  const fulfilled = results.filter((r) => r.status === 'fulfilled');
  const rejected = results.filter((r) => r.status === 'rejected');

  assert.equal(fulfilled.length, 1);
  assert.equal(rejected.length, 1);
  assert.ok(rejected[0].reason instanceof BookingFunctionError);
  assert.equal(rejected[0].reason.code, 'failed-precondition');
  assert.equal(
    rejected[0].reason.message,
    'You already have an overlapping session.',
  );
  assert.equal(store.studentGuards.get('student_1')?.activeUpcomingCount, 1);
});

test('serializes simultaneous non-overlapping bookings across tutors at the 3-booking boundary', async () => {
  const store = createSeededStore();
  addSecondTutor(store, 60);
  const clock = () => new Date('2026-06-01T00:00:00.000Z');

  // Seed 2 existing future upcoming bookings first.
  await executeCreateBooking(
    store,
    { callerUid: 'student_1', tutorId: 'tutor_1', startAtIso: '2026-06-01T03:00:00.000Z' },
    clock,
  );
  await executeCreateBooking(
    store,
    { callerUid: 'student_1', tutorId: 'tutor_1', startAtIso: '2026-06-01T04:00:00.000Z' },
    clock,
  );

  store.readDelayMs = 10;

  // Attempt 2 concurrent non-overlapping bookings (only 1 can become the 3rd booking; the other must become rejected 4th).
  const results = await Promise.allSettled([
    executeCreateBooking(
      store,
      { callerUid: 'student_1', tutorId: 'tutor_1', startAtIso: '2026-06-01T05:00:00.000Z' },
      clock,
    ),
    executeCreateBooking(
      store,
      { callerUid: 'student_1', tutorId: 'tutor_2', startAtIso: '2026-06-02T03:00:00.000Z' },
      clock,
    ),
  ]);

  const fulfilled = results.filter((r) => r.status === 'fulfilled');
  const rejected = results.filter((r) => r.status === 'rejected');

  assert.equal(fulfilled.length, 1);
  assert.equal(rejected.length, 1);
  assert.ok(rejected[0].reason instanceof BookingFunctionError);
  assert.equal(rejected[0].reason.code, 'failed-precondition');
  assert.equal(
    rejected[0].reason.message,
    'You can have at most three upcoming bookings.',
  );
  assert.equal(store.studentGuards.get('student_1')?.activeUpcomingCount, 3);
  assert.equal(store.bookings.size, 3);
});

test('cancels student booking with two-hour notice, preserves doc, records event, and decrements guard', async () => {
  const store = createSeededStore();
  const slotStart = new Date('2026-06-01T03:00:00.000Z');
  const created = await executeCreateBooking(
    store,
    { callerUid: 'student_1', tutorId: 'tutor_1', startAtIso: slotStart.toISOString() },
    () => new Date('2026-06-01T00:00:00.000Z'),
  );

  // Late cancellation (< 2h before 03:00Z, e.g., 01:01Z) is rejected.
  await assert.rejects(
    () =>
      executeCancelBooking(
        store,
        { callerUid: 'student_1', bookingId: created.booking.id, reason: 'Too late' },
        () => new Date('2026-06-01T01:01:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError && err.code === 'failed-precondition',
  );
  assert.equal(store.bookings.get(created.booking.id)?.status, 'upcoming');

  // Exactly 2 hours notice succeeds.
  const cancelled = await executeCancelBooking(
    store,
    { callerUid: 'student_1', bookingId: created.booking.id, reason: 'Illness' },
    () => new Date('2026-06-01T01:00:00.000Z'),
  );
  assert.equal(cancelled.booking.status, 'cancelled');
  assert.equal(cancelled.event.eventType, 'bookingCancelled');
  assert.equal(cancelled.event.reason, 'Illness');
  assert.equal(store.bookings.has(created.booking.id), true);
  assert.equal(store.bookings.get(created.booking.id)?.status, 'cancelled');
  assert.equal(store.studentGuards.get('student_1')?.activeUpcomingCount, 0);
});

test('requires non-empty reason for tutor cancellation and retains reason for student', async () => {
  const store = createSeededStore();
  const created = await executeCreateBooking(
    store,
    {
      callerUid: 'student_1',
      tutorId: 'tutor_1',
      startAtIso: '2026-06-01T03:00:00.000Z',
    },
    () => new Date('2026-06-01T00:00:00.000Z'),
  );

  await assert.rejects(
    () =>
      executeCancelBooking(
        store,
        { callerUid: 'tutor_1', bookingId: created.booking.id, reason: '   ' },
        () => new Date('2026-06-01T02:30:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError && err.code === 'invalid-argument',
  );

  await assert.rejects(
    () =>
      executeCancelBooking(
        store,
        { callerUid: 'student_2', bookingId: created.booking.id, reason: 'Not owner' },
        () => new Date('2026-06-01T00:30:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError && err.code === 'permission-denied',
  );

  const cancelled = await executeCancelBooking(
    store,
    {
      callerUid: 'tutor_1',
      bookingId: created.booking.id,
      reason: 'Emergency family commitment',
    },
    () => new Date('2026-06-01T02:30:00.000Z'),
  );
  assert.equal(cancelled.booking.status, 'cancelled');
  assert.equal(cancelled.booking.cancellationReason, 'Emergency family commitment');
  assert.equal(cancelled.event.reason, 'Emergency family commitment');
});

test('reschedules atomically and leaves original active if replacement fails', async () => {
  const store = createSeededStore();
  const originalStart = new Date('2026-06-01T03:00:00.000Z');
  const blockedSlot = new Date('2026-06-01T04:00:00.000Z');
  const openSlot = new Date('2026-06-01T05:00:00.000Z');

  const original = await executeCreateBooking(
    store,
    { callerUid: 'student_1', tutorId: 'tutor_1', startAtIso: originalStart.toISOString() },
    () => new Date('2026-06-01T00:00:00.000Z'),
  );
  // Student 2 books 04:00 UTC slot.
  await executeCreateBooking(
    store,
    { callerUid: 'student_2', tutorId: 'tutor_1', startAtIso: blockedSlot.toISOString() },
    () => new Date('2026-06-01T00:00:00.000Z'),
  );

  // Attempting to reschedule to occupied 04:00 slot leaves original active.
  await assert.rejects(
    () =>
      executeRescheduleBooking(
        store,
        {
          callerUid: 'student_1',
          bookingId: original.booking.id,
          replacementStartAtIso: blockedSlot.toISOString(),
        },
        () => new Date('2026-06-01T01:00:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError &&
      err.code === 'already-exists' &&
      err.message === 'Just booked, pick another',
  );
  assert.equal(store.bookings.get(original.booking.id)?.status, 'upcoming');

  // Rescheduling to open 05:00 slot cancels original and creates replacement atomically.
  const rescheduled = await executeRescheduleBooking(
    store,
    {
      callerUid: 'student_1',
      bookingId: original.booking.id,
      replacementStartAtIso: openSlot.toISOString(),
    },
    () => new Date('2026-06-01T01:00:00.000Z'),
  );
  assert.equal(rescheduled.cancelledOriginalId, original.booking.id);
  assert.equal(rescheduled.booking.id, buildDeterministicBookingId('tutor_1', openSlot));
  assert.equal(rescheduled.booking.status, 'upcoming');
  assert.equal(store.bookings.get(original.booking.id)?.status, 'cancelled');
  assert.equal(store.bookings.get(rescheduled.booking.id)?.status, 'upcoming');
  assert.equal(rescheduled.events.length, 2);
  assert.equal(rescheduled.events[0].eventType, 'bookingRescheduled');
  assert.equal(rescheduled.events[1].eventType, 'bookingCreated');
  assert.equal(store.studentGuards.get('student_1')?.activeUpcomingCount, 1);
});

test('marks ended session as completed only for owning tutor and appends immutable event', async () => {
  const store = createSeededStore();
  addSecondTutor(store, 60);
  const created = await executeCreateBooking(
    store,
    { callerUid: 'student_1', tutorId: 'tutor_1', startAtIso: '2026-06-01T03:00:00.000Z' },
    () => new Date('2026-06-01T00:00:00.000Z'),
  );

  // Reject before session ends (03:59Z < 04:00Z endAt).
  await assert.rejects(
    () =>
      executeUpdateBookingOutcome(
        store,
        { callerUid: 'tutor_1', bookingId: created.booking.id, outcome: 'completed' },
        () => new Date('2026-06-01T03:59:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError && err.code === 'failed-precondition',
  );

  // Reject other tutor / student.
  await assert.rejects(
    () =>
      executeUpdateBookingOutcome(
        store,
        { callerUid: 'tutor_2', bookingId: created.booking.id, outcome: 'completed' },
        () => new Date('2026-06-01T04:05:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError && err.code === 'permission-denied',
  );
  await assert.rejects(
    () =>
      executeUpdateBookingOutcome(
        store,
        { callerUid: 'student_1', bookingId: created.booking.id, outcome: 'completed' },
        () => new Date('2026-06-01T04:05:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError && err.code === 'permission-denied',
  );

  // Owning tutor succeeds after endAt.
  const finalized = await executeUpdateBookingOutcome(
    store,
    { callerUid: 'tutor_1', bookingId: created.booking.id, outcome: 'completed' },
    () => new Date('2026-06-01T04:00:00.000Z'),
  );
  assert.equal(finalized.booking.status, 'completed');
  assert.equal(finalized.event.eventType, 'bookingCompleted');
  assert.equal(store.bookings.get(created.booking.id)?.status, 'completed');
  assert.equal(store.studentGuards.get('student_1')?.activeUpcomingCount, 0);

  // Second transition from completed is rejected.
  await assert.rejects(
    () =>
      executeUpdateBookingOutcome(
        store,
        { callerUid: 'tutor_1', bookingId: created.booking.id, outcome: 'noShow', reason: 'Late retry' },
        () => new Date('2026-06-01T04:10:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError && err.code === 'failed-precondition',
  );
});

test('marks ended session as noShow with mandatory reason', async () => {
  const store = createSeededStore();
  const created = await executeCreateBooking(
    store,
    { callerUid: 'student_1', tutorId: 'tutor_1', startAtIso: '2026-06-01T03:00:00.000Z' },
    () => new Date('2026-06-01T00:00:00.000Z'),
  );

  await assert.rejects(
    () =>
      executeUpdateBookingOutcome(
        store,
        { callerUid: 'tutor_1', bookingId: created.booking.id, outcome: 'noShow', reason: '   ' },
        () => new Date('2026-06-01T04:10:00.000Z'),
      ),
    (err: unknown) =>
      err instanceof BookingFunctionError && err.code === 'invalid-argument',
  );

  const finalized = await executeUpdateBookingOutcome(
    store,
    {
      callerUid: 'tutor_1',
      bookingId: created.booking.id,
      outcome: 'noShow',
      reason: 'Student did not join',
    },
    () => new Date('2026-06-01T04:10:00.000Z'),
  );
  assert.equal(finalized.booking.status, 'noShow');
  assert.equal(finalized.event.eventType, 'bookingNoShow');
  assert.equal(finalized.event.reason, 'Student did not join');
});
