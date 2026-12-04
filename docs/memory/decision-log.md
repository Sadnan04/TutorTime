# TutorTime Decision Log

-   Project uses Flutter/Dart for Android and iOS (`com.tutortime.tutortime`).
-   Backend uses Firebase Authentication and Cloud Firestore (`tutortime-dev-1234`), with central composition in `lib/core/di/app_dependencies.dart`.
-   State management uses `Provider`/`ChangeNotifier` across `AuthProvider`, `TutorDiscoveryProvider`, `AvailabilityProvider`, `SlotProvider`, and `BookingProvider`.
-   Trusted booking mutations (`createBooking`, `cancelBooking`, `rescheduleBooking`, `updateBookingOutcome`) run as Firebase Cloud Functions v2 callables in `asia-south1` when `--dart-define=USE_CLOUD_FUNCTIONS=true` or `--dart-define=USE_FIREBASE_EMULATORS=true`; in default Spark-plan real-Firebase mode without Blaze billing, `AppDependencies.firebase` runs validated client Firestore batch writes alongside `/booked_slots` occupied-window mirrors and participant-isolated `firestore.rules`.
-   Per-student concurrency serialization, cross-tutor overlap detection, and the 3-upcoming-booking limit use atomic transactions on `/student_booking_guards/{studentId}`.
-   Deterministic booking IDs (`tutorId_startAtMicros`) prevent double-booking a tutor slot; cancelled slots remain status-preserved and previous versions archive to `/bookings/{bookingId}/history` on rebook.
-   Booking history is preserved in immutable `booking_events` written exclusively server-side.
-   Tutor weekly availability uses a persisted tutor IANA timezone (`timeZoneId`); appointment instants are stored in UTC; UI displays viewer-device local time (`DateTime.toLocal()`).
-   `firestore.rules` blocks `/users` collection enumeration (`allow list: if false`); user display names are fetched by explicit document IDs (`getUserNamesByIds`, `getTutorUsersByIds`) with `'Unknown user'` fallbacks.
-   Both student bookings and tutor schedule views use cursor/limit-bounded Firestore `.snapshots()` streams owned and lifecycle-managed by `BookingProvider` (`reset()` on logout and `dispose()` cleanup).
-   Team size is three.
-   See `docs/architecture/decisions/` for formal ADRs.
