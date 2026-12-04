import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/domain/booking.dart';
import '../../../../core/domain/booking_status.dart';
import '../../../../core/domain/repositories/booking_repository.dart';
import '../../../../core/providers/auth_scope.dart';
import '../../../../core/providers/booking_provider.dart';
import '../../../../core/providers/booking_scope.dart';
import '../../../../core/theme/app_spacing.dart';
import '../widgets/booking_status_chip.dart';
import '../widgets/cancellation_reason_dialog.dart';

class TutorScheduleScreen extends StatefulWidget {
  const TutorScheduleScreen({
    super.key,
    this.repository,
    this.tutorId,
    this.studentNames,
    this.initialDate,
    this.clock,
  });

  final BookingRepository? repository;
  final String? tutorId;
  final Map<String, String>? studentNames;
  final DateTime? initialDate;
  final DateTime Function()? clock;

  @override
  State<TutorScheduleScreen> createState() => _TutorScheduleScreenState();
}

class _TutorScheduleScreenState extends State<TutorScheduleScreen> {
  late DateTime _selectedDate;
  bool _weekView = false;
  bool _isMutating = false;
  String? _actionError;

  BookingProvider? _boundProvider;
  String? _providerTutorId;
  DateTime? _providerRangeStart;
  DateTime? _providerRangeEnd;

  StreamSubscription<List<Booking>>? _localSubscription;
  String? _localTutorId;
  DateTime? _localRangeStart;
  DateTime? _localRangeEnd;
  int _localLimit = BookingProvider.defaultPageSize;
  List<Booking> _localBookings = const [];
  bool _isLocalLoading = false;
  bool _isLocalLoadingMore = false;
  String? _localErrorMessage;
  bool _isLocalOffline = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateUtils.dateOnly(widget.initialDate ?? DateTime.now());
  }

  DateTime get _rangeStart {
    if (!_weekView) return _selectedDate;
    return _selectedDate.subtract(
      Duration(days: _selectedDate.weekday - DateTime.monday),
    );
  }

  DateTime get _rangeEnd {
    return _weekView
        ? _rangeStart.add(const Duration(days: 7))
        : _rangeStart.add(const Duration(days: 1));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSubscription();
  }

  @override
  void dispose() {
    unawaited(_localSubscription?.cancel());
    _localSubscription = null;
    super.dispose();
  }

  String _resolveTutorId() {
    final explicit = widget.tutorId?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }
    return AuthScope.maybeOf(context)?.currentUser?.id.trim() ?? '';
  }

  void _syncSubscription() {
    final tutorId = _resolveTutorId();
    final startUtc = _rangeStart.toUtc();
    final endUtc = _rangeEnd.toUtc();
    final provider = widget.repository == null
        ? BookingScope.maybeOf(context)
        : null;

    if (provider != null) {
      unawaited(_localSubscription?.cancel());
      _localSubscription = null;
      _boundProvider = provider;

      final previousTutorId = _providerTutorId;
      if (previousTutorId != tutorId ||
          _providerRangeStart != startUtc ||
          _providerRangeEnd != endUtc) {
        _providerTutorId = tutorId;
        _providerRangeStart = startUtc;
        _providerRangeEnd = endUtc;
        if (tutorId.isNotEmpty ||
            (previousTutorId != null && previousTutorId.isNotEmpty)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _boundProvider?.watchTutorBookings(
              tutorId,
              rangeStart: startUtc,
              rangeEnd: endUtc,
            );
          });
        }
      }
      return;
    }

    _boundProvider = null;
    if (widget.repository != null &&
        (_localTutorId != tutorId ||
            _localRangeStart != startUtc ||
            _localRangeEnd != endUtc)) {
      _localTutorId = tutorId;
      _localRangeStart = startUtc;
      _localRangeEnd = endUtc;
      _localLimit = BookingProvider.defaultPageSize;
      _subscribeLocal(tutorId, resetLoading: true);
    }
  }

  void _subscribeLocal(String tutorId, {required bool resetLoading}) {
    final repository = widget.repository;
    if (repository == null || tutorId.isEmpty) {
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
        .watchBookingsForTutor(
          tutorId,
          rangeStartUtc: _localRangeStart,
          rangeEndUtc: _localRangeEnd,
          limit: _localLimit,
        )
        .listen(
          (bookings) {
            if (!mounted) return;
            setState(() {
              _localBookings = List<Booking>.unmodifiable(
                bookings.where((booking) => booking.tutorId == tutorId),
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
                  : 'Could not load the tutor schedule.';
              _isLocalLoading = false;
              _isLocalLoadingMore = false;
            });
          },
        );
  }

  void _changeDate(int amount) {
    setState(() {
      _selectedDate = _selectedDate.add(
        Duration(days: amount * (_weekView ? 7 : 1)),
      );
    });
    _syncSubscription();
  }

  void _retry() {
    final provider = _boundProvider;
    if (provider != null) {
      provider.retryTutorBookings();
      return;
    }
    _subscribeLocal(_resolveTutorId(), resetLoading: true);
  }

  void _loadMore() {
    final provider = _boundProvider;
    if (provider != null) {
      unawaited(provider.loadMoreTutorBookings());
      return;
    }
    if (_isLocalLoadingMore || _localBookings.length < _localLimit) {
      return;
    }
    setState(() {
      _localLimit += BookingProvider.defaultPageSize;
      _isLocalLoadingMore = true;
    });
    _subscribeLocal(_resolveTutorId(), resetLoading: false);
  }

  String _studentName(String studentId) {
    final trimmedId = studentId.trim();
    if (trimmedId.isEmpty) {
      return 'Unknown user';
    }
    final provider = _boundProvider;
    if (provider != null) {
      return provider.studentDisplayName(trimmedId);
    }
    final provided = widget.studentNames?[trimmedId]?.trim();
    if (provided != null && provided.isNotEmpty) {
      return provided;
    }
    return 'Unknown user';
  }

  Future<void> _runTutorMutation({
    required Future<void> Function(BookingProvider provider, String tutorId)
    action,
    required String successMessage,
  }) async {
    final bookingProvider = BookingScope.maybeOf(context);
    if (bookingProvider == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking service unavailable to save changes.'),
        ),
      );
      return;
    }

    final tutorId = _resolveTutorId();
    if (tutorId.isEmpty) {
      setState(() {
        _actionError =
            'Please sign in with a tutor account to update bookings.';
      });
      return;
    }

    setState(() {
      _isMutating = true;
      _actionError = null;
    });

    try {
      await action(bookingProvider, tutorId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _actionError = error.toString().replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _showStatusConfirmation(
    Booking booking,
    BookingStatus status,
  ) async {
    final action = status == BookingStatus.completed ? 'Completed' : 'No-show';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Mark as $action?'),
        content: Text(
          'Mark ${booking.subject} with ${_studentName(booking.studentId)} '
          'as $action?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await _runTutorMutation(
      action: (provider, tutorId) {
        if (status == BookingStatus.completed) {
          return provider.markCompleted(
            bookingId: booking.id,
            tutorId: tutorId,
          );
        }
        return provider.markNoShow(
          bookingId: booking.id,
          tutorId: tutorId,
          reason: 'Student did not attend',
        );
      },
      successMessage: 'Session marked as $action.',
    );
  }

  Future<void> _showCancellationDialog(Booking booking) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => const CancellationReasonDialog(
        title: 'Cancel session',
        fieldLabel: 'Required cancellation reason',
      ),
    );

    if (reason == null || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm cancellation'),
        content: Text(
          'Reason: $reason\n\n'
          'Confirm cancelling this session?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await _runTutorMutation(
      action: (provider, tutorId) => provider.cancelByTutor(
        bookingId: booking.id,
        tutorId: tutorId,
        reason: reason,
      ),
      successMessage: 'Session cancelled.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateLabel = _weekView
        ? '${MaterialLocalizations.of(context).formatMediumDate(_rangeStart)}'
              ' – ${MaterialLocalizations.of(context).formatMediumDate(_rangeEnd.subtract(const Duration(days: 1)))}'
        : MaterialLocalizations.of(context).formatFullDate(_selectedDate);

    final provider = _boundProvider;
    final bool isLoading;
    final String? errorText;
    final bool isOffline;
    final bool hasMore;
    final bool isLoadingMore;
    final List<Booking> rawBookings;

    if (provider != null) {
      isLoading = provider.isTutorBookingsLoading;
      errorText = provider.tutorBookingsError;
      isOffline = provider.isTutorBookingsOffline;
      hasMore = provider.hasMoreTutorBookings;
      isLoadingMore = provider.isLoadingMoreTutorBookings;
      rawBookings = provider.tutorBookings;
    } else if (widget.repository != null) {
      isLoading = _isLocalLoading;
      errorText = _localErrorMessage;
      isOffline = _isLocalOffline;
      hasMore = _localBookings.length >= _localLimit;
      isLoadingMore = _isLocalLoadingMore;
      rawBookings = _localBookings;
    } else {
      isLoading = false;
      errorText = null;
      isOffline = false;
      hasMore = false;
      isLoadingMore = false;
      rawBookings = const [];
    }

    final bookings = rawBookings.where((booking) {
      final localStart = booking.startAt.toLocal();
      return !localStart.isBefore(_rangeStart) &&
          localStart.isBefore(_rangeEnd);
    }).toList()..sort((a, b) => a.startAt.compareTo(b.startAt));

    return Scaffold(
      appBar: AppBar(title: const Text('Tutor Schedule')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Day')),
                    ButtonSegment(value: true, label: Text('Week')),
                  ],
                  selected: {_weekView},
                  onSelectionChanged: (selection) {
                    setState(() => _weekView = selection.first);
                    _syncSubscription();
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _changeDate(-1),
                      icon: const Icon(Icons.chevron_left),
                      tooltip: 'Previous ${_weekView ? 'week' : 'day'}',
                    ),
                    Expanded(
                      child: Text(
                        dateLabel,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _changeDate(1),
                      icon: const Icon(Icons.chevron_right),
                      tooltip: 'Next ${_weekView ? 'week' : 'day'}',
                    ),
                    IconButton(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (date != null) {
                          setState(() => _selectedDate = date);
                          _syncSubscription();
                        }
                      },
                      icon: const Icon(Icons.calendar_month_outlined),
                      tooltip: 'Choose date',
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _buildScheduleBody(
              context: context,
              bookings: bookings,
              isLoading: isLoading,
              errorText: errorText,
              isOffline: isOffline,
              hasMore: hasMore,
              isLoadingMore: isLoadingMore,
            ),
          ),
          if (_actionError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Card(
                color: theme.colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _actionError!,
                          style: TextStyle(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() => _actionError = null),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScheduleBody({
    required BuildContext context,
    required List<Booking> bookings,
    required bool isLoading,
    required String? errorText,
    required bool isOffline,
    required bool hasMore,
    required bool isLoadingMore,
  }) {
    final theme = Theme.of(context);

    if (isLoading && bookings.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorText != null && bookings.isEmpty) {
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
              Text(errorText, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(onPressed: _retry, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }

    if (bookings.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.event_available_outlined, size: 48),
              SizedBox(height: AppSpacing.md),
              Text('No sessions scheduled for this period.'),
            ],
          ),
        ),
      );
    }

    final itemCount =
        bookings.length + (hasMore ? 1 : 0) + (errorText != null ? 1 : 0);

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        var bookingIndex = index;
        if (errorText != null) {
          if (index == 0) {
            return MaterialBanner(
              content: Text(errorText),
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
        final student = _studentName(booking.studentId);
        final localStart = booking.startAt.toLocal();
        final time = MaterialLocalizations.of(context)
            .formatTimeOfDay(TimeOfDay.fromDateTime(localStart));
        final canManage = booking.status == BookingStatus.upcoming;
        final trimmedNote = booking.note?.trim() ?? '';

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        booking.subject,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    BookingStatusChip(status: booking.status),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Student: $student'),
                const SizedBox(height: AppSpacing.xs),
                if (_weekView)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Text(
                      MaterialLocalizations.of(context)
                          .formatMediumDate(localStart),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                Text('$time • ${booking.sessionMinutes} minutes'),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  trimmedNote.isNotEmpty
                      ? 'Student note: $trimmedNote'
                      : 'No student note provided.',
                  style: theme.textTheme.bodySmall,
                ),
                if (canManage) ...[
                  const Divider(height: AppSpacing.lg),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      Builder(
                        builder: (context) {
                          final nowUtc = (widget.clock ?? DateTime.now)()
                              .toUtc();
                          final canFinalizeOutcome = !booking.endAt
                              .toUtc()
                              .isAfter(nowUtc);
                          return Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              OutlinedButton(
                                onPressed: (_isMutating || !canFinalizeOutcome)
                                    ? null
                                    : () => _showStatusConfirmation(
                                        booking,
                                        BookingStatus.completed,
                                      ),
                                child: const Text('Completed'),
                              ),
                              OutlinedButton(
                                onPressed: (_isMutating || !canFinalizeOutcome)
                                    ? null
                                    : () => _showStatusConfirmation(
                                        booking,
                                        BookingStatus.noShow,
                                      ),
                                child: const Text('No-show'),
                              ),
                              TextButton(
                                onPressed: _isMutating
                                    ? null
                                    : () => _showCancellationDialog(booking),
                                child: const Text('Cancel session'),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                  if ((widget.clock ?? DateTime.now)().toUtc().isBefore(
                    booking.endAt.toUtc(),
                  ))
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Text(
                        'Completed and No-show become available after the session ends.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
