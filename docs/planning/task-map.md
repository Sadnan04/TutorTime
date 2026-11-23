# TutorTime Ticket Dependency Map

  --------------------------------------------------------------------------------
  Ticket            Summary                   Dependencies       Initial status
  ----------------- ------------------------- ------------------ -----------------
  TUT-001           Flutter project           ---                Draft
                    initialization                               

  TUT-002           Firebase project and      TUT-001            Draft
                    platform setup                               

  TUT-003           Firebase SDK integration  TUT-002            Draft

  TUT-004           Models, repositories, DI  TUT-003            Draft
                    foundation                                   

  TUT-005           Authentication and role   TUT-004            Draft
                    management                                   

  TUT-006           Student/tutor profile     TUT-005            Draft
                    management                                   

  TUT-007           Tutor discovery, search,  TUT-006            Draft
                    filters                                      

  TUT-008           Weekly availability       TUT-006            Draft
                    management                                   

  TUT-009           Time-off and conflict     TUT-008            Draft
                    workflow                                     

  TUT-010           14-day slot generation    TUT-008, TUT-009   Draft
                    engine                                       

  TUT-011           Trusted transactional     TUT-010            Draft
                    slot booking                                 

  TUT-012           Student overlap and       TUT-011            Draft
                    3-booking guard                              

  TUT-013           Upcoming/past student     TUT-011            Draft
                    bookings                                     

  TUT-014           Cancellation and atomic   TUT-013            Draft
                    rescheduling                                 

  TUT-015           Tutor daily/weekly        TUT-011            Draft
                    schedule                                     

  TUT-016           Completed/no-show/tutor   TUT-015            Draft
                    cancellation                                 

  TUT-017           Firestore security rules  TUT-004, TUT-011   Draft
                    and emulator tests                           

  TUT-018           Real-time stream          TUT-006, TUT-011   Draft
                    lifecycle and cleanup                        

  TUT-019           Integration and edge-case TUT-007--TUT-018   Draft
                    test suite                                   

  TUT-020           Final verification and    TUT-019            Draft
                    handover documentation                       
  --------------------------------------------------------------------------------

## Suggested three-person work split

-   Member A: TUT-001--006, then support integration/security.
-   Member B: TUT-007--010 and availability/tutor UI.
-   Member C: TUT-011--016 and booking backend/UI.
-   Shared/reviewed work: TUT-017--020. Assign one owner per ticket;
    review across members. Do not start dependent tickets until their
    prerequisites are merged.

## Dependency flow

TUT-001 -\> TUT-002 -\> TUT-003 -\> TUT-004 -\> TUT-005 -\> TUT-006.
After TUT-006, discovery (TUT-007) and availability (TUT-008) can
proceed in parallel. TUT-008 -\> TUT-009 -\> TUT-010 -\> TUT-011 -\>
TUT-012/TUT-013/TUT-015. TUT-013 -\> TUT-014; TUT-015 -\> TUT-016.
Security, streams, integration, and final verification are completed
alongside and after feature integration as specified by their ticket
dependencies.
