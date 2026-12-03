import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Injectable container for initialized Firebase SDK clients.
class FirebaseClients {
  const FirebaseClients({
    required this.app,
    required this.auth,
    required this.firestore,
  });

  /// Creates [FirebaseClients] bound to [app], allowing optional test overrides.
  factory FirebaseClients.fromApp(
    FirebaseApp app, {
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) {
    return FirebaseClients(
      app: app,
      auth: auth ?? FirebaseAuth.instanceFor(app: app),
      firestore: firestore ?? FirebaseFirestore.instanceFor(app: app),
    );
  }

  final FirebaseApp app;
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
}
