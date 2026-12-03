import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/core/providers/booking_scope.dart';
import 'package:tutortime/core/providers/slot_scope.dart';
import 'package:tutortime/features/booking/data/slot_generation_service.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';
import 'package:tutortime/features/booking/domain/trusted_booking_gateway.dart';
import 'package:tutortime/features/booking/slot_provider.dart';
import 'package:tutortime/features/booking/presentation/screens/booking_screen.dart';
import 'package:tutortime/features/tutor_discovery/domain/tutor.dart';

class _ConflictGateway implements TrustedBookingGateway {
  _ConflictGateway({required this.onAttempt});

  final Future<void> Function(DateTime startAt) onAttempt;

  @override
  Future<Booking> createBooking({
    required String studentId,
    required String tutorId,
    required DateTime startAt,
    String? subject,
    String? note,
  }) async {
    await onAttempt(startAt);
    throw BookingConflictException();
  }

  @override
  Future<Booking> cancelBooking({required String bookingId, String? reason}) {
    throw UnimplementedError();
  }

  @override
  Future<Booking> rescheduleBooking({
    required String bookingId,
    required DateTime replacementStartAt,
    String? note,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Booking> finalizeBookingOutcome({
    required String bookingId,
    required BookingStatus status,
    String? reason,
  }) {
    throw UnimplementedError();
  }
}

void main() {
  const tutor = Tutor(
    id: 'test-tutor',
    name: 'Test Tutor',
    subjects: ['Mathematics', 'Physics'],
    biography: 'A test tutor biography.',
    sessionMinutes: 60,
    hourlyNote: 'Contact to discuss arrangements.',
  );

  late InMemoryBookingRepository bookingRepository;
  late BookingProvider bookingProvider;

  Future<Widget> createTestWidget() async {
    final availabilityRepository = InMemoryAvailabilityRepository(
      initialWeeklyAvailability: List.generate(
        7,
        (index) => WeeklyAvailability(
          tutorId: tutor.id,
          dayOfWeek: index + 1,
          intervals: const [
            AvailabilityInterval(startMinute: 540, endMinute: 720),
          ],
          timeZoneId: 'Asia/Dhaka',
        ),
      ),
    );

    final tutorRepository = InMemoryTutorRepository();
    await tutorRepository.saveTutorProfile(
      const TutorProfile(
        userId: 'test-tutor',
        subjects: ['Mathematics', 'Physics'],
        biography: 'A test tutor biography.',
        sessionMinutes: 60,
        hourlyRate: 800,
        currency: 'BDT',
      ),
    );

    final studentRepository = InMemoryStudentRepository();
    final authProvider = AuthProvider(
      authRepository: InMemoryAuthRepository(),
      studentRepository: studentRepository,
      tutorRepository: tutorRepository,
    );
    final registered = await authProvider.register(
      name: 'Test Student',
      email: 'student@example.com',
      password: 'password123',
      role: 'student',
    );
    if (!registered) {
      throw StateError('Could not register the test student.');
    }

    bookingRepository = InMemoryBookingRepository();
    final bookingService = BookingService(
      bookingRepository: bookingRepository,
      availabilityRepository: availabilityRepository,
      tutorRepository: tutorRepository,
      tutorNames: {tutor.id: tutor.name},
      slotGenerationService: SlotGenerationService(),
    );
    bookingProvider = BookingProvider(
      bookingService: bookingService,
      bookingRepository: bookingRepository,
    );

    final slotProvider = SlotProvider(
      availabilityRepository: availabilityRepository,
      tutorRepository: tutorRepository,
      slotGenerationService: SlotGenerationService(),
    );

    addTearDown(authProvider.dispose);
    addTearDown(bookingProvider.dispose);
    addTearDown(slotProvider.dispose);

    return AuthScope(
      notifier: authProvider,
      child: SlotScope(
        notifier: slotProvider,
        child: BookingScope(
          notifier: bookingProvider,
          child: const MaterialApp(home: BookingScreen(tutor: tutor)),
        ),
      ),
    );
  }

  testWidgets('displays tutor information and 14 date choices', (tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Select a session'), findsOneWidget);
    expect(find.text('Test Tutor'), findsOneWidget);
    expect(find.text('Choose a date'), findsOneWidget);
    expect(find.text('Session information'), findsOneWidget);
    expect(find.text('60 minutes'), findsOneWidget);
    expect(find.text('Saved from tutor profile'), findsOneWidget);
    expect(find.text('Session note'), findsOneWidget);

    final dateList = find.descendant(
      of: find.byType(ListView).first,
      matching: find.byType(ChoiceChip),
    );
    var visibleDateCount = dateList.evaluate().length;
    await tester.drag(find.byType(ListView).first, const Offset(-2000, 0));
    await tester.pumpAndSettle();
    visibleDateCount += dateList.evaluate().length;
    expect(visibleDateCount, greaterThanOrEqualTo(14));
  });

  testWidgets('selects a future slot, adds a note and saves a booking', (
    tester,
  ) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    final today = DateUtils.dateOnly(DateTime.now());
    var selectedDate = today.add(const Duration(days: 1));

    if (selectedDate.weekday == DateTime.sunday) {
      selectedDate = selectedDate.add(const Duration(days: 1));
    }

    final dateChip = find
        .ancestor(
          of: find.text('${selectedDate.day}').first,
          matching: find.byType(ChoiceChip),
        )
        .first;

    await tester.ensureVisible(dateChip);
    await tester.tap(dateChip);
    await tester.pumpAndSettle();

    final timeLabel = find.textContaining(':').first;
    expect(timeLabel, findsOneWidget);
    await tester.ensureVisible(timeLabel);
    await tester.tap(timeLabel);
    await tester.pumpAndSettle();

    final noteField = find.byType(TextField);
    await tester.ensureVisible(noteField);
    await tester.enterText(noteField, 'Please help me with algebra.');

    await tester.ensureVisible(find.text('Review session'));
    await tester.tap(find.text('Review session'));
    await tester.pumpAndSettle();

    expect(find.text('Review session'), findsOneWidget);
    expect(find.text('Check your session details'), findsOneWidget);
    expect(find.text('Test Tutor'), findsOneWidget);
    expect(find.text('Please help me with algebra.'), findsOneWidget);
    expect(find.text('60 minutes'), findsOneWidget);
    expect(find.text('Not specified'), findsOneWidget);

    await tester.tap(find.text('Confirm booking'));
    await tester.pumpAndSettle();

    expect(find.text('Booking confirmed'), findsOneWidget);
    expect(find.text('Your booking has been saved locally.'), findsOneWidget);
    expect(find.textContaining('Booking ID:'), findsOneWidget);

    final savedBookings = await bookingRepository.getBookingsForStudent(
      'local-user-1',
    );
    expect(savedBookings, hasLength(1));
    expect(savedBookings.single.tutorId, tutor.id);
    expect(savedBookings.single.studentId, 'local-user-1');

    final events = await bookingRepository.getBookingEvents(
      savedBookings.single.id,
    );
    expect(events, isNotEmpty);
  });

  testWidgets(
    'displays conflict message and refreshes slots when slot is already booked',
    (tester) async {
      final availabilityRepository = InMemoryAvailabilityRepository(
        initialWeeklyAvailability: List.generate(
          7,
          (index) => WeeklyAvailability(
            tutorId: tutor.id,
            dayOfWeek: index + 1,
            intervals: const [
              AvailabilityInterval(startMinute: 540, endMinute: 720),
            ],
            timeZoneId: 'Asia/Dhaka',
          ),
        ),
      );
      final tutorRepository = InMemoryTutorRepository();
      await tutorRepository.saveTutorProfile(
        const TutorProfile(
          userId: 'test-tutor',
          subjects: ['Mathematics', 'Physics'],
          biography: 'A test tutor biography.',
          sessionMinutes: 60,
          hourlyRate: 800,
          currency: 'BDT',
        ),
      );

      final conflictBookingRepo = InMemoryBookingRepository();
      final conflictGateway = _ConflictGateway(
        onAttempt: (startAt) async {
          // Simulate another student winning the transaction right before confirm.
          await conflictBookingRepo.saveChanges(
            bookings: [
              Booking(
                id: '${tutor.id}_${startAt.microsecondsSinceEpoch}',
                studentId: 'other-student',
                tutorId: tutor.id,
                subject: 'Mathematics',
                startAt: startAt,
                endAt: startAt.add(const Duration(hours: 1)),
                sessionMinutes: 60,
                tutorNameSnapshot: tutor.name,
                hourlyRateSnapshot: 800,
                currencySnapshot: 'BDT',
                status: BookingStatus.upcoming,
              ),
            ],
            events: const [],
          );
        },
      );

      final authProvider = AuthProvider(
        authRepository: InMemoryAuthRepository(),
        studentRepository: InMemoryStudentRepository(),
        tutorRepository: tutorRepository,
      );
      final registered = await authProvider.register(
        name: 'Test Student',
        email: 'student@example.com',
        password: 'password123',
        role: 'student',
      );
      if (!registered) {
        throw StateError('Could not register the test student.');
      }

      final slotProvider = SlotProvider(
        availabilityRepository: availabilityRepository,
        tutorRepository: tutorRepository,
        bookingRepository: conflictBookingRepo,
        slotGenerationService: SlotGenerationService(),
      );
      final conflictBookingProvider = BookingProvider(
        bookingService: BookingService(
          bookingRepository: conflictBookingRepo,
          availabilityRepository: availabilityRepository,
          tutorRepository: tutorRepository,
          tutorNames: const {'test-tutor': 'Test Tutor'},
          trustedGateway: conflictGateway,
        ),
        bookingRepository: conflictBookingRepo,
      );

      await tester.pumpWidget(
        AuthScope(
          notifier: authProvider,
          child: SlotScope(
            notifier: slotProvider,
            child: BookingScope(
              notifier: conflictBookingProvider,
              child: const MaterialApp(home: BookingScreen(tutor: tutor)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final today = DateUtils.dateOnly(DateTime.now());
      var selectedDate = today.add(const Duration(days: 1));
      if (selectedDate.weekday == DateTime.sunday) {
        selectedDate = selectedDate.add(const Duration(days: 1));
      }

      final initialSlotCount = slotProvider.slots.length;
      final dateChip = find
          .ancestor(
            of: find.text('${selectedDate.day}').first,
            matching: find.byType(ChoiceChip),
          )
          .first;
      await tester.ensureVisible(dateChip);
      await tester.tap(dateChip);
      await tester.pumpAndSettle();

      final timeLabel = find.textContaining(':').first;
      await tester.ensureVisible(timeLabel);
      await tester.tap(timeLabel);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Review session'));
      await tester.tap(find.text('Review session'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirm booking'));
      await tester.pumpAndSettle();

      expect(find.text('Just booked, pick another'), findsOneWidget);
      expect(slotProvider.slots.length, lessThan(initialSlotCount));
    },
  );
}
