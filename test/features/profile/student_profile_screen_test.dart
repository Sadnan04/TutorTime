import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/repositories/student_repository.dart';
import 'package:tutortime/core/domain/student_profile.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/core/providers/booking_scope.dart';
import 'package:tutortime/core/widgets/app_error_state.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';
import 'package:tutortime/features/profile/presentation/screens/student_profile_screen.dart';

class _FailingStudentRepository implements StudentRepository {
  bool failRead = true;
  bool failWrite = true;

  @override
  Future<StudentProfile?> getStudentProfileByUserId(String userId) async {
    if (failRead) {
      throw StateError('Network error loading student profile.');
    }
    return StudentProfile(
      userId: userId,
      educationLevel: 'Recovered Education',
      learningGoals: const ['Recovered Goal'],
    );
  }

  @override
  Future<void> saveStudentProfile(StudentProfile profile) async {
    if (failWrite) {
      throw StateError('Permission denied saving student profile.');
    }
  }
}

void main() {
  late AuthProvider auth;
  late InMemoryStudentRepository studentRepository;

  setUp(() async {
    studentRepository = InMemoryStudentRepository();

    auth = AuthProvider(
      authRepository: InMemoryAuthRepository(),
      studentRepository: studentRepository,
      tutorRepository: InMemoryTutorRepository(),
    );

    await auth.register(
      name: 'Taylor Student',
      email: 'student@example.com',
      password: 'password123',
      role: 'Student',
    );
  });

  Widget buildTestApp() {
    return MaterialApp(
      home: AuthScope(
        notifier: auth,
        child: const Scaffold(body: StudentProfileScreen()),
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

  testWidgets('displays authenticated student details', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Taylor Student'), findsNWidgets(2));
    expect(find.text('Student'), findsNWidgets(2));
    expect(find.text('Learning profile'), findsOneWidget);
    expect(find.text('Not added yet'), findsNWidgets(2));
  });

  testWidgets('shows profile photo placeholder feedback', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.byType(CircleAvatar), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Choose profile photo'));
    await tester.pumpAndSettle();

    expect(find.text('Photo upload is not available yet.'), findsOneWidget);
  });

  testWidgets('saves student learning profile', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await openEditForm(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Undergraduate');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Mathematics, Exam preparation',
    );

    await tapVisibleButton(tester, 'Save profile');

    expect(find.text('Undergraduate'), findsOneWidget);
    expect(find.text('Mathematics, Exam preparation'), findsOneWidget);
    expect(find.text('Student profile saved successfully.'), findsOneWidget);

    final savedProfile = await studentRepository.getStudentProfileByUserId(
      auth.currentUser!.id,
    );

    expect(savedProfile, isNotNull);
    expect(savedProfile!.educationLevel, 'Undergraduate');
    expect(savedProfile.learningGoals, ['Mathematics', 'Exam preparation']);
  });

  testWidgets('validates empty education level', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await openEditForm(tester);

    await tester.enterText(find.byType(TextFormField).at(0), ' ');
    await tester.enterText(find.byType(TextFormField).at(1), 'Mathematics');

    await tapVisibleButton(tester, 'Save profile');

    expect(find.text('Education level is required.'), findsOneWidget);
  });

  testWidgets('validates empty learning goals', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await openEditForm(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Undergraduate');
    await tester.enterText(find.byType(TextFormField).at(1), ' ,  ');

    await tapVisibleButton(tester, 'Save profile');

    expect(find.text('Please add at least one learning goal.'), findsOneWidget);
  });

  testWidgets('cancel discards unsaved changes', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await openEditForm(tester);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Unsaved education',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Unsaved goal');

    await tapVisibleButton(tester, 'Cancel');

    expect(find.text('Not added yet'), findsNWidgets(2));
    expect(find.text('Unsaved education'), findsNothing);
    expect(find.text('Changes discarded.'), findsOneWidget);
  });

  testWidgets('loads previously saved student profile', (tester) async {
    final userId = auth.currentUser!.id;

    await studentRepository.saveStudentProfile(
      StudentProfile(
        userId: userId,
        educationLevel: 'College',
        learningGoals: ['Physics', 'Chemistry'],
      ),
    );

    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('College'), findsOneWidget);
    expect(find.text('Physics, Chemistry'), findsOneWidget);
  });

  testWidgets(
    'displays error state with retry when student profile load fails',
    (tester) async {
      final failingRepo = _FailingStudentRepository();
      final failingAuth = AuthProvider(
        authRepository: InMemoryAuthRepository(),
        studentRepository: failingRepo,
        tutorRepository: InMemoryTutorRepository(),
      );
      await failingAuth.register(
        name: 'Taylor Student',
        email: 'student@example.com',
        password: 'password123',
        role: 'Student',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AuthScope(
            notifier: failingAuth,
            child: const Scaffold(body: StudentProfileScreen()),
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
      expect(find.text('Recovered Education'), findsOneWidget);
    },
  );

  testWidgets('shows error and keeps edit form open when save fails', (
    tester,
  ) async {
    final failingRepo = _FailingStudentRepository()..failRead = false;
    final failingAuth = AuthProvider(
      authRepository: InMemoryAuthRepository(),
      studentRepository: failingRepo,
      tutorRepository: InMemoryTutorRepository(),
    );
    await failingAuth.register(
      name: 'Taylor Student',
      email: 'student@example.com',
      password: 'password123',
      role: 'Student',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AuthScope(
          notifier: failingAuth,
          child: const Scaffold(body: StudentProfileScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await openEditForm(tester);
    await tapVisibleButton(tester, 'Save profile');

    expect(
      find.text('Permission denied saving student profile.'),
      findsOneWidget,
    );
    expect(find.text('Save profile'), findsOneWidget);
  });

  testWidgets('displays Sessions booked stat card and Logout button', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Sessions booked'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
  });

  testWidgets('displays accurate Sessions booked count from BookingScope', (
    tester,
  ) async {
    final studentId = auth.currentUser!.id;
    final bookingRepo = InMemoryBookingRepository(
      initialBookings: [
        Booking(
          id: 'b-upcoming',
          studentId: studentId,
          tutorId: 'tutor-1',
          subject: 'Mathematics',
          startAt: DateTime.utc(2027, 2, 1, 10),
          endAt: DateTime.utc(2027, 2, 1, 11),
          sessionMinutes: 60,
          tutorNameSnapshot: 'Dr. Karim',
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.upcoming,
        ),
        Booking(
          id: 'b-completed',
          studentId: studentId,
          tutorId: 'tutor-1',
          subject: 'Physics',
          startAt: DateTime.utc(2027, 1, 10, 10),
          endAt: DateTime.utc(2027, 1, 10, 11),
          sessionMinutes: 60,
          tutorNameSnapshot: 'Dr. Karim',
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.completed,
        ),
        Booking(
          id: 'b-cancelled',
          studentId: studentId,
          tutorId: 'tutor-1',
          subject: 'Chemistry',
          startAt: DateTime.utc(2027, 1, 12, 10),
          endAt: DateTime.utc(2027, 1, 12, 11),
          sessionMinutes: 60,
          tutorNameSnapshot: 'Dr. Karim',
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
        tutorNames: const {'tutor-1': 'Dr. Karim'},
      ),
      bookingRepository: bookingRepo,
    );
    addTearDown(bookingProvider.dispose);
    bookingProvider.watchStudentBookings(studentId);

    await tester.pumpWidget(
      MaterialApp(
        home: AuthScope(
          notifier: auth,
          child: BookingScope(
            notifier: bookingProvider,
            child: const Scaffold(body: StudentProfileScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sessions booked'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });
}
