import 'package:flutter/foundation.dart';

import '../../core/domain/tutor_profile.dart';
import 'data/tutor_discovery_service.dart';
import 'domain/tutor_discovery_item.dart';

class TutorDiscoveryProvider extends ChangeNotifier {
  TutorDiscoveryProvider(this._discoveryService);

  static const int defaultPageSize = 30;

  final TutorDiscoveryService _discoveryService;

  List<TutorDiscoveryItem> _tutors = const [];
  List<String> _availableSubjects = const [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  String? _nextCursor;
  String _currentSearchQuery = '';
  String? _currentSubject;
  int _pageSize = defaultPageSize;
  String? _errorMessage;

  List<TutorDiscoveryItem> get tutors => _tutors;
  List<String> get availableSubjects => _availableSubjects;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => !_isLoading && _tutors.isEmpty && _errorMessage == null;

  Future<void> loadTutors({
    String searchQuery = '',
    String? subject,
    int pageSize = defaultPageSize,
  }) async {
    _isLoading = true;
    _isLoadingMore = false;
    _errorMessage = null;
    _currentSearchQuery = searchQuery;
    _currentSubject = subject;
    _pageSize = pageSize;
    notifyListeners();

    try {
      final page = await _discoveryService.getTutorsPage(
        searchQuery: searchQuery,
        subject: subject,
        limit: pageSize,
      );
      _tutors = page.items;
      _hasMore = page.hasMore;
      _nextCursor = page.nextCursor;
      _availableSubjects = await _discoveryService.getAvailableSubjects();
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
      _tutors = const [];
      _hasMore = false;
      _nextCursor = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore || _isLoading || _isLoadingMore) {
      return;
    }

    _isLoadingMore = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final page = await _discoveryService.getTutorsPage(
        searchQuery: _currentSearchQuery,
        subject: _currentSubject,
        limit: _pageSize,
        startAfterTutorId: _nextCursor,
      );

      final seenIds = _tutors.map((item) => item.userId).toSet();
      final merged = <TutorDiscoveryItem>[
        ..._tutors,
        for (final item in page.items)
          if (seenIds.add(item.userId)) item,
      ];

      _tutors = List<TutorDiscoveryItem>.unmodifiable(merged);
      _hasMore = page.hasMore;
      _nextCursor = page.nextCursor;
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoadingMore = false;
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
    _isLoadingMore = false;
    _hasMore = false;
    _nextCursor = null;
    _currentSearchQuery = '';
    _currentSubject = null;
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
