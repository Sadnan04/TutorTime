import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/availability_interval.dart';

class WeeklyAvailabilitySection extends StatefulWidget {
  const WeeklyAvailabilitySection({
    super.key,
    required this.initialAvailability,
    required this.onChanged,
  });

  final Map<String, List<AvailabilityInterval>> initialAvailability;
  final ValueChanged<Map<String, List<AvailabilityInterval>>> onChanged;

  @override
  State<WeeklyAvailabilitySection> createState() =>
      _WeeklyAvailabilitySectionState();
}

class _WeeklyAvailabilitySectionState extends State<WeeklyAvailabilitySection> {
  static const List<String> _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  late Map<String, List<AvailabilityInterval>> _availability;

  @override
  void initState() {
    super.initState();
    _availability = _copyAvailability(widget.initialAvailability);
  }

  Map<String, List<AvailabilityInterval>> _copyAvailability(
    Map<String, List<AvailabilityInterval>> source,
  ) {
    return {
      for (final day in _days)
        day: List<AvailabilityInterval>.of(source[day] ?? []),
    };
  }

  void _notifyChanged() {
    widget.onChanged(_copyAvailability(_availability));
  }

  String _formatTime(int minutes) {
    final time = TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
    return time.format(context);
  }

  Future<void> _editInterval(String day, {int? intervalIndex}) async {
    final existing = intervalIndex == null
        ? null
        : _availability[day]![intervalIndex];

    final initialStart = existing == null
        ? const TimeOfDay(hour: 9, minute: 0)
        : TimeOfDay(
            hour: existing.startMinutes ~/ 60,
            minute: existing.startMinutes % 60,
          );

    final start = await showTimePicker(
      context: context,
      initialTime: initialStart,
      helpText: 'Select start time',
    );

    if (!mounted || start == null) return;

    final initialEnd = existing == null
        ? const TimeOfDay(hour: 10, minute: 0)
        : TimeOfDay(
            hour: existing.endMinutes ~/ 60,
            minute: existing.endMinutes % 60,
          );

    final end = await showTimePicker(
      context: context,
      initialTime: initialEnd,
      helpText: 'Select end time',
    );

    if (!mounted || end == null) return;

    final newInterval = AvailabilityInterval(
      startMinutes: start.hour * 60 + start.minute,
      endMinutes: end.hour * 60 + end.minute,
    );

    if (!newInterval.isValid) {
      _showMessage('End time must be later than start time.');
      return;
    }

    final intervals = List<AvailabilityInterval>.of(_availability[day] ?? []);

    for (var i = 0; i < intervals.length; i++) {
      if (i == intervalIndex) continue;

      if (newInterval.overlaps(intervals[i])) {
        _showMessage('This interval overlaps another interval on $day.');
        return;
      }
    }

    setState(() {
      if (intervalIndex == null) {
        intervals.add(newInterval);
      } else {
        intervals[intervalIndex] = newInterval;
      }

      intervals.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
      _availability[day] = intervals;
    });

    _notifyChanged();
  }

  void _removeInterval(String day, int index) {
    setState(() {
      _availability[day]!.removeAt(index);
    });

    _notifyChanged();
    _showMessage('Availability interval removed.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final day in _days) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(day, style: theme.textTheme.titleMedium),
                    ),
                    TextButton.icon(
                      onPressed: () => _editInterval(day),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add time'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                if (_availability[day]!.isEmpty)
                  Text(
                    'No teaching hours added.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  for (var i = 0; i < _availability[day]!.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_rounded, size: 18),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              '${_formatTime(_availability[day]![i].startMinutes)}'
                              ' – '
                              '${_formatTime(_availability[day]![i].endMinutes)}',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit interval',
                            onPressed: () =>
                                _editInterval(day, intervalIndex: i),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Remove interval',
                            onPressed: () => _removeInterval(day, i),
                            icon: Icon(
                              Icons.delete_outline,
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
