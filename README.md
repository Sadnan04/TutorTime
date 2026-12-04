# TutorTime

**Course:** IUB CSE464, Section 1  
**Project ID:** P08  
**Platforms:** Android and iOS  
**Stack:** Flutter/Dart, Firebase Authentication, Cloud Firestore, Firebase Cloud Functions (TypeScript, v2 `onCall` in `asia-south1`)  
**State management:** Provider (`ChangeNotifier`)  
**Team:** 3 members  
**Editor:** VS Code / editor-independent CLI workflow  

---

## Project Overview

TutorTime is a peer-to-peer tutoring appointment booking application supporting **Student** and **Tutor** workflows:
- **Authentication & Role Routing:** Email/password registration and login backed by Firebase Authentication (`AuthGate`, `RoleGuard`, `StudentDashboardScreen`, `TutorDashboardScreen`).
- **Profiles & Discovery:** Student and tutor profiles (`30`/`60`-minute tutor durations, `'Unknown user'` missing-profile fallback), search and subject filters, cursor-paginated tutor discovery (`limit = 30`), and 14-day timezone-aware slot previews.
- **Weekly Availability & Time Off:** Persisted tutor IANA `timeZoneId`, midnight-crossing/DST-aware slot generation, and time-off creation with explicit conflict detection and tutor cancellation resolution.
- **Trusted Bookings & Real-Time Streams:** Server-enforced transactional bookings (`createBooking`, `cancelBooking`, `rescheduleBooking`, `updateBookingOutcome` in `functions/src/index.ts`), per-student guard serialization (`/student_booking_guards/{studentId}`), 3-upcoming-booking cap, cross-tutor overlap protection, 1-hour lead-time / 2-hour student cancel cutoffs, immutable `/booking_events`, and live Firestore `.snapshots()` streams in `BookingProvider` (`MyBookingsScreen` and `TutorScheduleScreen`) with clean logout/dispose lifecycle cleanup.
- **Security Rules & Composite Indexes:** Least-privilege rules in `firestore.rules` (participant-only reads, zero client writes on bookings/events/guards, no `/users` enumeration) and composite indexes in `firestore.indexes.json`.

---

## Project Documentation

- [docs/requirements/PRD.md](docs/requirements/PRD.md) — Product requirements.
- [docs/architecture/architecture.md](docs/architecture/architecture.md) — Architecture (`UI -> Provider -> Repository/Service -> Firebase`).
- [docs/architecture/decisions/](docs/architecture/decisions/) — Architecture Decision Records (`ADR-001`–`ADR-015`).
- [AGENTS.md](AGENTS.md) — Development, security, time, and AI agent coding rules.
- [docs/planning/handover-checklist.md](docs/planning/handover-checklist.md) — Final release & course handover checklist.
- [docs/memory/progress.md](docs/memory/progress.md), [docs/memory/issues.md](docs/memory/issues.md), [docs/memory/decision-log.md](docs/memory/decision-log.md) — Engineering logs.

---

## Prerequisites

- **Flutter SDK** (stable channel) & Dart SDK (`flutter doctor`).
- **Android Studio / Android SDK** (tested on `Android 16`, `API 36` emulator `emulator-5554`).
- **Xcode on macOS** (required for iOS Simulator and iOS builds; Command Line Tools alone do not include `simctl`).
- **Node.js 20+** and npm (for Cloud Functions & rules tests under `functions/`).
- **OpenJDK 21+** (`firebase emulators:exec` requires Java 21 or newer for the Firestore Emulator).
- **Firebase CLI** (`firebase-tools`).

---

## Getting Started & Local Development

1. **Install dependencies**

```bash
flutter pub get
npm --prefix functions install
```

2. **Check connected devices & run locally**

```bash
flutter devices
flutter run
```

> By default `main.dart` connects directly to live Firebase (`tutortime-dev-1234`) in **Spark-compatible Direct-Firestore mode** after you deploy `firestore.rules` and `firestore.indexes.json` (`firebase deploy --only firestore:rules,firestore:indexes`).
> - Pass `--dart-define=USE_CLOUD_FUNCTIONS=true` when Cloud Functions are deployed on a Blaze plan.
> - Pass `--dart-define=USE_FIREBASE_EMULATORS=true` to run against the local Firebase Emulator Suite.
> - `AppDependencies.local()` is available for deterministic offline/local tests.

3. **Run on Firebase Spark plan using the local Firebase Emulator Suite (Auth `9099`, Functions `5001`, Firestore `8080`, UI `4000`)**

```bash
# Terminal 1: build Cloud Functions and start all emulators (persisting local data)
npm --prefix functions run build
firebase emulators:start --import=./.firebase-emulator-data --export-on-exit

# Terminal 2: launch Flutter wired to the local Auth, Firestore, and Functions emulators
flutter run --dart-define=USE_FIREBASE_EMULATORS=true
```

> By default `USE_FIREBASE_EMULATORS=true` uses `10.0.2.2` on Android emulators and `127.0.0.1` on iOS/macOS/desktop (override with `--dart-define=FIREBASE_EMULATOR_HOST=<LAN_IP>` for a physical device).

---

## Firestore Rules, Indexes & Cloud Functions Deployment

All Cloud Functions live in `functions/src/` and run in region `asia-south1`:
- `createBooking`
- `cancelBooking`
- `rescheduleBooking`
- `updateBookingOutcome`

1. **Authenticate & select Firebase project**

```bash
firebase login
firebase use tutortime-dev-1234
```

2. **Deploy Firestore security rules and composite indexes**

```bash
firebase deploy --only firestore:rules,firestore:indexes
```

`firestore.indexes.json` defines the two composite indexes required by the live streams:
- `bookings`: `studentId ASC`, `startAt DESC`
- `bookings`: `tutorId ASC`, `startAt ASC`

3. **Build and deploy Cloud Functions** (requires Firebase Blaze plan for Cloud Functions deployment)

```bash
npm --prefix functions run lint
npm --prefix functions run build
firebase deploy --only functions
```

---

## Verification Commands

Run formatting, static analysis, Flutter tests, Cloud Functions unit tests, and Firestore security rules emulator tests:

```bash
dart format .
flutter analyze --no-pub
flutter test
npm --prefix functions run lint
npm --prefix functions run build
npm --prefix functions test
npm --prefix functions run test:rules
```

If running `test:rules` on macOS with Homebrew OpenJDK 21:

```bash
JAVA_HOME=/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home \
PATH="/opt/homebrew/opt/openjdk@21/bin:$PATH" \
npm --prefix functions run test:rules
```

Android APK build check:

```bash
flutter build apk --debug --no-pub
```

---

## Demo Flow

1. **Tutor Onboarding & Availability:**
   - Register a **Tutor** account via `RoleSelectionScreen` → `RegistrationScreen` (verify routing to `TutorDashboardScreen`).
   - Set subjects, biography, and `30`/`60`-minute session duration in **Profile** (`TutorProfileScreen`).
   - Configure weekly intervals + scheduling `timeZoneId` and optional time off in **Availability** (`AvailabilityScreen`).
2. **Student Discovery & Transactional Booking:**
   - Log out (clears providers/streams cleanly) and register/sign in as a **Student**.
   - Browse or filter tutors by name/subject in **Find Tutors** (`TutorDiscoveryScreen`).
   - Open `TutorDetailsScreen` → `BookingScreen`, select one of the 14-day timezone-converted slots, add an optional note, and confirm on `BookingReviewScreen` (demonstrating single-submit double-tap guard and conflict handling).
3. **Live Streams, Cancel & Atomic Reschedule:**
   - Open **Bookings** (`MyBookingsScreen`) — booked session appears immediately via the Firestore `.snapshots()` stream under **Upcoming**.
   - Open `BookingDetailsScreen`, atomically **Reschedule session** to another eligible time, and verify event history + cancellation restrictions (`< 2 hours` notice disabled).
4. **Tutor Schedule & Outcome Finalization:**
   - Log back in as the **Tutor** and open **Schedule** (`TutorScheduleScreen`) — view Day/Week tabs, student notes (with `'Unknown user'` missing-profile fallback), cancel with mandatory reason, or mark ended sessions `Completed` / `No-show`.

---

## Known Limitations & Unresolved Risks

- **Cloud Functions billing plan & live project deployment:** Cloud Functions (`createBooking`, `cancelBooking`, `rescheduleBooking`, `updateBookingOutcome`) require Firebase Blaze plan activation on the target GCP project before `firebase deploy --only functions`; all transactional paths are currently verified via mocked/unit Firestore stores (`functions/src/__tests__/bookingLogic.test.ts`), while `firestore.rules` is verified against the live Firestore Emulator (`npm --prefix functions run test:rules`).
- **iOS build verification on current host:** Full Xcode (`xcrun simctl`) is not installed on the current macOS build machine (`CommandLineTools` only), so iOS Simulator builds must be run on a macOS machine with Xcode installed before release.
- **No payment or push notifications:** Hourly rate is informational only (`tutorNameSnapshot` / `hourlyRateSnapshot` recorded cleanly); notifications and email reminders are out of scope.
- **Stacked feature PRs pending merge:** Tickets `TUT-002` through `TUT-020` sit on stacked feature branches awaiting sequential PR review and merge into `main`.
