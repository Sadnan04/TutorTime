# TutorTime Ticket Dependency Map

## Implementation phases

| Phase | Tickets | Focus | Completion condition |
|---|---|---|---|
| Phase 0 | TUT-001 | Flutter foundation | Completed |
| Phase 1 | TUT-021–TUT-028 | Flutter UI | Required screens and navigation implemented |
| Phase 2 | TUT-029–TUT-032 | Local business logic | Local models, repositories and business rules implemented |
| Phase 3 | TUT-033–TUT-034 | Local testing | Unit, widget, integration and edge-case tests pass |
| Phase 4 | TUT-002–TUT-018 | Firebase integration | Firebase services and trusted backend integrated |
| Phase 5 | TUT-019–TUT-020 | Final QA and handover | Integration verification and documentation complete |

## Complete ticket dependencies

| Ticket | Summary | Dependencies | Initial status |
|---|---|---|---|
| TUT-001 | Flutter project initialization | --- | Completed |
| TUT-002 | Firebase project and platform setup | TUT-034 | Draft |
| TUT-003 | Firebase SDK integration | TUT-002 | Draft |
| TUT-004 | Firebase repository integration and DI | TUT-003, TUT-029 | Draft |
| TUT-005 | Firebase authentication and role management | TUT-004, TUT-030 | Draft |
| TUT-006 | Student/tutor profile management | TUT-005 | Draft |
| TUT-007 | Tutor discovery, search and filters | TUT-006, TUT-031 | Draft |
| TUT-008 | Weekly availability management | TUT-006, TUT-031 | Draft |
| TUT-009 | Time-off and conflict workflow | TUT-008 | Draft |
| TUT-010 | Firebase-backed 14-day slot generation integration | TUT-008, TUT-009, TUT-031 | Draft |
| TUT-011 | Trusted transactional slot booking | TUT-010, TUT-032 | Draft |
| TUT-012 | Student overlap and 3-booking guard | TUT-011 | Draft |
| TUT-013 | Upcoming/past student bookings | TUT-011 | Draft |
| TUT-014 | Cancellation and atomic rescheduling | TUT-013, TUT-011, TUT-012 | Draft |
| TUT-015 | Tutor daily/weekly schedule | TUT-011 | Draft |
| TUT-016 | Completed/no-show/tutor cancellation | TUT-015 | Draft |
| TUT-017 | Firestore security rules and emulator tests | TUT-004, TUT-011 | Draft |
| TUT-018 | Real-time stream lifecycle and cleanup | TUT-006, TUT-011 | Draft |
| TUT-019 | Integration and edge-case test suite | TUT-007–TUT-018, TUT-034 | Draft |
| TUT-020 | Final verification and handover documentation | TUT-019 | Draft |
| TUT-021 | Design system and reusable widgets | TUT-001 | Draft |
| TUT-022 | App navigation and dashboard shells | TUT-021 | Draft |
| TUT-023 | Login and registration UI | TUT-021, TUT-022 | Draft |
| TUT-024 | Student and tutor profile UI | TUT-021, TUT-022 | Draft |
| TUT-025 | Tutor discovery and profile details UI | TUT-021, TUT-022 | Draft |
| TUT-026 | Weekly availability and time-off UI | TUT-021, TUT-022 | Draft |
| TUT-027 | Student booking and slot selection UI | TUT-021, TUT-022, TUT-025 | Draft |
| TUT-028 | Student bookings and tutor schedule UI | TUT-021, TUT-022, TUT-027 | Draft |
| TUT-029 | Domain models, repository interfaces and local data foundation | TUT-001 | Draft |
| TUT-030 | Local authentication simulation, roles and profile management | TUT-029 | Draft |
| TUT-031 | Local tutor discovery, availability and 14-day slot generation | TUT-029 | Draft |
| TUT-032 | Local booking, overlap protection, cancellation and rescheduling | TUT-029, TUT-031 | Completed |
| TUT-033 | Unit and widget testing | TUT-021–TUT-032 | Draft |
| TUT-034 | Local integration and edge-case testing | TUT-033 | Completed |

## Dependency flow

### Phase 0 — Foundation

TUT-001 is complete and provides the Flutter project foundation.

### Phase 1 — UI

TUT-001 → TUT-021 → TUT-022.

After TUT-022, the following UI tickets can proceed according to their
dependencies: TUT-023, TUT-024, TUT-025 and TUT-026. TUT-027 depends on
TUT-025, and TUT-028 depends on TUT-027.

### Phase 2 — Local business logic

TUT-001 → TUT-029.

After TUT-029, TUT-030 and TUT-031 can proceed. TUT-032 depends on
TUT-029 and TUT-031.

### Phase 3 — Local testing

TUT-033 depends on TUT-021 through TUT-032. TUT-034 depends on TUT-033.
Firebase setup must not begin until TUT-034 is complete.

### Phase 4 — Firebase integration

TUT-034 → TUT-002 → TUT-003.

TUT-004 also uses the domain models and repository interfaces established
in TUT-029. TUT-005 integrates the local authentication interfaces from
TUT-030. TUT-007 and TUT-008 reuse the local discovery and availability
logic from TUT-031. TUT-010 integrates the tested local slot engine.
TUT-011 moves booking authority to trusted Cloud Functions and Firestore
transactions, reusing the tested local booking requirements from TUT-032.

The remaining Firebase tickets follow their individual dependencies.
TUT-019 includes the completed local test coverage from TUT-034.

### Phase 5 — Final verification

TUT-020 depends on TUT-019.

## Suggested three-person work split

- Member A: TUT-021–TUT-024 and TUT-029–TUT-030.
- Member B: TUT-025–TUT-027 and TUT-031.
- Member C: TUT-028 and TUT-032–TUT-034.
- Shared/reviewed work: Firebase integration tickets TUT-002–TUT-020.
  Assign one owner per ticket and review across members.

Team members may work in parallel only when ticket dependencies are
satisfied. Coordinate shared files and merge work through reviewed
feature branches and pull requests.

## Planning constraints

- TUT-001 is completed.
- TUT-021–TUT-034 are local-first UI, business logic and testing work.
- TUT-002–TUT-020 remain Firebase integration and final verification work.
- Do not configure Firebase before TUT-034 is complete.
- Local authentication and persistence are prototype implementations.
- Reuse local domain logic through repository interfaces during Firebase
  integration rather than duplicating business rules.
- Preserve the PRD and approved architecture as the requirements and
  architecture sources of truth.
