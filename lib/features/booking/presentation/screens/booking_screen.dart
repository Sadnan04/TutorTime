import 'package:flutter/material.dart';

import '../../../../core/providers/slot_scope.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_section_header.dart';
import '../../../tutor_discovery/domain/tutor.dart';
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
  bool _requestedSlots = false;

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    _dates = List.generate(14, (index) => today.add(Duration(days: index)));
    _selectedDate = today;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_requestedSlots) {
      _requestedSlots = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadSlots();
        }
      });
    }
  }

  Future<void> _loadSlots() async {
    await SlotScope.of(context)
        .generateSlots(tutorId: widget.tutor.id, now: DateTime.now(), days: 14);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  List<BookingSlot> get _slots {
    final now = DateTime.now().toUtc();
    return SlotScope.maybeOf(context)?.slots
            .where(
              (slot) =>
                  DateUtils.isSameDay(slot.startsAt.toLocal(), _selectedDate) &&
                  !slot.startsAt.toUtc().isBefore(
                    now.add(const Duration(hours: 1)),
                  ),
            )
            .map((slot) => BookingSlot(id: slot.id, startsAt: slot.startsAt))
            .toList() ??
        const [];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final slotProvider = SlotScope.of(context);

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
                      child: Text(widget.tutor.initials),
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
                      selected: DateUtils.isSameDay(date, _selectedDate),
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
                title: 'Available times',
                subtitle: 'Choose an available time for your session.',
              ),
              const SizedBox(height: AppSpacing.md),
              if (slotProvider.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (slotProvider.errorMessage != null)
                AppCard(
                  child: Column(
                    children: [
                      Text(slotProvider.errorMessage!),
                      TextButton(
                        onPressed: _loadSlots,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                )
              else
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
                    const _InfoRow(
                      label: 'Price',
                      value: 'Saved from tutor profile',
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Payment is not handled in this local prototype.',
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
