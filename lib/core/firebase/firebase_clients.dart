import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Injectable container for initialized Firebase SDK clients.
class FirebaseClients {
  const FirebaseClients({
    required this.app,
    required this.auth,
    required this.firestore,
    this.functionsEmulatorOrigin,
  });

  /// Creates [FirebaseClients] bound to [app], allowing optional test overrides.
  factory FirebaseClients.fromApp(
    FirebaseApp app, {
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    String? functionsEmulatorOrigin,
  }) {
    return FirebaseClients(
      app: app,
      auth: auth ?? FirebaseAuth.instanceFor(app: app),
      firestore: firestore ?? FirebaseFirestore.instanceFor(app: app),
      functionsEmulatorOrigin: functionsEmulatorOrigin,
    );
  }

  final FirebaseApp app;
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final String? functionsEmulatorOrigin;
}
