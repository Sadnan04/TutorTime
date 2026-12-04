# TutorTime Final Verification & Handover Checklist

## 1. Architecture & Security Invariants

- **Strict Layering:** `UI -> Provider -> Repository/Service -> Firebase` (`grep -rn "cloud_firestore\|firebase_auth" lib/features/ lib/core/widgets/ lib/core/providers/` clean).
- **Providers & Real-Time Streams:** `AuthProvider`, `TutorDiscoveryProvider`, `AvailabilityProvider`, `SlotProvider`, and `BookingProvider` wired centrally in `lib/core/di/app_dependencies.dart`. `BookingProvider` owns both live Firestore `.snapshots()` subscriptions (`watchBookingsForStudent`, `watchBookingsForTutor`), cancels/clears on logout & `dispose()`, and surfaces stream errors cleanly.
- **Trusted Booking Mutations:** Client never writes `/bookings`, `/booking_events`, or `/student_booking_guards` directly (blocked in `firestore.rules`). All create/cancel/reschedule/outcome transitions go through callable Cloud Functions in `functions/src/index.ts` (`asia-south1`).
- **Time & Booking Rules:** Deterministic booking IDs (`tutorId_startAtMicros`), per-student transactional serialization (`/student_booking_guards/{studentId}`), max 3 upcoming active bookings per student, zero cross-tutor overlaps, 1-hour booking lead-time cutoff, 2-hour student cancellation cutoff, immutable `booking_events`, and persisted tutor IANA `timeZoneId` with UTC storage + viewer-local rendering.

## 2. Automated Verification Matrix

| Suite | Command | Expected Outcome |
| --- | --- | --- |
| Formatting | `dart format .` | Zero unformatted files |
| Static Analysis | `flutter analyze --no-pub` | Zero issues |
| Flutter Unit, Widget & Integration Tests | `flutter test` | All tests pass (`449` tests as of `TUT-019`) |
| Cloud Functions Lint & Build | `npm --prefix functions run lint && npm --prefix functions run build` | Zero TypeScript errors |
| Cloud Functions Unit Suite | `npm --prefix functions test` | `21/21` tests pass |
| Firestore Rules Emulator Suite | `npm --prefix functions run test:rules` (OpenJDK 21+) | All `4` rules test groups pass |

## 3. Platform Verification Status

- **Android:** Verified via `flutter build apk --debug --no-pub` (`build/app/outputs/flutter-apk/app-debug.apk`) and cold launch on Android 16 emulator (`emulator-5554`, `com.tutortime.tutortime/.MainActivity`).
- **iOS:** Pending verification on a macOS workstation with full Xcode (`xcrun simctl` unavailable on current build host).

## 4. Handover Steps Before Final Submission

1. Review and merge stacked PRs (`feature/TUT-002-*` through `feature/TUT-020-*`) cleanly into `main`.
2. Verify `tutor_profile` and student demo accounts exist in Firebase Auth/Firestore for live evaluation, or run against the Firebase Emulator Suite (`firebase emulators:start`).
3. Deploy rules and indexes (`firebase deploy --only firestore:rules,firestore:indexes`) and, if Blaze billing is enabled, deploy Cloud Functions (`firebase deploy --only functions`).
4. Run an iOS Simulator smoke launch (`flutter run -d ios`) on a machine with full Xcode installed.
5. Update `docs/memory/pending-decisions.md` once team member ticket ownership and submission deliverables are confirmed with the instructor.
