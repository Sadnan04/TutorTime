import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/di/app_dependencies.dart';
import 'package:tutortime/core/domain/app_user.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/repositories/booking_repository.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/domain/user_role.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/core/providers/booking_scope.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';
import 'package:tutortime/features/booking/domain/booking_slot.dart';
import 'package:tutortime/features/booking/domain/trusted_booking_gateway.dart';
import 'package:tutortime/features/booking/presentation/screens/booking_review_screen.dart';
import 'package:tutortime/features/booking_management/presentation/screens/my_bookings_screen.dart';
import 'package:tutortime/features/booking_management/presentation/screens/tutor_schedule_screen.dart';
import 'package:tutortime/features/tutor_discovery/domain/tutor.dart';
import 'package:tutortime/main.dart';

class _DelayedSingleCallGateway implements TrustedBookingGateway {
  _DelayedSingleCallGateway(this._completer);

  final Completer<Booking> _completer;
  int createCalls = 0;

  @override
  Future<Booking> createBooking({
    required String studentId,
    required String tutorId,
    required DateTime startAt,
    String? subject,
    String? note,
  }) {
    createCalls++;
    return _completer.future;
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

class _OfflineOnceBookingRepository extends InMemoryBookingRepository {
  bool failNextStudentWatch = true;

  @override
  Stream<List<Booking>> watchBookingsForStudent(
    String studentId, {
    int limit = 30,
  }) {
    if (failNextStudentWatch) {
      failNextStudentWatch = false;
      return Stream<List<Booking>>.error(
        StateError('Network unavailable while syncing bookings.'),
      );
    }
    return super.watchBookingsForStudent(studentId, limit: limit);
  }
}

Future<AppDependencies> _createDependencies({
  BookingRepository? bookingOverride,
  List<AppUser> discoveryUsers = const [],
  Map<String, String> tutorNames = const {},
  List<TutorProfile> tutorProfiles = const [],
  List<WeeklyAvailability> weeklyAvailability = const [],
  DateTime Function()? clock,
}) async {
  final tutorRepo = InMemoryTutorRepository();
  for (final profile in tutorProfiles) {
    await tutorRepo.saveTutorProfile(profile);
  }
  return AppDependencies.fromRepositories(
    discoveryUsers: discoveryUsers,
    tutorNames: tutorNames,
    bookingClock: clock,
    repositories: AppRepositories(
      auth: InMemoryAuthRepository(),
      student: InMemoryStudentRepository(),
      tutor: tutorRepo,
      availability: InMemoryAvailabilityRepository(
        initialWeeklyAvailability: weeklyAvailability,
      ),
      booking: bookingOverride ?? InMemoryBookingRepository(),
    ),
  );
}

List<WeeklyAvailability> _allWeekAvailability({
  required String tutorId,
  String timeZoneId = 'Asia/Dhaka',
  List<AvailabilityInterval> intervals = const [
    AvailabilityInterval(startMinute: 0, endMinute: 1440),
  ],
}) {
  return [
    for (var day = DateTime.monday; day <= DateTime.sunday; day++)
      WeeklyAvailability(
        tutorId: tutorId,
        dayOfWeek: day,
        intervals: intervals,
        timeZoneId: timeZoneId,
      ),
  ];
}

void main() {
  group('TUT-019 Integration & Edge-Case Suite', () {
    testWidgets(
      'end-to-end registration, login, and role routing for both student and tutor',
      (tester) async {
        final dependencies = await _createDependencies();
        await dependencies.providers.auth.initialize();

        await tester.pumpWidget(TutorTimeApp.fromDependencies(dependencies));
        await tester.pumpAndSettle();

        expect(find.text('Welcome to TutorTime'), findsOneWidget);

        // Register Student via UI -> lands on StudentDashboardScreen.
        await tester.ensureVisible(find.text('Create Account'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Create Account'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'Alice Student',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'alice@example.com',
        );
        await tester.enterText(find.byType(TextFormField).at(2), 'password123');
        await tester.enterText(find.byType(TextFormField).at(3), 'password123');
        final studentRole = find.widgetWithText(ChoiceChip, 'Student');
        await tester.ensureVisible(studentRole);
        await tester.pumpAndSettle();
        await tester.tap(studentRole);
        await tester.pumpAndSettle();
        final submitStudentBtn = find.widgetWithText(
          ElevatedButton,
          'Create Account',
        );
        await tester.ensureVisible(submitStudentBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitStudentBtn);
        await tester.pumpAndSettle();

        expect(find.text('Student Dashboard'), findsOneWidget);
        expect(find.textContaining('Welcome,'), findsOneWidget);
        expect(find.text('Quick actions'), findsOneWidget);
        final studentUser = dependencies.providers.auth.currentUser;
        expect(studentUser?.role, UserRole.student);
        expect(studentUser?.name, 'Alice Student');

        // Logout & sign back in as Student.
        await tester.tap(find.byTooltip('Logout'));
        await tester.pumpAndSettle();
        expect(find.text('Welcome to TutorTime'), findsOneWidget);

        await tester.ensureVisible(find.text('Login'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Login'));
        await tester.pumpAndSettle();
        expect(find.text('Welcome back'), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'alice@example.com',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'password123');
        final loginStudentBtn = find.widgetWithText(ElevatedButton, 'Login');
        await tester.ensureVisible(loginStudentBtn);
        await tester.pumpAndSettle();
        await tester.tap(loginStudentBtn);
        await tester.pumpAndSettle();
        expect(find.text('Student Dashboard'), findsOneWidget);

        // Logout & register Tutor via UI -> lands on TutorDashboardScreen.
        await tester.tap(find.byTooltip('Logout'));
        await tester.pumpAndSettle();
        expect(find.text('Welcome to TutorTime'), findsOneWidget);

        await tester.ensureVisible(find.text('Create Account'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Create Account'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).at(0), 'Dr. Karim');
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'karim@example.com',
        );
        await tester.enterText(find.byType(TextFormField).at(2), 'password123');
        await tester.enterText(find.byType(TextFormField).at(3), 'password123');
        final tutorRole = find.widgetWithText(ChoiceChip, 'Tutor');
        await tester.ensureVisible(tutorRole);
        await tester.pumpAndSettle();
        await tester.tap(tutorRole);
        await tester.pumpAndSettle();
        final submitTutorBtn = find.widgetWithText(
          ElevatedButton,
          'Create Account',
        );
        await tester.ensureVisible(submitTutorBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitTutorBtn);
        await tester.pumpAndSettle();

        expect(find.text('Tutor Dashboard'), findsOneWidget);
        expect(find.textContaining('Welcome,'), findsOneWidget);
        expect(find.text('Quick actions'), findsOneWidget);
        final tutorUser = dependencies.providers.auth.currentUser;
        expect(tutorUser?.role, UserRole.tutor);
        expect(tutorUser?.name, 'Dr. Karim');

        // Logout & sign back in as Tutor.
        await tester.tap(find.byTooltip('Logout'));
        await tester.pumpAndSettle();
        expect(find.text('Welcome to TutorTime'), findsOneWidget);

        await tester.ensureVisible(find.text('Login'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Login'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'karim@example.com',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'password123');
        final loginTutorBtn = find.widgetWithText(ElevatedButton, 'Login');
        await tester.ensureVisible(loginTutorBtn);
        await tester.pumpAndSettle();
        await tester.tap(loginTutorBtn);
        await tester.pumpAndSettle();
        expect(find.text('Tutor Dashboard'), findsOneWidget);
      },
    );

    testWidgets(
      'end-to-end student booking, live stream, atomic reschedule, cancel, and logout stream cleanup',
      (tester) async {
        const tutorUser = AppUser(
          id: 'tutor-1',
          name: 'Dr. Nadia Rahman',
          email: 'nadia@example.com',
          role: UserRole.tutor,
        );
        const tutorProfile = TutorProfile(
          userId: 'tutor-1',
          subjects: ['Calculus'],
          biography: 'Experienced Calculus tutor.',
          sessionMinutes: 60,
          hourlyRate: 900,
          currency: 'BDT',
        );

        final dependencies = await _createDependencies(
          discoveryUsers: const [tutorUser],
          tutorNames: const {'tutor-1': 'Dr. Nadia Rahman'},
          tutorProfiles: const [tutorProfile],
          weeklyAvailability: _allWeekAvailability(tutorId: 'tutor-1'),
        );

        final registered = await dependencies.providers.auth.register(
          name: 'Sadia Student',
          email: 'sadia@example.com',
          password: 'password123',
          role: 'student',
        );
        expect(registered, isTrue);
        final studentId = dependencies.providers.auth.currentUser!.id;

        await tester.pumpWidget(TutorTimeApp.fromDependencies(dependencies));
        await tester.pumpAndSettle();

        // Find Tutors -> Tutor Details -> BookingScreen.
        await tester.tap(find.text('Find Tutors'));
        await tester.pumpAndSettle();

        expect(find.text('Dr. Nadia Rahman'), findsOneWidget);
        await tester.tap(find.text('Dr. Nadia Rahman'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Continue to booking'));
        await tester.tap(find.text('Continue to booking'));
        await tester.pumpAndSettle();

        // Pick a date 2 days ahead, pick a slot, enter note, confirm booking.
        final targetDate = DateUtils.dateOnly(DateTime.now())
            .add(const Duration(days: 2));
        final dateChip = find
            .ancestor(
              of: find.text('${targetDate.day}').first,
              matching: find.byType(ChoiceChip),
            )
            .first;
        await tester.ensureVisible(dateChip);
        await tester.tap(dateChip);
        await tester.pumpAndSettle();

        final slotChip = find
            .ancestor(
              of: find.textContaining(':').first,
              matching: find.byType(ChoiceChip),
            )
            .first;
        await tester.ensureVisible(slotChip);
        await tester.tap(slotChip);
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byType(TextField));
        await tester.enterText(find.byType(TextField), 'Focus on integrals');
        await tester.ensureVisible(find.text('Review session'));
        await tester.tap(find.text('Review session'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Confirm booking'));
        await tester.pumpAndSettle();
        expect(find.text('Booking confirmed'), findsOneWidget);

        await tester.ensureVisible(find.text('Done'));
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();

        // Open Bookings tab -> live stream displays booked session.
        await tester.tap(find.text('Bookings'));
        await tester.pumpAndSettle();

        expect(find.text('Calculus'), findsOneWidget);
        expect(dependencies.providers.booking.studentBookings, hasLength(1));
        final createdBooking =
            dependencies.providers.booking.studentBookings.single;

        // Open BookingDetailsScreen -> atomically reschedule -> cancel replacement.
        await tester.tap(find.text('Calculus').first);
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Reschedule session'));
        await tester.tap(find.text('Reschedule session'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();

        expect(find.text('Booking rescheduled.'), findsOneWidget);
        final originalAfterReschedule = await dependencies.repositories.booking
            .getBookingById(createdBooking.id);
        expect(originalAfterReschedule?.status, BookingStatus.cancelled);

        // Allow the confirmation SnackBar to dismiss and scroll Request cancellation into clear view.
        await tester.pumpAndSettle(const Duration(seconds: 5));
        await tester.drag(find.byType(ListView).first, const Offset(0, -300));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Request cancellation'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Request cancellation'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Need another time');
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();

        final studentBookingsAfterCancel = await dependencies
            .repositories
            .booking
            .getBookingsForStudent(studentId);
        expect(studentBookingsAfterCancel, hasLength(2));
        expect(
          studentBookingsAfterCancel.every(
            (b) => b.status == BookingStatus.cancelled,
          ),
          isTrue,
        );
        final events = await dependencies.repositories.booking.getBookingEvents(
          createdBooking.id,
        );
        expect(events.length, greaterThanOrEqualTo(2));

        // Return and log out -> active streams cancelled and state cleared.
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Logout'));
        await tester.pumpAndSettle();

        expect(find.text('Welcome to TutorTime'), findsOneWidget);
        expect(dependencies.providers.booking.studentBookings, isEmpty);
        expect(dependencies.providers.booking.tutorBookings, isEmpty);
        expect(dependencies.providers.tutorDiscovery.tutors, isEmpty);

        // Log back in -> cancelled history preserved under Past tab.
        await tester.ensureVisible(find.text('Login'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Login'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'sadia@example.com',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'password123');
        final loginAgainBtn = find.widgetWithText(ElevatedButton, 'Login');
        await tester.ensureVisible(loginAgainBtn);
        await tester.pumpAndSettle();
        await tester.tap(loginAgainBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Bookings'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Past'));
        await tester.pumpAndSettle();
        expect(find.text('Calculus'), findsNWidgets(2));
      },
    );

    test('enforces concurrent same-slot, student cross-tutor overlap, 3-booking limit, and exact 1h/2h boundaries', () async {
      final bookingRepo = InMemoryBookingRepository();
      final availabilityRepo = InMemoryAvailabilityRepository(
        initialWeeklyAvailability: [
          ..._allWeekAvailability(tutorId: 'tutor-a'),
          ..._allWeekAvailability(tutorId: 'tutor-b'),
        ],
      );
      final tutorRepo = InMemoryTutorRepository();
      await tutorRepo.saveTutorProfile(
        const TutorProfile(
          userId: 'tutor-a',
          subjects: ['Math'],
          biography: 'Tutor A',
          sessionMinutes: 60,
          hourlyRate: 800,
          currency: 'BDT',
        ),
      );
      await tutorRepo.saveTutorProfile(
        const TutorProfile(
          userId: 'tutor-b',
          subjects: ['Physics'],
          biography: 'Tutor B',
          sessionMinutes: 60,
          hourlyRate: 800,
          currency: 'BDT',
        ),
      );

      var currentNow = DateTime.utc(2026, 12, 2, 2, 0);
      final service = BookingService(
        bookingRepository: bookingRepo,
        availabilityRepository: availabilityRepo,
        tutorRepository: tutorRepo,
        tutorNames: const {'tutor-a': 'Tutor A', 'tutor-b': 'Tutor B'},
        clock: () => currentNow,
      );

      // 1. Exact 1-hour booking lead-time boundary.
      final boundaryStart = DateTime.utc(2026, 12, 2, 3, 0);
      currentNow = boundaryStart.subtract(
        const Duration(minutes: 59, seconds: 59),
      );
      await expectLater(
        service.createBooking(
          studentId: 'student-1',
          tutorId: 'tutor-a',
          startAt: boundaryStart,
        ),
        throwsA(isA<StateError>()),
      );

      currentNow = boundaryStart.subtract(const Duration(hours: 1));
      final firstBooking = await service.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-a',
        startAt: boundaryStart,
      );
      expect(
        firstBooking.id,
        'tutor-a_${boundaryStart.microsecondsSinceEpoch}',
      );

      // 2. Concurrent same-slot bookings across two students -> 1 wins, 1 rejects.
      final sharedSlot = DateTime.utc(2026, 12, 3, 5, 0);
      final sameSlotResults = await Future.wait([
        service
            .createBooking(
              studentId: 'student-2',
              tutorId: 'tutor-a',
              startAt: sharedSlot,
            )
            .then<Object>((b) => b, onError: (Object e) => e),
        service
            .createBooking(
              studentId: 'student-3',
              tutorId: 'tutor-a',
              startAt: sharedSlot,
            )
            .then<Object>((b) => b, onError: (Object e) => e),
      ]);
      expect(sameSlotResults.whereType<Booking>(), hasLength(1));
      expect(sameSlotResults.whereType<StateError>(), hasLength(1));

      // 3. Concurrent overlapping bookings by same student across Tutor A & Tutor B.
      final overlapSlot = DateTime.utc(2026, 12, 4, 6, 0);
      final overlapResults = await Future.wait([
        service
            .createBooking(
              studentId: 'student-1',
              tutorId: 'tutor-a',
              startAt: overlapSlot,
            )
            .then<Object>((b) => b, onError: (Object e) => e),
        service
            .createBooking(
              studentId: 'student-1',
              tutorId: 'tutor-b',
              startAt: overlapSlot,
            )
            .then<Object>((b) => b, onError: (Object e) => e),
      ]);
      expect(overlapResults.whereType<Booking>(), hasLength(1));
      expect(overlapResults.whereType<StateError>(), hasLength(1));

      // 4. Three-booking limit: 3rd upcoming succeeds, 4th rejects.
      await service.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-b',
        startAt: DateTime.utc(2026, 12, 5, 6, 0),
      );
      await expectLater(
        service.createBooking(
          studentId: 'student-1',
          tutorId: 'tutor-b',
          startAt: DateTime.utc(2026, 12, 6, 6, 0),
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('at most three upcoming'),
          ),
        ),
      );

      // 5. Exact 2-hour student cancellation notice boundary.
      currentNow = DateTime.utc(2026, 12, 2, 1, 0, 1); // 1h59m59s before start
      await expectLater(
        service.cancelByStudent(
          bookingId: firstBooking.id,
          studentId: 'student-1',
        ),
        throwsA(isA<StateError>()),
      );

      currentNow = DateTime.utc(2026, 12, 2, 1, 0, 0); // Exactly 2h00m00s
      await service.cancelByStudent(
        bookingId: firstBooking.id,
        studentId: 'student-1',
        reason: 'At exact two-hour boundary',
      );
      final cancelled = await bookingRepo.getBookingById(firstBooking.id);
      expect(cancelled?.status, BookingStatus.cancelled);
    });

    test('generates and books valid UTC slots across midnight crossing and DST transitions', () async {
      final bookingRepo = InMemoryBookingRepository();
      final availabilityRepo = InMemoryAvailabilityRepository(
        initialWeeklyAvailability: [
          // 05:30-06:30 in Asia/Dhaka (UTC+6) = 23:30-00:30 UTC midnight crossing.
          ..._allWeekAvailability(
            tutorId: 'tutor-midnight',
            timeZoneId: 'Asia/Dhaka',
            intervals: const [
              AvailabilityInterval(startMinute: 330, endMinute: 390),
            ],
          ),
          ..._allWeekAvailability(
            tutorId: 'tutor-dst',
            timeZoneId: 'America/New_York',
            intervals: const [
              AvailabilityInterval(startMinute: 60, endMinute: 240),
            ],
          ),
        ],
      );
      final tutorRepo = InMemoryTutorRepository();
      await tutorRepo.saveTutorProfile(
        const TutorProfile(
          userId: 'tutor-midnight',
          subjects: ['Math'],
          biography: 'Midnight Tutor',
          sessionMinutes: 60,
          hourlyRate: 800,
          currency: 'BDT',
        ),
      );
      await tutorRepo.saveTutorProfile(
        const TutorProfile(
          userId: 'tutor-dst',
          subjects: ['Physics'],
          biography: 'DST Tutor',
          sessionMinutes: 60,
          hourlyRate: 800,
          currency: 'BDT',
        ),
      );

      // 05:30-06:30 Asia/Dhaka on Dec 3 -> 23:30 UTC Dec 2 to 00:30 UTC Dec 3.
      final midnightService = BookingService(
        bookingRepository: bookingRepo,
        availabilityRepository: availabilityRepo,
        tutorRepository: tutorRepo,
        tutorNames: const {'tutor-midnight': 'Midnight Tutor'},
        clock: () => DateTime.utc(2026, 12, 2, 18, 0),
      );
      final midnightBooking = await midnightService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-midnight',
        startAt: DateTime.utc(2026, 12, 2, 23, 30),
      );
      expect(midnightBooking.endAt, DateTime.utc(2026, 12, 3, 0, 30));
      expect(
        midnightBooking.endAt.difference(midnightBooking.startAt),
        const Duration(minutes: 60),
      );

      // Spring-forward DST on Sunday March 8, 2026 in America/New_York:
      // 01:00 EST (06:00 UTC) lasts 60 min -> 07:00 UTC (03:00 EDT).
      final dstService = BookingService(
        bookingRepository: bookingRepo,
        availabilityRepository: availabilityRepo,
        tutorRepository: tutorRepo,
        tutorNames: const {'tutor-dst': 'DST Tutor'},
        clock: () => DateTime.utc(2026, 3, 8, 4, 0),
      );
      final dstBooking = await dstService.createBooking(
        studentId: 'student-2',
        tutorId: 'tutor-dst',
        startAt: DateTime.utc(2026, 3, 8, 6, 0),
      );
      expect(dstBooking.endAt, DateTime.utc(2026, 3, 8, 7, 0));
      expect(
        dstBooking.endAt.difference(dstBooking.startAt),
        const Duration(minutes: 60),
      );
    });

    testWidgets(
      'prevents duplicate submission on double-tap, handles missing users with Unknown user, and recovers from offline stream errors',
      (tester) async {
        // 1. Double-tap confirm protection with a slow trusted gateway.
        final completer = Completer<Booking>();
        final delayedGateway = _DelayedSingleCallGateway(completer);
        final bookingRepo = InMemoryBookingRepository();
        final deps = AppDependencies.fromRepositories(
          trustedBookingGateway: delayedGateway,
          repositories: AppRepositories(
            auth: InMemoryAuthRepository(),
            student: InMemoryStudentRepository(),
            tutor: InMemoryTutorRepository(),
            availability: InMemoryAvailabilityRepository(),
            booking: bookingRepo,
          ),
        );
        await deps.providers.auth.register(
          name: 'Student DoubleTap',
          email: 'dt@example.com',
          password: 'password123',
          role: 'student',
        );
        final slotStart = DateTime.utc(2026, 12, 10, 10);
        await tester.pumpWidget(
          AuthScope(
            notifier: deps.providers.auth,
            child: BookingScope(
              notifier: deps.providers.booking,
              child: MaterialApp(
                home: BookingReviewScreen(
                  tutor: const Tutor(
                    id: 'tutor-1',
                    name: 'Nusrat Jahan',
                    subjects: ['Mathematics'],
                    biography: 'Tutor',
                    sessionMinutes: 60,
                    hourlyNote: 'BDT 900/hr',
                  ),
                  slot: BookingSlot(id: 'slot-1', startsAt: slotStart),
                  note: '',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Confirm booking'));
        await tester.pump();
        expect(find.text('Saving booking...'), findsOneWidget);
        await tester.tap(find.text('Saving booking...'), warnIfMissed: false);
        await tester.pump();
        expect(delayedGateway.createCalls, 1);

        completer.complete(
          Booking(
            id: 'tutor-1_${slotStart.microsecondsSinceEpoch}',
            studentId: deps.providers.auth.currentUser!.id,
            tutorId: 'tutor-1',
            subject: 'Mathematics',
            startAt: slotStart,
            endAt: slotStart.add(const Duration(hours: 1)),
            sessionMinutes: 60,
            tutorNameSnapshot: 'Nusrat Jahan',
            hourlyRateSnapshot: 900,
            currencySnapshot: 'BDT',
            status: BookingStatus.upcoming,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Booking confirmed'), findsOneWidget);

        // 2. Missing student user record renders 'Unknown user' in TutorScheduleScreen.
        final today = DateUtils.dateOnly(DateTime.now());
        final scheduleStart = DateTime(today.year, today.month, today.day, 15);
        await bookingRepo.saveChanges(
          bookings: [
            Booking(
              id: 'b-missing-user',
              studentId: 'deleted-student-999',
              tutorId: 'tutor-1',
              subject: 'Mathematics',
              startAt: scheduleStart,
              endAt: scheduleStart.add(const Duration(hours: 1)),
              sessionMinutes: 60,
              tutorNameSnapshot: 'Nusrat Jahan',
              hourlyRateSnapshot: 900,
              currencySnapshot: 'BDT',
              status: BookingStatus.upcoming,
            ),
          ],
          events: const [],
        );

        final missingUserProvider = BookingProvider(
          bookingRepository: bookingRepo,
          studentNameLookup: (_) async => const {},
          bookingService: BookingService(
            bookingRepository: bookingRepo,
            availabilityRepository: InMemoryAvailabilityRepository(),
            tutorRepository: InMemoryTutorRepository(),
            tutorNames: const {'tutor-1': 'Nusrat Jahan'},
          ),
        );
        addTearDown(missingUserProvider.dispose);

        await tester.pumpWidget(
          BookingScope(
            notifier: missingUserProvider,
            child: MaterialApp(
              home: TutorScheduleScreen(
                tutorId: 'tutor-1',
                initialDate: today,
                clock: () => DateTime(today.year, today.month, today.day, 9),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Student: Unknown user'), findsOneWidget);

        // 3. Offline stream error & retry recovery on MyBookingsScreen.
        final offlineRepo = _OfflineOnceBookingRepository();
        final offlineProvider = BookingProvider(
          bookingRepository: offlineRepo,
          bookingService: BookingService(
            bookingRepository: offlineRepo,
            availabilityRepository: InMemoryAvailabilityRepository(),
            tutorRepository: InMemoryTutorRepository(),
            tutorNames: const {'tutor-1': 'Nusrat Jahan'},
          ),
        );
        addTearDown(offlineProvider.dispose);

        await tester.pumpWidget(
          BookingScope(
            notifier: offlineProvider,
            child: const MaterialApp(
              home: MyBookingsScreen(studentId: 'student-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);

        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.wifi_off_rounded), findsNothing);
      },
    );
  });
}
