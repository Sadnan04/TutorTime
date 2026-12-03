import 'package:flutter/material.dart';

import '../../../../core/domain/booking.dart';
import '../../../../core/domain/booking_event.dart';
import '../../../../core/domain/booking_status.dart';
import '../../../../core/domain/repositories/booking_repository.dart';
import '../../../../core/providers/booking_scope.dart';
import '../../../../core/theme/app_spacing.dart';
import '../widgets/booking_status_chip.dart';
import '../widgets/cancellation_reason_dialog.dart';

class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({
    super.key,
    required this.booking,
    this.repository,
  });

  final Booking booking;
  final BookingRepository? repository;

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  Future<List<BookingEvent>>? _eventsFuture;

  Booking get booking => widget.booking;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _eventsFuture ??= _fetchEvents();
  }

  Future<List<BookingEvent>> _fetchEvents() {
    final bookingProvider = BookingScope.maybeOf(context);
    if (bookingProvider != null) {
      return bookingProvider.getBookingEvents(booking.id);
    }
    final repository = widget.repository;
    if (repository != null) {
      return repository.getBookingEvents(booking.id);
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

  Future<void> _showCancellationDialog(BuildContext context) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => const CancellationReasonDialog(
        title: 'Request cancellation',
        fieldLabel: 'Cancellation reason',
        hintText: 'Tell us why you want to cancel',
      ),
    );

    if (reason == null || !context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm cancellation'),
        content: Text(
          'Cancellation reason: $reason\n\n'
          'This is a prototype. No booking changes will be saved.',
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

    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prototype only: cancellation was not saved.'),
        ),
      );
    }
  }

  Future<void> _showRescheduleDialog(BuildContext context) async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: booking.startAt.toLocal().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );

    if (selectedDate == null || !context.mounted) return;

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(booking.startAt.toLocal()),
    );

    if (selectedTime == null || !context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm rescheduling'),
        content: Text(
          'Proposed date: ${_formatDate(context, selectedDate)}\n'
          'Proposed time: ${selectedTime.format(context)}\n\n'
          'This is a prototype. No booking changes will be saved.',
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

    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prototype only: rescheduling was not saved.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canManage = booking.status == BookingStatus.upcoming;
    final tutorDisplayName = booking.tutorNameSnapshot.trim().isEmpty
        ? 'Unknown user'
        : booking.tutorNameSnapshot.trim();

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
                          booking.subject,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      BookingStatusChip(status: booking.status),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _detailRow('Tutor', tutorDisplayName),
                  _detailRow('Date', _formatDate(context, booking.startAt)),
                  _detailRow(
                    'Time',
                    '${_formatTime(context, booking.startAt)} - '
                        '${_formatTime(context, booking.endAt)}',
                  ),
                  _detailRow('Duration', '${booking.sessionMinutes} minutes'),
                  _detailRow(
                    'Hourly rate',
                    '${booking.currencySnapshot} '
                        '${booking.hourlyRateSnapshot}',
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

              return Card(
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
              );
            },
          ),
          if (canManage) ...[
            const SizedBox(height: AppSpacing.lg),
            Text('Manage Booking', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => _showRescheduleDialog(context),
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Reschedule session'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => _showCancellationDialog(context),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Request cancellation'),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Prototype actions only. Changes are not saved.',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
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
