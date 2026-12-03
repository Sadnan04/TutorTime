import { randomUUID } from 'node:crypto';

export type BookingFunctionErrorCode =
  | 'unauthenticated'
  | 'permission-denied'
  | 'invalid-argument'
  | 'not-found'
  | 'failed-precondition'
  | 'already-exists';

export class BookingFunctionError extends Error {
  constructor(
    public readonly code: BookingFunctionErrorCode,
    message: string,
  ) {
    super(message);
    this.name = 'BookingFunctionError';
  }
}

export interface CreateBookingInput {
  callerUid: string | undefined;
  tutorId: unknown;
  startAtIso: unknown;
  subject?: unknown;
  note?: unknown;
}

export interface UserRecord {
  id: string;
  name?: string | null;
  role: string;
}

export interface TutorRecord {
  userId: string;
  subjects: string[];
  sessionMinutes: number;
  hourlyRate: number;
  currency: string;
}

export interface AvailabilityIntervalRecord {
  startMinute: number;
  endMinute: number;
}

export interface WeeklyAvailabilityRecord {
  tutorId: string;
  dayOfWeek: number;
  timeZoneId: string;
  intervals: AvailabilityIntervalRecord[];
}

export interface TimeOffRecord {
  id: string;
  tutorId: string;
  startAt: Date;
  endAt: Date;
  reason?: string | null;
}

export interface ActiveStudentBookingRecord {
  id: string;
  studentId: string;
  tutorId: string;
  startAt: Date;
  endAt: Date;
  status: string;
}

export interface StudentBookingGuardRecord {
  studentId: string;
  version: number;
  activeUpcomingCount: number;
  lastMutationBookingId?: string;
}

export interface StudentBookingGuardPayload {
  studentId: string;
  version: number;
  activeUpcomingCount: number;
  lastMutationBookingId: string;
}

export interface BookingRecordPayload {
  id: string;
  studentId: string;
  tutorId: string;
  subject: string;
  startAt: Date;
  endAt: Date;
  sessionMinutes: number;
  tutorNameSnapshot: string;
  hourlyRateSnapshot: number;
  currencySnapshot: string;
  status: 'upcoming';
  note: string | null;
}

export interface BookingEventRecordPayload {
  id: string;
  bookingId: string;
  actorId: string;
  eventType: 'bookingCreated';
  lifecycleAction: 'created' | 'rebooked';
  rebooked: boolean;
  occurredAt: Date;
  reason: string | null;
}

export interface CreateBookingResponse {
  booking: {
    id: string;
    studentId: string;
    tutorId: string;
    subject: string;
    startAt: string;
    endAt: string;
    sessionMinutes: number;
    tutorNameSnapshot: string;
    hourlyRateSnapshot: number;
    currencySnapshot: string;
    status: 'upcoming';
    note?: string;
  };
  event: {
    id: string;
    bookingId: string;
    actorId: string;
    eventType: 'bookingCreated';
    lifecycleAction: 'created' | 'rebooked';
    rebooked: boolean;
    occurredAt: string;
    reason: string | null;
  };
  rebooked: boolean;
}

export interface BookingTransactionContext {
  getStudentGuard(studentId: string): Promise<StudentBookingGuardRecord | null>;
  getActiveStudentBookings(
    studentId: string,
  ): Promise<ActiveStudentBookingRecord[]>;
  getUser(userId: string): Promise<UserRecord | null>;
  getTutor(tutorId: string): Promise<TutorRecord | null>;
  getWeeklyAvailability(tutorId: string): Promise<WeeklyAvailabilityRecord[]>;
  getTimeOffs(tutorId: string): Promise<TimeOffRecord[]>;
  getBooking(bookingId: string): Promise<Record<string, unknown> | null>;
  archiveCancelledBooking(
    bookingId: string,
    previousData: Record<string, unknown>,
    archivedOrder: number,
  ): void;
  setBooking(bookingId: string, booking: BookingRecordPayload): void;
  createBookingEvent(eventId: string, event: BookingEventRecordPayload): void;
  setStudentGuard(studentId: string, guard: StudentBookingGuardPayload): void;
}

export interface TransactionalBookingStore {
  runTransaction<T>(
    updateFunction: (tx: BookingTransactionContext) => Promise<T>,
  ): Promise<T>;
}

interface LocalDateTimeParts {
  year: number;
  month: number;
  day: number;
  hour: number;
  minute: number;
  second: number;
}

const ONE_MINUTE_MS = 60_000;
const ONE_HOUR_MS = 60 * ONE_MINUTE_MS;
const MINUTES_PER_DAY = 24 * 60;
const MAX_SUBJECT_LENGTH = 120;
const MAX_NOTE_LENGTH = 500;

export function buildDeterministicBookingId(
  tutorId: string,
  startAt: Date,
): string {
  const startMs = startAt.getTime();
  if (!Number.isFinite(startMs)) {
    throw new BookingFunctionError('invalid-argument', 'Invalid slot time.');
  }
  const startMicros = startMs * 1000;
  return `${tutorId}_${startMicros}`;
}

export function isValidIanaTimeZone(timeZoneId: string): boolean {
  const trimmed = timeZoneId.trim();
  if (!trimmed) {
    return false;
  }
  try {
    new Intl.DateTimeFormat('en-US', { timeZone: trimmed });
    return true;
  } catch {
    return false;
  }
}

export function getLocalDateTimeParts(
  date: Date,
  timeZoneId: string,
): LocalDateTimeParts {
  const formatter = new Intl.DateTimeFormat('en-US', {
    timeZone: timeZoneId,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
    hourCycle: 'h23',
  });
  const parts = formatter.formatToParts(date);
  const map: Record<string, number> = {};
  for (const part of parts) {
    if (part.type !== 'literal') {
      map[part.type] = Number.parseInt(part.value, 10);
    }
  }
  const hour = map.hour === 24 ? 0 : map.hour;
  return {
    year: map.year,
    month: map.month,
    day: map.day,
    hour,
    minute: map.minute,
    second: map.second,
  };
}

export function getIsoWeekday(
  year: number,
  month: number,
  day: number,
): number {
  const jsDay = new Date(Date.UTC(year, month - 1, day)).getUTCDay();
  return jsDay === 0 ? 7 : jsDay;
}

function addCalendarDays(
  year: number,
  month: number,
  day: number,
  deltaDays: number,
): { year: number; month: number; day: number } {
  const shifted = new Date(Date.UTC(year, month - 1, day + deltaDays));
  return {
    year: shifted.getUTCFullYear(),
    month: shifted.getUTCMonth() + 1,
    day: shifted.getUTCDate(),
  };
}

function getZoneOffsetMs(utcMs: number, timeZoneId: string): number {
  const parts = getLocalDateTimeParts(new Date(utcMs), timeZoneId);
  const asUtc = Date.UTC(
    parts.year,
    parts.month - 1,
    parts.day,
    parts.hour,
    parts.minute,
    parts.second,
    0,
  );
  return asUtc - utcMs;
}

export function localWallClockToUtc(
  year: number,
  month: number,
  day: number,
  hour: number,
  minute: number,
  timeZoneId: string,
): Date | null {
  const targetUtcApprox = Date.UTC(year, month - 1, day, hour, minute, 0, 0);
  const offset1 = getZoneOffsetMs(targetUtcApprox, timeZoneId);
  const guess1 = targetUtcApprox - offset1;
  const offset2 = getZoneOffsetMs(guess1, timeZoneId);
  const candidate = new Date(targetUtcApprox - offset2);
  const resolved = getLocalDateTimeParts(candidate, timeZoneId);

  if (
    resolved.year !== year ||
    resolved.month !== month ||
    resolved.day !== day ||
    resolved.hour !== hour ||
    resolved.minute !== minute
  ) {
    return null;
  }
  return candidate;
}

function resolveIntervalEndUtc(
  year: number,
  month: number,
  day: number,
  endMinute: number,
  timeZoneId: string,
): Date {
  const dayOffset = Math.floor(endMinute / MINUTES_PER_DAY);
  const remainder = endMinute % MINUTES_PER_DAY;
  const endHour = Math.floor(remainder / 60);
  const endMin = remainder % 60;
  const targetDate = addCalendarDays(year, month, day, dayOffset);
  const exact = localWallClockToUtc(
    targetDate.year,
    targetDate.month,
    targetDate.day,
    endHour,
    endMin,
    timeZoneId,
  );
  if (exact != null) {
    return exact;
  }

  // Fallback for spring-forward gaps matching Dart tz.TZDateTime shift behavior.
  const targetUtcApprox = Date.UTC(
    targetDate.year,
    targetDate.month - 1,
    targetDate.day,
    endHour,
    endMin,
    0,
    0,
  );
  const offset = getZoneOffsetMs(targetUtcApprox - ONE_HOUR_MS, timeZoneId);
  return new Date(targetUtcApprox - offset);
}

export function validateSlotAvailability(params: {
  tutorId: string;
  startAt: Date;
  sessionMinutes: number;
  now: Date;
  schedules: WeeklyAvailabilityRecord[];
  timeOffs: TimeOffRecord[];
}): void {
  const { tutorId, startAt, sessionMinutes, now, schedules, timeOffs } = params;
  const startMs = startAt.getTime();
  if (!Number.isFinite(startMs) || startMs % ONE_MINUTE_MS !== 0) {
    throw new BookingFunctionError(
      'invalid-argument',
      'Slot start time must align to an exact UTC minute.',
    );
  }

  if (sessionMinutes !== 30 && sessionMinutes !== 60) {
    throw new BookingFunctionError(
      'failed-precondition',
      'Tutor session duration must be 30 or 60 minutes.',
    );
  }

  const cutoffMs = now.getTime() + ONE_HOUR_MS;
  if (startMs < cutoffMs) {
    throw new BookingFunctionError(
      'failed-precondition',
      'Bookings must be scheduled at least 1 hour in advance.',
    );
  }

  const tutorSchedules = schedules.filter((item) => item.tutorId === tutorId);
  if (tutorSchedules.length === 0) {
    throw new BookingFunctionError(
      'failed-precondition',
      'Tutor has no published weekly availability.',
    );
  }

  const timeZoneId = tutorSchedules[0].timeZoneId.trim();
  if (!isValidIanaTimeZone(timeZoneId)) {
    throw new BookingFunctionError(
      'failed-precondition',
      'Tutor weekly availability has an invalid timezone.',
    );
  }
  if (tutorSchedules.some((item) => item.timeZoneId.trim() !== timeZoneId)) {
    throw new BookingFunctionError(
      'failed-precondition',
      'Tutor weekly availability must use one consistent timezone.',
    );
  }

  const endAt = new Date(startMs + sessionMinutes * ONE_MINUTE_MS);
  const localStart = getLocalDateTimeParts(startAt, timeZoneId);

  let matchesAvailability = false;
  for (const dayShift of [0, 1]) {
    const scheduleDate = addCalendarDays(
      localStart.year,
      localStart.month,
      localStart.day,
      -dayShift,
    );
    const dayOfWeek = getIsoWeekday(
      scheduleDate.year,
      scheduleDate.month,
      scheduleDate.day,
    );
    const slotMinute =
      dayShift * MINUTES_PER_DAY + localStart.hour * 60 + localStart.minute;

    const matchingSchedules = tutorSchedules.filter(
      (item) => item.dayOfWeek === dayOfWeek,
    );

    for (const schedule of matchingSchedules) {
      for (const interval of schedule.intervals) {
        if (
          slotMinute < interval.startMinute ||
          slotMinute + sessionMinutes > interval.endMinute ||
          (slotMinute - interval.startMinute) % sessionMinutes !== 0
        ) {
          continue;
        }

        const intervalEndUtc = resolveIntervalEndUtc(
          scheduleDate.year,
          scheduleDate.month,
          scheduleDate.day,
          interval.endMinute,
          timeZoneId,
        );
        if (endAt.getTime() <= intervalEndUtc.getTime()) {
          matchesAvailability = true;
          break;
        }
      }
      if (matchesAvailability) {
        break;
      }
    }
    if (matchesAvailability) {
      break;
    }
  }

  if (!matchesAvailability) {
    throw new BookingFunctionError(
      'failed-precondition',
      'Selected slot is not within the tutor availability schedule.',
    );
  }

  const overlapsTimeOff = timeOffs.some(
    (item) =>
      item.tutorId === tutorId &&
      startAt.getTime() < item.endAt.getTime() &&
      endAt.getTime() > item.startAt.getTime(),
  );
  if (overlapsTimeOff) {
    throw new BookingFunctionError(
      'failed-precondition',
      'Selected slot conflicts with tutor time off.',
    );
  }
}

export async function executeCreateBooking(
  store: TransactionalBookingStore,
  input: CreateBookingInput,
  clock: () => Date = () => new Date(),
): Promise<CreateBookingResponse> {
  const callerUid = input.callerUid?.trim() ?? '';
  if (!callerUid) {
    throw new BookingFunctionError(
      'unauthenticated',
      'Authentication is required to create a booking.',
    );
  }

  if (typeof input.tutorId !== 'string') {
    throw new BookingFunctionError('invalid-argument', 'Tutor ID is required.');
  }
  const tutorId = input.tutorId.trim();
  if (!tutorId || tutorId.includes('/')) {
    throw new BookingFunctionError('invalid-argument', 'Tutor ID is invalid.');
  }

  if (typeof input.startAtIso !== 'string' || !input.startAtIso.trim()) {
    throw new BookingFunctionError(
      'invalid-argument',
      'Slot startAtIso is required.',
    );
  }
  const startAt = new Date(input.startAtIso.trim());
  if (!Number.isFinite(startAt.getTime())) {
    throw new BookingFunctionError(
      'invalid-argument',
      'Slot startAtIso must be a valid ISO-8601 timestamp.',
    );
  }

  let requestedSubject: string | null = null;
  if (input.subject !== undefined && input.subject !== null) {
    if (typeof input.subject !== 'string') {
      throw new BookingFunctionError(
        'invalid-argument',
        'Subject must be a string.',
      );
    }
    const trimmedSubject = input.subject.trim();
    if (trimmedSubject.length > MAX_SUBJECT_LENGTH) {
      throw new BookingFunctionError(
        'invalid-argument',
        `Subject must be ${MAX_SUBJECT_LENGTH} characters or fewer.`,
      );
    }
    if (trimmedSubject) {
      requestedSubject = trimmedSubject;
    }
  }

  let resolvedNote: string | null = null;
  if (input.note !== undefined && input.note !== null) {
    if (typeof input.note !== 'string') {
      throw new BookingFunctionError(
        'invalid-argument',
        'Booking note must be a string.',
      );
    }
    const trimmedNote = input.note.trim();
    if (trimmedNote.length > MAX_NOTE_LENGTH) {
      throw new BookingFunctionError(
        'invalid-argument',
        `Booking note must be ${MAX_NOTE_LENGTH} characters or fewer.`,
      );
    }
    if (trimmedNote) {
      resolvedNote = trimmedNote;
    }
  }

  const bookingId = buildDeterministicBookingId(tutorId, startAt);

  return store.runTransaction(async (tx) => {
    const now = clock();

    const callerUser = await tx.getUser(callerUid);
    if (!callerUser || callerUser.role !== 'student') {
      throw new BookingFunctionError(
        'permission-denied',
        'Only authenticated students can create bookings.',
      );
    }

    // Read per-student guard first after auth so concurrent mutations for the
    // same student serialize/retry inside the Firestore transaction.
    const existingGuard = await tx.getStudentGuard(callerUid);
    const activeStudentBookings = await tx.getActiveStudentBookings(callerUid);

    const tutorProfile = await tx.getTutor(tutorId);
    if (!tutorProfile) {
      throw new BookingFunctionError('not-found', 'Tutor profile not found.');
    }
    if (tutorProfile.subjects.length === 0) {
      throw new BookingFunctionError(
        'failed-precondition',
        'Tutor has no active subjects.',
      );
    }
    if (
      !Number.isFinite(tutorProfile.hourlyRate) ||
      tutorProfile.hourlyRate < 0 ||
      !tutorProfile.currency.trim()
    ) {
      throw new BookingFunctionError(
        'failed-precondition',
        'Tutor pricing profile is incomplete.',
      );
    }

    const resolvedSubject = requestedSubject ?? tutorProfile.subjects[0];
    if (!tutorProfile.subjects.includes(resolvedSubject)) {
      throw new BookingFunctionError(
        'invalid-argument',
        'Selected subject is not offered by this tutor.',
      );
    }

    const tutorUser = await tx.getUser(tutorId);
    const schedules = await tx.getWeeklyAvailability(tutorId);
    const timeOffs = await tx.getTimeOffs(tutorId);
    const existingBooking = await tx.getBooking(bookingId);

    if (existingBooking != null && existingBooking.status !== 'cancelled') {
      throw new BookingFunctionError(
        'already-exists',
        'Just booked, pick another',
      );
    }

    validateSlotAvailability({
      tutorId,
      startAt,
      sessionMinutes: tutorProfile.sessionMinutes,
      now,
      schedules,
      timeOffs,
    });

    const endAt = new Date(
      startAt.getTime() + tutorProfile.sessionMinutes * ONE_MINUTE_MS,
    );

    const hasStudentOverlap = activeStudentBookings.some(
      (booking) =>
        booking.id !== bookingId &&
        booking.status === 'upcoming' &&
        startAt.getTime() < booking.endAt.getTime() &&
        endAt.getTime() > booking.startAt.getTime(),
    );
    if (hasStudentOverlap) {
      throw new BookingFunctionError(
        'failed-precondition',
        'You already have an overlapping session.',
      );
    }

    const upcomingBookingCount = activeStudentBookings.filter(
      (booking) =>
        booking.id !== bookingId &&
        booking.status === 'upcoming' &&
        booking.startAt.getTime() > now.getTime(),
    ).length;
    if (upcomingBookingCount >= 3) {
      throw new BookingFunctionError(
        'failed-precondition',
        'You can have at most three upcoming bookings.',
      );
    }

    const isRebook =
      existingBooking != null && existingBooking.status === 'cancelled';

    if (isRebook && existingBooking != null) {
      tx.archiveCancelledBooking(bookingId, existingBooking, now.getTime());
    }

    const tutorNameSnapshot = tutorUser?.name?.trim() || 'Unknown user';

    const bookingPayload: BookingRecordPayload = {
      id: bookingId,
      studentId: callerUid,
      tutorId,
      subject: resolvedSubject,
      startAt,
      endAt,
      sessionMinutes: tutorProfile.sessionMinutes,
      tutorNameSnapshot,
      hourlyRateSnapshot: tutorProfile.hourlyRate,
      currencySnapshot: tutorProfile.currency.trim(),
      status: 'upcoming',
      note: resolvedNote,
    };

    const action = isRebook ? 'rebooked' : 'created';
    const eventId = `bookingCreated_${bookingId}_${now.getTime() * 1000}_${randomUUID().slice(0, 8)}`;
    const eventPayload: BookingEventRecordPayload = {
      id: eventId,
      bookingId,
      actorId: callerUid,
      eventType: 'bookingCreated',
      lifecycleAction: action,
      rebooked: isRebook,
      occurredAt: now,
      reason: resolvedNote ?? action,
    };

    tx.setBooking(bookingId, bookingPayload);
    tx.createBookingEvent(eventId, eventPayload);
    tx.setStudentGuard(callerUid, {
      studentId: callerUid,
      version: (existingGuard?.version ?? 0) + 1,
      activeUpcomingCount: upcomingBookingCount + 1,
      lastMutationBookingId: bookingId,
    });

    return {
      booking: {
        id: bookingPayload.id,
        studentId: bookingPayload.studentId,
        tutorId: bookingPayload.tutorId,
        subject: bookingPayload.subject,
        startAt: bookingPayload.startAt.toISOString(),
        endAt: bookingPayload.endAt.toISOString(),
        sessionMinutes: bookingPayload.sessionMinutes,
        tutorNameSnapshot: bookingPayload.tutorNameSnapshot,
        hourlyRateSnapshot: bookingPayload.hourlyRateSnapshot,
        currencySnapshot: bookingPayload.currencySnapshot,
        status: bookingPayload.status,
        ...(bookingPayload.note != null ? { note: bookingPayload.note } : {}),
      },
      event: {
        id: eventPayload.id,
        bookingId: eventPayload.bookingId,
        actorId: eventPayload.actorId,
        eventType: eventPayload.eventType,
        lifecycleAction: eventPayload.lifecycleAction,
        rebooked: eventPayload.rebooked,
        occurredAt: eventPayload.occurredAt.toISOString(),
        reason: eventPayload.reason,
      },
      rebooked: isRebook,
    };
  });
}
