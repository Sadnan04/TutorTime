import 'package:flutter/material.dart';

import '../../../../core/domain/booking.dart';
import '../../../../core/domain/booking_event.dart';
import '../../../../core/domain/booking_status.dart';
import '../../../../core/domain/repositories/booking_repository.dart';
import '../../../../core/providers/booking_provider.dart';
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
  late Booking _booking;
  late Future<List<BookingEvent>> _eventsFuture;
  BookingProvider? _bookingProvider;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = BookingScope.maybeOf(context);
    if (!_initialized || !identical(provider, _bookingProvider)) {
      _bookingProvider = provider;
      _initialized = true;
      _loadEvents();
    }
  }

  void _loadEvents() {
    final provider = _bookingProvider;
    if (provider != null) {
      _eventsFuture = provider.getBookingEvents(_booking.id);
    } else if (widget.repository != null) {
      _eventsFuture = widget.repository!.getBookingEvents(_booking.id);
    } else {
      _eventsFuture = Future.value(const <BookingEvent>[]);
    }
  }

  String _formatDate(BuildContext context, DateTime date) {
    return MaterialLocalizations.of(context).formatMediumDate(date.toLocal());
  }

  String _formatTime(BuildContext context, DateTime date) {
    return MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(date.toLocal()));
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

    final provider = BookingScope.maybeOf(context);
    final isPrototypeOnly = provider == null;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm cancellation'),
        content: Text(
          isPrototypeOnly
              ? 'Cancellation reason: $reason\n\n'
                    'This is a prototype. No booking changes will be saved.'
              : 'Cancellation reason: $reason',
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

    if (provider == null) {
      _showSnackBar('Prototype only: cancellation was not saved.');
      return;
    }

    try {
      await provider.cancelByStudent(
        bookingId: _booking.id,
        studentId: _booking.studentId,
        reason: reason,
      );
      final updated = await provider.getBookingById(_booking.id);
      if (!mounted) return;
      setState(() {
        _booking =
            updated ?? _booking.copyWith(status: BookingStatus.cancelled);
        _loadEvents();
      });
      _showSnackBar('Booking cancelled.');
    } catch (error) {
      _showSnackBar(
        provider.errorMessage ??
            error.toString().replaceFirst('Bad state: ', ''),
        isError: true,
      );
    }
  }

  Future<void> _showRescheduleDialog(BuildContext context) async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _booking.startAt.toLocal().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );

    if (selectedDate == null || !context.mounted) return;

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_booking.startAt.toLocal()),
    );

    if (selectedTime == null || !context.mounted) return;

    final provider = BookingScope.maybeOf(context);
    final isPrototypeOnly = provider == null;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm rescheduling'),
        content: Text(
          isPrototypeOnly
              ? 'Proposed date: ${_formatDate(context, selectedDate)}\n'
                    'Proposed time: ${selectedTime.format(context)}\n\n'
                    'This is a prototype. No booking changes will be saved.'
              : 'Proposed date: ${_formatDate(context, selectedDate)}\n'
                    'Proposed time: ${selectedTime.format(context)}',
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

    if (provider == null) {
      _showSnackBar('Prototype only: rescheduling was not saved.');
      return;
    }

    final replacementStart = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );

    try {
      final replacement = await provider.reschedule(
        bookingId: _booking.id,
        studentId: _booking.studentId,
        replacementStartAt: replacementStart,
      );
      if (!mounted) return;
      if (replacement != null) {
        setState(() {
          _booking = replacement;
          _loadEvents();
        });
      }
      _showSnackBar('Booking rescheduled.');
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
    final provider = BookingScope.maybeOf(context);
    final canManage = _booking.status == BookingStatus.upcoming;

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
                  _detailRow('Tutor', _booking.tutorNameSnapshot),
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
                  if (_booking.note != null && _booking.note!.isNotEmpty)
                    _detailRow('Session note', _booking.note!),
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
                return const Text('Could not load booking history.');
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
              onPressed: provider?.isLoading == true
                  ? null
                  : () => _showRescheduleDialog(context),
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Reschedule session'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: provider?.isLoading == true
                  ? null
                  : () => _showCancellationDialog(context),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Request cancellation'),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
            ),
            if (provider == null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Prototype actions only. Changes are not saved.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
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
