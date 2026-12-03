import 'package:flutter/material.dart';

import '../../../../core/domain/booking.dart';
import '../../../../core/domain/booking_event.dart';
import '../../../../core/domain/booking_event_type.dart';
import '../../../../core/domain/booking_status.dart';
import '../../../../core/domain/repositories/booking_repository.dart';
import '../../../../core/providers/auth_scope.dart';
import '../../../../core/providers/booking_scope.dart';
import '../../../../core/theme/app_spacing.dart';
import '../widgets/booking_status_chip.dart';
import '../widgets/cancellation_reason_dialog.dart';

class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({
    super.key,
    required this.booking,
    this.repository,
    this.clock,
  });

  final Booking booking;
  final BookingRepository? repository;
  final DateTime Function()? clock;

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  late Booking _booking;
  Future<List<BookingEvent>>? _eventsFuture;
  bool _isMutating = false;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _eventsFuture ??= _fetchEvents();
  }

  Future<List<BookingEvent>> _fetchEvents() {
    final bookingProvider = BookingScope.maybeOf(context);
    if (bookingProvider != null) {
      return bookingProvider.getBookingEvents(_booking.id);
    }
    final repository = widget.repository;
    if (repository != null) {
      return repository.getBookingEvents(_booking.id);
    }
    return Future.value(const <BookingEvent>[]);
  }

  void _retryHistory() {
    setState(() {
      _eventsFuture = _fetchEvents();
    });
  }

  String _formatDate(BuildContext context, DateTime date) {
    return MaterialLocalizations.of(context).formatMediumDate(date.toLocal());
  }

  String _formatTime(BuildContext context, DateTime date) {
    return MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(date.toLocal()));
  }

  String _resolveStudentId() {
    return AuthScope.maybeOf(context)?.currentUser?.id.trim() ??
        _booking.studentId;
  }

  Future<void> _cancelBooking() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => const CancellationReasonDialog(
        title: 'Request cancellation',
        fieldLabel: 'Cancellation reason',
        hintText: 'Tell us why you want to cancel',
      ),
    );

    if (reason == null || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm cancellation'),
        content: Text(
          'Cancellation reason: $reason\n\n'
          'Are you sure you want to cancel this session?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final bookingProvider = BookingScope.maybeOf(context);
    if (bookingProvider == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking service unavailable to save changes.'),
        ),
      );
      return;
    }

    setState(() {
      _isMutating = true;
      _actionError = null;
    });

    try {
      await bookingProvider.cancelByStudent(
        bookingId: _booking.id,
        studentId: _resolveStudentId(),
        reason: reason,
      );
      if (!mounted) return;
      final refreshed =
          await bookingProvider.getBookingById(_booking.id) ??
          _booking.copyWith(status: BookingStatus.cancelled);
      if (!mounted) return;
      setState(() {
        _booking = refreshed;
        _eventsFuture = _fetchEvents();
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Booking cancelled.')));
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

  Future<void> _rescheduleBooking() async {
    final nowLocal = (widget.clock ?? DateTime.now)().toLocal();
    final initialDate = _booking.startAt.toLocal().add(const Duration(days: 1));
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate.isAfter(nowLocal) ? initialDate : nowLocal,
      firstDate: DateUtils.dateOnly(nowLocal),
      lastDate: nowLocal.add(const Duration(days: 90)),
    );

    if (selectedDate == null || !mounted) return;

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_booking.startAt.toLocal()),
    );

    if (selectedTime == null || !mounted) return;

    final proposedLocal = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm rescheduling'),
        content: Text(
          'Proposed date: ${_formatDate(context, selectedDate)}\n'
          'Proposed time: ${selectedTime.format(context)}\n\n'
          'Confirm moving your session to this new time?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final bookingProvider = BookingScope.maybeOf(context);
    if (bookingProvider == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking service unavailable to save changes.'),
        ),
      );
      return;
    }

    setState(() {
      _isMutating = true;
      _actionError = null;
    });

    try {
      final replacement = await bookingProvider.reschedule(
        bookingId: _booking.id,
        studentId: _resolveStudentId(),
        replacementStartAt: proposedLocal.toUtc(),
      );
      if (!mounted) return;
      if (replacement != null) {
        setState(() {
          _booking = replacement;
          _eventsFuture = _fetchEvents();
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Booking rescheduled.')));
      }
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nowUtc = (widget.clock ?? DateTime.now)().toUtc();
    final canManage = _booking.status == BookingStatus.upcoming;
    final canCancelNow =
        _booking.startAt.toUtc().difference(nowUtc) >= const Duration(hours: 2);
    final tutorDisplayName = _booking.tutorNameSnapshot.trim().isEmpty
        ? 'Unknown user'
        : _booking.tutorNameSnapshot.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Booking Details')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _booking.subject,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      BookingStatusChip(status: _booking.status),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _detailRow('Tutor', tutorDisplayName),
                  _detailRow('Date', _formatDate(context, _booking.startAt)),
                  _detailRow(
                    'Time',
                    '${_formatTime(context, _booking.startAt)} - '
                        '${_formatTime(context, _booking.endAt)}',
                  ),
                  _detailRow('Duration', '${_booking.sessionMinutes} minutes'),
                  _detailRow(
                    'Hourly rate',
                    '${_booking.currencySnapshot} '
                        '${_booking.hourlyRateSnapshot}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Booking History', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          FutureBuilder<List<BookingEvent>>(
            future: _eventsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              if (snapshot.hasError) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Could not load booking history.'),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: _retryHistory,
                      child: const Text('Try again'),
                    ),
                  ],
                );
              }

              final events = snapshot.data ?? [];

              if (events.isEmpty) {
                return const Text('No booking history available.');
              }

              final tutorCancelReasons = events
                  .where(
                    (event) =>
                        event.eventType == BookingEventType.bookingCancelled &&
                        event.actorId == _booking.tutorId &&
                        event.reason != null &&
                        event.reason!.trim().isNotEmpty,
                  )
                  .map((event) => event.reason!.trim())
                  .toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tutorCancelReasons.isNotEmpty) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Text(
                          'Tutor cancellation note: ${tutorCancelReasons.last}',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  Card(
                    child: Column(
                      children: events.map((event) {
                        final eventName = event.eventType.name.replaceAllMapped(
                          RegExp(r'([A-Z])'),
                          (match) => ' ${match.group(1)}',
                        );

                        return ListTile(
                          leading: const Icon(Icons.history),
                          title: Text(eventName),
                          subtitle: Text(
                            [
                              _formatDate(context, event.occurredAt),
                              if (event.reason != null &&
                                  event.reason!.trim().isNotEmpty)
                                'Reason: ${event.reason}',
                            ].join('\n'),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              );
            },
          ),
          if (canManage) ...[
            const SizedBox(height: AppSpacing.lg),
            Text('Manage Booking', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            if (_actionError != null) ...[
              Card(
                color: theme.colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    _actionError!,
                    style: TextStyle(color: theme.colorScheme.onErrorContainer),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            OutlinedButton.icon(
              onPressed: _isMutating ? null : _rescheduleBooking,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                _isMutating ? 'Updating booking...' : 'Reschedule session',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: (_isMutating || !canCancelNow) ? null : _cancelBooking,
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Request cancellation'),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
            ),
            if (!canCancelNow) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Cancellation is disabled within 2 hours of start time.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
