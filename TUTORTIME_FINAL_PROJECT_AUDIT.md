# TutorTime – Final Technical Audit Report

**Course:** IUB CSE464, Section 1  
**Project ID:** P08 (`TutorTime – Appointment Booking System`)  
**Repository:** `C:\Users\Administrator\TutorTime_TUT001_Work` (`main` @ `6b6b6fb`, PR #44)  
**Audit Mode:** Read-Only Technical Audit (no source files modified)  
**Audit Date:** 2026-12-04

---

## Part 1 – Executive Summary

- **Project Name:** TutorTime (`tutortime`)
- **Project Type:** Peer-to-peer tutoring appointment booking mobile application (Student and Tutor roles)
- **Technology Stack:**
  - **Client:** Flutter / Dart (`sdk: ^3.13.5`), `firebase_core: ^5.2.0`, `firebase_auth: ^7.1.0`, `cloud_firestore: ^7.2.0`, `timezone: ^0.11.2`
  - **State Management:** Flutter `ChangeNotifier` with custom `InheritedNotifier` scope widgets (`AuthScope`, `TutorDiscoveryScope`, `AvailabilityScope`, `SlotScope`, `BookingScope`) — note: `package:provider` is not in `pubspec.yaml`
  - **Backend / Security:** Firebase Authentication (Email/Password), Cloud Firestore (`firestore.rules`, `firestore.indexes.json`), and TypeScript Firebase Cloud Functions v2 (`functions/src/index.ts`, `functions/src/bookingLogic.ts`, region `asia-south1`)
- **Overall Implementation Status:** **Substantially Implemented** across UI, domain services, Firebase repositories, Cloud Functions, and Firestore rules. Automated unit, widget, integration, Cloud Function, and Firestore Emulator security rules tests all pass.
- **Faculty Submission Readiness:** **READY AFTER MINOR FIXES** (specifically around Spark-mode vs. Cloud Functions transaction/conflict parity, `BookingEvent` server timestamps, `subject` handling in `BookingService.createBooking`, profile session statistics, and live Firebase end-to-end verification).
- **Most Critical Findings:**
  1. **Default Spark-plan Direct-Firestore mode bypasses Cloud Functions transactions:** By default (`USE_CLOUD_FUNCTIONS` is `false` in `lib/core/di/app_dependencies.dart`), `AppDependencies.firebase` sets `trustedBookingGateway` to `null`. `FirebaseBookingRepository.saveChanges` uses a `WriteBatch` instead of `runTransaction`, does not map `permission-denied` conflicts to `BookingConflictException('Just booked, pick another')`, and checks the 3-booking limit and cross-tutor overlap non-atomically in client memory.
  2. **Client clock used for `BookingEvent.occurredAt` in Direct-Firestore mode:** `FirestoreModelConverter.bookingEventToFirestore` writes `Timestamp.fromDate(event.occurredAt.toUtc())` instead of `FieldValue.serverTimestamp()`.
  3. **`BookingService.createBooking` ignores `subject` in Direct-Firestore mode** (always uses `profile.subjects.first`), and `BookingService.reschedule` omits `note` on the replacement booking.
  4. **Profile screens omit session statistics & Dashboard Home tabs use `DashboardPlaceholder`:** `ProfileStatCard` is unused, and neither `StudentProfileScreen` nor `TutorProfileScreen` displays "Sessions booked" or "Sessions taught".
  5. **Live end-to-end Firebase verification on Android emulator (`tutortime-dev-1234`):** **NOT VERIFIED** in this audit session (only automated Flutter tests, Cloud Function tests, and Firestore Emulator rules tests were executed).

---

## Part 2 – Requirement Compliance Matrix

| No. | Faculty Requirement | Status | Evidence / File | Issue | Recommended Fix |
|---|---|---|---|---|---|
| 1 | Flutter & Dart + Firebase Auth + Cloud Firestore | PASS | `pubspec.yaml`, `lib/core/firebase/firebase_bootstrap.dart`, `lib/firebase_options.dart` | Configured for Android & iOS (`tutortime-dev-1234`); Web/Desktop throw `UnsupportedError`. | Document Android/iOS target requirement for demo. |
| 2 | Email/Password Auth, Student/Tutor roles, no passwords in Firestore | PASS | `lib/core/firebase/repositories/firebase_auth_repository.dart`, `firestore.rules` | Auth handled by Firebase Auth; `/users/{uid}` stores only `id`, `name`, `email`, `role`, `createdAt`, `updatedAt`. `network-request-failed` uses default message. | Map `network-request-failed` explicitly in `firebase_repository_support.dart`. |
| 3 | Role-based navigation & route guards | PASS | `lib/features/navigation/presentation/widgets/role_navigation.dart` | `AuthGate` & `RoleGuard` enforce auth and role routing cleanly. | None. |
| 4 | Provider (`ChangeNotifier`) architecture (`AuthProvider`, `TutorProvider`, `SlotProvider`, `BookingProvider`, `AvailabilityProvider`) | PARTIAL | `lib/core/providers/*.dart`, `lib/features/booking/slot_provider.dart`, `lib/features/tutor_discovery/tutor_discovery_provider.dart` | Uses `ChangeNotifier` + custom `InheritedNotifier` scopes instead of `package:provider`; `TutorProvider` is named `TutorDiscoveryProvider`. | Keep architecture or alias/document `TutorDiscoveryProvider` and `InheritedNotifier` scopes. |
| 5 | `UI -> Provider -> Repository/Service -> Firebase` (no Firestore in widgets) | PASS | `lib/core/firebase/repositories/*.dart` | Zero `cloud_firestore` imports outside `lib/core/firebase/`. | None. |
| 6 | At least 2 live Firestore `snapshots()` streams + logout/dispose cleanup | PASS | `lib/core/firebase/repositories/firebase_booking_repository.dart`, `lib/core/providers/booking_provider.dart` | `watchBookingsForStudent` and `watchBookingsForTutor` use `.snapshots()`, handle errors/offline, and cancel on `reset()`/`dispose()`. | Consider adding `.snapshots()` for tutor availability if live updates are desired. |
| 7 | `FieldValue.serverTimestamp()` for all Firestore audit timestamps | PARTIAL | `lib/core/firebase/firestore_model_converter.dart`, `functions/src/index.ts` | `bookingEventToFirestore` uses client `occurredAt` instead of `FieldValue.serverTimestamp()` in Direct-Firestore mode. | Use `FieldValue.serverTimestamp()` in `bookingEventToFirestore` when writing to Firestore. |
| 8 | Bottom navigation bar (3–4 sections), back navigation, no placeholder screens | PARTIAL | `lib/features/navigation/presentation/screens/student_dashboard_screen.dart`, `tutor_dashboard_screen.dart` | Home tab on both dashboards renders `DashboardPlaceholder`. | Replace `DashboardPlaceholder` with a summary/quick-actions Home view. |
| 9 | Firestore security rules & emulator verification | PARTIAL | `firestore.rules`, `functions/rules-tests/firestore.rules.test.js` | Rules pass all 4 emulator test groups, but `TUT-020` allows direct client writes on `/bookings`, `/booked_slots`, `/booking_events` for Spark mode. | Deploy Blaze Cloud Functions (`USE_CLOUD_FUNCTIONS=true`) for strict server-only booking writes in production. |
| 10 | Student & Tutor accounts, profiles, `30`/`60` min duration, hourly note | PASS | `lib/features/profile/presentation/screens/student_profile_screen.dart`, `tutor_profile_screen.dart` | Enforces `30`/`60` min, subjects, bio, hourly rate/currency. | None. |
| 11 | Student – Find Tutors (search, subject filter, 14-day strip, slot grid, topic note, confirmation) | PASS | `lib/features/tutor_discovery/`, `lib/features/booking/` | Supports search, subject filter, `limit(30)` pagination, 14-day slots, `"No slots"`, and review screen. | Pass selected `subject` properly in Direct-Firestore `BookingService.createBooking`. |
| 12 | Student – My Bookings (Upcoming/Past, 2h cancel cutoff, reschedule, history) | PARTIAL | `lib/features/booking_management/presentation/screens/my_bookings_screen.dart`, `booking_details_screen.dart` | `_rescheduleBooking` uses raw date/time pickers (up to 90 days) instead of tutor's 14-day slot grid; Direct-Firestore `reschedule` drops `note`. | Preserve `note` in `BookingService.reschedule`; optionally show tutor's 14-day slots when rescheduling. |
| 13 | Tutor – Availability (weekly hours, multiple intervals, time-off, conflict resolution) | PASS | `lib/features/availability/`, `lib/core/providers/availability_provider.dart` | Supports multi-interval weekdays, IANA `timeZoneId`, time-off conflict detection, and blocks save until resolved. | None. |
| 14 | Tutor – Schedule (Daily/Weekly, student note, Completed, No-show, Cancel with reason) | PASS | `lib/features/booking_management/presentation/screens/tutor_schedule_screen.dart` | Day/Week views, student notes, `'Unknown user'` fallback, Completed/No-show disabled until `endAt`, mandatory reasons. | None. |
| 15 | Profile (name, role, stats: sessions booked/taught, logout) | PARTIAL | `lib/features/profile/presentation/screens/student_profile_screen.dart`, `tutor_profile_screen.dart` | Name and role are shown, logout is in `DashboardShell`, but `ProfileStatCard` is unused and session counts are missing. | Wire `ProfileStatCard` to show booked/taught session counts and add a Logout button on Profile. |
| 16 | Deterministic booking ID (`tutorId_utcStart`), transaction, simultaneous conflict (`"Just booked, pick another"`) | PARTIAL | `functions/src/bookingLogic.ts`, `lib/features/booking/domain/booking_service.dart`, `lib/core/firebase/repositories/firebase_booking_repository.dart` | **Cloud Functions mode (`USE_CLOUD_FUNCTIONS=true`):** PASS. **Default Direct-Firestore mode:** uses `WriteBatch` (not `runTransaction`) and maps conflict to generic `permission-denied` instead of `"Just booked, pick another"`. | Use `runTransaction` and map `permission-denied` on booking create/rebook to `BookingConflictException` in `FirebaseBookingRepository`, or enable `USE_CLOUD_FUNCTIONS=true`. |
| 17 | Slot generation (14 days, 1h cutoff, UTC/local, DST, `23:30–00:30` midnight crossing, duration changes) | PASS | `lib/features/booking/data/slot_generation_service.dart`, `test/features/booking/data/slot_generation_timezone_test.dart` | Handles UTC/IANA timezones, DST jumps, midnight-crossing (`startMinute >= 1440`), 1h cutoff, and snapshot duration retention. | None. |
| 18 | Student booking limits (max 3 upcoming, no cross-tutor overlap, concurrent serialization) | PARTIAL | `functions/src/bookingLogic.ts`, `lib/features/booking/domain/booking_service.dart` | **Cloud Functions mode:** PASS (atomic via `/student_booking_guards/{studentId}`). **Direct-Firestore mode:** non-atomic client-side check against `limit(30)` query. | Enforce via Cloud Functions in production; add client-side guard/transaction where possible. |
| 19 | Firestore Data Model alignment with faculty schema | PARTIAL | `firestore.rules`, `lib/core/firebase/firestore_model_converter.dart` | Uses `/weekly_availability`, `/time_offs`, `/booked_slots`, `status: 'upcoming'` (vs `'booked'`), `biography` (vs `bio`), and omits `sessionsTaught` on `/tutors`. | Document intentional schema refinements or align field names if strictly checked. |
| 20 | Live Firebase end-to-end smoke test on Android emulator | NOT VERIFIED | `lib/main.dart`, `lib/firebase_options.dart` | Not executed interactively against live `tutortime-dev-1234` during this audit. | Run interactive Student + Tutor demo on Android emulator against live Firebase / Emulator Suite. |

---

## Part 3 – Architecture Review

### Project Folder Structure
- `lib/main.dart`: Entry point (`createStartupApp`, `TutorTimeStartupErrorApp`, `TutorTimeApp`, `buildFirebaseTutorTimeApp`, `buildLocalTutorTimeApp`).
- `lib/core/`:
  - `domain/`: Typed models (`AppUser`, `StudentProfile`, `TutorProfile`, `WeeklyAvailability`, `TimeOff`, `Booking`, `BookingEvent`), enums (`UserRole`, `BookingStatus`, `BookingEventType`), validators, and repository interfaces.
  - `data/`: `SeedData`, explicit mappers (`core/data/serialization/`), and in-memory repositories (`core/data/repositories/`).
  - `firebase/`: `FirebaseBootstrap`, `FirebaseClients`, `FirebaseEmulatorConfig`, `FirestoreCollections`, `FirestoreModelConverter`, and `core/firebase/repositories/`.
  - `di/`: `AppDependencies`, `AppRepositories`, `AppProviders`.
  - `providers/`: `AuthProvider`, `AvailabilityProvider`, `BookingProvider`, and `InheritedNotifier` scopes (`AuthScope`, `TutorDiscoveryScope`, `AvailabilityScope`, `SlotScope`, `BookingScope`).
  - `theme/` & `widgets/`: Material 3 theme tokens and reusable `AppButton`, `AppCard`, `AppEmptyState`, `AppErrorState`, `AppLoadingIndicator`, `AppSectionHeader`, `AppTextField`.
- `lib/features/`: Cohesive feature modules (`auth`, `availability`, `booking`, `booking_management`, `navigation`, `profile`, `tutor_discovery`).
- `functions/src/`: TypeScript Cloud Functions (`index.ts`, `bookingLogic.ts`) and unit tests (`__tests__/bookingLogic.test.ts`).

### Provider & Repository/Service Architecture
- **Strict Layering:** `UI -> Scope/Provider -> Service/Repository -> Firebase`. Verified via `Select-String` across `lib/` that `cloud_firestore` is imported **only** under `lib/core/firebase/`.
- **DI Composition Root:** `AppDependencies.fromRepositories` wires all repositories, services (`SlotGenerationService`, `TutorDiscoveryService`, `BookingService`), and providers, and attaches `authProvider.onSignedOut` to call `.reset()` on all feature providers.
- **Stream Management:** `BookingProvider` owns `_studentBookingsSubscription` and `_tutorBookingsSubscription`, cancels prior subscriptions before re-subscribing, checks `_isDisposed`, and cleans up in `reset()` and `dispose()`.

---

## Part 4 – Firebase and Security Review

- **Authentication:** `FirebaseAuthRepository` delegates credentials to `FirebaseAuth`, normalizes emails (`trim().toLowerCase()`), validates inputs, writes `/users/{uid}` without passwords, and signs out if profile creation fails.
- **Firestore Schema & Queries:**
  - Composite indexes defined in `firestore.indexes.json`:
    1. `bookings`: `(studentId ASC, startAt DESC)`
    2. `bookings`: `(tutorId ASC, startAt ASC)`
  - Queries are bounded (`queryLimit = 30`, cursor pagination in `FirebaseTutorRepository`, `loadMore` in `BookingProvider` and `TutorDiscoveryProvider`).
- **Security Rules (`firestore.rules`):**
  - Default-deny catch-all at root.
  - `/users/{userId}`: `allow list: if false;` prevents collection enumeration; `get` restricted to owner, authenticated reads of tutor docs, or tutor reads of student docs; `id`, `role`, `email`, `createdAt` immutable.
  - `/students/{userId}`: strictly owner-only; `isStudent()` enforced.
  - `/tutors/{tutorId}`, `/weekly_availability/{docId}`, `/time_offs/{timeOffId}`: authenticated read; owner-only `isTutor()` write with strict schema/size validators.
  - `/bookings`, `/booked_slots`, `/booking_events`, `/history`: participant-only reads (`isBookingParticipant`), zero deletes. **Note:** `TUT-020` added Spark-plan direct client `create`/`update` rules on `/bookings`, `/booked_slots`, `/booking_events`, and `/history`.
  - `/student_booking_guards/{studentId}`: `allow read, write: if false;` (backend-only).
- **Vulnerabilities / Gaps:**
  - In Direct-Firestore mode, `firestore.rules` cannot enforce the 3-upcoming-booking limit or cross-tutor overlap across multiple `/bookings` documents.
  - `BookingEvent.occurredAt` in `FirestoreModelConverter.bookingEventToFirestore` uses client `Timestamp.fromDate(event.occurredAt.toUtc())` rather than `FieldValue.serverTimestamp()`.

---

## Part 5 – Booking Logic Review

- **Deterministic Booking ID:** `${tutorId}_${startUtc.microsecondsSinceEpoch}` in both `SlotGenerationService`, `BookingService`, and `functions/src/bookingLogic.ts` (`startMs * 1000`).
- **Slot Generation:** `SlotGenerationService.generateSlots` generates 14-day slots on the fly from `weekly_availability`, `time_offs`, `sessionMinutes` (`30` or `60`), and `activeBookings` (`BookingStatus.upcoming`), enforcing:
  - 1-hour lead-time cutoff (`now.toUtc().add(Duration(hours: 1))`),
  - IANA `timeZoneId` conversion via `package:timezone`,
  - DST spring-forward non-existent local time skipping,
  - Midnight-crossing intervals (`startMinute >= 1440`),
  - Exclusion of time-offs and active bookings; cancelled slots become available again.
- **Transactions & Concurrency:**
  - **Cloud Functions (`functions/src/bookingLogic.ts`):** Uses `db.runTransaction` with `/student_booking_guards/{studentId}` serialization, deterministic `/bookings/{bookingId}` lock, cancelled-slot archival to `/bookings/{id}/history`, atomic `/booking_events` creation, cross-tutor overlap check, 3-upcoming-booking limit, 2-hour student cancel cutoff, and atomic all-or-nothing `rescheduleBooking`. Throws `'Just booked, pick another'` on conflict.
  - **Direct-Firestore Mode (`FirebaseBookingRepository.saveChanges`):** Uses `WriteBatch` instead of `runTransaction`, does not update `/student_booking_guards`, and does not map `permission-denied` to `BookingConflictException`.

---

## Part 6 – Edge-Case Review

| Edge Case | Status | Evidence / Notes |
|---|---|---|
| Loading, empty, error states on data screens | PASS | `AppLoadingIndicator`, `AppEmptyState`, `AppErrorState` with retry across discovery, bookings, schedule, availability, profiles. |
| Double-tap protection & disable while saving | PASS | `_isSaving` / `_isMutating` / `isLoading` disables buttons in `BookingReviewScreen`, `BookingDetailsScreen`, `TutorScheduleScreen`, `AvailabilityScreen`, `Profile` & `Auth` screens. |
| Form validation (empty, trailing spaces, email, short password, length) | PASS | `trim()` applied; email regex, 6+ char password, and length validators in auth, profile, and availability forms. |
| Poor/lost internet & Firestore offline cache | PASS | `BookingProvider._classifyStreamError` detects `unavailable`/`network-request-failed`/`offline` and shows retry UI. |
| Missing user docs / deleted accounts / `"Unknown user"` | PASS | `FirestoreModelConverter._optionalDisplayName`, `FirebaseBookingRepository.getUserNamesByIds`, `BookingProvider.studentDisplayName` default to `'Unknown user'`. |
| Logout while stream open & state cleanup | PASS | `AuthProvider.onSignedOut` resets all 4 feature providers; `BookingProvider.reset()` cancels both stream subscriptions. |
| Concurrent modifications & atomic transactions | PARTIAL | Atomic in Cloud Functions mode; `WriteBatch` (non-transactional) in default Direct-Firestore mode. |
| Large lists (`limit(30)` + Load more) | PASS | `TutorDiscoveryProvider` (`defaultPageSize = 30`, `loadMore`) and `BookingProvider` (`defaultPageSize = 30`, `loadMoreStudentBookings`, `loadMoreTutorBookings`). |
| Security blocked by `firestore.rules` | PASS | Verified by 4 emulator rules test groups (`npm run test:rules`). |

---

## Part 7 – Testing Results

All commands below were executed directly on `main` (`6b6b6fb`) during this audit:

| Command | Scope | Result |
|---|---|---|
| `flutter analyze --no-pub` | Static analysis of entire Dart codebase | **Passed** — `No issues found! (ran in 126.0s)` |
| `flutter test --no-pub` | Unit, provider, repository, widget, and integration tests (`test/`) | **Passed** — **453/453 tests passed** (`01:26 +453: All tests passed!`) |
| `npm --prefix functions run lint` | TypeScript typecheck (`tsc --noEmit`) | **Passed** — 0 errors |
| `npm --prefix functions run build` | TypeScript compilation (`tsc`) | **Passed** — 0 errors |
| `npm --prefix functions test` | Cloud Functions booking logic unit/concurrency tests (`bookingLogic.test.ts`) | **Passed** — **21/21 tests passed** |
| `npm --prefix functions run test:rules` | Firestore Emulator security rules tests (`firestore.rules.test.js`) | **Passed** — **4/4 test groups passed** |
| Live Firebase E2E on Android Emulator | Interactive Student + Tutor flows against `tutortime-dev-1234` | **NOT VERIFIED** in this session |

---

## Part 8 – Critical Issues

1. **CRITICAL — Default Direct-Firestore Mode Lacks `runTransaction` & Conflict Mapping:**
   - `AppDependencies.firebase` defaults to Direct-Firestore mode (`trustedBookingGateway: null`), where `FirebaseBookingRepository.saveChanges` uses `WriteBatch` instead of `runTransaction`, cannot enforce the 3-booking limit/overlap atomically, and surfaces `permission-denied` instead of `BookingConflictException('Just booked, pick another')`.
2. **HIGH — `BookingEvent.occurredAt` Uses Client Clock in Direct-Firestore Mode:**
   - `FirestoreModelConverter.bookingEventToFirestore` writes client `Timestamp` instead of `FieldValue.serverTimestamp()`.
3. **HIGH — `BookingService.createBooking` Ignores `subject` & `reschedule` Drops `note` (Direct-Firestore Mode):**
   - `BookingService.createBooking` hardcodes `profile.subjects.first`; `BookingService.reschedule` omits `note: original.note`.
4. **MEDIUM — Unused `ProfileStatCard` & `DashboardPlaceholder` on Home Tabs:**
   - Profile screens lack session booked/taught counts; Student/Tutor Home tabs still show `DashboardPlaceholder`.
5. **MEDIUM — `BookingDetailsScreen._rescheduleBooking` Uses Raw Date/Time Pickers:**
   - Allows picking arbitrary times up to 90 days instead of tutor's 14-day available slots.
6. **LOW — Legacy Unused Mock Files & Password Recovery Placeholder:**
   - `mock_booking_slots.dart` and `mock_tutors.dart` remain in `lib/`; `LoginScreen` password recovery is a snackbar notice.

---

## Part 9 – Final Recommendations (Prioritized)

1. **P0 (Booking Integrity & Timestamps):**
   - Use `FieldValue.serverTimestamp()` in `FirestoreModelConverter.bookingEventToFirestore`.
   - In `FirebaseBookingRepository.saveChanges` (or a dedicated `runTransaction` path), use `_firestore.runTransaction` for booking creation/rebooking and map slot-taken `permission-denied` / conflict errors to `BookingConflictException('Just booked, pick another')`.
   - Fix `BookingService.createBooking` to use the passed `subject` (falling back to `profile.subjects.first`) and `BookingService.reschedule` to preserve `original.note`.
2. **P1 (Faculty Demo Completeness):**
   - Display "Sessions booked" on `StudentProfileScreen` and "Sessions taught" on `TutorProfileScreen` using `ProfileStatCard`, and add a Logout button on Profile.
   - Replace `DashboardPlaceholder` on Student/Tutor Home tabs with a clean summary card (e.g., next upcoming session + quick navigation).
3. **P2 (UX & Cleanup):**
   - Update `BookingDetailsScreen` rescheduling to let the student pick from the tutor's 14-day available slots (or keep date/time picker with clearer constraints).
   - Remove unused `mock_booking_slots.dart` and `mock_tutors.dart`.
   - Run an end-to-end live Firebase smoke test on the Android emulator (`tutortime-dev-1234` or Firebase Emulator Suite).

---

## Part 10 – Final Faculty Readiness Decision

**Decision: 2. READY AFTER MINOR FIXES**

**Evidence:**
- The codebase compiles cleanly (`flutter analyze`: 0 issues) and has strong automated test coverage across all layers (**453/453 Flutter tests**, **21/21 Cloud Function tests**, **4/4 Firestore Emulator rules test groups**).
- Architecture, provider isolation, real-time `.snapshots()` streams, timezone/DST/midnight-crossing slot generation, and security rules are well engineered.
- Before the live faculty demonstration, addressing the P0 Direct-Firestore fixes (server timestamp on `booking_events`, `BookingConflictException` mapping / transaction in `FirebaseBookingRepository`, `subject`/`note` fixes in `BookingService`) and P1 UI items (profile session stats and replacing `DashboardPlaceholder`), followed by a live Android emulator smoke test against Firebase, will make the project fully ready for submission.
