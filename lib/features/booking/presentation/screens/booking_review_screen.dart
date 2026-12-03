import 'package:flutter/material.dart';

import '../../../../core/domain/booking.dart';
import '../../../../core/domain/user_role.dart';
import '../../../../core/providers/auth_scope.dart';
import '../../../../core/providers/booking_scope.dart';
import '../../../../core/providers/slot_scope.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_section_header.dart';
import '../../../tutor_discovery/domain/tutor.dart';
import '../../domain/booking_slot.dart';
import '../../domain/trusted_booking_gateway.dart';
import '../../slot_provider.dart';
import '../widgets/booking_summary_card.dart';

class BookingReviewScreen extends StatefulWidget {
  const BookingReviewScreen({
    super.key,
    required this.tutor,
    required this.slot,
    required this.note,
  });

  final Tutor tutor;
  final BookingSlot slot;
  final String note;

  @override
  State<BookingReviewScreen> createState() => _BookingReviewScreenState();
}

class _BookingReviewScreenState extends State<BookingReviewScreen> {
  bool _isSaving = false;
  String? _errorMessage;
  Booking? _createdBooking;

  Future<void> _handleConflictRefresh(
    SlotProvider? slotProvider,
    String message,
  ) async {
    if (message == 'Just booked, pick another' && slotProvider != null) {
      await slotProvider.generateSlots(
        tutorId: widget.tutor.id,
        now: DateTime.now(),
      );
    }
  }

  Future<void> _confirmBooking() async {
    final user = AuthScope.of(context).currentUser;

    if (user == null || user.role != UserRole.student) {
      setState(() {
        _errorMessage = 'Please sign in with a student account to book.';
      });
      return;
    }

    final bookingProvider = BookingScope.of(context);
    final slotProvider = SlotScope.maybeOf(context);

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final booking = await bookingProvider.createBooking(
        studentId: user.id,
        tutorId: widget.tutor.id,
        startAt: widget.slot.startsAt,
        note: widget.note,
      );

      if (!mounted) return;

      if (booking == null) {
        final message =
            bookingProvider.errorMessage ?? 'The booking could not be saved.';
        setState(() {
          _errorMessage = message;
        });
        await _handleConflictRefresh(slotProvider, message);
        return;
      }

      setState(() => _createdBooking = booking);
    } catch (error) {
      if (!mounted) return;
      final message = error is BookingConflictException
          ? error.message
          : error.toString().replaceFirst('Bad state: ', '');
      setState(() {
        _errorMessage = message;
      });
      await _handleConflictRefresh(slotProvider, message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final booking = _createdBooking;

    return Scaffold(
      appBar: AppBar(title: const Text('Review session')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (booking != null) ...[
                AppCard(
                  child: Column(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 56,
                        color: colors.primary,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Booking confirmed',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const Text(
                        'Your booking has been saved locally.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SelectableText(
                        'Booking ID: ${booking.id}',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ] else ...[
                const AppSectionHeader(
                  title: 'Check your session details',
                  subtitle: 'Review everything before confirming.',
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              BookingSummaryCard(
                tutor: widget.tutor,
                slot: widget.slot,
                note: widget.note,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: colors.error),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: colors.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              if (booking == null)
                AppButton(
                  label: _isSaving ? 'Saving booking...' : 'Confirm booking',
                  isExpanded: true,
                  onPressed: _isSaving ? null : _confirmBooking,
                )
              else
                AppButton(
                  label: 'Done',
                  isExpanded: true,
                  onPressed: () =>
                      Navigator.of(context).popUntil((route) => route.isFirst),
                ),
              const SizedBox(height: AppSpacing.sm),
              if (booking == null)
                AppButton(
                  label: 'Change date or time',
                  variant: AppButtonVariant.secondary,
                  isExpanded: true,
                  onPressed: _isSaving
                      ? null
                      : () => Navigator.of(context).pop(),
                ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Local prototype only. This booking is not synchronized '
                'between devices and no payment is processed.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
