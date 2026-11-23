# TutorTime Architecture

## Architectural style

Feature-oriented layered architecture: 1. Presentation: Flutter
screens/widgets. 2. State: feature-specific Provider (`ChangeNotifier`)
classes. 3. Repository/service: data access and domain operations. 4.
Firebase: Authentication, Firestore, and callable Cloud Functions.

## Dependency direction

UI -\> Provider -\> Repository/Service -\> Firebase SDK or Cloud
Function.

Widgets must never call Firestore directly.

## Providers

-   `AuthProvider`: auth session, role, profile, login/register/logout.
-   `TutorProvider`: tutor list, search/filter, selected tutor.
-   `SlotProvider`: selected date and computed free slots from
    availability + bookings.
-   `BookingProvider`: create/cancel/reschedule and student booking
    views.
-   `AvailabilityProvider`: weekly hours, time-off, tutor schedule.

## Repository boundaries

-   `AuthRepository`
-   `TutorRepository`
-   `AvailabilityRepository`
-   `BookingRepository`
-   `BookingRepository` invokes trusted callable functions for
    state-changing booking operations; it may use Firestore streams for
    read models.

## Trusted booking operations

Cloud Functions validate authenticated identity and role, read relevant
data, and perform atomic Firestore transactions. Client UI checks are
for usability only; backend validation is authoritative.

### Create booking transaction

1.  Validate caller is an authenticated student.
2.  Read/update `/student_booking_guards/{studentId}` to serialize the
    student's booking mutations.
3.  Read tutor profile and deterministic slot booking document.
4.  Query/read active student bookings in the relevant upcoming range.
5.  Validate slot still belongs to tutor availability, is not blocked,
    and starts at least one hour in the future.
6.  Reject if slot document is active.
7.  Reject if student has 3 upcoming bookings or any overlap.
8.  Write booking document and append immutable booking event.
9.  Update guard document in the same transaction.

### Cancellation

Trusted function validates caller (student or tutor according to
policy), cancellation window and booking state, updates booking status
and appends event in one transaction.

### Rescheduling

One transaction validates replacement slot and student constraints,
reserves replacement, cancels original, and appends events. On any
failure, transaction commits nothing and original remains active.

## Real-time streams

Use at least two Firestore `snapshots()` streams. Initial streams: -
Tutor profile/availability stream. - Tutor bookings stream for selected
date range. - Student bookings stream. Providers own subscriptions and
cancel them on logout/dispose.

## Timezone

Tutor weekly schedule is interpreted using persisted tutor `timeZoneId`
(IANA). Concrete start/end are UTC instants. UI renders in viewing
device timezone. Existing appointment instants never shift if a timezone
setting changes.

## Security

-   Firestore rules deny client writes to booking documents and booking
    event history where operations must go through Cloud Functions.
-   Users can read only data appropriate to their role and the product's
    discovery requirements.
-   Tutor can edit only own tutor profile/availability.
-   Booking visibility is limited to its student and tutor.
-   Cloud Functions use Admin SDK and must perform explicit
    authorization and validation because Admin SDK bypasses Firestore
    rules.
-   Test rules with Firebase Emulator Suite.

## Suggested repository layout

See `AGENTS.md` for the initial folder convention. The team may refine
it through a reviewed ADR.
