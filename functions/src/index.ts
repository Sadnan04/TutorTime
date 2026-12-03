import { initializeApp } from 'firebase-admin/app';
import {
  FieldValue,
  Timestamp,
  getFirestore,
  type Firestore,
} from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';

import {
  BookingFunctionError,
  executeCancelBooking,
  executeCreateBooking,
  executeRescheduleBooking,
  executeUpdateBookingOutcome,
  type ActiveStudentBookingRecord,
  type AvailabilityIntervalRecord,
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
} from './bookingLogic';

initializeApp();

const COLLECTIONS = {
  users: 'users',
  tutors: 'tutors',
  weeklyAvailability: 'weekly_availability',
  timeOffs: 'time_offs',
  bookings: 'bookings',
  bookingHistory: 'history',
  bookingEvents: 'booking_events',
  studentBookingGuards: 'student_booking_guards',
} as const;

function coerceDate(value: unknown): Date | null {
  if (value instanceof Timestamp) {
    return value.toDate();
  }
  if (value instanceof Date) {
    return value;
  }
  if (typeof value === 'string') {
    const parsed = new Date(value);
    return Number.isFinite(parsed.getTime()) ? parsed : null;
  }
  if (
    value != null &&
    typeof value === 'object' &&
    'toDate' in value &&
    typeof (value as { toDate: unknown }).toDate === 'function'
  ) {
    const date = (value as { toDate: () => Date }).toDate();
    return Number.isFinite(date.getTime()) ? date : null;
  }
  return null;
}

function createFirestoreBookingStore(
  db: Firestore,
): TransactionalBookingStore {
  return {
    runTransaction<T>(
      updateFunction: (tx: BookingTransactionContext) => Promise<T>,
    ): Promise<T> {
      return db.runTransaction(async (firestoreTx) => {
        const txContext: BookingTransactionContext = {
          async getStudentGuard(
            studentId: string,
          ): Promise<StudentBookingGuardRecord | null> {
            const snap = await firestoreTx.get(
              db.collection(COLLECTIONS.studentBookingGuards).doc(studentId),
            );
            const data = snap.data();
            if (!snap.exists || !data) {
              return null;
            }
            return {
              studentId: snap.id,
              version: typeof data.version === 'number' ? data.version : 0,
              activeUpcomingCount:
                typeof data.activeUpcomingCount === 'number'
                  ? data.activeUpcomingCount
                  : 0,
              lastMutationBookingId:
                typeof data.lastMutationBookingId === 'string'
                  ? data.lastMutationBookingId
                  : undefined,
            };
          },

          async getActiveStudentBookings(
            studentId: string,
          ): Promise<ActiveStudentBookingRecord[]> {
            const query = db
              .collection(COLLECTIONS.bookings)
              .where('studentId', '==', studentId)
              .where('status', '==', 'upcoming');
            const snap = await firestoreTx.get(query);
            const results: ActiveStudentBookingRecord[] = [];
            for (const doc of snap.docs) {
              const data = doc.data();
              const startAt = coerceDate(data.startAt);
              const endAt = coerceDate(data.endAt);
              if (startAt == null || endAt == null) {
                continue;
              }
              results.push({
                id: doc.id,
                studentId:
                  typeof data.studentId === 'string'
                    ? data.studentId
                    : studentId,
                tutorId: typeof data.tutorId === 'string' ? data.tutorId : '',
                startAt,
                endAt,
                status:
                  typeof data.status === 'string' ? data.status : 'upcoming',
              });
            }
            return results;
          },

          async getUser(userId: string): Promise<UserRecord | null> {
            const snap = await firestoreTx.get(
              db.collection(COLLECTIONS.users).doc(userId),
            );
            const data = snap.data();
            if (!snap.exists || !data) {
              return null;
            }
            const role = typeof data.role === 'string' ? data.role.trim() : '';
            if (!role) {
              return null;
            }
            return {
              id: snap.id,
              name: typeof data.name === 'string' ? data.name : null,
              role,
            };
          },

          async getTutor(tutorId: string): Promise<TutorRecord | null> {
            const snap = await firestoreTx.get(
              db.collection(COLLECTIONS.tutors).doc(tutorId),
            );
            const data = snap.data();
            if (!snap.exists || !data) {
              return null;
            }
            const subjects = Array.isArray(data.subjects)
              ? data.subjects.filter(
                  (item): item is string =>
                    typeof item === 'string' && item.trim().length > 0,
                )
              : [];
            return {
              userId: snap.id,
              subjects,
              sessionMinutes:
                typeof data.sessionMinutes === 'number'
                  ? data.sessionMinutes
                  : 0,
              hourlyRate:
                typeof data.hourlyRate === 'number' ? data.hourlyRate : -1,
              currency:
                typeof data.currency === 'string' ? data.currency.trim() : '',
            };
          },

          async getWeeklyAvailability(
            tutorId: string,
          ): Promise<WeeklyAvailabilityRecord[]> {
            const query = db
              .collection(COLLECTIONS.weeklyAvailability)
              .where('tutorId', '==', tutorId);
            const snap = await firestoreTx.get(query);
            const schedules: WeeklyAvailabilityRecord[] = [];
            for (const doc of snap.docs) {
              const data = doc.data();
              const dayOfWeek =
                typeof data.dayOfWeek === 'number' ? data.dayOfWeek : 0;
              const timeZoneId =
                typeof data.timeZoneId === 'string' ? data.timeZoneId : '';
              const rawIntervals = Array.isArray(data.intervals)
                ? data.intervals
                : [];
              const intervals: AvailabilityIntervalRecord[] = [];
              for (const raw of rawIntervals) {
                if (
                  raw != null &&
                  typeof raw === 'object' &&
                  typeof raw.startMinute === 'number' &&
                  typeof raw.endMinute === 'number'
                ) {
                  intervals.push({
                    startMinute: raw.startMinute,
                    endMinute: raw.endMinute,
                  });
                }
              }
              schedules.push({
                tutorId:
                  typeof data.tutorId === 'string' ? data.tutorId : tutorId,
                dayOfWeek,
                timeZoneId,
                intervals,
              });
            }
            return schedules;
          },

          async getTimeOffs(tutorId: string): Promise<TimeOffRecord[]> {
            const query = db
              .collection(COLLECTIONS.timeOffs)
              .where('tutorId', '==', tutorId);
            const snap = await firestoreTx.get(query);
            const timeOffs: TimeOffRecord[] = [];
            for (const doc of snap.docs) {
              const data = doc.data();
              const startAt = coerceDate(data.startAt);
              const endAt = coerceDate(data.endAt);
              if (startAt == null || endAt == null) {
                continue;
              }
              timeOffs.push({
                id: doc.id,
                tutorId:
                  typeof data.tutorId === 'string' ? data.tutorId : tutorId,
                startAt,
                endAt,
                reason: typeof data.reason === 'string' ? data.reason : null,
              });
            }
            return timeOffs;
          },

          async getBooking(
            bookingId: string,
          ): Promise<Record<string, unknown> | null> {
            const snap = await firestoreTx.get(
              db.collection(COLLECTIONS.bookings).doc(bookingId),
            );
            const data = snap.data();
            if (!snap.exists || !data) {
              return null;
            }
            return { id: snap.id, ...data };
          },

          archiveCancelledBooking(
            bookingId: string,
            previousData: Record<string, unknown>,
            archivedOrder: number,
          ): void {
            const historyRef = db
              .collection(COLLECTIONS.bookings)
              .doc(bookingId)
              .collection(COLLECTIONS.bookingHistory)
              .doc();
            firestoreTx.set(historyRef, {
              ...previousData,
              id: previousData.id ?? bookingId,
              archivedAt: FieldValue.serverTimestamp(),
              archivedOrder,
            });
          },

          setBooking(bookingId: string, booking: BookingRecordPayload): void {
            const bookingRef = db
              .collection(COLLECTIONS.bookings)
              .doc(bookingId);
            firestoreTx.set(bookingRef, {
              id: booking.id,
              studentId: booking.studentId,
              tutorId: booking.tutorId,
              subject: booking.subject,
              startAt: Timestamp.fromDate(booking.startAt),
              endAt: Timestamp.fromDate(booking.endAt),
              sessionMinutes: booking.sessionMinutes,
              tutorNameSnapshot: booking.tutorNameSnapshot,
              hourlyRateSnapshot: booking.hourlyRateSnapshot,
              currencySnapshot: booking.currencySnapshot,
              status: booking.status,
              ...(booking.note != null ? { note: booking.note } : {}),
              ...(booking.cancellationReason != null
                ? { cancellationReason: booking.cancellationReason }
                : {}),
              ...(booking.cancelledBy != null
                ? { cancelledBy: booking.cancelledBy }
                : {}),
              updatedAt: FieldValue.serverTimestamp(),
            });
          },

          createBookingEvent(
            eventId: string,
            event: BookingEventRecordPayload,
          ): void {
            const eventRef = db
              .collection(COLLECTIONS.bookingEvents)
              .doc(eventId);
            firestoreTx.create(eventRef, {
              id: event.id,
              bookingId: event.bookingId,
              actorId: event.actorId,
              eventType: event.eventType,
              lifecycleAction: event.lifecycleAction,
              rebooked: event.rebooked,
              occurredAt: Timestamp.fromDate(event.occurredAt),
              serverTimestamp: FieldValue.serverTimestamp(),
              reason: event.reason,
            });
          },

          setStudentGuard(
            studentId: string,
            guard: StudentBookingGuardPayload,
          ): void {
            const guardRef = db
              .collection(COLLECTIONS.studentBookingGuards)
              .doc(studentId);
            firestoreTx.set(guardRef, {
              studentId: guard.studentId,
              version: guard.version,
              activeUpcomingCount: guard.activeUpcomingCount,
              lastMutationBookingId: guard.lastMutationBookingId,
              updatedAt: FieldValue.serverTimestamp(),
            });
          },
        };

        return updateFunction(txContext);
      });
    },
  };
}

async function runBookingCallable<T>(
  request: { auth?: { uid?: string }; data?: unknown },
  handler: (
    store: TransactionalBookingStore,
    callerUid: string | undefined,
    payload: Record<string, unknown>,
  ) => Promise<T>,
): Promise<T> {
  const db = getFirestore();
  const store = createFirestoreBookingStore(db);
  const payload =
    request.data != null && typeof request.data === 'object'
      ? (request.data as Record<string, unknown>)
      : {};

  try {
    return await handler(store, request.auth?.uid, payload);
  } catch (error) {
    if (error instanceof BookingFunctionError) {
      throw new HttpsError(error.code, error.message);
    }
    throw error;
  }
}

export const createBooking = onCall(
  { region: 'asia-south1' },
  (request) =>
    runBookingCallable(request, (store, callerUid, payload) =>
      executeCreateBooking(store, {
        callerUid,
        tutorId: payload.tutorId,
        startAtIso: payload.startAtIso,
        subject: payload.subject,
        note: payload.note,
      }),
    ),
);

export const cancelBooking = onCall(
  { region: 'asia-south1' },
  (request) =>
    runBookingCallable(request, (store, callerUid, payload) =>
      executeCancelBooking(store, {
        callerUid,
        bookingId: payload.bookingId,
        reason: payload.reason,
      }),
    ),
);

export const rescheduleBooking = onCall(
  { region: 'asia-south1' },
  (request) =>
    runBookingCallable(request, (store, callerUid, payload) =>
      executeRescheduleBooking(store, {
        callerUid,
        bookingId: payload.bookingId,
        replacementStartAtIso: payload.replacementStartAtIso,
        note: payload.note,
      }),
    ),
);

export const updateBookingOutcome = onCall(
  { region: 'asia-south1' },
  (request) =>
    runBookingCallable(request, (store, callerUid, payload) =>
      executeUpdateBookingOutcome(store, {
        callerUid,
        bookingId: payload.bookingId,
        outcome: payload.outcome,
        reason: payload.reason,
      }),
    ),
);
