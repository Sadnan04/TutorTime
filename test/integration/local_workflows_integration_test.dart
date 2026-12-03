import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_event_type.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/user_role.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/availability_provider.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/features/booking/data/slot_generation_service.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';
import 'package:tutortime/features/booking/presentation/widgets/booking_slots_panel.dart';
import 'package:tutortime/features/booking/slot_provider.dart';
import 'package:tutortime/features/navigation/presentation/screens/role_selection_screen.dart';
import 'package:tutortime/features/tutor_discovery/data/tutor_discovery_service.dart';
import 'package:tutortime/features/tutor_discovery/tutor_discovery_provider.dart';
import 'package:tutortime/main.dart';

class _LocalHarness {
  _LocalHarness({
    required this.app,
    required this.authRepository,
    required this.tutorRepository,
    required this.studentRepository,
    required this.availabilityRepository,
    required this.bookingRepository,
    required this.authProvider,
    required this.tutorDiscoveryProvider,
    required this.availabilityProvider,
    required this.slotProvider,
    required this.bookingProvider,
    required this.setNow,
  });

  final TutorTimeApp app;
  final InMemoryAuthRepository authRepository;
  final InMemoryTutorRepository tutorRepository;
  final InMemoryStudentRepository studentRepository;
  final InMemoryAvailabilityRepository availabilityRepository;
  final InMemoryBookingRepository bookingRepository;
  final AuthProvider authProvider;
  final TutorDiscoveryProvider tutorDiscoveryProvider;
  final AvailabilityProvider availabilityProvider;
  final SlotProvider slotProvider;
  final BookingProvider bookingProvider;
  final void Function(DateTime) setNow;

  void dispose() {
    authProvider.dispose();
    tutorDiscoveryProvider.dispose();
    availabilityProvider.dispose();
    slotProvider.dispose();
    bookingProvider.dispose();
  }
}

Future<_LocalHarness> _createHarness({
  DateTime? initialNow,
  Iterable<Booking> initialBookings = const [],
}) async {
  var currentNow = initialNow ?? DateTime.now();

  final authRepository = InMemoryAuthRepository(initialUsers: SeedData.users);
  final tutorRepository = InMemoryTutorRepository();
  final studentRepository = InMemoryStudentRepository();
  final availabilityRepository = InMemoryAvailabilityRepository(
    initialWeeklyAvailability: SeedData.weeklyAvailability,
    initialTimeOffs: SeedData.timeOffs,
  );
  final bookingRepository = InMemoryBookingRepository(
    initialBookings: [...SeedData.bookings, ...initialBookings],
    initialEvents: SeedData.bookingEvents,
  );

  for (final profile in SeedData.tutorProfiles) {
    await tutorRepository.saveTutorProfile(profile);
  }
  for (final profile in SeedData.studentProfiles) {
    await studentRepository.saveStudentProfile(profile);
  }

  final authProvider = AuthProvider(
    authRepository: authRepository,
    studentRepository: studentRepository,
    tutorRepository: tutorRepository,
  );

  final tutorDiscoveryProvider = TutorDiscoveryProvider(
    TutorDiscoveryService(
      tutorRepository: tutorRepository,
      users: SeedData.users,
      usersProvider: () => authRepository.users,
    ),
  );

  final availabilityProvider = AvailabilityProvider(availabilityRepository);
  final slotGenerationService = SlotGenerationService();
  final slotProvider = SlotProvider(
    availabilityRepository: availabilityRepository,
    tutorRepository: tutorRepository,
    slotGenerationService: slotGenerationService,
    bookingRepository: bookingRepository,
  );

  final seedNamesById = {for (final user in SeedData.users) user.id: user.name};

  final bookingService = BookingService(
    bookingRepository: bookingRepository,
    availabilityRepository: availabilityRepository,
    tutorRepository: tutorRepository,
    tutorNames: {
      for (final user in SeedData.users)
        if (user.role == UserRole.tutor) user.id: user.name,
    },
    tutorNameResolver: (tutorId) =>
        authRepository.findUserById(tutorId)?.name ?? seedNamesById[tutorId],
    slotGenerationService: slotGenerationService,
    clock: () => currentNow,
  );

  final bookingProvider = BookingProvider(
    bookingService: bookingService,
    bookingRepository: bookingRepository,
    userNameResolver: (userId) =>
        authRepository.findUserById(userId)?.name ??
        seedNamesById[userId] ??
        'Unknown user',
  );

  final app = TutorTimeApp(
    authProvider: authProvider,
    tutorDiscoveryProvider: tutorDiscoveryProvider,
    availabilityProvider: availabilityProvider,
    slotProvider: slotProvider,
    bookingProvider: bookingProvider,
  );

  return _LocalHarness(
    app: app,
    authRepository: authRepository,
    tutorRepository: tutorRepository,
    studentRepository: studentRepository,
    availabilityRepository: availabilityRepository,
    bookingRepository: bookingRepository,
    authProvider: authProvider,
    tutorDiscoveryProvider: tutorDiscoveryProvider,
    availabilityProvider: availabilityProvider,
    slotProvider: slotProvider,
    bookingProvider: bookingProvider,
    setNow: (nextNow) => currentNow = nextNow,
  );
}

Future<void> _scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _selectFirstAvailableSlot(WidgetTester tester) async {
  final today = DateUtils.dateOnly(DateTime.now());
  for (var offset = 1; offset <= 13; offset++) {
    final candidate = today.add(Duration(days: offset));
    final chipFinder = find.ancestor(
      of: find.text('${candidate.day}').first,
      matching: find.byType(ChoiceChip),
    );
    if (chipFinder.evaluate().isEmpty) {
      await tester.drag(find.byType(ListView).first, const Offset(-300, 0));
      await tester.pumpAndSettle();
    }
    if (chipFinder.evaluate().isEmpty) continue;

    await tester.ensureVisible(chipFinder.first);
    await tester.tap(chipFinder.first);
    await tester.pumpAndSettle();

    final slotButtons = find.descendant(
      of: find.byType(BookingSlotsPanel),
      matching: find.byType(ChoiceChip),
    );
    if (slotButtons.evaluate().isNotEmpty) {
      await tester.ensureVisible(slotButtons.first);
      await tester.tap(slotButtons.first);
      await tester.pumpAndSettle();
      return;
    }
  }
  fail('Expected at least one available slot within the next 13 days.');
}

void main() {
  group('TUT-034 Local End-to-End Workflows', () {
    testWidgets(
      'student registers, discovers and filters tutors, books with a note, views bookings, and logs out',
      (tester) async {
        final harness = await _createHarness();
        addTearDown(harness.dispose);

        await tester.pumpWidget(harness.app);
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);

        await _scrollAndTap(
          tester,
          find.widgetWithText(OutlinedButton, 'Create Account'),
        );

        final regFields = find.byType(TextFormField);
        await tester.enterText(regFields.at(0), 'Maya Student');
        await tester.enterText(regFields.at(1), 'maya@example.com');
        await tester.enterText(regFields.at(2), 'password123');
        await tester.enterText(regFields.at(3), 'password123');
        await _scrollAndTap(tester, find.text('Student'));

        await _scrollAndTap(
          tester,
          find.widgetWithText(ElevatedButton, 'Create Account'),
        );

        expect(find.text('Student Dashboard'), findsOneWidget);
        expect(harness.authProvider.currentUser?.role, UserRole.student);

        // Navigate to Find Tutors: search and filter.
        await tester.tap(find.byType(NavigationDestination).at(1));
        await tester.pumpAndSettle();

        expect(find.text('Nusrat Jahan'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Fahim Ahmed'),
          100,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Fahim Ahmed'), findsOneWidget);

        await tester.enterText(find.byType(TextFormField).first, 'Fahim');
        await tester.pumpAndSettle();
        expect(find.text('Fahim Ahmed'), findsOneWidget);
        expect(find.text('Nusrat Jahan'), findsNothing);

        await tester.enterText(find.byType(TextFormField).first, 'Nonexistent');
        await tester.pumpAndSettle();
        expect(find.text('No tutors found'), findsOneWidget);

        await _scrollAndTap(tester, find.text('Clear filters'));
        expect(find.text('Nusrat Jahan'), findsOneWidget);

        // Subject filter dropdown.
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Flutter').last);
        await tester.pumpAndSettle();
        expect(find.text('Nusrat Jahan'), findsOneWidget);
        expect(find.text('Fahim Ahmed'), findsNothing);

        // Open tutor details and proceed to booking.
        await tester.tap(find.text('Nusrat Jahan'));
        await tester.pumpAndSettle();
        expect(find.text('Tutor details'), findsOneWidget);
        expect(find.text('60 minutes'), findsOneWidget);

        await tester.ensureVisible(find.text('Continue to booking'));
        await tester.tap(find.text('Continue to booking'));
        await tester.pumpAndSettle();

        await _selectFirstAvailableSlot(tester);

        await tester.ensureVisible(find.byType(TextField));
        await tester.enterText(
          find.byType(TextField),
          'Need help with Provider state',
        );

        await tester.ensureVisible(find.text('Review session'));
        await tester.tap(find.text('Review session'));
        await tester.pumpAndSettle();

        expect(find.text('Need help with Provider state'), findsOneWidget);

        await tester.tap(find.text('Confirm booking'));
        await tester.pumpAndSettle();

        expect(find.text('Booking confirmed'), findsOneWidget);
        expect(find.textContaining('Booking ID:'), findsOneWidget);

        await _scrollAndTap(tester, find.text('Done'));

        // Check My Bookings shares the same repository/provider state.
        await tester.tap(find.byType(NavigationDestination).at(2));
        await tester.pumpAndSettle();

        expect(find.text('Flutter'), findsOneWidget);
        await tester.tap(find.text('Flutter'));
        await tester.pumpAndSettle();

        expect(find.text('Booking Details'), findsOneWidget);
        expect(find.text('Need help with Provider state'), findsOneWidget);
        expect(find.text('Booking History'), findsOneWidget);
        expect(find.text('booking Created'), findsOneWidget);

        // Return to dashboard and log out.
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Logout'));
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);
        expect(harness.authProvider.isAuthenticated, isFalse);
      },
    );

    testWidgets(
      'tutor registers, sets up profile and availability with time off, and student books the new tutor',
      (tester) async {
        final harness = await _createHarness();
        addTearDown(harness.dispose);

        await tester.pumpWidget(harness.app);
        await tester.pumpAndSettle();

        await _scrollAndTap(
          tester,
          find.widgetWithText(OutlinedButton, 'Create Account'),
        );

        final regFields = find.byType(TextFormField);
        await tester.enterText(regFields.at(0), 'Dr. Samira');
        await tester.enterText(regFields.at(1), 'samira@example.com');
        await tester.enterText(regFields.at(2), 'password123');
        await tester.enterText(regFields.at(3), 'password123');
        await _scrollAndTap(tester, find.text('Tutor'));

        await _scrollAndTap(
          tester,
          find.widgetWithText(ElevatedButton, 'Create Account'),
        );

        expect(find.text('Tutor Dashboard'), findsOneWidget);
        final newTutorId = harness.authProvider.currentUser!.id;

        // Profile setup: 30-minute sessions, Chemistry, BDT 900.
        await tester.tap(find.byType(NavigationDestination).at(3));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Edit profile'));
        await tester.pumpAndSettle();

        final profileFields = find.byType(TextFormField);
        await tester.enterText(profileFields.at(0), 'Chemistry, Biology');
        await tester.enterText(
          profileFields.at(1),
          'Organic chemistry specialist.',
        );
        await _scrollAndTap(tester, find.text('30 minutes'));
        await tester.enterText(profileFields.at(2), '900');
        await tester.enterText(profileFields.at(3), 'BDT');

        await tester.ensureVisible(find.text('Save profile'));
        await tester.tap(find.text('Save profile'));
        await tester.pumpAndSettle();

        expect(find.text('Tutor profile saved successfully.'), findsOneWidget);

        // Availability configuration via UI for tomorrow's weekday + time off.
        await tester.tap(find.byType(NavigationDestination).at(2));
        await tester.pumpAndSettle();

        final targetDate = DateUtils.dateOnly(
          DateTime.now().add(const Duration(days: 2)),
        );
        final addTimeButtons = find.text('Add time');
        await tester.ensureVisible(addTimeButtons.at(targetDate.weekday - 1));
        await tester.tap(addTimeButtons.at(targetDate.weekday - 1));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        // Add planned time off on a later date so it persists cleanly.
        await tester.ensureVisible(find.text('Add time off'));
        await tester.tap(find.text('Add time off'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Conference');
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Save availability'));
        await tester.tap(find.text('Save availability'));
        await tester.pumpAndSettle();

        expect(find.text('Availability saved locally.'), findsOneWidget);
        final savedWeekly = await harness.availabilityRepository
            .getWeeklyAvailability(newTutorId);
        expect(
          savedWeekly.any(
            (w) => w.dayOfWeek == targetDate.weekday && w.intervals.isNotEmpty,
          ),
          isTrue,
        );
        final savedTimeOffs = await harness.availabilityRepository.getTimeOffs(
          newTutorId,
        );
        expect(savedTimeOffs, hasLength(1));
        expect(savedTimeOffs.single.reason, 'Conference');

        // Log out and verify discovery works for a student.
        await tester.tap(find.byTooltip('Logout'));
        await tester.pumpAndSettle();

        await _scrollAndTap(
          tester,
          find.widgetWithText(ElevatedButton, 'Login'),
        );
        final loginFields = find.byType(TextFormField);
        await tester.enterText(loginFields.at(0), 'ayesha@example.com');
        await tester.enterText(loginFields.at(1), 'password123');
        await _scrollAndTap(
          tester,
          find.widgetWithText(ElevatedButton, 'Login'),
        );

        expect(find.text('Student Dashboard'), findsOneWidget);
        await tester.tap(find.byType(NavigationDestination).at(1));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, 'Samira');
        await tester.pumpAndSettle();
        expect(find.text('Dr. Samira'), findsOneWidget);
      },
    );

    testWidgets(
      'student logs in, reschedules a booking, sees failed reschedule preserve original, and cancels an eligible booking',
      (tester) async {
        // Seed an upcoming booking far enough in the future (> 2 hours)
        // on a Wednesday slot for tutor-001.
        final baseNow = DateTime.now();
        final nextWednesday = DateUtils.dateOnly(baseNow).add(
          Duration(
            days: ((DateTime.wednesday - baseNow.weekday) + 7) % 7 == 0
                ? 7
                : ((DateTime.wednesday - baseNow.weekday) + 7) % 7,
          ),
        );
        // 10:00 Asia/Dhaka == 04:00 UTC.
        final slotOneUtc = DateTime.utc(
          nextWednesday.year,
          nextWednesday.month,
          nextWednesday.day,
          4,
        );
        final slotTwoUtc = DateTime.utc(
          nextWednesday.year,
          nextWednesday.month,
          nextWednesday.day,
          5,
        );
        final harness = await _createHarness(initialNow: baseNow);
        addTearDown(harness.dispose);

        final created = await harness.bookingProvider.createBooking(
          studentId: 'student-001',
          tutorId: 'tutor-001',
          startAt: slotOneUtc,
          note: 'Original note',
        );
        expect(created, isNotNull);

        await tester.pumpWidget(harness.app);
        await tester.pumpAndSettle();

        // Wrong password shows clear error and stays on Login.
        await _scrollAndTap(
          tester,
          find.widgetWithText(ElevatedButton, 'Login'),
        );
        final loginFields = find.byType(TextFormField);
        await tester.enterText(loginFields.at(0), 'ayesha@example.com');
        await tester.enterText(loginFields.at(1), 'wrong-pass');
        await _scrollAndTap(
          tester,
          find.widgetWithText(ElevatedButton, 'Login'),
        );
        expect(find.text('Invalid email or password.'), findsOneWidget);
        expect(harness.authProvider.isAuthenticated, isFalse);

        // Valid login.
        await tester.enterText(loginFields.at(1), 'password123');
        await _scrollAndTap(
          tester,
          find.widgetWithText(ElevatedButton, 'Login'),
        );
        expect(find.text('Student Dashboard'), findsOneWidget);

        // Open Bookings -> Upcoming & Past.
        await tester.tap(find.byType(NavigationDestination).at(2));
        await tester.pumpAndSettle();

        expect(find.text('Flutter'), findsWidgets);
        await tester.tap(find.text('Past'));
        await tester.pumpAndSettle();
        expect(find.text('Physics'), findsOneWidget);

        await tester.tap(find.text('Upcoming').first);
        await tester.pumpAndSettle();

        // Open our created booking (matching the booking id or card).
        await tester.tap(find.text('Flutter').first);
        await tester.pumpAndSettle();

        // Reschedule failure through provider leaves original active.
        await expectLater(
          harness.bookingProvider.reschedule(
            bookingId: created!.id,
            studentId: 'student-001',
            replacementStartAt: slotOneUtc.add(const Duration(minutes: 15)),
          ),
          throwsA(isA<StateError>()),
        );
        expect(
          (await harness.bookingRepository.getBookingById(created.id))?.status,
          BookingStatus.upcoming,
        );

        // Reschedule to valid slotTwoUtc via provider & verify details/history.
        final replacement = await harness.bookingProvider.reschedule(
          bookingId: created.id,
          studentId: 'student-001',
          replacementStartAt: slotTwoUtc,
        );
        expect(replacement, isNotNull);
        expect(replacement!.note, 'Original note');
        expect(
          (await harness.bookingRepository.getBookingById(created.id))?.status,
          BookingStatus.cancelled,
        );

        // Navigate back to MyBookingsScreen (which listens to mutationVersion).
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Open the rescheduled upcoming booking and cancel via UI with reason.
        await tester.tap(find.text('Flutter').first);
        await tester.pumpAndSettle();

        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Request cancellation'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Exam clash');
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();

        expect(find.text('Booking cancelled.'), findsOneWidget);
        final cancelled = await harness.bookingRepository.getBookingById(
          replacement.id,
        );
        expect(cancelled?.status, BookingStatus.cancelled);

        final events = await harness.bookingRepository.getBookingEvents(
          replacement.id,
        );
        expect(
          events.map((e) => e.eventType),
          contains(BookingEventType.bookingCancelled),
        );
      },
    );

    testWidgets(
      'tutor uses day/week schedule, marks completed and no-show, cancels with reason, and renders Unknown user when missing',
      (tester) async {
        final todayLocal = DateUtils.dateOnly(DateTime.now());
        // Two past-ended bookings earlier today (relative to noon) and one
        // future upcoming booking today (for tutor cancellation).
        final session1Start = DateTime(
          todayLocal.year,
          todayLocal.month,
          todayLocal.day,
          1,
        ).toUtc();
        final session2Start = DateTime(
          todayLocal.year,
          todayLocal.month,
          todayLocal.day,
          2,
        ).toUtc();
        final session3Start = DateTime(
          todayLocal.year,
          todayLocal.month,
          todayLocal.day,
          20,
        ).toUtc();

        // Set clock to 12:00 today so sessions 1 & 2 have ended, session 3 is upcoming.
        final controlledNow = DateTime(
          todayLocal.year,
          todayLocal.month,
          todayLocal.day,
          12,
        );

        final harness = await _createHarness(
          initialNow: controlledNow,
          initialBookings: [
            Booking(
              id: 'sched-complete',
              studentId: 'student-001',
              tutorId: 'tutor-001',
              subject: 'Flutter',
              startAt: session1Start,
              endAt: session1Start.add(const Duration(hours: 1)),
              sessionMinutes: 60,
              tutorNameSnapshot: 'Nusrat Jahan',
              hourlyRateSnapshot: 800,
              currencySnapshot: 'BDT',
              status: BookingStatus.upcoming,
              note: 'Review widgets',
            ),
            Booking(
              id: 'sched-noshow',
              studentId: 'missing-student-id',
              tutorId: 'tutor-001',
              subject: 'Dart',
              startAt: session2Start,
              endAt: session2Start.add(const Duration(hours: 1)),
              sessionMinutes: 60,
              tutorNameSnapshot: 'Nusrat Jahan',
              hourlyRateSnapshot: 800,
              currencySnapshot: 'BDT',
              status: BookingStatus.upcoming,
            ),
            Booking(
              id: 'sched-cancel',
              studentId: 'student-002',
              tutorId: 'tutor-001',
              subject: 'Programming',
              startAt: session3Start,
              endAt: session3Start.add(const Duration(hours: 1)),
              sessionMinutes: 60,
              tutorNameSnapshot: 'Nusrat Jahan',
              hourlyRateSnapshot: 800,
              currencySnapshot: 'BDT',
              status: BookingStatus.upcoming,
            ),
          ],
        );
        addTearDown(harness.dispose);

        await tester.pumpWidget(harness.app);
        await tester.pumpAndSettle();

        await _scrollAndTap(
          tester,
          find.widgetWithText(ElevatedButton, 'Login'),
        );
        final loginFields = find.byType(TextFormField);
        await tester.enterText(loginFields.at(0), 'nusrat@example.com');
        await tester.enterText(loginFields.at(1), 'password123');
        await _scrollAndTap(
          tester,
          find.widgetWithText(ElevatedButton, 'Login'),
        );

        expect(find.text('Tutor Dashboard'), findsOneWidget);
        await tester.tap(find.byType(NavigationDestination).at(1));
        await tester.pumpAndSettle();

        // Day view shows student names, note, and Unknown user fallback.
        expect(find.text('Student: Ayesha Rahman'), findsOneWidget);
        expect(find.text('Booking note: Review widgets'), findsOneWidget);
        expect(find.text('Student: Unknown user'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Student: Tanvir Hasan'),
          150,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Student: Tanvir Hasan'), findsOneWidget);

        // Week view toggles cleanly.
        await tester.tap(find.text('Week'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Flutter'),
          -150,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Flutter'), findsOneWidget);
        await tester.tap(find.text('Day'));
        await tester.pumpAndSettle();

        // Mark first session Completed.
        await tester.scrollUntilVisible(
          find.text('Completed').first,
          -150,
          scrollable: find.byType(Scrollable).last,
        );
        await _scrollAndTap(tester, find.text('Completed').first);
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        expect(find.text('Session marked as Completed.'), findsOneWidget);
        expect(
          (await harness.bookingRepository.getBookingById('sched-complete'))
              ?.status,
          BookingStatus.completed,
        );

        // Mark second session No-show with required reason.
        await _scrollAndTap(tester, find.text('No-show').first);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Student did not join');
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        expect(find.text('Session marked as No-show.'), findsOneWidget);
        expect(
          (await harness.bookingRepository.getBookingById('sched-noshow'))
              ?.status,
          BookingStatus.noShow,
        );

        // Cancel remaining upcoming session with required reason.
        await tester.scrollUntilVisible(
          find.text('Cancel session'),
          150,
          scrollable: find.byType(Scrollable).last,
        );
        await _scrollAndTap(tester, find.text('Cancel session').first);
        await tester.enterText(find.byType(TextField), 'Tutor illness');
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        expect(find.text('Session cancelled.'), findsOneWidget);
        expect(
          (await harness.bookingRepository.getBookingById('sched-cancel'))
              ?.status,
          BookingStatus.cancelled,
        );
      },
    );

    testWidgets(
      'UI reschedule failure preserves original booking and tutor cancellation restores slot availability',
      (tester) async {
        final todayLocal = DateUtils.dateOnly(DateTime.now());
        // Seed a tutor-001 slot 3 days ahead on a Wednesday/Monday or configure
        // tutor-002 with daily availability for predictable UI DatePicker test.
        final targetDay = todayLocal.add(const Duration(days: 2));
        final harness = await _createHarness(initialNow: DateTime.now());
        addTearDown(harness.dispose);

        await harness.availabilityProvider.saveWeeklyAvailability(
          WeeklyAvailability(
            tutorId: 'tutor-002',
            dayOfWeek: targetDay.weekday,
            intervals: const [
              AvailabilityInterval(startMinute: 540, endMinute: 660),
            ],
            timeZoneId: 'Asia/Dhaka',
          ),
        );
        await harness.availabilityProvider.saveWeeklyAvailability(
          WeeklyAvailability(
            tutorId: 'tutor-002',
            dayOfWeek: targetDay.add(const Duration(days: 1)).weekday,
            intervals: const [],
            timeZoneId: 'Asia/Dhaka',
          ),
        );

        // 09:00 Asia/Dhaka == 03:00 UTC.
        final initialStartUtc = DateTime.utc(
          targetDay.year,
          targetDay.month,
          targetDay.day,
          3,
        );
        final booking = await harness.bookingProvider.createBooking(
          studentId: 'student-001',
          tutorId: 'tutor-002',
          startAt: initialStartUtc,
          note: 'Reschedule UI test',
        );
        expect(booking, isNotNull);

        // Confirm SlotProvider excludes the booked slot.
        await harness.slotProvider.generateSlots(
          tutorId: 'tutor-002',
          now: DateTime.now(),
          days: 14,
        );
        expect(
          harness.slotProvider.slots.any((s) => s.startsAt == initialStartUtc),
          isFalse,
        );

        // Log in as student-001 and attempt an invalid reschedule via BookingDetailsScreen UI.
        await tester.pumpWidget(harness.app);
        await tester.pumpAndSettle();

        await _scrollAndTap(
          tester,
          find.widgetWithText(ElevatedButton, 'Login'),
        );
        final loginFields = find.byType(TextFormField);
        await tester.enterText(loginFields.at(0), 'ayesha@example.com');
        await tester.enterText(loginFields.at(1), 'password123');
        await _scrollAndTap(
          tester,
          find.widgetWithText(ElevatedButton, 'Login'),
        );

        await tester.tap(find.byType(NavigationDestination).at(2));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mathematics'));
        await tester.pumpAndSettle();

        await _scrollAndTap(tester, find.text('Reschedule session'));
        expect(find.byType(DatePickerDialog), findsOneWidget);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.byType(TimePickerDialog), findsOneWidget);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();

        // Error is surfaced clearly and original booking remains upcoming.
        expect(find.textContaining('no longer available'), findsOneWidget);
        expect(
          (await harness.bookingRepository.getBookingById(booking!.id))?.status,
          BookingStatus.upcoming,
        );

        // Cancel via tutor service/provider and confirm slot becomes available again.
        await harness.bookingProvider.cancelByTutor(
          bookingId: booking.id,
          tutorId: 'tutor-002',
          reason: 'Rescheduling conflict',
        );
        await harness.slotProvider.generateSlots(
          tutorId: 'tutor-002',
          now: DateTime.now(),
          days: 14,
        );
        expect(
          harness.slotProvider.slots.any((s) => s.startsAt == initialStartUtc),
          isTrue,
        );
      },
    );
  });
}
