# TutorTime Issues and Risks

## Open operational checks

-   Confirm instructor/course acceptance of Cloud Functions and Firebase
    project billing/deployment constraints before production deployment.
-   Confirm exact text length limits for names, bio, topic notes, and
    cancellation reasons.
-   Confirm required submission/demo/report deliverables.
-   Validate the precise transaction/query implementation against
    Firebase Emulator Suite before relying on it.
-   Local prototype limitations verified in TUT-034: in-memory persistence
    is non-persistent across restarts, and `BookingService` request
    serialization protects single-instance calls only (no multi-device or
    distributed concurrency guarantees until Phase 4 Cloud Functions /
    Firestore transactions).
-   `MyBookingsScreen`, `BookingDetailsScreen`, and `TutorScheduleScreen`
    retain optional `BookingRepository?` fallbacks solely to keep isolated
    TUT-028 widget tests working without `BookingScope`; remove those
    fallbacks if/when TUT-028 tests are migrated to `BookingScope`.

## Resolved review findings

-   REV-001: immutable booking event history.
-   REV-002: trusted Cloud Function plus per-student guard transaction.
-   REV-003: separate audit server timestamps from scheduled UTC
    instants.
-   REV-004: persisted tutor IANA scheduling timezone and viewer-local
    display.
-   REV-005: atomic reschedule.
-   REV-006: explicit time-off conflict resolution.
