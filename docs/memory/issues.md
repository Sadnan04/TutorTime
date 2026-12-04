# TutorTime Issues and Risks

## Open operational checks

-   Confirm instructor/course acceptance of Cloud Functions and Firebase
    project billing/deployment constraints before production deployment.
-   Confirm exact text length limits for names, bio, topic notes, and
    cancellation reasons.
-   Confirm required submission/demo/report deliverables.
-   Validate the precise transaction/query implementation against
    Firebase Emulator Suite before relying on it.
-   iOS Simulator / iOS build smoke verification is pending because full
    Xcode (`xcrun simctl` / iOS SDK) is not installed on the local build
    host (`CommandLineTools` only).

## Resolved review findings

-   REV-001: immutable booking event history.
-   REV-002: trusted Cloud Function plus per-student guard transaction.
-   REV-003: separate audit server timestamps from scheduled UTC
    instants.
-   REV-004: persisted tutor IANA scheduling timezone and viewer-local
    display.
-   REV-005: atomic reschedule.
-   REV-006: explicit time-off conflict resolution.
