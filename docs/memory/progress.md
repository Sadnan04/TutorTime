# TutorTime Progress

## Current state

- PRD finalized as planning baseline v1.0 and remains the requirements source of truth.
- ADR-001 through ADR-015 recorded and accepted.
- Six reviewer findings resolved by approved decisions.
- 8 product epics retained.
- Revised local-first roadmap approved with 34 tickets (TUT-001 through TUT-034).
- TUT-001 (Initialize Flutter project) completed and merged into `main` through PR #2.
- TUT-021 (Design system and reusable widgets) completed and merged through PR #5.
- TUT-022 (App navigation and dashboard shells) completed and merged through PR #7.
- TUT-023 (Login and registration UI) completed and merged through PR #9.
- TUT-024 (Student and Tutor Profile UI) completed and merged through implementation PR #11 and its follow-up PR.
- Flutter Android and iOS project structures generated.
- Flutter dependencies installed successfully.
- Android emulator build, installation, and launch verified.
- README setup and run instructions updated.
- Local-first development sequence approved:
  - Phase 0: Flutter foundation (TUT-001).
  - Phase 1: Flutter UI (TUT-021–TUT-028).
  - Phase 2: Local business logic (TUT-029–TUT-032).
  - Phase 3: Local testing (TUT-033–TUT-034).
  - Phase 4: Firebase integration (TUT-002–TUT-018).
  - Phase 5: Final integration testing and handover (TUT-019–TUT-020).
- Firebase project not configured or connected. Firebase setup and integration remain deferred until local testing is complete.
- Local authentication and persistence will be prototype implementations, not production-ready multi-user services.

## TUT-021 completion

- Implementation completed and merged into `main` through PR #5.
- Post-merge `flutter analyze` passed with no issues.
- Post-merge `flutter test` passed: all 52 tests passed.
- Ticket acceptance criteria and implementation evidence updated.
- `docs/planning/ticket-index.json` validated: 34 declared tickets, 34 indexed records, and TUT-021 marked Completed.

## TUT-022 completion

- Implementation completed and merged into `main` through PR #7.
- Implemented separate student and tutor dashboard shells with four navigation destinations each.
- Added temporary prototype-only role selection, Material 3 NavigationBar, IndexedStack state preservation, and Android back-navigation behavior.
- Post-merge `flutter analyze` passed with no issues.
- Post-merge `flutter test` passed: all 61 tests passed.
- Dart formatting completed: `dart format .` (32 files checked).
- Ticket acceptance criteria and implementation evidence updated.
- `docs/planning/ticket-index.json` validated: 34 declared tickets, 34 indexed records, and TUT-022 marked Completed.
- Dashboard screenshots were not captured.
- Firebase authentication and production role verification remain deferred.

## TUT-023 completion

- Login and registration UI implementation completed and merged into `main` through PR #9.
- Merge commit: `a4244aa`.
- Welcome screen provides Login and Create Account actions; direct dashboard navigation was removed.
- Login and registration screens include client-side validation, password visibility controls, role selection, and navigation.
- Password recovery is represented by a non-functional placeholder.
- Form submissions display prototype notices and do not claim successful authentication or account creation.
- Shared AppButton loading and disabled behavior is covered by `test/core/widgets/app_button_test.dart`.
- Login widget tests are in `test/features/auth/login_screen_test.dart`.
- Registration widget tests are in `test/features/auth/registration_screen_test.dart`.
- Screenshots verified: `docs/evidence/TUT-023/welcome.png`, `login.png`, and `registration.png`.
- Dart formatting passed: 38 files checked, 0 changed.
- `flutter analyze` passed with no issues.
- `flutter test` passed: all 77 tests passed.
- Post-merge analysis and all 77 tests passed again on `main`.
- All 24 ticket acceptance criteria reviewed and checked.
- `docs/planning/ticket-index.json` validated: 34 declared tickets, 34 indexed records, 34 unique IDs, and TUT-023 marked Completed.
- Firebase authentication, persistent accounts, and real password recovery remain out of scope.

## TUT-024 completion

- Student and tutor profile UI completed and merged into `main`.
- All 23 acceptance criteria reviewed and checked.
- Student and tutor screenshots recorded under `docs/evidence/TUT-024/`.
- `flutter analyze` passed with no issues.
- `flutter test` passed: all 101 tests passed.
- Dart formatting passed for the reviewed files.
- Profile implementation scan found no Firebase, remote-service, or persistent-storage calls.
- Tutor profile scrolling regression test added and verified.
- Ticket index updated with TUT-024 marked Completed.

## TUT-032 completion

- Local booking lifecycle, overlap protection, cancellation, rescheduling, and lifecycle history implemented.
- All 24 acceptance criteria reviewed and checked in 	ickets/TUT-032.md.
- BookingService tests: 17 passed; BookingProvider tests: 3 passed.
- Full project verification: `flutter test` passed with all 342 tests; `flutter analyze` reported no issues.
- Prototype limitations documented: in-memory data and same-service-instance serialization only; no distributed or multi-device booking guarantees.
- docs/planning/task-map.md and docs/planning/ticket-index.json updated to Completed.
## Next action

- `TUT-002` (Firebase project and platform apps) in progress on `feature/TUT-002-firebase-project-setup`:
  - Created Firebase project `tutortime-dev-1234`, registered Android and iOS apps (`com.tutortime.tutortime`) via FlutterFire, created `.firebaserc`, enabled Email/Password Auth in `firebase.json`, and provisioned the `(default)` Standard Firestore database in `asia-south1`.
  - Remaining before closing `TUT-002`: confirm least-privilege team access in Firebase Console and finalize `.gitignore` config exclusions when moving to production (deferred by owner).
- `TUT-003` (Integrate Firebase SDKs) implemented on `feature/TUT-003-integrate-firebase-sdks`:
  - Added `firebase_core`, `firebase_auth`, and `cloud_firestore` to `pubspec.yaml`.
  - Added `FirebaseClients`, `FirebaseBootstrap`, `createStartupApp`, and `TutorTimeStartupErrorApp` in `lib/core/firebase/` and `lib/main.dart`.
  - Verified `dart format`, `flutter analyze --no-pub` (0 issues), `flutter test --no-pub` (349 tests passed), and live Android emulator `flutter run` (`sdk gphone64 arm64`) build/launch.
  - Remaining before closing `TUT-003`: optional iOS simulator smoke test and PR review/merge.
- `TUT-004` (Integrate Firebase repositories and dependency wiring) implemented on `feature/TUT-004-firebase-repositories-di`:
  - Added `FirestoreCollections` and `FirestoreModelConverter` in `lib/core/firebase/` reusing `TUT-029` mappers while converting Firestore `Timestamp` values, falling back to document IDs, defaulting optional/missing fields safely, and rejecting malformed required fields with `FormatException`.
  - Implemented `FirebaseAuthRepository`, `FirebaseStudentRepository`, `FirebaseTutorRepository`, `FirebaseAvailabilityRepository`, and `FirebaseBookingRepository` under `lib/core/firebase/repositories/` implementing all `TUT-029` repository contracts and normalizing Firebase errors via `firebase_repository_support.dart`.
  - Centralized repository and provider wiring in `lib/core/di/app_dependencies.dart` (`AppRepositories`, `AppProviders`, `AppDependencies`) and updated `lib/main.dart` (`createStartupApp` -> `buildFirebaseTutorTimeApp`, `buildLocalTutorTimeApp`).
  - Verified `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test --no-pub` (377 tests passed).
  - Remaining before closing `TUT-004`: PR review and merge.
- `TUT-005` (Implement authentication and role management) implemented on `feature/TUT-005-firebase-auth-roles`:
  - Added `AuthGate`, `RoleGuard`, `dashboardForRole`, and `navigateToRoleDashboard` in `lib/features/navigation/presentation/widgets/role_navigation.dart`, guarded `StudentDashboardScreen` and `TutorDashboardScreen`, and wired `createStartupApp` / `TutorTimeApp` to restore authenticated user sessions on startup.
  - Added `isInitialized`, `onSignedOut`, and error clearing to `AuthProvider`, plus `reset()` on `AvailabilityProvider`, `SlotProvider`, `TutorDiscoveryProvider`, and `BookingProvider`, invoked both from `AppDependencies` and `DashboardShell._handleLogout`.
  - Verified `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test --no-pub` (383 tests passed).
  - Remaining before closing `TUT-005`: live Firebase Auth + Firestore emulator smoke test (once Firestore rules are open/emulator configured) and PR review/merge.
- `TUT-006` (Implement student and tutor profiles) implemented on `feature/TUT-006-student-tutor-profiles`:
  - Enforced `30`/`60`-minute session duration validation in `AuthProvider.saveTutorProfile`, `FirebaseTutorRepository.saveTutorProfile`, and `TutorProfileScreen` (keeping `TutorProfileValidator` backward-compatible with local repository tests).
  - Updated `StudentProfileScreen` and `TutorProfileScreen` to surface `AppErrorState` with retry on profile load errors, keep edit mode open with error feedback when saves fail, and display `'Unknown user'` when display name is missing/blank.
  - Verified `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test --no-pub` (390 tests passed).
  - Remaining before closing `TUT-006`: live Firestore profile smoke test and PR review/merge.
- `TUT-007` (Implement tutor discovery, search, and subject filters) implemented on `feature/TUT-007-tutor-discovery`:
  - Added `TutorPage` and `PaginatedTutorRepository` (`limit = 30`, cursor-based pagination) implemented by both `InMemoryTutorRepository` and `FirebaseTutorRepository`, plus `FirebaseTutorRepository.getTutorUsersByIds` for resolving tutor identities from `/users/{uid}` with `'Unknown user'` fallback.
  - Updated `TutorDiscoveryService`, `TutorDiscoveryProvider` (`defaultPageSize = 30`, `loadMore`, `hasMore`), `AppDependencies`, `TutorDiscoveryScreen`, `TutorCard`, and `TutorDetailsScreen` to support combined search + subject filtering, bounded pagination with `Load more`, and keeping tutors without upcoming slots visible with `"No slots"`.
  - Verified `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test --no-pub` (398 tests passed).
  - Remaining before closing `TUT-007`: live Firestore discovery smoke test and PR review/merge.
- `TUT-008` (Implement weekly availability management) implemented on `feature/TUT-008-weekly-availability`:
  - Added IANA timezone validation in `WeeklyAvailabilityValidator` (with `'UTC'` support shared with `SlotGenerationService`).
  - Added `Scheduling timezone` IANA selector (`_timeZoneId` / `_savedTimeZoneId`), cancel rollback, save-error preservation (`_saveError`), and `AvailabilityProvider.isSaving` + clean error formatting.
  - Verified `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test --no-pub` (409 tests passed, including timezone persistence, double-submit protection, and booking-preservation tests).
  - Remaining before closing `TUT-008`: live Firestore availability smoke test and PR review/merge.
- `TUT-009` (Implement date-specific time-off and conflict workflow) implementation added on `feature/TUT-009-time-off-conflicts`:
  - Added `AvailabilityProvider.findOverlappingActiveBookings`, `checkTimeOffConflicts`, `clearConflicts`, and pre-save conflict blocking in `saveTimeOff` (wired with `BookingRepository` in `AppDependencies.fromRepositories`).
  - Updated `AvailabilityScreen` to preview affected upcoming bookings when time-off changes, block saving while conflicts remain, and allow resolving each conflict via `CancellationReasonDialog` + `BookingProvider.cancelByTutor` without silently removing existing bookings.
  - Added unit and widget tests in `test/core/providers/availability_provider_test.dart` and `test/features/availability/presentation/availability_screen_test.dart`.
  - Verified `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test` (412 tests passed).
  - Remaining before closing `TUT-009`: live Firestore time-off smoke test and PR review/merge.
- `TUT-010` (Integrate and validate the 14-day slot generation engine) implemented on `feature/TUT-010-slot-generation-integration`:
  - Integrated active booking exclusion (`BookingStatus.upcoming`) into `SlotGenerationService.generateSlots`, `SlotProvider.generateSlots`, `TutorDiscoveryService`, and `AppDependencies.fromRepositories` while reusing the `TUT-031` slot engine, and fixed `SlotGenerationService` `startMinute >= 1440` normalization for `23:30–00:30` midnight-crossing intervals.
  - Verified `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test` (416 tests passed, including `test/core/firebase/firebase_slot_integration_test.dart`).
  - Remaining before closing `TUT-010`: live Firestore slot-generation smoke test and PR review/merge.
- `TUT-011` (Implement trusted transactional slot booking) implemented on `feature/TUT-011-transactional-booking`:
  - Configured Firebase Cloud Functions (`functions/package.json`, `functions/tsconfig.json`, `firebase.json`) and implemented callable `createBooking` (`asia-south1`) in `functions/src/bookingLogic.ts` and `functions/src/index.ts`.
  - Validated caller authentication + student role, 1-hour slot cutoff, tutor `weekly_availability` (`timeZoneId`, DST, midnight crossing) + `time_offs`, deterministic booking ID (`tutorId_startAtMicros`), atomic commit of `/bookings/{bookingId}` and `/booking_events/{eventId}`, and cancellation-only slot reuse with `/bookings/{bookingId}/history` archival.
  - Added `TrustedBookingGateway` / `BookingConflictException` and `FirebaseTrustedBookingGateway`, wired through `BookingService`, `BookingProvider`, `AppDependencies.firebase`, and `BookingReviewScreen` (`"Just booked, pick another"` + `SlotProvider.generateSlots` refresh on conflict).
  - Verified Cloud Function lint, build, and 10 Node unit tests (`npm run lint && npm run build && npm test`), `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test` (423 tests passed).
  - Remaining before closing `TUT-011`: live Cloud Functions / emulator smoke test and PR review/merge.
- `TUT-012` (Enforce student overlap and three-booking limit) implemented on `feature/TUT-012-student-booking-limits`:
  - Updated `executeCreateBooking` and Firestore transaction adapter (`functions/src/bookingLogic.ts`, `functions/src/index.ts`, `lib/core/firebase/firestore_collections.dart`) to read and update `/student_booking_guards/{studentId}` atomically inside each booking transaction so concurrent requests for the same student serialize and retry safely.
  - Enforced server-side overlap rejection across tutors (`'You already have an overlapping session.'`) and the 3 future upcoming active bookings limit (`'You can have at most three upcoming bookings.'`), ignoring cancelled/completed/past bookings and permitting exact adjacent back-to-back boundaries.
  - Verified Cloud Function lint, build, and 16 Node unit tests (`npm run lint && npm run build && npm test`), `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test` (425 tests passed).
  - Remaining before closing `TUT-012`: live Cloud Functions / emulator smoke test and PR review/merge.
- `TUT-013` (Implement upcoming and past student bookings) implemented on `feature/TUT-013-student-bookings`:
  - Added `watchBookingsForStudent` stream support and descending `startAt` ordering/bounding on `BookingRepository`, `FirebaseBookingRepository` (with offline `FirebaseException` normalization), and `InMemoryBookingRepository`.
  - Updated `BookingProvider` to own and cancel/dispose the live `snapshots()` student booking subscription (`reset()` + `dispose()`), partition Upcoming vs Past by UTC instant + status (`BookingProvider.partitionStudentBookings`), and support 30-item pagination (`loadMoreStudentBookings`).
  - Wired `StudentDashboardScreen` -> `MyBookingsScreen` -> `BookingDetailsScreen` through `BookingScope` + `AuthScope` (removing the dashboard's hardcoded `InMemoryBookingRepository`), added `'Unknown user'` fallbacks on blank tutor snapshots, and added loading/empty/error/offline retry + `'Load more'` UI states.
  - Verified `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test` (429 tests passed).
  - Remaining before closing `TUT-013`: live Firestore bookings index/stream smoke test and PR review/merge.
- `TUT-014` (Implement cancellation and atomic rescheduling) implemented on `feature/TUT-014-cancellation-rescheduling`:
  - Implemented `cancelBooking` and `rescheduleBooking` Cloud Functions (`asia-south1`) in `functions/src/bookingLogic.ts` and `functions/src/index.ts`, enforcing role/ownership authorization, student 2-hour notice, tutor mandatory reason retention, status-only cancellation (no deletes) + immutable `bookingCancelled` / `bookingRescheduled` / `bookingCreated` events, `/student_booking_guards/{studentId}` updates, and atomic all-or-nothing replacement booking.
  - Extended `TrustedBookingGateway`, `FirebaseTrustedBookingGateway`, and `BookingService` to route trusted cancellations and atomic reschedules through Cloud Functions while preserving local prototype/unit-test fidelity.
  - Wired `BookingDetailsScreen` to `BookingScope` + `AuthScope`, disabled student cancellation within 2 hours of start time with inline explanation, displayed tutor cancellation notes prominently, and preserved the original booking intact if rescheduling fails.
  - Verified Cloud Function lint, build, and 19 Node unit tests (`npm run lint && npm run build && npm test`), `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test` (432 tests passed).
  - Remaining before closing `TUT-014`: live Cloud Functions / emulator smoke test and PR review/merge.
- `TUT-015` (Implement tutor daily and weekly schedule) implemented on `feature/TUT-015-tutor-schedule`:
  - Added optional `note` persistence on `Booking` (`BookingMapper`, `FirestoreModelConverter`, local `BookingService.createBooking`) and `watchBookingsForTutor` range-bounded queries + `getUserNamesByIds` (`'Unknown user'` fallback) on `BookingRepository`, `FirebaseBookingRepository`, and `InMemoryBookingRepository`.
  - Extended `BookingProvider` and `AppDependencies.fromRepositories` to own/cancel/dispose live tutor schedule `snapshots()` streams (`watchTutorBookings`, `loadMoreTutorBookings`, `retryTutorBookings`) and resolve student names (`studentDisplayName`).
  - Removed the inline `InMemoryBookingRepository` from `TutorDashboardScreen` and wired `TutorScheduleScreen` to `BookingScope` + `AuthScope` with Day/Week navigation, student note visibility, `'Unknown user'` fallbacks, loading/empty/error/offline retry states, and `'Load more'` pagination.
  - Verified `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test` (436 tests passed).
  - Remaining before closing `TUT-015`: live Firestore tutor range index/stream smoke test and PR review/merge.
- `TUT-016` (Implement completed, no-show, and tutor cancellation actions) implemented on `feature/TUT-016-tutor-booking-actions`:
  - Added `updateBookingOutcome` callable Cloud Function (`asia-south1`) in `functions/src/bookingLogic.ts` and `functions/src/index.ts`, verifying tutor ownership, `upcoming` -> `completed`/`noShow` transition validity, session-ended (`endAt <= now`) cutoff, mandatory non-empty reason for `noShow`, immutable `bookingCompleted`/`bookingNoShow` event creation, and `/student_booking_guards/{studentId}` count updates (alongside `cancelBooking` mandatory tutor reason validation).
  - Extended `TrustedBookingGateway`, `FirebaseTrustedBookingGateway`, and `BookingService` to route `markCompleted` and `markNoShow` through `updateBookingOutcome` when a gateway is configured.
  - Wired `TutorScheduleScreen` to `BookingProvider.markCompleted`, `markNoShow`, and `cancelByTutor`, disabling outcome finalization until the session ends and removing prototype stubs.
  - Verified Cloud Function lint, build, and 21 Node unit tests (`npm run lint && npm run build && npm test`), `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test` (439 tests passed).
  - Remaining before closing `TUT-016`: live Cloud Functions / emulator smoke test and PR review/merge.
- `TUT-017` (Implement Firestore security rules and emulator tests) implemented on `feature/TUT-017-firestore-rules`:
  - Authored least-privilege Cloud Firestore Security Rules in `firestore.rules` via `firestore-rules-author` (default-deny root, strict schema & size validators on `create`/`update`, immutable role/ownership fields, participant-only reads on `/bookings`, `/history`, `/booking_events`, zero client writes on bookings/events/guards, zero `/users` collection enumeration, and no `/student_booking_guards` client access).
  - Configured `firestore` rules/indexes and Firebase emulators in `firebase.json` and `firestore.indexes.json` (composite indexes for `(studentId ASC, startAt DESC)` and `(tutorId ASC, startAt ASC)`), updated `FirebaseBookingRepository.getUserNamesByIds` & `FirebaseTutorRepository.getTutorUsersByIds` for safe per-doc `get` lookup with graceful missing/`permission-denied` `'Unknown user'` fallback, and added `@firebase/rules-unit-testing` suite in `functions/rules-tests/firestore.rules.test.js` (`npm run test:rules`).
  - Verified live Firestore Emulator security rules suite (`npm run test:rules` with OpenJDK 21: all 4 test groups passed), `dart format`, `flutter analyze --no-pub` (0 issues), `flutter test` (439 tests passed), and Cloud Functions build + 21 unit tests.
  - Remaining before closing `TUT-017`: PR review and merge.
- `TUT-018` (Implement real-time stream lifecycle) implementation added on `feature/TUT-018-realtime-streams`:
  - Hardened `BookingProvider` (`_notify()`, `_isDisposed` guards on both student & tutor stream listeners/error handlers and async `_resolveMissingStudentNames` completion, stale-range error filtering), `InMemoryBookingRepository` (replaced `async*` `await for` with explicit `StreamController` `onListen`/`onCancel` cleanup for deterministic cancellation), and `MyBookingsScreen`/`TutorScheduleScreen` (subscription cleanup when the active user ID clears on sign-out).
  - Expanded tests in `test/core/providers/booking_provider_test.dart`, `test/core/di/app_dependencies_test.dart`, `test/features/booking_management/presentation/student_bookings_screen_test.dart`, and `test/features/booking_management/presentation/tutor_schedule_screen_test.dart` covering dual live UI updates without manual refresh, subscription ownership/re-subscription cancellation, logout cleanup, `dispose()` safety, and error surfacing.
  - Verified `dart format`, `flutter analyze --no-pub` (0 issues), layer boundary check, and `flutter test` (444 tests passed).
  - Remaining before closing `TUT-018`: live Firestore emulator/stream smoke test and PR review/merge.
- `TUT-019` (Run integration and edge-case test suite) suite added on `feature/TUT-019-integration-edge-tests`:
  - Added end-to-end integration and edge-case tests in `test/integration/tut019_integration_edge_cases_test.dart` covering full Student/Tutor registration & login journeys, end-to-end discovery -> slot booking -> live stream viewing -> atomic rescheduling -> cancellation -> logout stream cleanup, concurrent same-slot & cross-tutor overlap races, 3-booking & exact 1h/2h boundaries, DST/midnight crossing UTC preservation, double-tap submit protection, missing-user `'Unknown user'` fallback, and offline error recovery.
  - Verified `flutter test` (449 tests passed, including all 5 new `TUT-019` integration & edge-case tests), `npm --prefix functions test` (21/21 passed), `dart format`, and `flutter analyze --no-pub` (0 issues).
  - Verified Android smoke build & cold launch (`flutter build apk --debug --no-pub` assembled `app-debug.apk` in 19.9s; installed & cold-launched `com.tutortime.tutortime/.MainActivity` on `emulator-5554` Android 16 with `Status: ok`, `TotalTime: 6855ms`, PID active, zero `AndroidRuntime` errors).
  - Remaining before closing `TUT-019`: iOS Simulator/Xcode build verification (blocked locally because full Xcode / `xcrun simctl` is not installed on this Mac host) and PR review/merge.
- `TUT-020` (Final verification and handover documentation) prepared on `feature/TUT-020-final-verification-handover`:
  - Updated `README.md` with accurate architecture/feature status, Firebase rules/indexes/Cloud Functions deployment steps, Emulator Suite & verification commands, end-to-end demo flow, and known limitations/risks.
  - Added `docs/planning/handover-checklist.md` and updated `docs/memory/decision-log.md` and `docs/memory/issues.md`.
  - Final verification sign-off: `flutter analyze --no-pub` (0 issues), `flutter test` (449 tests passed), `npm --prefix functions run lint && npm --prefix functions run build && npm --prefix functions test` (21/21 passed), `npm --prefix functions run test:rules` (4/4 live Firestore Emulator rules groups passed with OpenJDK 21), layer boundary check (`clean`), and Android debug APK build + `emulator-5554` cold launch (`Status: ok`).
  - Remaining before closing `TUT-020`: PR review/merge across stacked feature branches and iOS Simulator verification on a host with full Xcode.
- Spark-plan live-Firebase mode (`feature/TUT-020-final-verification-handover` follow-up):
  - Added `--dart-define=USE_FIREBASE_EMULATORS=true` (`FirebaseEmulatorConfig`, `FirebaseBootstrap`, debug cleartext manifest) AND Spark-direct live Cloud Firestore support (`AppDependencies.firebase` defaults to direct validated writes unless `USE_CLOUD_FUNCTIONS=true` or `USE_FIREBASE_EMULATORS=true`; `BookingService` dynamic `tutorNameLookup`; `FirebaseBookingRepository` `/booked_slots` privacy-safe mirror + fallback; `firestore.rules` updated via `firestore-rules-author` and verified via `functions/rules-tests/firestore.rules.test.js`).
- Continue using a separate feature branch and reviewed pull request for each implementation ticket.
