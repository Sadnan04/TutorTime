import '../domain/app_user.dart';
import '../domain/availability_interval.dart';
import '../domain/booking.dart';
import '../domain/booking_event.dart';
import '../domain/booking_event_type.dart';
import '../domain/booking_status.dart';
import '../domain/student_profile.dart';
import '../domain/time_off.dart';
import '../domain/tutor_profile.dart';
import '../domain/user_role.dart';
import '../domain/weekly_availability.dart';

class SeedData {
  SeedData._();

  static final List<AppUser> users = List.unmodifiable([
    const AppUser(
      id: 'student-001',
      name: 'Ayesha Rahman',
      email: 'ayesha@example.com',
      role: UserRole.student,
    ),
    const AppUser(
      id: 'student-002',
      name: 'Tanvir Hasan',
      email: 'tanvir@example.com',
      role: UserRole.student,
    ),
    const AppUser(
      id: 'tutor-001',
      name: 'Nusrat Jahan',
      email: 'nusrat@example.com',
      role: UserRole.tutor,
    ),
    const AppUser(
      id: 'tutor-002',
      name: 'Fahim Ahmed',
      email: 'fahim@example.com',
      role: UserRole.tutor,
    ),
  ]);

  static final List<StudentProfile> studentProfiles = List.unmodifiable([
    StudentProfile(
      userId: 'student-001',
      educationLevel: 'Undergraduate',
      learningGoals: List.unmodifiable(['Flutter', 'Dart']),
    ),
    StudentProfile(
      userId: 'student-002',
      educationLevel: 'Higher Secondary',
      learningGoals: List.unmodifiable(['Mathematics', 'Physics']),
    ),
  ]);

  static final List<TutorProfile> tutorProfiles = List.unmodifiable([
    TutorProfile(
      userId: 'tutor-001',
      subjects: List.unmodifiable(['Flutter', 'Dart', 'Programming']),
      biography: 'Experienced mobile application development tutor.',
      sessionMinutes: 60,
      hourlyRate: 800,
      currency: 'BDT',
    ),
    TutorProfile(
      userId: 'tutor-002',
      subjects: List.unmodifiable(['Mathematics', 'Physics']),
      biography: 'Science and mathematics tutor for students.',
      sessionMinutes: 60,
      hourlyRate: 600,
      currency: 'BDT',
    ),
  ]);

  static final List<WeeklyAvailability> weeklyAvailability = List.unmodifiable([
    WeeklyAvailability(
      tutorId: 'tutor-001',
      dayOfWeek: DateTime.monday,
      intervals: List.unmodifiable([
        const AvailabilityInterval(startMinute: 540, endMinute: 720),
        const AvailabilityInterval(startMinute: 840, endMinute: 1020),
      ]),
      timeZoneId: 'Asia/Dhaka',
    ),
    WeeklyAvailability(
      tutorId: 'tutor-001',
      dayOfWeek: DateTime.wednesday,
      intervals: List.unmodifiable([
        const AvailabilityInterval(startMinute: 600, endMinute: 780),
      ]),
      timeZoneId: 'Asia/Dhaka',
    ),
    WeeklyAvailability(
      tutorId: 'tutor-002',
      dayOfWeek: DateTime.tuesday,
      intervals: List.unmodifiable([
        const AvailabilityInterval(startMinute: 540, endMinute: 720),
      ]),
      timeZoneId: 'Asia/Dhaka',
    ),
    WeeklyAvailability(
      tutorId: 'tutor-002',
      dayOfWeek: DateTime.thursday,
      intervals: List.unmodifiable([
        const AvailabilityInterval(startMinute: 840, endMinute: 1020),
      ]),
      timeZoneId: 'Asia/Dhaka',
    ),
  ]);

  static final List<TimeOff> timeOffs = List.unmodifiable([
    TimeOff(
      id: 'time-off-001',
      tutorId: 'tutor-001',
      startAt: DateTime.utc(2027, 1, 10, 0),
      endAt: DateTime.utc(2027, 1, 11, 0),
      reason: 'Personal leave',
    ),
    TimeOff(
      id: 'time-off-002',
      tutorId: 'tutor-002',
      startAt: DateTime.utc(2027, 1, 15, 0),
      endAt: DateTime.utc(2027, 1, 16, 0),
      reason: 'Unavailable',
    ),
  ]);

  static final List<Booking> bookings = List.unmodifiable([
    Booking(
      id: 'booking-001',
      studentId: 'student-001',
      tutorId: 'tutor-001',
      subject: 'Flutter',
      startAt: DateTime.utc(2027, 1, 4, 9),
      endAt: DateTime.utc(2027, 1, 4, 10),
      sessionMinutes: 60,
      tutorNameSnapshot: 'Nusrat Jahan',
      hourlyRateSnapshot: 800,
      currencySnapshot: 'BDT',
      status: BookingStatus.upcoming,
    ),
    Booking(
      id: 'booking-002',
      studentId: 'student-002',
      tutorId: 'tutor-002',
      subject: 'Mathematics',
      startAt: DateTime.utc(2026, 11, 20, 10),
      endAt: DateTime.utc(2026, 11, 20, 11),
      sessionMinutes: 60,
      tutorNameSnapshot: 'Fahim Ahmed',
      hourlyRateSnapshot: 600,
      currencySnapshot: 'BDT',
      status: BookingStatus.completed,
    ),
    Booking(
      id: 'booking-003',
      studentId: 'student-001',
      tutorId: 'tutor-002',
      subject: 'Physics',
      startAt: DateTime.utc(2026, 11, 22, 9),
      endAt: DateTime.utc(2026, 11, 22, 10),
      sessionMinutes: 60,
      tutorNameSnapshot: 'Fahim Ahmed',
      hourlyRateSnapshot: 550,
      currencySnapshot: 'BDT',
      status: BookingStatus.cancelled,
    ),
  ]);

  static final List<BookingEvent> bookingEvents = List.unmodifiable([
    BookingEvent(
      id: 'event-001',
      bookingId: 'booking-001',
      actorId: 'student-001',
      eventType: BookingEventType.bookingCreated,
      occurredAt: DateTime.utc(2026, 12, 1, 8),
    ),
    BookingEvent(
      id: 'event-002',
      bookingId: 'booking-002',
      actorId: 'tutor-002',
      eventType: BookingEventType.bookingCompleted,
      occurredAt: DateTime.utc(2026, 11, 20, 11),
    ),
    BookingEvent(
      id: 'event-003',
      bookingId: 'booking-003',
      actorId: 'student-001',
      eventType: BookingEventType.bookingCancelled,
      occurredAt: DateTime.utc(2026, 11, 21, 8),
      reason: 'Schedule changed',
    ),
  ]);
}
