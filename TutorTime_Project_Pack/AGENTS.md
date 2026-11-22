# AGENTS.md --- TutorTime Coding Rules

## Product context

TutorTime is the IUB CSE464 P08 Flutter appointment booking app for
Students and Tutors. Read `docs/requirements/PRD.md`,
`docs/architecture/architecture.md`, and relevant ADRs before
implementation.

## Mandatory stack

-   Flutter/Dart, Android and iOS.
-   Firebase Authentication (email/password).
-   Cloud Firestore.
-   Provider (`ChangeNotifier`), one provider per feature area.
-   Firebase Cloud Functions for trusted booking mutations.
-   VS Code is the team's editor, but code must remain
    editor-independent.

## Architecture rules

-   UI -\> Provider -\> Repository/Service -\> Firebase.
-   Widgets must never call Firestore directly.
-   Do not put business logic in widgets.
-   Keep models typed and serialization explicit.
-   Keep each feature's files cohesive.
-   Use dependency injection/provider wiring in one predictable
    composition point.

## Security rules

-   Never store passwords or credentials in Firestore or source control.
-   Never trust client role claims or UI visibility alone; validate
    caller identity/role in Cloud Functions.
-   Cloud Functions using Admin SDK must perform explicit authorization
    and validation.
-   Client must not directly create/update/delete booking documents or
    booking event history.
-   Do not commit Firebase service secrets or private keys.

## Booking invariants

-   Deterministic booking ID from tutor ID + exact UTC slot start.
-   Exactly one active booking per tutor slot.
-   Maximum 3 upcoming active bookings per student.
-   No overlapping active bookings for a student across tutors.
-   Reject slots in the past or starting less than 1 hour from now.
-   Student cancellation is allowed only at least 2 hours before start.
-   Rescheduling is atomic; failed replacement leaves original active.
-   Preserve lifecycle history in immutable `booking_events`.
-   Existing bookings retain their original session duration and UTC
    instants.

## Time rules

-   Weekly tutor hours use persisted tutor IANA `timeZoneId`.
-   Appointment start/end are UTC instants.
-   Display in viewing device local timezone.
-   Use `FieldValue.serverTimestamp()` for audit timestamps, not
    appointment start/end.
-   Test daylight-saving and midnight-crossing cases.

## State and streams

-   Required providers: AuthProvider, TutorProvider, SlotProvider,
    BookingProvider, AvailabilityProvider.
-   Use at least two Firestore `snapshots()` streams.
-   Providers own stream subscriptions and cancel/clear them on
    logout/dispose.
-   Provide loading, empty, and error states.
-   Disable write actions while saving.

## Validation and UX

-   Trim input where appropriate.
-   Validate required fields, email, password length, and text length.
-   Handle offline/network errors with clear user feedback.
-   Missing related users must display "Unknown user", not crash.
-   Bound growing lists (initial limit 30) and paginate/load more.

## Git workflow

-   One ticket per feature branch: `feature/TUT-###-short-name`.
-   Commit messages include ticket ID.
-   Use pull requests; do not commit directly to main.
-   Include tests and evidence in the PR.
-   Do not mark a ticket Completed until acceptance criteria pass.

## AI agent workflow

1.  Read ticket and dependencies.
2.  Confirm ticket status is Ready.
3.  Inspect existing code before editing.
4.  Implement only ticket scope.
5.  Add/update tests.
6.  Run formatter, analyzer, and relevant tests.
7.  Summarize changed files, test evidence, limitations, and follow-ups.
8.  Update progress/issues/decision logs.
9.  Never invent successful test results.
