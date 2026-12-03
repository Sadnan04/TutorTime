import 'package:flutter/material.dart';

import 'core/di/app_dependencies.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/firebase/firebase_clients.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/auth_scope.dart';
import 'core/providers/availability_provider.dart';
import 'core/providers/availability_scope.dart';
import 'core/providers/booking_provider.dart';
import 'core/providers/booking_scope.dart';
import 'core/providers/slot_scope.dart';
import 'core/providers/tutor_discovery_scope.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_error_state.dart';
import 'features/booking/slot_provider.dart';
import 'features/navigation/presentation/widgets/role_navigation.dart';
import 'features/tutor_discovery/tutor_discovery_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _launchApp();
}

Future<void> _launchApp() async {
  final app = await createStartupApp(onRetry: _launchApp);
  runApp(app);
}

/// Initializes Firebase and constructs the root widget, surfacing startup
/// failures cleanly instead of terminating silently.
Future<Widget> createStartupApp({
  FirebaseBootstrap? bootstrap,
  VoidCallback? onRetry,
}) async {
  try {
    final clients = await (bootstrap ?? FirebaseBootstrap()).initialize();
    final dependencies = AppDependencies.firebase(clients);
    await dependencies.providers.auth.initialize();
    return TutorTimeApp.fromDependencies(dependencies);
  } on FirebaseInitializationException catch (error) {
    return TutorTimeStartupErrorApp(message: error.message, onRetry: onRetry);
  } catch (_) {
    return TutorTimeStartupErrorApp(
      message:
          'Unable to start TutorTime due to a Firebase initialization error.',
      onRetry: onRetry,
    );
  }
}

/// Builds the TutorTime application wired with Firebase-backed repositories
/// through the centralized [AppDependencies] composition root.
TutorTimeApp buildFirebaseTutorTimeApp({
  required FirebaseClients firebaseClients,
}) {
  final dependencies = AppDependencies.firebase(firebaseClients);
  return TutorTimeApp.fromDependencies(dependencies);
}

/// Builds the TutorTime application wired with local in-memory repositories
/// through the centralized [AppDependencies] composition root.
Future<TutorTimeApp> buildLocalTutorTimeApp({
  FirebaseClients? firebaseClients,
}) async {
  final dependencies = await AppDependencies.local(
    firebaseClients: firebaseClients,
  );
  return TutorTimeApp.fromDependencies(dependencies);
}

class TutorTimeStartupErrorApp extends StatelessWidget {
  const TutorTimeStartupErrorApp({
    super.key,
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TutorTime',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: Scaffold(
        body: SafeArea(
          child: AppErrorState(
            title: 'Unable to initialize Firebase',
            message: message,
            onRetry: onRetry,
            retryLabel: 'Retry',
          ),
        ),
      ),
    );
  }
}

class TutorTimeApp extends StatelessWidget {
  const TutorTimeApp({
    super.key,
    this.firebaseClients,
    required this.authProvider,
    required this.tutorDiscoveryProvider,
    required this.availabilityProvider,
    required this.slotProvider,
    required this.bookingProvider,
  });

  factory TutorTimeApp.fromDependencies(
    AppDependencies dependencies, {
    Key? key,
  }) {
    return TutorTimeApp(
      key: key,
      firebaseClients: dependencies.firebaseClients,
      authProvider: dependencies.providers.auth,
      tutorDiscoveryProvider: dependencies.providers.tutorDiscovery,
      availabilityProvider: dependencies.providers.availability,
      slotProvider: dependencies.providers.slot,
      bookingProvider: dependencies.providers.booking,
    );
  }

  final FirebaseClients? firebaseClients;
  final AuthProvider authProvider;
  final TutorDiscoveryProvider tutorDiscoveryProvider;
  final AvailabilityProvider availabilityProvider;
  final SlotProvider slotProvider;
  final BookingProvider bookingProvider;

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      notifier: authProvider,
      child: TutorDiscoveryScope(
        notifier: tutorDiscoveryProvider,
        child: AvailabilityScope(
          notifier: availabilityProvider,
          child: SlotScope(
            notifier: slotProvider,
            child: BookingScope(
              notifier: bookingProvider,
              child: MaterialApp(
                title: 'TutorTime',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: ThemeMode.system,
                home: const AuthGate(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
