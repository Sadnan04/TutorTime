# TutorTime Epics

## Product epics

| Epic | Name | Scope |
|---|---|---|
| EP-01 | Foundation | Flutter project, Firebase setup, shared data/repository foundation |
| EP-02 | Authentication | Registration, login, roles, guarded navigation |
| EP-03 | Tutor Management | Profiles, tutor discovery, search/filter |
| EP-04 | Availability | Weekly hours, timezone, time-off/conflicts |
| EP-05 | Booking Engine | Slot generation, trusted transaction booking, overlap/limit protection |
| EP-06 | Student Bookings | Upcoming/past bookings, cancellation, rescheduling |
| EP-07 | Tutor Schedule | Daily/weekly schedule, completion/no-show, tutor cancellation |
| EP-08 | Security & QA | Firestore rules, streams, emulator tests, integration and release verification |

## Implementation phases

The product epics describe the functional areas of TutorTime. Development
will follow a local-first sequence so that the Flutter interface and
business logic can be developed and tested before Firebase integration.

### Phase 0 — Flutter foundation

- TUT-001: Initialize Flutter project.
- Status: Completed and merged.

### Phase 1 — Flutter UI

- TUT-021: Design system and reusable widgets.
- TUT-022: App navigation and dashboard shells.
- TUT-023: Login and registration UI.
- TUT-024: Student and tutor profile UI.
- TUT-025: Tutor discovery and profile details UI.
- TUT-026: Weekly availability and time-off UI.
- TUT-027: Student booking and slot selection UI.
- TUT-028: Student bookings and tutor schedule UI.

### Phase 2 — Local business logic

- TUT-029: Domain models, repository interfaces and local data foundation.
- TUT-030: Local authentication simulation, roles and profile management.
- TUT-031: Local tutor discovery, availability and 14-day slot generation.
- TUT-032: Local booking, overlap protection, cancellation and rescheduling.

### Phase 3 — Local testing

- TUT-033: Unit and widget testing.
- TUT-034: Local integration and edge-case testing.

### Phase 4 — Firebase integration

After the local UI, business logic and tests are complete, proceed with
the existing Firebase integration tickets:

- TUT-002 through TUT-018: Firebase setup, repositories, authentication,
  profiles, availability, booking, security and real-time streams.
- TUT-019: Full integration and edge-case test suite.
- TUT-020: Final verification and handover.

## Development constraints

- Do not begin Firebase setup or integration before the local testing
  phase is complete.
- Local authentication and data repositories are prototype simulations,
  not production authentication or persistent multi-user services.
- Preserve the approved PRD and architectural requirements.
- Reuse tested local domain logic through repository interfaces when
  integrating Firebase; avoid duplicating business rules.
- Existing booking security requirements remain authoritative. Trusted
  booking mutations must ultimately be validated by Cloud Functions and
  Firestore transactions.
- Keep one ticket per feature branch and use reviewed pull requests.
