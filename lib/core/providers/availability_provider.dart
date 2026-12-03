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
  bool _isSaving = false;
  String? _errorMessage;

  List<WeeklyAvailability> get weeklyAvailability => _weeklyAvailability;
  List<TimeOff> get timeOffs => _timeOffs;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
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

  Future<bool> _runSave(String tutorId, Future<void> Function() action) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      await loadAvailability(tutorId);
      return _errorMessage == null;
    } catch (error) {
      _errorMessage = _formatError(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> saveWeeklyAvailability(WeeklyAvailability availability) {
    return _runSave(
      availability.tutorId,
      () => _repository.saveWeeklyAvailability(availability),
    );
  }

  Future<bool> saveTimeOff(TimeOff timeOff) async {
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

    return _runSave(timeOff.tutorId, () => _repository.saveTimeOff(timeOff));
  }

  Future<bool> deleteTimeOff({
    required String timeOffId,
    required String tutorId,
  }) {
    return _runSave(tutorId, () => _repository.deleteTimeOff(timeOffId));
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void reset() {
    _weeklyAvailability = const [];
    _timeOffs = const [];
    _isLoading = false;
    _isSaving = false;
    _errorMessage = null;
    notifyListeners();
  }

  String _formatError(Object error) {
    return error
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('Bad state: ', '')
        .replaceFirst('Invalid argument(s): ', '');
  }
}
