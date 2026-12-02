import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/features/profile/presentation/screens/tutor_profile_screen.dart';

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
}
