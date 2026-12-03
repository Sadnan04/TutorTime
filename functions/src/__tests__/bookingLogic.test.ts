import assert from 'node:assert/strict';
import test from 'node:test';

import {
  BookingFunctionError,
  buildDeterministicBookingId,
  executeCreateBooking,
  type BookingEventRecordPayload,
  type BookingRecordPayload,
  type BookingTransactionContext,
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
  failOnCreateEvent = false;
  readDelayMs = 0;

  private version = 0;

  async runTransaction<T>(
    updateFunction: (tx: BookingTransactionContext) => Promise<T>,
  ): Promise<T> {
    for (let attempt = 0; attempt < 5; attempt++) {
      const startVersion = this.version;
      const pendingHistory: Array<{
        bookingId: string;
        entry: StoredHistoryEntry;
      }> = [];
      const pendingBookings = new Map<string, BookingRecordPayload>();
      const pendingEvents = new Map<string, BookingEventRecordPayload>();

      const tx: BookingTransactionContext = {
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
