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
  const TutorScheduleScreen({super.key, this.repository, this.tutorId});

  final BookingRepository? repository;
  final String? tutorId;

  @override
  State<TutorScheduleScreen> createState() => _TutorScheduleScreenState();
}

class _TutorScheduleScreenState extends State<TutorScheduleScreen> {
  Future<List<Booking>>? _bookingsFuture;
  BookingProvider? _bookingProvider;
  String? _effectiveTutorId;
  int _lastMutationVersion = -1;
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  bool _weekView = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final provider = BookingScope.maybeOf(context);
    final tutorId =
        widget.tutorId ?? AuthScope.maybeOf(context)?.currentUser?.id;
    final mutationVersion = provider?.mutationVersion ?? 0;

    if (_bookingsFuture == null ||
        !identical(provider, _bookingProvider) ||
        tutorId != _effectiveTutorId ||
        mutationVersion != _lastMutationVersion) {
      _bookingProvider = provider;
      _effectiveTutorId = tutorId;
      _lastMutationVersion = mutationVersion;
      _loadBookings();
    }
  }

  void _loadBookings() {
    final provider = _bookingProvider;
    final tutorId = _effectiveTutorId;

    if (tutorId == null || tutorId.isEmpty) {
      _bookingsFuture = Future.value(const <Booking>[]);
      return;
    }

    if (provider != null) {
      _bookingsFuture = provider.getBookingsForTutor(tutorId);
      return;
    }

    final repository = widget.repository;
    if (repository != null) {
      _bookingsFuture = repository.getBookingsForTutor(tutorId);
      return;
    }

    _bookingsFuture = Future.value(const <Booking>[]);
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

  void _changeDate(int amount) {
    setState(() {
      _selectedDate = _selectedDate.add(
        Duration(days: amount * (_weekView ? 7 : 1)),
      );
    });
  }

  String _studentName(String studentId) {
    final provider = _bookingProvider;
    if (provider != null) {
      return provider.resolveUserName(studentId);
    }
    return 'Unknown user';
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  Future<void> _showStatusConfirmation(
    Booking booking,
    BookingStatus status,
  ) async {
    final provider = BookingScope.maybeOf(context);
    final tutorId = _effectiveTutorId;
    final action = status == BookingStatus.completed ? 'Completed' : 'No-show';

    if (provider == null || tutorId == null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Mark as $action?'),
          content: Text(
            'Mark ${booking.subject} with ${_studentName(booking.studentId)} '
            'as $action?\n\n'
            'Prototype only. No booking changes will be saved.',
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

      if (confirmed == true && mounted) {
        _showSnackBar('Prototype only: $action was not saved.');
      }
      return;
    }

    String? noShowReason;
    if (status == BookingStatus.noShow) {
      noShowReason = await showDialog<String>(
        context: context,
        builder: (dialogContext) => const CancellationReasonDialog(
          title: 'Mark as No-show',
          fieldLabel: 'Required no-show reason',
          hintText: 'Add a note explaining the no-show',
        ),
      );
      if (noShowReason == null || !mounted) return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Mark as $action?'),
        content: Text(
          noShowReason == null
              ? 'Mark ${booking.subject} with ${_studentName(booking.studentId)} '
                    'as $action?'
              : 'Mark ${booking.subject} with ${_studentName(booking.studentId)} '
                    'as $action?\n\nReason: $noShowReason',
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

    try {
      if (status == BookingStatus.completed) {
        await provider.markCompleted(bookingId: booking.id, tutorId: tutorId);
      } else {
        await provider.markNoShow(
          bookingId: booking.id,
          tutorId: tutorId,
          reason: noShowReason!,
        );
      }
      if (!mounted) return;
      setState(_loadBookings);
      _showSnackBar('Session marked as $action.');
    } catch (error) {
      _showSnackBar(
        provider.errorMessage ??
            error.toString().replaceFirst('Bad state: ', ''),
        isError: true,
      );
    }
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

    final provider = BookingScope.maybeOf(context);
    final tutorId = _effectiveTutorId;
    final isPrototypeOnly = provider == null || tutorId == null;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm cancellation'),
        content: Text(
          isPrototypeOnly
              ? 'Reason: $reason\n\n'
                    'Prototype only. No booking changes will be saved.'
              : 'Reason: $reason',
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

    if (isPrototypeOnly) {
      _showSnackBar('Prototype only: cancellation was not saved.');
      return;
    }

    try {
      await provider.cancelByTutor(
        bookingId: booking.id,
        tutorId: tutorId,
        reason: reason,
      );
      if (!mounted) return;
      setState(_loadBookings);
      _showSnackBar('Session cancelled.');
    } catch (error) {
      _showSnackBar(
        provider.errorMessage ??
            error.toString().replaceFirst('Bad state: ', ''),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateLabel = _weekView
        ? '${MaterialLocalizations.of(context).formatMediumDate(_rangeStart)}'
              ' – ${MaterialLocalizations.of(context).formatMediumDate(_rangeEnd.subtract(const Duration(days: 1)))}'
        : MaterialLocalizations.of(context).formatFullDate(_selectedDate);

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
            child: FutureBuilder<List<Booking>>(
              future: _bookingsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Could not load the tutor schedule.'),
                  );
                }

                final bookings = (snapshot.data ?? []).where((booking) {
                  final date = booking.startAt.toLocal();
                  return !date.isBefore(_rangeStart) &&
                      date.isBefore(_rangeEnd);
                }).toList()..sort((a, b) => a.startAt.compareTo(b.startAt));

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

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: bookings.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final booking = bookings[index];
                    final student = _studentName(booking.studentId);
                    final localStart = booking.startAt.toLocal();
                    final time = MaterialLocalizations.of(context)
                        .formatTimeOfDay(TimeOfDay.fromDateTime(localStart));
                    final canManage = booking.status == BookingStatus.upcoming;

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
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.xs,
                                ),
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
                              booking.note != null && booking.note!.isNotEmpty
                                  ? 'Booking note: ${booking.note}'
                                  : _bookingProvider != null
                                  ? 'Booking note: None'
                                  : 'Booking note: Not available in the current sample data.',
                              style: theme.textTheme.bodySmall,
                            ),
                            if (canManage) ...[
                              const Divider(height: AppSpacing.lg),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.sm,
                                children: [
                                  OutlinedButton(
                                    onPressed:
                                        _bookingProvider?.isLoading == true
                                        ? null
                                        : () => _showStatusConfirmation(
                                            booking,
                                            BookingStatus.completed,
                                          ),
                                    child: const Text('Completed'),
                                  ),
                                  OutlinedButton(
                                    onPressed:
                                        _bookingProvider?.isLoading == true
                                        ? null
                                        : () => _showStatusConfirmation(
                                            booking,
                                            BookingStatus.noShow,
                                          ),
                                    child: const Text('No-show'),
                                  ),
                                  TextButton(
                                    onPressed:
                                        _bookingProvider?.isLoading == true
                                        ? null
                                        : () =>
                                              _showCancellationDialog(booking),
                                    child: const Text('Cancel session'),
                                  ),
                                ],
                              ),
                              if (_bookingProvider == null)
                                Text(
                                  'Prototype actions only. Changes are not saved.',
                                  style: theme.textTheme.bodySmall,
                                ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
