import 'package:flutter/foundation.dart';

import '../../core/domain/tutor_profile.dart';
import 'data/tutor_discovery_service.dart';
import 'domain/tutor_discovery_item.dart';

class TutorDiscoveryProvider extends ChangeNotifier {
  TutorDiscoveryProvider(this._discoveryService);

  final TutorDiscoveryService _discoveryService;

  List<TutorDiscoveryItem> _tutors = const [];
  List<String> _availableSubjects = const [];
  bool _isLoading = false;
  String? _errorMessage;

  List<TutorDiscoveryItem> get tutors => _tutors;
  List<String> get availableSubjects => _availableSubjects;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => !_isLoading && _tutors.isEmpty && _errorMessage == null;

  Future<void> loadTutors({String searchQuery = '', String? subject}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _tutors = await _discoveryService.getTutors(
        searchQuery: searchQuery,
        subject: subject,
      );
      _availableSubjects = await _discoveryService.getAvailableSubjects();
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
      _tutors = const [];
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
    _tutors = const [];
    _availableSubjects = const [];
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  TutorProfile? getTutorProfile(String tutorId) {
    for (final tutor in _tutors) {
      if (tutor.userId == tutorId) return tutor.profile;
    }
    return null;
  }
}
