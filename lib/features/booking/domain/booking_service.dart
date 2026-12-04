import '../../../core/domain/booking.dart';
import '../../../core/domain/booking_event.dart';
import '../../../core/domain/booking_event_type.dart';
import '../../../core/domain/booking_status.dart';
import '../../../core/domain/repositories/availability_repository.dart';
import '../../../core/domain/repositories/booking_repository.dart';
import '../../../core/domain/repositories/tutor_repository.dart';
import '../../../core/domain/tutor_profile.dart';
import '../data/slot_generation_service.dart';
import 'trusted_booking_gateway.dart';

typedef TutorNameLookup = Future<String?> Function(String tutorId);

class BookingService {
  BookingService({
    required BookingRepository bookingRepository,
    required AvailabilityRepository availabilityRepository,
    required TutorRepository tutorRepository,
    required Map<String, String> tutorNames,
    this.tutorNameLookup,
    this.trustedGateway,
    SlotGenerationService? slotGenerationService,
    DateTime Function()? clock,
  }) : _bookings = bookingRepository,
       _availability = availabilityRepository,
       _tutors = tutorRepository,
       _tutorNames = Map.unmodifiable(tutorNames),
       _slots = slotGenerationService ?? SlotGenerationService(),
       _clock = clock ?? DateTime.now;

  final BookingRepository _bookings;
  final AvailabilityRepository _availability;
  final TutorRepository _tutors;
  final Map<String, String> _tutorNames;
  final TutorNameLookup? tutorNameLookup;
  final TrustedBookingGateway? trustedGateway;
  final SlotGenerationService _slots;
  final DateTime Function() _clock;

  Future<void> _queue = Future<void>.value();
  int _eventSequence = 0;

  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  String _eventId(String bookingId, DateTime now) {
    _eventSequence++;
    return '${bookingId}_event_${now.microsecondsSinceEpoch}_$_eventSequence';
  }

  BookingEvent _event({
    required String bookingId,
    required String actorId,
    required BookingEventType type,
    required DateTime now,
    String? reason,
  }) {
    return BookingEvent(
      id: _eventId(bookingId, now),
      bookingId: bookingId,
      actorId: actorId,
      eventType: type,
      occurredAt: now.toUtc(),
      reason: reason,
    );
  }

  Future<TutorProfile> _loadTutor(String tutorId) async {
    final profile = await _tutors.getTutorById(tutorId);
    if (profile == null) {
      throw StateError('Tutor profile was not found.');
    }
    if (profile.sessionMinutes != 30 && profile.sessionMinutes != 60) {
      throw StateError('Tutor session duration must be 30 or 60 minutes.');
    }
    if (profile.subjects.isEmpty) {
      throw StateError('Tutor must have at least one subject.');
    }
    return profile;
  }

  Future<void> _validateSlot({
    required String tutorId,
    required TutorProfile profile,
    required DateTime startAt,
    required DateTime now,
    required String? excludedBookingId,
    required String studentId,
  }) async {
    final start = startAt.toUtc();
    if (start.isBefore(now.toUtc().add(const Duration(hours: 1)))) {
      throw StateError('Bookings must start at least one hour from now.');
    }

    final weekly = await _availability.getWeeklyAvailability(tutorId);
    final timeOffs = await _availability.getTimeOffs(tutorId);
    final slots = _slots.generateSlots(
      tutorId: tutorId,
      weeklyAvailability: weekly,
      timeOffs: timeOffs,
      sessionMinutes: profile.sessionMinutes,
      now: now,
      days: 14,
    );

    final matchingSlot = slots.where(
      (slot) => slot.startsAt.toUtc().isAtSameMomentAs(start),
    );
    if (matchingSlot.isEmpty) {
      throw StateError('The selected slot is no longer available.');
    }

    final end = matchingSlot.first.endsAt.toUtc();
    final studentBookings = await _bookings.getBookingsForStudent(studentId);
    final tutorBookings = _bookings is BookedSlotReadRepository
        ? await (_bookings as BookedSlotReadRepository).getBookedSlotsForTutor(
            tutorId,
          )
        : await _bookings.getBookingsForTutor(tutorId);

    bool overlaps(Booking booking) {
      if (booking.id == excludedBookingId ||
          booking.status != BookingStatus.upcoming) {
        return false;
      }
      return start.isBefore(booking.endAt.toUtc()) &&
          end.isAfter(booking.startAt.toUtc());
    }

    if (studentBookings.any(overlaps)) {
      throw StateError('You already have an overlapping session.');
    }
    if (tutorBookings.any(overlaps)) {
      throw StateError('This tutor slot has already been booked.');
    }

    final upcomingCount = studentBookings.where((booking) {
      return booking.id != excludedBookingId &&
          booking.status == BookingStatus.upcoming &&
          booking.startAt.toUtc().isAfter(now.toUtc());
    }).length;

    if (upcomingCount >= 3) {
      throw StateError('You can have at most three upcoming bookings.');
    }
  }

  Future<Booking> createBooking({
    required String studentId,
    required String tutorId,
    required DateTime startAt,
    String? subject,
    String? note,
  }) {
    return _serialized(() async {
      if (studentId.trim().isEmpty) {
        throw StateError('A student must be signed in to book.');
      }
      final gateway = trustedGateway;
      if (gateway != null) {
        return gateway.createBooking(
          studentId: studentId.trim(),
          tutorId: tutorId.trim(),
          startAt: startAt.toUtc(),
          subject: subject,
          note: note,
        );
      }

      final now = _clock();
      final profile = await _loadTutor(tutorId);
      await _validateSlot(
        tutorId: tutorId,
        profile: profile,
        startAt: startAt,
        now: now,
        excludedBookingId: null,
        studentId: studentId,
      );

      final start = startAt.toUtc();
      final id = '${tutorId}_${start.microsecondsSinceEpoch}';
      final existing = _bookings is BookedSlotReadRepository
          ? await (_bookings as BookedSlotReadRepository).getBookedSlotById(id)
          : await _bookings.getBookingById(id);
      if (existing != null && existing.status != BookingStatus.cancelled) {
        throw BookingConflictException();
      }

      final rawTutorName =
          _tutorNames[tutorId] ?? await tutorNameLookup?.call(tutorId);
      final tutorName = rawTutorName?.trim();
      if (tutorName == null || tutorName.isEmpty) {
        throw StateError('Tutor name is unavailable.');
      }

      final resolvedSubject =
          (subject != null && subject.trim().isNotEmpty)
          ? subject.trim()
          : profile.subjects.first;

      final trimmedNote = note?.trim();
      final booking = Booking(
        id: id,
        studentId: studentId,
        tutorId: tutorId,
        subject: resolvedSubject,
        startAt: start,
        endAt: start.add(Duration(minutes: profile.sessionMinutes)),
        sessionMinutes: profile.sessionMinutes,
        tutorNameSnapshot: tutorName,
        hourlyRateSnapshot: profile.hourlyRate,
        currencySnapshot: profile.currency,
        status: BookingStatus.upcoming,
        note: trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
      );

      await _bookings.saveChanges(
        bookings: [booking],
        events: [
          _event(
            bookingId: id,
            actorId: studentId,
            type: BookingEventType.bookingCreated,
            now: now,
          ),
        ],
      );
      return booking;
    });
  }

  Future<void> cancelByStudent({
    required String bookingId,
    required String studentId,
    String? reason,
  }) {
    return _serialized(() async {
      if (studentId.trim().isEmpty) {
        throw StateError('A student must be signed in to cancel.');
      }
      final gateway = trustedGateway;
      if (gateway != null) {
        await gateway.cancelBooking(bookingId: bookingId, reason: reason);
        return;
      }

      final booking = await _bookings.getBookingById(bookingId);
      if (booking == null || booking.studentId != studentId) {
        throw StateError('Booking was not found for this student.');
      }
      if (booking.status != BookingStatus.upcoming) {
        throw StateError('Only upcoming bookings can be cancelled.');
      }

      final now = _clock();
      if (booking.startAt.toUtc().difference(now.toUtc()) <
          const Duration(hours: 2)) {
        throw StateError(
          'Student cancellation requires at least two hours notice.',
        );
      }

      await _cancel(
        booking: booking,
        actorId: studentId,
        now: now,
        reason: reason,
      );
    });
  }

  Future<void> cancelByTutor({
    required String bookingId,
    required String tutorId,
    required String reason,
  }) {
    return _serialized(() async {
      if (tutorId.trim().isEmpty) {
        throw StateError('A tutor must be signed in to cancel.');
      }
      if (reason.trim().isEmpty) {
        throw StateError('A reason is required for tutor cancellation.');
      }
      final gateway = trustedGateway;
      if (gateway != null) {
        await gateway.cancelBooking(
          bookingId: bookingId,
          reason: reason.trim(),
        );
        return;
      }

      final booking = await _bookings.getBookingById(bookingId);
      if (booking == null || booking.tutorId != tutorId) {
        throw StateError('Booking was not found for this tutor.');
      }
      if (booking.status != BookingStatus.upcoming) {
        throw StateError('Only upcoming bookings can be cancelled.');
      }

      await _cancel(
        booking: booking,
        actorId: tutorId,
        now: _clock(),
        reason: reason.trim(),
      );
    });
  }

  Future<void> _cancel({
    required Booking booking,
    required String actorId,
    required DateTime now,
    String? reason,
  }) async {
    await _bookings.saveChanges(
      bookings: [booking.copyWith(status: BookingStatus.cancelled)],
      events: [
        _event(
          bookingId: booking.id,
          actorId: actorId,
          type: BookingEventType.bookingCancelled,
          now: now,
          reason: reason,
        ),
      ],
    );
  }

  Future<Booking> reschedule({
    required String bookingId,
    required String studentId,
    required DateTime replacementStartAt,
  }) {
    return _serialized(() async {
      if (studentId.trim().isEmpty) {
        throw StateError('A student must be signed in to reschedule.');
      }
      final gateway = trustedGateway;
      if (gateway != null) {
        final existing = await _bookings.getBookingById(bookingId);
        return gateway.rescheduleBooking(
          bookingId: bookingId,
          replacementStartAt: replacementStartAt.toUtc(),
          note: existing?.note,
        );
      }

      final original = await _bookings.getBookingById(bookingId);
      if (original == null ||
          original.studentId != studentId ||
          original.status != BookingStatus.upcoming) {
        throw StateError('An upcoming booking for this student is required.');
      }

      final now = _clock();
      final profile = await _loadTutor(original.tutorId);
      await _validateSlot(
        tutorId: original.tutorId,
        profile: profile,
        startAt: replacementStartAt,
        now: now,
        excludedBookingId: original.id,
        studentId: studentId,
      );

      final start = replacementStartAt.toUtc();
      final newId = '${original.tutorId}_${start.microsecondsSinceEpoch}';
      if (newId == original.id) {
        throw StateError('Choose a different replacement slot.');
      }

      final existing = _bookings is BookedSlotReadRepository
          ? await (_bookings as BookedSlotReadRepository).getBookedSlotById(
              newId,
            )
          : await _bookings.getBookingById(newId);
      if (existing != null && existing.status != BookingStatus.cancelled) {
        throw StateError('The replacement slot is already booked.');
      }

      final replacement = Booking(
        id: newId,
        studentId: original.studentId,
        tutorId: original.tutorId,
        subject: original.subject,
        startAt: start,
        endAt: start.add(Duration(minutes: profile.sessionMinutes)),
        sessionMinutes: profile.sessionMinutes,
        tutorNameSnapshot: original.tutorNameSnapshot,
        hourlyRateSnapshot: original.hourlyRateSnapshot,
        currencySnapshot: original.currencySnapshot,
        status: BookingStatus.upcoming,
        note: original.note,
      );

      await _bookings.saveChanges(
        bookings: [
          original.copyWith(status: BookingStatus.cancelled),
          replacement,
        ],
        events: [
          _event(
            bookingId: original.id,
            actorId: studentId,
            type: BookingEventType.bookingRescheduled,
            now: now,
            reason: 'Rescheduled to $newId',
          ),
          _event(
            bookingId: newId,
            actorId: studentId,
            type: BookingEventType.bookingCreated,
            now: now,
            reason: 'Rescheduled from ${original.id}',
          ),
        ],
      );
      return replacement;
    });
  }

  Future<void> markCompleted({
    required String bookingId,
    required String tutorId,
  }) {
    return _markOutcome(
      bookingId: bookingId,
      tutorId: tutorId,
      status: BookingStatus.completed,
      eventType: BookingEventType.bookingCompleted,
    );
  }

  Future<void> markNoShow({
    required String bookingId,
    required String tutorId,
    required String reason,
  }) {
    if (reason.trim().isEmpty) {
      return Future.error(StateError('A reason is required for no-show.'));
    }
    return _markOutcome(
      bookingId: bookingId,
      tutorId: tutorId,
      status: BookingStatus.noShow,
      eventType: BookingEventType.bookingNoShow,
      reason: reason.trim(),
    );
  }

  Future<void> _markOutcome({
    required String bookingId,
    required String tutorId,
    required BookingStatus status,
    required BookingEventType eventType,
    String? reason,
  }) {
    return _serialized(() async {
      if (tutorId.trim().isEmpty) {
        throw StateError('A tutor must be signed in to update a booking.');
      }
      final gateway = trustedGateway;
      if (gateway != null) {
        await gateway.finalizeBookingOutcome(
          bookingId: bookingId,
          status: status,
          reason: reason,
        );
        return;
      }

      final booking = await _bookings.getBookingById(bookingId);
      if (booking == null || booking.tutorId != tutorId) {
        throw StateError('Booking was not found for this tutor.');
      }
      if (booking.status != BookingStatus.upcoming) {
        throw StateError('Only upcoming bookings can be updated.');
      }

      final now = _clock();
      if (booking.endAt.toUtc().isAfter(now.toUtc())) {
        throw StateError('A session can only be finalized after it ends.');
      }

      await _bookings.saveChanges(
        bookings: [booking.copyWith(status: status)],
        events: [
          _event(
            bookingId: booking.id,
            actorId: tutorId,
            type: eventType,
            now: now,
            reason: reason,
          ),
        ],
      );
    });
  }
}
