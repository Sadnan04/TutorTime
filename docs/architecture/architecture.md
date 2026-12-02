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

## Domain model and local data foundation

Core domain models are independent of Firebase and represent the
application's business concepts:

- `AppUser`, `StudentProfile`, and `TutorProfile`.
- `WeeklyAvailability`, `AvailabilityInterval`, and `TimeOff`.
- `Booking` and `BookingEvent`, with explicit role, status, and event
  type enums.

Repository interfaces define contracts independently of the storage
technology. The local data layer provides in-memory implementations
for authentication, tutor profiles, availability, and bookings.
These implementations support development and testing and can be
replaced by Firebase-backed implementations without changing the
domain models or repository contracts.

Representative seed data is provided for local development and tests.
It contains no user passwords or production credentials.

## Serialization boundary

Serialization belongs in `core/data/serialization`, not in the domain
layer. Mapper classes convert domain models to and from primitive
maps, keeping Firebase-specific serialization concerns outside the
domain.

- Enum values use explicit stable strings.
- Unknown enum values are rejected with a `FormatException`.
- Collection fields restored by mappers are unmodifiable.
- Date-time instants are serialized as UTC ISO 8601 strings and
  restored as UTC `DateTime` values.
- Weekly availability retains its IANA `timeZoneId`; it must not be
  treated as a UTC offset.

A future Firebase data source can use these mappers at its persistence
boundary without introducing Firebase dependencies into domain
models or repository interfaces.

## Booking snapshots

A booking stores snapshots of the tutor's displayed name, hourly rate,
and currency at the time of booking. These values describe the agreed
booking details and must remain unchanged if the tutor later edits
their profile or pricing.

Booking start and end values represent concrete UTC instants. Weekly
availability remains a recurring local schedule interpreted using the
tutor's IANA timezone. This distinction prevents existing appointments
from shifting when timezone settings or profile details change.

## Local repository error handling

Local repository methods expose asynchronous operations through `Future`.
A missing single record is represented by `null`, while collection queries
return an empty list when no records match.

Invalid input is rejected with `ArgumentError`. Invalid authentication
credentials and conflicting account state use `StateError`. Serialization
mappers reject unsupported or malformed values with `FormatException`.

Repository errors propagate to the calling provider, which is responsible
for presenting appropriate UI feedback. No Firebase-specific error types
are exposed by domain repository contracts.
