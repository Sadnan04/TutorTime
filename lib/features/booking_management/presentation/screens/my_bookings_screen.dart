import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/domain/booking.dart';
import '../../../../core/domain/repositories/booking_repository.dart';
import '../../../../core/providers/auth_scope.dart';
import '../../../../core/providers/booking_provider.dart';
import '../../../../core/providers/booking_scope.dart';
import '../../../../core/theme/app_spacing.dart';
import '../widgets/booking_card.dart';
import 'booking_details_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({
    super.key,
    this.repository,
    this.studentId,
    this.clock,
  });

  final BookingRepository? repository;
  final String? studentId;
  final DateTime Function()? clock;

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  String? _providerWatchedStudentId;
  BookingProvider? _boundProvider;

  StreamSubscription<List<Booking>>? _localSubscription;
  String? _localStudentId;
  int _localLimit = BookingProvider.defaultPageSize;
  List<Booking> _localBookings = const [];
  bool _isLocalLoading = false;
  bool _isLocalLoadingMore = false;
  String? _localErrorMessage;
  bool _isLocalOffline = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final studentId = _resolveStudentId();
    final provider = widget.repository == null
        ? BookingScope.maybeOf(context)
        : null;

    if (provider != null) {
      unawaited(_localSubscription?.cancel());
      _localSubscription = null;
      _boundProvider = provider;

      final previousWatchedId = _providerWatchedStudentId;
      if (previousWatchedId != studentId) {
        _providerWatchedStudentId = studentId;
        if (studentId.isNotEmpty ||
            (previousWatchedId != null && previousWatchedId.isNotEmpty)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _boundProvider?.watchStudentBookings(studentId);
          });
        }
      }
      return;
    }

    _boundProvider = null;
    if (widget.repository != null && _localStudentId != studentId) {
      _localStudentId = studentId;
      _localLimit = BookingProvider.defaultPageSize;
      _subscribeLocal(studentId, resetLoading: true);
    }
  }

  @override
  void dispose() {
    unawaited(_localSubscription?.cancel());
    _localSubscription = null;
    super.dispose();
  }

  String _resolveStudentId() {
    final explicit = widget.studentId?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }
    return AuthScope.maybeOf(context)?.currentUser?.id.trim() ?? '';
  }

  void _subscribeLocal(String studentId, {required bool resetLoading}) {
    final repository = widget.repository;
    if (repository == null || studentId.isEmpty) {
      unawaited(_localSubscription?.cancel());
      _localSubscription = null;
      if (_localBookings.isNotEmpty ||
          _isLocalLoading ||
          _localErrorMessage != null) {
        setState(() {
          _localBookings = const [];
          _isLocalLoading = false;
          _isLocalLoadingMore = false;
          _localErrorMessage = null;
          _isLocalOffline = false;
        });
      }
      return;
    }

    unawaited(_localSubscription?.cancel());
    setState(() {
      if (resetLoading) {
        _isLocalLoading = true;
      }
      _localErrorMessage = null;
      _isLocalOffline = false;
    });

    _localSubscription = repository
        .watchBookingsForStudent(studentId, limit: _localLimit)
        .listen(
          (bookings) {
            if (!mounted) return;
            setState(() {
              _localBookings = List<Booking>.unmodifiable(
                bookings.where((booking) => booking.studentId == studentId),
              );
              _isLocalLoading = false;
              _isLocalLoadingMore = false;
              _localErrorMessage = null;
              _isLocalOffline = false;
            });
          },
          onError: (Object error) {
            if (!mounted) return;
            final formatted = error.toString().replaceFirst('Bad state: ', '');
            final lower = formatted.toLowerCase();
            final isOffline =
                lower.contains('offline') ||
                lower.contains('network') ||
                lower.contains('unavailable') ||
                lower.contains('socket');
            setState(() {
              _isLocalOffline = isOffline;
              _localErrorMessage = isOffline
                  ? 'You are currently offline. Check your connection and try again.'
                  : 'Could not load your bookings.';
              _isLocalLoading = false;
              _isLocalLoadingMore = false;
            });
          },
        );
  }

  void _retry() {
    final provider = _boundProvider;
    if (provider != null) {
      provider.retryStudentBookings();
      return;
    }
    final studentId = _resolveStudentId();
    _subscribeLocal(studentId, resetLoading: true);
  }

  void _loadMore() {
    final provider = _boundProvider;
    if (provider != null) {
      unawaited(provider.loadMoreStudentBookings());
      return;
    }
    if (_isLocalLoadingMore || _localBookings.length < _localLimit) {
      return;
    }
    setState(() {
      _localLimit += BookingProvider.defaultPageSize;
      _isLocalLoadingMore = true;
    });
    _subscribeLocal(_resolveStudentId(), resetLoading: false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = _boundProvider;
    final now = (widget.clock ?? DateTime.now)();

    final bool isLoading;
    final String? errorText;
    final bool isOffline;
    final bool hasMore;
    final bool isLoadingMore;
    final List<Booking> upcoming;
    final List<Booking> past;

    if (provider != null) {
      isLoading = provider.isStudentBookingsLoading;
      errorText = provider.studentBookingsError;
      isOffline = provider.isStudentBookingsOffline;
      hasMore = provider.hasMoreStudentBookings;
      isLoadingMore = provider.isLoadingMoreStudentBookings;
      final partitioned = BookingProvider.partitionStudentBookings(
        provider.studentBookings,
        now: now,
      );
      upcoming = partitioned.upcoming;
      past = partitioned.past;
    } else if (widget.repository != null) {
      isLoading = _isLocalLoading;
      errorText = _localErrorMessage;
      isOffline = _isLocalOffline;
      hasMore = _localBookings.length >= _localLimit;
      isLoadingMore = _isLocalLoadingMore;
      final partitioned = BookingProvider.partitionStudentBookings(
        _localBookings,
        now: now,
      );
      upcoming = partitioned.upcoming;
      past = partitioned.past;
    } else {
      isLoading = false;
      errorText = null;
      isOffline = false;
      hasMore = false;
      isLoadingMore = false;
      upcoming = const [];
      past = const [];
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Bookings'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Upcoming'),
              Tab(text: 'Past'),
            ],
          ),
        ),
        body: Builder(
          builder: (context) {
            if (isLoading && upcoming.isEmpty && past.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            if (errorText != null && upcoming.isEmpty && past.isEmpty) {
              return _buildErrorState(message: errorText, isOffline: isOffline);
            }

            return TabBarView(
              children: [
                _buildBookingList(
                  bookings: upcoming,
                  emptyMessage: 'You have no upcoming bookings.',
                  hasMore: hasMore,
                  isLoadingMore: isLoadingMore,
                  errorBanner: errorText,
                ),
                _buildBookingList(
                  bookings: past,
                  emptyMessage: 'Your past bookings will appear here.',
                  hasMore: hasMore,
                  isLoadingMore: isLoadingMore,
                  errorBanner: errorText,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildErrorState({required String message, required bool isOffline}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isOffline ? Icons.wifi_off_rounded : Icons.error_outline,
              size: 40,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(onPressed: _retry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingList({
    required List<Booking> bookings,
    required String emptyMessage,
    required bool hasMore,
    required bool isLoadingMore,
    String? errorBanner,
  }) {
    if (bookings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.event_note_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (hasMore) ...[
                const SizedBox(height: AppSpacing.md),
                OutlinedButton(
                  onPressed: isLoadingMore ? null : _loadMore,
                  child: Text(isLoadingMore ? 'Loading...' : 'Load more'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final itemCount =
        bookings.length + (hasMore ? 1 : 0) + (errorBanner != null ? 1 : 0);

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: itemCount,
      separatorBuilder: (context, index) =>
          const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        var bookingIndex = index;
        if (errorBanner != null) {
          if (index == 0) {
            return MaterialBanner(
              content: Text(errorBanner),
              actions: [
                TextButton(onPressed: _retry, child: const Text('Retry')),
              ],
            );
          }
          bookingIndex -= 1;
        }

        if (bookingIndex >= bookings.length) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: OutlinedButton(
                onPressed: isLoadingMore ? null : _loadMore,
                child: Text(isLoadingMore ? 'Loading...' : 'Load more'),
              ),
            ),
          );
        }

        final booking = bookings[bookingIndex];
        return BookingCard(
          booking: booking,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BookingDetailsScreen(
                  booking: booking,
                  repository: widget.repository,
                  clock: widget.clock,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
