import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_section_header.dart';
import '../../../tutor_discovery/domain/tutor.dart';
import '../../data/mock_booking_slots.dart';
import '../../domain/booking_slot.dart';
import '../widgets/booking_slots_panel.dart';
import 'booking_review_screen.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.tutor});

  final Tutor tutor;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  late final List<DateTime> _dates;
  late DateTime _selectedDate;
  BookingSlot? _selectedSlot;
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    _dates = List.generate(14, (index) => today.add(Duration(days: index)));
    _selectedDate = today;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  List<BookingSlot> get _slots {
    final now = DateTime.now();
    return getMockBookingSlots(_selectedDate)
        .where((slot) => slot.startsAt.isAfter(now))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Select a session')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: colors.secondaryContainer,
                      child: Text(
                        widget.tutor.name
                            .trim()
                            .split(RegExp(r'\s+'))
                            .map((part) => part[0])
                            .take(2)
                            .join()
                            .toUpperCase(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.tutor.name,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(widget.tutor.subjects.join(' • ')),
                          Text(
                            '${widget.tutor.sessionMinutes}-minute session',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const AppSectionHeader(
                title: 'Choose a date',
                subtitle: 'Select a date within the next 14 days.',
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 88,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _dates.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final date = _dates[index];
                    final selected = DateUtils.isSameDay(date, _selectedDate);

                    return ChoiceChip(
                      label: SizedBox(
                        width: 54,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              const [
                                'Mon',
                                'Tue',
                                'Wed',
                                'Thu',
                                'Fri',
                                'Sat',
                                'Sun',
                              ][date.weekday - 1],
                            ),
                            Text(
                              '${date.day}',
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              MaterialLocalizations.of(context)
                                  .formatMonthYear(date)
                                  .split(' ')
                                  .first,
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      selected: selected,
                      onSelected: (_) {
                        setState(() {
                          _selectedDate = date;
                          _selectedSlot = null;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const AppSectionHeader(
                title: 'Available sample times',
                subtitle: 'Choose one time for your session.',
              ),
              const SizedBox(height: AppSpacing.md),
              BookingSlotsPanel(
                slots: _slots,
                selectedSlotId: _selectedSlot?.id,
                onSlotSelected: (slot) {
                  setState(() => _selectedSlot = slot);
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Session information',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _InfoRow(
                      label: 'Duration',
                      value: '${widget.tutor.sessionMinutes} minutes',
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const _InfoRow(label: 'Price', value: 'Not specified'),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'No payment or pricing is handled in this prototype.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const AppSectionHeader(
                title: 'Session note',
                subtitle: 'Optional: tell the tutor what you want to learn.',
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _noteController,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'Example: I would like help with algebra...',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Review session',
                isExpanded: true,
                onPressed: _selectedSlot == null
                    ? null
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => BookingReviewScreen(
                              tutor: widget.tutor,
                              slot: _selectedSlot!,
                              note: _noteController.text.trim(),
                            ),
                          ),
                        );
                      },
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Sample availability only. No session is reserved or saved.',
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}
