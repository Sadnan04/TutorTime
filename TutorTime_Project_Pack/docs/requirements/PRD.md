# TutorTime --- Product Requirements Document

**Project ID:** P08\
**Course:** IUB CSE464, Section 1\
**Version:** 1.0\
**Status:** Finalized planning baseline\
**Platforms:** Android and iOS\
**Team:** 3 members\
**Stack:** Flutter/Dart, Firebase Authentication, Cloud Firestore,
Firebase Cloud Functions\
**State management:** Provider (`ChangeNotifier`)

## 1. Product vision

TutorTime connects students who need academic help with senior-student
tutors. Tutors publish weekly availability; students discover tutors,
view free slots, book sessions, and manage appointments. Tutors manage
availability and their daily/weekly schedules.

## 2. Problem

Arranging peer tutoring through messages is slow and creates scheduling
conflicts, double bookings, and poor appointment visibility. TutorTime
centralizes discovery and appointment management.

## 3. User roles

### Student

-   Register/login as Student.
-   Browse and search tutors by name.
-   Filter tutors by subject.
-   View tutor profiles and free slots for the next 14 days.
-   Book a slot with a topic note.
-   View upcoming and past bookings.
-   Cancel within the permitted window.
-   Reschedule through a cancel-and-rebook flow.

### Tutor

-   Register/login as Tutor.
-   Maintain subjects, bio, session length (30 or 60 minutes), and
    hourly note.
-   Set weekly hours for each weekday.
-   Add date-specific time-off or blocked days.
-   View daily and weekly schedules.
-   Inspect student notes.
-   Mark sessions Completed or No-show.
-   Cancel a booking with a reason visible to the student.

## 4. Functional requirements

### FR-01 Authentication and roles

-   Firebase Authentication email/password.
-   Registration captures name and role (`student` or `tutor`).
-   Authentication state guards app navigation.
-   Profile/role data is stored in Firestore.
-   Passwords and credentials are never stored in Firestore.

### FR-02 Tutor profiles

-   Tutor profile document ID equals Firebase UID.
-   Store name, subjects, bio, sessionMinutes (30 or 60), weeklyHours,
    timeOff, sessionsTaught.
-   Tutor can create and update permitted profile fields.

### FR-03 Tutor discovery

-   Student can list tutors, search by name, filter by subject, and open
    a profile.
-   Tutor with no availability remains visible and is labelled "No
    slots".
-   Large lists use bounded queries/pagination (initial page limit 30).

### FR-04 Availability and slot generation

-   Tutor configures weekly working intervals per weekday.
-   Tutor can add date-specific time-off/blocked days.
-   App generates slots for the next 14 days; slots are not pre-stored.
-   Slot calculation uses tutor weekly hours, session duration,
    time-off, existing active bookings, and current-time cutoff.
-   Do not offer a slot whose start is in the past or less than one hour
    from now.
-   Availability changes affect future slots only; existing bookings are
    not silently removed.
-   If time-off conflicts with bookings, show conflicts and require
    those bookings to be resolved before saving the time-off.

### FR-05 Booking

-   Student selects tutor, date, slot, and optional topic note, then
    confirms.
-   Booking document ID is deterministic from tutor ID and exact slot
    start instant.
-   Booking creation is executed by a trusted Cloud Function using a
    Firestore transaction.
-   A tutor slot cannot have two active bookings.
-   A student cannot have overlapping active appointments, including
    appointments with different tutors.
-   A student can have at most three upcoming active bookings.
-   If another student books the slot first, show "Just booked, pick
    another" and refresh the grid.

### FR-06 Student booking management

-   Separate Upcoming and Past views.
-   Each booking shows tutor, date/time, and status.
-   Cancellation is allowed only when at least two hours remain before
    start; otherwise disable it and explain why.
-   Rescheduling is a single atomic cancel-and-rebook operation: if the
    replacement cannot be secured, the original booking remains active.

### FR-07 Tutor schedule

-   Daily and weekly booking views.
-   Tutor can inspect the student's note.
-   Tutor can mark a session Completed or No-show.
-   Tutor cancellation requires a reason, which is visible to the
    student.

### FR-08 Profile and statistics

-   Show name, role, and relevant statistics (sessions booked/taught).
-   Provide logout.
-   Missing user references display "Unknown user" rather than crashing.

## 5. Navigation

### Student bottom navigation

1.  Find Tutors
2.  My Bookings
3.  Profile

### Tutor bottom navigation

1.  Availability
2.  Schedule
3.  Profile

Login and registration are outside the authenticated bottom-navigation
shell. Route access is guarded by authentication state and role.

## 6. Data model

### `/users/{userId}`

-   `name`: string
-   `email`: string
-   `role`: string (`student` \| `tutor`)
-   `createdAt`: timestamp

### `/tutors/{tutorId}` (document ID = user ID)

-   `name`: string
-   `subjects`: array`<string>`{=html}
-   `bio`: string
-   `sessionMinutes`: number (`30` \| `60`)
-   `weeklyHours`: map (weekday keys; intervals with local start/end
    times)
-   `timeOff`: array`<string>`{=html} (date identifiers)
-   `sessionsTaught`: number
-   `timeZoneId`: string (approved extension: tutor scheduling IANA
    timezone)

### `/bookings/{tutorId_slotStartUtc}`

-   `tutorId`: string
-   `tutorName`: string
-   `studentId`: string
-   `studentName`: string
-   `startAt`: timestamp (UTC instant)
-   `endAt`: timestamp (UTC instant)
-   `note`: string
-   `status`: string (`booked` \| `cancelled` \| `completed` \|
    `noShow`)
-   `cancelledBy`: string
-   `cancelReason`: string
-   `createdAt`: timestamp
-   `updatedAt`: timestamp (recommended audit field)
-   `sessionMinutes`: number (snapshot of duration at booking time)

### `/booking_events/{eventId}` (approved extension)

Append-only event history. Suggested fields: - `bookingId`: string -
`tutorId`: string - `studentId`: string - `eventType`: string (`created`
\| `cancelled` \| `rescheduled` \| `completed` \| `noShow` \|
`rebooked`) - `actorId`: string - `occurredAt`: server timestamp -
`previousValues`: map (when applicable) - `newValues`: map (when
applicable) - `reason`: string (when applicable)

### `/student_booking_guards/{studentId}` (approved backend coordination document)

A per-student transaction coordination document used by the trusted
booking service to serialize concurrent booking attempts. It is not a
user-facing collection.

## 7. Architecture and data-access rules

-   Flutter UI uses Provider (`ChangeNotifier`), with one provider per
    feature area.
-   Required providers: `AuthProvider`, `TutorProvider`, `SlotProvider`,
    `BookingProvider`, `AvailabilityProvider`.
-   Widgets never access Firestore directly.
-   Providers call repository/service classes; repositories encapsulate
    Firebase access.
-   Use Firebase Cloud Functions as the trusted entry point for booking,
    cancellation, rescheduling, and other operations requiring atomic
    cross-document validation.
-   At least two live Firestore `snapshots()` streams must be used;
    subscriptions are cancelled on logout/dispose.
-   Firestore writes use `FieldValue.serverTimestamp()` for audit
    timestamps. Appointment `startAt` and `endAt` are actual selected
    UTC instants, not server-generated current-time values.

## 8. Timezone policy

-   Weekly availability is defined in the tutor's scheduling timezone.
-   Store the tutor's IANA timezone identifier (captured from the tutor
    device when configuring availability).
-   Store concrete appointment start/end values as UTC timestamps.
-   Convert appointment instants to the viewing device's local timezone
    for display.
-   If the tutor device timezone changes, require an explicit
    update/review of future weekly availability; never silently
    reinterpret existing appointments.
-   Test daylight-saving transitions and midnight-crossing intervals
    (including 23:30--00:30).

## 9. Booking consistency and history

-   Booking ID is deterministic from tutor ID plus exact UTC slot start.
-   Booking transaction checks the existing slot document; active
    booking rejects the request, cancelled booking may be reused.
-   A per-student guard document is read and updated in the same
    transaction to serialize concurrent booking requests for that
    student.
-   Transaction validates student role, three-upcoming-booking limit,
    overlap, tutor availability, slot cutoff, and slot state.
-   Cancellation changes booking status; it does not delete the booking.
-   Every lifecycle change appends an immutable
    `/booking_events/{eventId}` record in the same trusted operation.
-   Rebooking a cancelled slot may update the deterministic slot
    document, while previous event records remain preserved.

## 10. Rescheduling and time-off consistency

-   Rescheduling is atomic: validate/reserve replacement and cancel
    original in one transaction. If validation fails, no changes are
    committed and original remains booked.
-   Time-off creation first identifies affected active bookings.
    Conflicts must be displayed and resolved (cancelled through the
    authorized workflow) before time-off is committed.
-   Tutor session-duration changes apply to future slot generation only.
    Existing bookings retain their stored `sessionMinutes` and `endAt`.

## 11. Non-functional requirements

-   Security: enforce authorization with Firestore rules and trusted
    backend checks, not only UI hiding.
-   Reliability: handle concurrent writes, offline/poor connectivity,
    missing documents, and stream cleanup.
-   UX: loading, empty, and error states on every data-reading screen;
    disable write buttons while saving; validate empty/trimmed fields,
    email, password length, and text limits.
-   Performance: bounded queries (e.g. limit 30) and
    pagination/load-more for growing lists.
-   Maintainability: feature-oriented code, repositories, documented
    decisions, Git branches, reviewed pull requests.
-   Cross-platform: verify Android and iOS builds and device-local
    display behavior.

## 12. Edge-case acceptance list

-   Two students tap the same tutor slot simultaneously: exactly one
    active booking succeeds.
-   Slot is in the past or less than one hour away: not offered and
    backend rejects stale requests.
-   Tutor time-off overlaps bookings: show conflicts and require
    resolution first.
-   Student attempts overlapping sessions with different tutors: reject.
-   Student attempts a fourth upcoming booking: reject.
-   Student cancellation inside two hours: disabled/rejected with
    explanation.
-   Tutor changes session duration: existing bookings retain original
    duration.
-   Tutor with no availability: visible with "No slots".
-   Midnight-crossing and daylight-saving cases: covered by tests.
-   Network loss, offline cache, missing user document, double taps,
    logout with open streams: handled without crash or duplicate writes.

## 13. MVP scope

Included: authentication, roles, tutor profiles/discovery, weekly
availability, time-off, generated slots, booking, cancellation,
rescheduling, student booking views, tutor schedule, security rules,
real-time streams, and testing.

Stretch goals (not MVP blockers): recurring weekly bookings, in-app
reviews after completed sessions, and "next free slot" badges.

## 14. Definition of success

The MVP is accepted when the core student and tutor journeys work on
Android and iOS, booking invariants pass concurrent tests, authorization
rules are tested, real-time streams clean up correctly, and all
specified edge cases have test evidence.

## 15. Open implementation constraints

-   Confirm course/instructor acceptance of Cloud Functions and any
    Firebase billing/plan requirements before deployment.
-   Confirm exact maximum lengths for names, bios, notes, and
    cancellation reasons during UI validation design.
-   Confirm whether the instructor expects any additional report/demo
    deliverables.
