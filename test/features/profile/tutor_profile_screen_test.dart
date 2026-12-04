import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/repositories/tutor_repository.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/core/providers/booking_scope.dart';
import 'package:tutortime/core/widgets/app_error_state.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';
import 'package:tutortime/features/profile/presentation/screens/tutor_profile_screen.dart';

class _FailingTutorRepository implements TutorRepository {
  bool failRead = true;
  bool failWrite = true;

  @override
  Future<List<TutorProfile>> getAllTutors() async => const [];

  @override
  Future<TutorProfile?> getTutorById(String tutorId) async {
    if (failRead) {
      throw StateError('Network error loading tutor profile.');
    }
    return TutorProfile(
      userId: tutorId,
      subjects: const ['Recovered Subject'],
      biography: 'Recovered bio.',
      sessionMinutes: 30,
      hourlyRate: 700,
      currency: 'BDT',
    );
  }

  @override
  Future<void> saveTutorProfile(TutorProfile profile) async {
    if (failWrite) {
      throw StateError('Permission denied saving tutor profile.');
    }
  }
}

void main() {
  late AuthProvider auth;
  late InMemoryTutorRepository tutorRepository;

  setUp(() async {
    tutorRepository = InMemoryTutorRepository();

    auth = AuthProvider(
      authRepository: InMemoryAuthRepository(),
      studentRepository: InMemoryStudentRepository(),
      tutorRepository: tutorRepository,
    );

    final registered = await auth.register(
      name: 'Rayhanul Islam',
      email: 'tutor@example.com',
      password: 'password123',
      role: 'Tutor',
    );

    expect(registered, isTrue);

    final saved = await auth.saveTutorProfile(
      TutorProfile(
        userId: auth.currentUser!.id,
        subjects: ['Mathematics', 'Physics'],
        biography: 'I enjoy helping students understand difficult topics.',
        sessionMinutes: 60,
        hourlyRate: 500,
        currency: 'BDT',
      ),
    );

    expect(saved, isTrue);
  });

  Widget buildTestApp() {
    return MaterialApp(
      home: AuthScope(
        notifier: auth,
        child: const Scaffold(body: TutorProfileScreen()),
      ),
    );
  }

  Future<void> openEditForm(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisibleButton(WidgetTester tester, String label) async {
    final button = find.text(label);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('displays authenticated tutor profile details', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Rayhanul Islam'), findsNWidgets(2));
    expect(find.text('Tutor'), findsNWidgets(2));
    expect(find.text('Teaching profile'), findsOneWidget);
    expect(find.text('Mathematics, Physics'), findsOneWidget);
    expect(
      find.text('I enjoy helping students understand difficult topics.'),
      findsOneWidget,
    );
    expect(find.text('60 minutes'), findsOneWidget);
    expect(find.text('BDT 500.00'), findsOneWidget);
  });

  testWidgets('shows profile photo placeholder feedback', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.byType(CircleAvatar), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Choose profile photo'));
    await tester.pumpAndSettle();

    expect(find.text('Photo upload is not available yet.'), findsOneWidget);
  });

  testWidgets('edits and saves tutor profile information', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await openEditForm(tester);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Computer Science, Java',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'I teach programming to beginners.',
    );
    await tester.enterText(find.byType(TextFormField).at(2), '800');
    await tester.enterText(find.byType(TextFormField).at(3), 'usd');

    await tapVisibleButton(tester, 'Save profile');

    expect(find.text('Computer Science, Java'), findsOneWidget);
    expect(find.text('I teach programming to beginners.'), findsOneWidget);
    expect(find.text('USD 800.00'), findsOneWidget);
    expect(find.text('Tutor profile saved successfully.'), findsOneWidget);

    final savedProfile = await tutorRepository.getTutorById(
      auth.currentUser!.id,
    );

    expect(savedProfile, isNotNull);
    expect(savedProfile!.subjects, ['Computer Science', 'Java']);
    expect(savedProfile.biography, 'I teach programming to beginners.');
    expect(savedProfile.hourlyRate, 800);
    expect(savedProfile.currency, 'USD');
  });

  testWidgets('allows selecting a 30-minute session duration', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await openEditForm(tester);

    final thirtyMinuteOption = find.descendant(
      of: find.byType(SegmentedButton<int>),
      matching: find.text('30 minutes'),
    );

    await tester.ensureVisible(thirtyMinuteOption);
    await tester.pumpAndSettle();
    await tester.tap(thirtyMinuteOption);
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
          .selected,
      contains(30),
    );
  });

  testWidgets('validates required tutor profile fields', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await openEditForm(tester);

    for (var index = 0; index < 4; index++) {
      await tester.enterText(find.byType(TextFormField).at(index), ' ');
    }

    await tapVisibleButton(tester, 'Save profile');

    expect(find.text('Please add at least one subject.'), findsOneWidget);
    expect(find.text('Please add a short biography.'), findsOneWidget);
    expect(find.text('Enter a valid rate greater than zero.'), findsOneWidget);
    expect(find.text('Currency is required.'), findsOneWidget);
  });

  testWidgets('cancel discards unsaved tutor profile changes', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await openEditForm(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Unsaved Subject');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Unsaved biography',
    );

    final thirtyMinuteOption = find.descendant(
      of: find.byType(SegmentedButton<int>),
      matching: find.text('30 minutes'),
    );

    await tester.ensureVisible(thirtyMinuteOption);
    await tester.pumpAndSettle();
    await tester.tap(thirtyMinuteOption);
    await tester.pumpAndSettle();

    await tapVisibleButton(tester, 'Cancel');

    expect(find.text('Mathematics, Physics'), findsOneWidget);
    expect(
      find.text('I enjoy helping students understand difficult topics.'),
      findsOneWidget,
    );
    expect(find.text('60 minutes'), findsOneWidget);
    expect(find.text('Changes discarded.'), findsOneWidget);
  });

  testWidgets('scrolls tutor profile when swiped upward', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await openEditForm(tester);

    final saveButton = find.text('Save profile');
    final positionBefore = tester.getTopLeft(saveButton).dy;

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();

    final positionAfter = tester.getTopLeft(saveButton).dy;

    expect(positionAfter, lessThan(positionBefore));
  });

  testWidgets('displays safe fallback when tutor profile is missing', (
    tester,
  ) async {
    final missingAuth = AuthProvider(
      authRepository: InMemoryAuthRepository(),
      studentRepository: InMemoryStudentRepository(),
      tutorRepository: InMemoryTutorRepository(),
    );
    await missingAuth.register(
      name: 'New Tutor',
      email: 'newtutor@example.com',
      password: 'password123',
      role: 'Tutor',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AuthScope(
          notifier: missingAuth,
          child: const Scaffold(body: TutorProfileScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Complete profile'), findsOneWidget);
    expect(
      find.textContaining('Your teaching profile is not complete yet.'),
      findsOneWidget,
    );
  });

  testWidgets('displays error state with retry when tutor profile load fails', (
    tester,
  ) async {
    final failingRepo = _FailingTutorRepository();
    final failingAuth = AuthProvider(
      authRepository: InMemoryAuthRepository(),
      studentRepository: InMemoryStudentRepository(),
      tutorRepository: failingRepo,
    );
    await failingAuth.register(
      name: 'Rayhanul Islam',
      email: 'tutor@example.com',
      password: 'password123',
      role: 'Tutor',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AuthScope(
          notifier: failingAuth,
          child: const Scaffold(body: TutorProfileScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppErrorState), findsOneWidget);
    expect(find.text('Unable to load profile'), findsOneWidget);

    failingRepo.failRead = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.byType(AppErrorState), findsNothing);
    expect(find.text('Recovered Subject'), findsOneWidget);
  });

  testWidgets('shows error and keeps edit form open when save fails', (
    tester,
  ) async {
    final failingRepo = _FailingTutorRepository()..failRead = false;
    final failingAuth = AuthProvider(
      authRepository: InMemoryAuthRepository(),
      studentRepository: InMemoryStudentRepository(),
      tutorRepository: failingRepo,
    );
    await failingAuth.register(
      name: 'Rayhanul Islam',
      email: 'tutor@example.com',
      password: 'password123',
      role: 'Tutor',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AuthScope(
          notifier: failingAuth,
          child: const Scaffold(body: TutorProfileScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await openEditForm(tester);
    await tapVisibleButton(tester, 'Save profile');

    expect(
      find.text('Permission denied saving tutor profile.'),
      findsOneWidget,
    );
    expect(find.text('Save profile'), findsOneWidget);
  });

  testWidgets('displays Sessions taught stat card and Logout button', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Sessions taught'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
  });

  testWidgets('displays accurate Sessions taught count from BookingScope', (
    tester,
  ) async {
    final tutorId = auth.currentUser!.id;
    final bookingRepo = InMemoryBookingRepository(
      initialBookings: [
        Booking(
          id: 't-completed-1',
          studentId: 'student-1',
          tutorId: tutorId,
          subject: 'Mathematics',
          startAt: DateTime.utc(2027, 1, 10, 10),
          endAt: DateTime.utc(2027, 1, 10, 11),
          sessionMinutes: 60,
          tutorNameSnapshot: 'Rayhanul Islam',
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.completed,
        ),
        Booking(
          id: 't-completed-2',
          studentId: 'student-2',
          tutorId: tutorId,
          subject: 'Physics',
          startAt: DateTime.utc(2027, 1, 11, 10),
          endAt: DateTime.utc(2027, 1, 11, 11),
          sessionMinutes: 60,
          tutorNameSnapshot: 'Rayhanul Islam',
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.completed,
        ),
        Booking(
          id: 't-upcoming',
          studentId: 'student-3',
          tutorId: tutorId,
          subject: 'Mathematics',
          startAt: DateTime.utc(2027, 1, 12, 10),
          endAt: DateTime.utc(2027, 1, 12, 11),
          sessionMinutes: 60,
          tutorNameSnapshot: 'Rayhanul Islam',
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.upcoming,
        ),
        Booking(
          id: 't-cancelled',
          studentId: 'student-4',
          tutorId: tutorId,
          subject: 'Chemistry',
          startAt: DateTime.utc(2027, 1, 13, 10),
          endAt: DateTime.utc(2027, 1, 13, 11),
          sessionMinutes: 60,
          tutorNameSnapshot: 'Rayhanul Islam',
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.cancelled,
        ),
      ],
    );
    final bookingProvider = BookingProvider(
      bookingService: BookingService(
        bookingRepository: bookingRepo,
        availabilityRepository: InMemoryAvailabilityRepository(),
        tutorRepository: InMemoryTutorRepository(),
        tutorNames: {tutorId: 'Rayhanul Islam'},
      ),
      bookingRepository: bookingRepo,
    );
    addTearDown(bookingProvider.dispose);
    bookingProvider.watchTutorBookings(
      tutorId,
      rangeStart: DateTime.utc(2027, 1, 1),
      rangeEnd: DateTime.utc(2027, 2, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AuthScope(
          notifier: auth,
          child: BookingScope(
            notifier: bookingProvider,
            child: const Scaffold(body: TutorProfileScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sessions taught'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });
}
