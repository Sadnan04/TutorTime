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

## TUT-034 completion

- Local end-to-end integration tests (`test/integration/local_workflows_integration_test.dart`) and booking/availability edge-case tests (`test/integration/booking_availability_edge_cases_test.dart`) implemented on branch `feature/TUT-034-local-integration-edge-case-testing`.
- Fixed local integration gaps discovered during E2E testing:
  - Connected `StudentDashboardScreen`, `TutorDashboardScreen`, `MyBookingsScreen`, `BookingDetailsScreen`, and `TutorScheduleScreen` to shared `BookingScope` / `AuthScope` instead of isolated repository instances or prototype-only snackbar stubs.
  - Added optional student `note` persistence on `Booking` / `BookingMapper` / `BookingService` / `BookingProvider` / `BookingReviewScreen`.
  - Wired `InMemoryAuthRepository`, `TutorDiscoveryService`, `BookingService`, and `BookingProvider.resolveUserName` for newly registered tutors/students with `'Unknown user'` fallback.
  - Added booked-slot exclusion to `SlotProvider`, contiguous midnight-crossing (`23:30–00:30`) slot generation + canonical UTC `DateTime` output in `SlotGenerationService`, and scrollable overflow safety in `AppEmptyState`.
- Verified `dart format --output=none --set-exit-if-changed` on all 18 modified/new files, `flutter analyze --no-pub` (0 issues), `flutter test --no-pub` (all 355 tests passed), and zero Firebase references in `lib/` or `pubspec.yaml`.
- Updated `tickets/TUT-034.md`, `docs/planning/task-map.md`, `docs/planning/ticket-index.json`, and `docs/memory/issues.md`.

## Next action

- Open and review the PR for `feature/TUT-034-local-integration-edge-case-testing` (also optionally reconcile `TUT-033` ticket/index status from `Draft` to `Completed` since PR #25 already merged it).
- Begin Phase 4 Firebase integration (`TUT-002`: Create Firebase project and platform apps) once TUT-034 PR is merged.
