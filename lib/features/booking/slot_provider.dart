import 'package:flutter/foundation.dart';

import '../../core/domain/booking.dart';
import '../../core/domain/repositories/availability_repository.dart';
import '../../core/domain/repositories/booking_repository.dart';
import '../../core/domain/repositories/tutor_repository.dart';
import '../../core/domain/time_off.dart';
import '../../core/domain/weekly_availability.dart';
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

      final bookingRepo = _bookingRepository;
      final activeBookings = bookingRepo == null
          ? const <Booking>[]
          : bookingRepo is BookedSlotReadRepository
          ? await (bookingRepo as BookedSlotReadRepository)
                .getBookedSlotsForTutor(tutorId)
          : await bookingRepo.getBookingsForTutor(tutorId);

      _slots = _slotGenerationService.generateSlots(
        tutorId: tutorId,
        weeklyAvailability: weeklyAvailability,
        timeOffs: timeOffs,
        sessionMinutes: tutorProfile.sessionMinutes,
        now: now,
        days: days,
        activeBookings: activeBookings,
      );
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

  void reset() {
    _slots = const [];
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }
}
