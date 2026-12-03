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

export interface CancelBookingInput {
  callerUid: string | undefined;
  bookingId: unknown;
  reason?: unknown;
}

export interface RescheduleBookingInput {
  callerUid: string | undefined;
  bookingId: unknown;
  replacementStartAtIso: unknown;
  note?: unknown;
}

export interface UpdateBookingOutcomeInput {
  callerUid: string | undefined;
  bookingId: unknown;
  outcome: unknown;
  reason?: unknown;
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
  status: 'upcoming' | 'cancelled' | 'completed' | 'noShow';
  note: string | null;
  cancellationReason?: string | null;
  cancelledBy?: string | null;
}

export interface BookingEventRecordPayload {
  id: string;
  bookingId: string;
  actorId: string;
  eventType:
    | 'bookingCreated'
    | 'bookingCancelled'
    | 'bookingRescheduled'
    | 'bookingCompleted'
    | 'bookingNoShow';
  lifecycleAction:
    | 'created'
    | 'rebooked'
    | 'cancelled'
    | 'rescheduled'
    | 'completed'
    | 'noShow';
  rebooked: boolean;
  occurredAt: Date;
  reason: string | null;
}

export interface SerializedBooking {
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
  status: 'upcoming' | 'cancelled' | 'completed' | 'noShow';
  note?: string;
  cancellationReason?: string;
  cancelledBy?: string;
}

export interface SerializedBookingEvent {
  id: string;
  bookingId: string;
  actorId: string;
  eventType:
    | 'bookingCreated'
    | 'bookingCancelled'
    | 'bookingRescheduled'
    | 'bookingCompleted'
    | 'bookingNoShow';
  lifecycleAction:
    | 'created'
    | 'rebooked'
    | 'cancelled'
    | 'rescheduled'
    | 'completed'
    | 'noShow';
  rebooked: boolean;
  occurredAt: string;
  reason: string | null;
}

export interface CreateBookingResponse {
  booking: SerializedBooking;
  event: SerializedBookingEvent;
  rebooked: boolean;
}

export interface CancelBookingResponse {
  booking: SerializedBooking;
  event: SerializedBookingEvent;
}

export interface RescheduleBookingResponse {
  booking: SerializedBooking;
  cancelledOriginalId: string;
  events: SerializedBookingEvent[];
}

export interface UpdateBookingOutcomeResponse {
  booking: SerializedBooking;
  event: SerializedBookingEvent;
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
const TWO_HOURS_MS = 2 * ONE_HOUR_MS;
const MINUTES_PER_DAY = 24 * 60;
const MAX_SUBJECT_LENGTH = 120;
const MAX_NOTE_LENGTH = 500;

function parseOptionalText(
  value: unknown,
  label: string,
  maxLength: number,
): string | null {
  if (value === undefined || value === null) {
    return null;
  }
  if (typeof value !== 'string') {
    throw new BookingFunctionError('invalid-argument', `${label} must be a string.`);
  }
  const trimmed = value.trim();
  if (trimmed.length > maxLength) {
    throw new BookingFunctionError(
      'invalid-argument',
      `${label} must be ${maxLength} characters or fewer.`,
    );
  }
  return trimmed || null;
}

function coerceStoredDate(value: unknown, fieldName: string): Date {
  if (value instanceof Date) {
    return value;
  }
  if (typeof value === 'string') {
    const parsed = new Date(value);
    if (Number.isFinite(parsed.getTime())) {
      return parsed;
    }
  }
  if (
    value != null &&
    typeof value === 'object' &&
    'toDate' in value &&
    typeof (value as { toDate: unknown }).toDate === 'function'
  ) {
    const date = (value as { toDate: () => Date }).toDate();
    if (Number.isFinite(date.getTime())) {
      return date;
    }
  }
  throw new BookingFunctionError(
    'failed-precondition',
    `Stored booking field ${fieldName} is invalid.`,
  );
}

function serializeBooking(booking: BookingRecordPayload): SerializedBooking {
  return {
    id: booking.id,
    studentId: booking.studentId,
    tutorId: booking.tutorId,
    subject: booking.subject,
    startAt: booking.startAt.toISOString(),
    endAt: booking.endAt.toISOString(),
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
  };
}

function serializeBookingEvent(
  event: BookingEventRecordPayload,
): SerializedBookingEvent {
  return {
    id: event.id,
    bookingId: event.bookingId,
    actorId: event.actorId,
    eventType: event.eventType,
    lifecycleAction: event.lifecycleAction,
    rebooked: event.rebooked,
    occurredAt: event.occurredAt.toISOString(),
    reason: event.reason,
  };
}

function checkStudentBookingConstraints(params: {
  activeStudentBookings: ActiveStudentBookingRecord[];
  startAt: Date;
  endAt: Date;
  now: Date;
  excludedIds: Set<string>;
}): number {
  const { activeStudentBookings, startAt, endAt, now, excludedIds } = params;

  const hasOverlap = activeStudentBookings.some(
    (booking) =>
      !excludedIds.has(booking.id) &&
      booking.status === 'upcoming' &&
      startAt.getTime() < booking.endAt.getTime() &&
      endAt.getTime() > booking.startAt.getTime(),
  );
  if (hasOverlap) {
    throw new BookingFunctionError(
      'failed-precondition',
      'You already have an overlapping session.',
    );
  }

  const upcomingCount = activeStudentBookings.filter(
    (booking) =>
      !excludedIds.has(booking.id) &&
      booking.status === 'upcoming' &&
      booking.startAt.getTime() > now.getTime(),
  ).length;
  if (upcomingCount >= 3) {
    throw new BookingFunctionError(
      'failed-precondition',
      'You can have at most three upcoming bookings.',
    );
  }
  return upcomingCount;
}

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

    const upcomingBookingCount = checkStudentBookingConstraints({
      activeStudentBookings,
      startAt,
      endAt,
      now,
      excludedIds: new Set([bookingId]),
    });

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
      booking: serializeBooking(bookingPayload),
      event: serializeBookingEvent(eventPayload),
      rebooked: isRebook,
    };
  });
}

export async function executeCancelBooking(
  store: TransactionalBookingStore,
  input: CancelBookingInput,
  clock: () => Date = () => new Date(),
): Promise<CancelBookingResponse> {
  const callerUid = input.callerUid?.trim() ?? '';
  if (!callerUid) {
    throw new BookingFunctionError(
      'unauthenticated',
      'Authentication is required to cancel a booking.',
    );
  }

  if (typeof input.bookingId !== 'string' || !input.bookingId.trim()) {
    throw new BookingFunctionError(
      'invalid-argument',
      'Booking ID is required.',
    );
  }
  const bookingId = input.bookingId.trim();
  const resolvedReason = parseOptionalText(
    input.reason,
    'Cancellation reason',
    MAX_NOTE_LENGTH,
  );

  return store.runTransaction(async (tx) => {
    const now = clock();

    const callerUser = await tx.getUser(callerUid);
    if (!callerUser) {
      throw new BookingFunctionError(
        'permission-denied',
        'You are not authorized to cancel this booking.',
      );
    }

    const existing = await tx.getBooking(bookingId);
    if (!existing) {
      throw new BookingFunctionError('not-found', 'Booking not found.');
    }

    const studentId =
      typeof existing.studentId === 'string' ? existing.studentId : '';
    const tutorId =
      typeof existing.tutorId === 'string' ? existing.tutorId : '';
    const isStudentOwner =
      callerUser.role === 'student' && studentId === callerUid;
    const isTutorOwner = callerUser.role === 'tutor' && tutorId === callerUid;

    if (!isStudentOwner && !isTutorOwner) {
      throw new BookingFunctionError(
        'permission-denied',
        'You are not authorized to cancel this booking.',
      );
    }

    if (existing.status !== 'upcoming') {
      throw new BookingFunctionError(
        'failed-precondition',
        'Only upcoming bookings can be cancelled.',
      );
    }

    const startAt = coerceStoredDate(existing.startAt, 'startAt');
    const endAt = coerceStoredDate(existing.endAt, 'endAt');

    if (isStudentOwner && startAt.getTime() - now.getTime() < TWO_HOURS_MS) {
      throw new BookingFunctionError(
        'failed-precondition',
        'Student cancellation requires at least two hours notice.',
      );
    }

    if (isTutorOwner && !resolvedReason) {
      throw new BookingFunctionError(
        'invalid-argument',
        'A reason is required for tutor cancellation.',
      );
    }

    const existingGuard = await tx.getStudentGuard(studentId);
    const activeStudentBookings = await tx.getActiveStudentBookings(studentId);

    const remainingUpcoming = activeStudentBookings.filter(
      (item) =>
        item.id !== bookingId &&
        item.status === 'upcoming' &&
        item.startAt.getTime() > now.getTime(),
    ).length;

    const cancelledPayload: BookingRecordPayload = {
      id: bookingId,
      studentId,
      tutorId,
      subject:
        typeof existing.subject === 'string' ? existing.subject : 'Session',
      startAt,
      endAt,
      sessionMinutes:
        typeof existing.sessionMinutes === 'number'
          ? existing.sessionMinutes
          : 60,
      tutorNameSnapshot:
        typeof existing.tutorNameSnapshot === 'string' &&
        existing.tutorNameSnapshot.trim()
          ? existing.tutorNameSnapshot.trim()
          : 'Unknown user',
      hourlyRateSnapshot:
        typeof existing.hourlyRateSnapshot === 'number'
          ? existing.hourlyRateSnapshot
          : 0,
      currencySnapshot:
        typeof existing.currencySnapshot === 'string'
          ? existing.currencySnapshot
          : 'BDT',
      status: 'cancelled',
      note: typeof existing.note === 'string' ? existing.note : null,
      cancellationReason: resolvedReason,
      cancelledBy: callerUid,
    };

    const eventId = `bookingCancelled_${bookingId}_${now.getTime() * 1000}_${randomUUID().slice(0, 8)}`;
    const eventPayload: BookingEventRecordPayload = {
      id: eventId,
      bookingId,
      actorId: callerUid,
      eventType: 'bookingCancelled',
      lifecycleAction: 'cancelled',
      rebooked: false,
      occurredAt: now,
      reason: resolvedReason,
    };

    tx.setBooking(bookingId, cancelledPayload);
    tx.createBookingEvent(eventId, eventPayload);
    tx.setStudentGuard(studentId, {
      studentId,
      version: (existingGuard?.version ?? 0) + 1,
      activeUpcomingCount: remainingUpcoming,
      lastMutationBookingId: bookingId,
    });

    return {
      booking: serializeBooking(cancelledPayload),
      event: serializeBookingEvent(eventPayload),
    };
  });
}

export async function executeRescheduleBooking(
  store: TransactionalBookingStore,
  input: RescheduleBookingInput,
  clock: () => Date = () => new Date(),
): Promise<RescheduleBookingResponse> {
  const callerUid = input.callerUid?.trim() ?? '';
  if (!callerUid) {
    throw new BookingFunctionError(
      'unauthenticated',
      'Authentication is required to reschedule a booking.',
    );
  }

  if (typeof input.bookingId !== 'string' || !input.bookingId.trim()) {
    throw new BookingFunctionError(
      'invalid-argument',
      'Booking ID is required.',
    );
  }
  const originalBookingId = input.bookingId.trim();

  if (
    typeof input.replacementStartAtIso !== 'string' ||
    !input.replacementStartAtIso.trim()
  ) {
    throw new BookingFunctionError(
      'invalid-argument',
      'Replacement slot startAtIso is required.',
    );
  }
  const replacementStartAt = new Date(input.replacementStartAtIso.trim());
  if (!Number.isFinite(replacementStartAt.getTime())) {
    throw new BookingFunctionError(
      'invalid-argument',
      'Replacement slot startAtIso must be a valid ISO-8601 timestamp.',
    );
  }

  const resolvedNote = parseOptionalText(
    input.note,
    'Booking note',
    MAX_NOTE_LENGTH,
  );

  return store.runTransaction(async (tx) => {
    const now = clock();

    const callerUser = await tx.getUser(callerUid);
    if (!callerUser || callerUser.role !== 'student') {
      throw new BookingFunctionError(
        'permission-denied',
        'Only authenticated students can reschedule bookings.',
      );
    }

    const original = await tx.getBooking(originalBookingId);
    if (!original) {
      throw new BookingFunctionError(
        'not-found',
        'Original booking not found.',
      );
    }

    const studentId =
      typeof original.studentId === 'string' ? original.studentId : '';
    const tutorId =
      typeof original.tutorId === 'string' ? original.tutorId : '';
    if (studentId !== callerUid) {
      throw new BookingFunctionError(
        'permission-denied',
        'You are not authorized to reschedule this booking.',
      );
    }
    if (original.status !== 'upcoming') {
      throw new BookingFunctionError(
        'failed-precondition',
        'An upcoming booking for this student is required.',
      );
    }

    const replacementBookingId = buildDeterministicBookingId(
      tutorId,
      replacementStartAt,
    );
    if (replacementBookingId === originalBookingId) {
      throw new BookingFunctionError(
        'invalid-argument',
        'Choose a different replacement slot.',
      );
    }

    const existingGuard = await tx.getStudentGuard(callerUid);
    const activeStudentBookings = await tx.getActiveStudentBookings(callerUid);
    const tutorProfile = await tx.getTutor(tutorId);
    if (!tutorProfile) {
      throw new BookingFunctionError('not-found', 'Tutor profile not found.');
    }

    const tutorUser = await tx.getUser(tutorId);
    const schedules = await tx.getWeeklyAvailability(tutorId);
    const timeOffs = await tx.getTimeOffs(tutorId);
    const existingReplacement = await tx.getBooking(replacementBookingId);

    if (
      existingReplacement != null &&
      existingReplacement.status !== 'cancelled'
    ) {
      throw new BookingFunctionError(
        'already-exists',
        'Just booked, pick another',
      );
    }

    validateSlotAvailability({
      tutorId,
      startAt: replacementStartAt,
      sessionMinutes: tutorProfile.sessionMinutes,
      now,
      schedules,
      timeOffs,
    });

    const replacementEndAt = new Date(
      replacementStartAt.getTime() +
        tutorProfile.sessionMinutes * ONE_MINUTE_MS,
    );

    const upcomingCountExcludingOriginal = checkStudentBookingConstraints({
      activeStudentBookings,
      startAt: replacementStartAt,
      endAt: replacementEndAt,
      now,
      excludedIds: new Set([originalBookingId, replacementBookingId]),
    });

    const originalStartAt = coerceStoredDate(original.startAt, 'startAt');
    const originalEndAt = coerceStoredDate(original.endAt, 'endAt');
    const originalNote =
      typeof original.note === 'string' ? original.note : null;

    const cancelledOriginalPayload: BookingRecordPayload = {
      id: originalBookingId,
      studentId: callerUid,
      tutorId,
      subject:
        typeof original.subject === 'string'
          ? original.subject
          : (tutorProfile.subjects[0] ?? 'Session'),
      startAt: originalStartAt,
      endAt: originalEndAt,
      sessionMinutes:
        typeof original.sessionMinutes === 'number'
          ? original.sessionMinutes
          : tutorProfile.sessionMinutes,
      tutorNameSnapshot:
        typeof original.tutorNameSnapshot === 'string' &&
        original.tutorNameSnapshot.trim()
          ? original.tutorNameSnapshot.trim()
          : tutorUser?.name?.trim() || 'Unknown user',
      hourlyRateSnapshot:
        typeof original.hourlyRateSnapshot === 'number'
          ? original.hourlyRateSnapshot
          : tutorProfile.hourlyRate,
      currencySnapshot:
        typeof original.currencySnapshot === 'string'
          ? original.currencySnapshot
          : tutorProfile.currency.trim(),
      status: 'cancelled',
      note: originalNote,
      cancellationReason: `Rescheduled to ${replacementBookingId}`,
      cancelledBy: callerUid,
    };

    const isRebook =
      existingReplacement != null && existingReplacement.status === 'cancelled';
    if (isRebook && existingReplacement != null) {
      tx.archiveCancelledBooking(
        replacementBookingId,
        existingReplacement,
        now.getTime(),
      );
    }

    const replacementPayload: BookingRecordPayload = {
      id: replacementBookingId,
      studentId: callerUid,
      tutorId,
      subject: cancelledOriginalPayload.subject,
      startAt: replacementStartAt,
      endAt: replacementEndAt,
      sessionMinutes: tutorProfile.sessionMinutes,
      tutorNameSnapshot:
        tutorUser?.name?.trim() || cancelledOriginalPayload.tutorNameSnapshot,
      hourlyRateSnapshot: cancelledOriginalPayload.hourlyRateSnapshot,
      currencySnapshot: cancelledOriginalPayload.currencySnapshot,
      status: 'upcoming',
      note: resolvedNote ?? originalNote,
    };

    const suffix = randomUUID().slice(0, 8);
    const rescheduleEventId = `bookingRescheduled_${originalBookingId}_${now.getTime() * 1000}_${suffix}`;
    const rescheduleEventPayload: BookingEventRecordPayload = {
      id: rescheduleEventId,
      bookingId: originalBookingId,
      actorId: callerUid,
      eventType: 'bookingRescheduled',
      lifecycleAction: 'rescheduled',
      rebooked: false,
      occurredAt: now,
      reason: `Rescheduled to ${replacementBookingId}`,
    };

    const createdEventId = `bookingCreated_${replacementBookingId}_${now.getTime() * 1000}_${suffix}`;
    const createdEventPayload: BookingEventRecordPayload = {
      id: createdEventId,
      bookingId: replacementBookingId,
      actorId: callerUid,
      eventType: 'bookingCreated',
      lifecycleAction: isRebook ? 'rebooked' : 'created',
      rebooked: isRebook,
      occurredAt: now,
      reason: `Rescheduled from ${originalBookingId}`,
    };

    tx.setBooking(originalBookingId, cancelledOriginalPayload);
    tx.setBooking(replacementBookingId, replacementPayload);
    tx.createBookingEvent(rescheduleEventId, rescheduleEventPayload);
    tx.createBookingEvent(createdEventId, createdEventPayload);
    tx.setStudentGuard(callerUid, {
      studentId: callerUid,
      version: (existingGuard?.version ?? 0) + 1,
      activeUpcomingCount: upcomingCountExcludingOriginal + 1,
      lastMutationBookingId: replacementBookingId,
    });

    return {
      booking: serializeBooking(replacementPayload),
      cancelledOriginalId: originalBookingId,
      events: [
        serializeBookingEvent(rescheduleEventPayload),
        serializeBookingEvent(createdEventPayload),
      ],
    };
  });
}

export async function executeUpdateBookingOutcome(
  store: TransactionalBookingStore,
  input: UpdateBookingOutcomeInput,
  clock: () => Date = () => new Date(),
): Promise<UpdateBookingOutcomeResponse> {
  const callerUid = input.callerUid?.trim() ?? '';
  if (!callerUid) {
    throw new BookingFunctionError(
      'unauthenticated',
      'Authentication is required to update a booking outcome.',
    );
  }

  if (typeof input.bookingId !== 'string' || !input.bookingId.trim()) {
    throw new BookingFunctionError(
      'invalid-argument',
      'Booking ID is required.',
    );
  }
  const bookingId = input.bookingId.trim();

  if (input.outcome !== 'completed' && input.outcome !== 'noShow') {
    throw new BookingFunctionError(
      'invalid-argument',
      'Outcome must be completed or noShow.',
    );
  }
  const outcome = input.outcome;
  const resolvedReason = parseOptionalText(
    input.reason,
    'Outcome reason',
    MAX_NOTE_LENGTH,
  );
  if (outcome === 'noShow' && !resolvedReason) {
    throw new BookingFunctionError(
      'invalid-argument',
      'A reason is required for no-show.',
    );
  }

  return store.runTransaction(async (tx) => {
    const now = clock();

    const callerUser = await tx.getUser(callerUid);
    if (!callerUser || callerUser.role !== 'tutor') {
      throw new BookingFunctionError(
        'permission-denied',
        'Only authenticated tutors can finalize sessions.',
      );
    }

    const existing = await tx.getBooking(bookingId);
    if (!existing) {
      throw new BookingFunctionError('not-found', 'Booking not found.');
    }

    const studentId =
      typeof existing.studentId === 'string' ? existing.studentId : '';
    const tutorId =
      typeof existing.tutorId === 'string' ? existing.tutorId : '';
    if (tutorId !== callerUid) {
      throw new BookingFunctionError(
        'permission-denied',
        'Booking was not found for this tutor.',
      );
    }

    if (existing.status !== 'upcoming') {
      throw new BookingFunctionError(
        'failed-precondition',
        'Only upcoming bookings can be updated.',
      );
    }

    const startAt = coerceStoredDate(existing.startAt, 'startAt');
    const endAt = coerceStoredDate(existing.endAt, 'endAt');
    if (endAt.getTime() > now.getTime()) {
      throw new BookingFunctionError(
        'failed-precondition',
        'A session can only be finalized after it ends.',
      );
    }

    const existingGuard = await tx.getStudentGuard(studentId);
    const activeStudentBookings = await tx.getActiveStudentBookings(studentId);
    const remainingUpcoming = activeStudentBookings.filter(
      (item) =>
        item.id !== bookingId &&
        item.status === 'upcoming' &&
        item.startAt.getTime() > now.getTime(),
    ).length;

    const updatedPayload: BookingRecordPayload = {
      id: bookingId,
      studentId,
      tutorId,
      subject:
        typeof existing.subject === 'string' ? existing.subject : 'Session',
      startAt,
      endAt,
      sessionMinutes:
        typeof existing.sessionMinutes === 'number'
          ? existing.sessionMinutes
          : 60,
      tutorNameSnapshot:
        typeof existing.tutorNameSnapshot === 'string' &&
        existing.tutorNameSnapshot.trim()
          ? existing.tutorNameSnapshot.trim()
          : 'Unknown user',
      hourlyRateSnapshot:
        typeof existing.hourlyRateSnapshot === 'number'
          ? existing.hourlyRateSnapshot
          : 0,
      currencySnapshot:
        typeof existing.currencySnapshot === 'string'
          ? existing.currencySnapshot
          : 'BDT',
      status: outcome,
      note: typeof existing.note === 'string' ? existing.note : null,
    };

    const eventType =
      outcome === 'completed' ? 'bookingCompleted' : 'bookingNoShow';
    const eventId = `${eventType}_${bookingId}_${now.getTime() * 1000}_${randomUUID().slice(0, 8)}`;
    const eventPayload: BookingEventRecordPayload = {
      id: eventId,
      bookingId,
      actorId: callerUid,
      eventType,
      lifecycleAction: outcome,
      rebooked: false,
      occurredAt: now,
      reason: resolvedReason,
    };

    tx.setBooking(bookingId, updatedPayload);
    tx.createBookingEvent(eventId, eventPayload);
    tx.setStudentGuard(studentId, {
      studentId,
      version: (existingGuard?.version ?? 0) + 1,
      activeUpcomingCount: remainingUpcoming,
      lastMutationBookingId: bookingId,
    });

    return {
      booking: serializeBooking(updatedPayload),
      event: serializeBookingEvent(eventPayload),
    };
  });
}
