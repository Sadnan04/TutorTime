import 'package:flutter/foundation.dart';

import '../../core/domain/booking_status.dart';
import '../../core/domain/repositories/availability_repository.dart';
import '../../core/domain/repositories/booking_repository.dart';
import '../../core/domain/repositories/tutor_repository.dart';
import '../../core/domain/weekly_availability.dart';
import '../../core/domain/time_off.dart';
import 'data/slot_generation_service.dart';
import 'domain/available_slot.dart';

class SlotProvider extends ChangeNotifier {
  SlotProvider({
    required this._availabilityRepository,
    required this._tutorRepository,
    required this._slotGenerationService,
    this._bookingRepository,
  });

  final AvailabilityRepository _availabilityRepository;
  final TutorRepository _tutorRepository;
  final SlotGenerationService _slotGenerationService;
  final BookingRepository? _bookingRepository;

  List<AvailableSlot> _slots = const [];
  bool _isLoading = false;
  String? _errorMessage;

  List<AvailableSlot> get slots => _slots;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => !_isLoading && _slots.isEmpty && _errorMessage == null;

  Future<void> generateSlots({
    required String tutorId,
    required DateTime now,
    int days = 14,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final List<WeeklyAvailability> weeklyAvailability =
          await _availabilityRepository.getWeeklyAvailability(tutorId);
      final List<TimeOff> timeOffs = await _availabilityRepository.getTimeOffs(
        tutorId,
      );
      final tutorProfile = await _tutorRepository.getTutorById(tutorId);

      if (tutorProfile == null) {
        throw StateError('Tutor profile not found.');
      }

      final generated = _slotGenerationService.generateSlots(
        tutorId: tutorId,
        weeklyAvailability: weeklyAvailability,
        timeOffs: timeOffs,
        sessionMinutes: tutorProfile.sessionMinutes,
        now: now,
        days: days,
      );

      if (_bookingRepository == null) {
        _slots = generated;
      } else {
        final activeBookings = (await _bookingRepository.getBookingsForTutor(
          tutorId,
        )).where((booking) => booking.status == BookingStatus.upcoming);

        _slots = List.unmodifiable(
          generated.where((slot) {
            final start = slot.startsAt.toUtc();
            final end = slot.endsAt.toUtc();
            return !activeBookings.any(
              (booking) =>
                  start.isBefore(booking.endAt.toUtc()) &&
                  end.isAfter(booking.startAt.toUtc()),
            );
          }),
        );
      }
    } catch (error) {
      _slots = const [];
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
