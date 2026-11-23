# TutorTime Decision Log

-   Project uses Flutter/Dart for Android and iOS.
-   Backend uses Firebase Authentication and Cloud Firestore.
-   State management uses Provider/ChangeNotifier.
-   Firebase Cloud Functions are allowed for trusted booking operations.
-   Booking history is preserved in immutable `booking_events`.
-   Tutor weekly availability uses a persisted tutor IANA timezone;
    appointment instants are UTC; UI displays viewer-device local time.
-   Team size is three.
-   See `docs/architecture/decisions/` for formal ADRs.
