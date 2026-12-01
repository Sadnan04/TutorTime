import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_section_header.dart';
import '../../../tutor_discovery/domain/tutor.dart';
import '../../domain/booking_slot.dart';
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
  bool _showConfirmation = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Review session')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_showConfirmation) ...[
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
                        'Prototype confirmation complete',
                        style: theme.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const Text(
                        'This was only a demonstration. No booking was '
                        'created, reserved, or saved.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ] else ...[
                const AppSectionHeader(
                  title: 'Check your session details',
                  subtitle: 'Review everything before continuing.',
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              BookingSummaryCard(
                tutor: widget.tutor,
                slot: widget.slot,
                note: widget.note,
              ),
              const SizedBox(height: AppSpacing.lg),
              if (!_showConfirmation) ...[
                AppButton(
                  label: 'Confirm prototype selection',
                  isExpanded: true,
                  onPressed: () {
                    setState(() => _showConfirmation = true);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppButton(
                label: _showConfirmation
                    ? 'Back to session selection'
                    : 'Change date or time',
                variant: AppButtonVariant.secondary,
                isExpanded: true,
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Prototype only. This screen does not create or persist a booking.',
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
