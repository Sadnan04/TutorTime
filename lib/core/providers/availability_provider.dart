import 'package:flutter/foundation.dart';

import '../domain/repositories/availability_repository.dart';
import '../domain/time_off.dart';
import '../domain/weekly_availability.dart';

class AvailabilityProvider extends ChangeNotifier {
  AvailabilityProvider(this._repository);

  final AvailabilityRepository _repository;

  List<WeeklyAvailability> _weeklyAvailability = const [];
  List<TimeOff> _timeOffs = const [];
  bool _isLoading = false;
  String? _errorMessage;

  List<WeeklyAvailability> get weeklyAvailability => _weeklyAvailability;
  List<TimeOff> get timeOffs => _timeOffs;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadAvailability(String tutorId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getWeeklyAvailability(tutorId),
        _repository.getTimeOffs(tutorId),
      ]);

      _weeklyAvailability = results[0] as List<WeeklyAvailability>;
      _timeOffs = results[1] as List<TimeOff>;
    } catch (error) {
      _errorMessage = _formatError(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveWeeklyAvailability(WeeklyAvailability availability) async {
    _errorMessage = null;

    try {
      await _repository.saveWeeklyAvailability(availability);
      await loadAvailability(availability.tutorId);
      return _errorMessage == null;
    } catch (error) {
      _errorMessage = _formatError(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveTimeOff(TimeOff timeOff) async {
    _errorMessage = null;

    if (timeOff.id.trim().isEmpty || timeOff.tutorId.trim().isEmpty) {
      _errorMessage = 'Time-off ID and tutor ID are required.';
      notifyListeners();
      return false;
    }

    if (!timeOff.endAt.isAfter(timeOff.startAt)) {
      _errorMessage = 'Time-off end must be after its start.';
      notifyListeners();
      return false;
    }

    try {
      await _repository.saveTimeOff(timeOff);
      await loadAvailability(timeOff.tutorId);
      return _errorMessage == null;
    } catch (error) {
      _errorMessage = _formatError(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTimeOff({
    required String timeOffId,
    required String tutorId,
  }) async {
    _errorMessage = null;

    try {
      await _repository.deleteTimeOff(timeOffId);
      await loadAvailability(tutorId);
      return _errorMessage == null;
    } catch (error) {
      _errorMessage = _formatError(error);
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void reset() {
    _weeklyAvailability = const [];
    _timeOffs = const [];
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  String _formatError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
