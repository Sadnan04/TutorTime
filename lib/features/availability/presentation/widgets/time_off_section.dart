import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';

class TimeOffEntry {
  const TimeOffEntry({
    this.id,
    required this.startDate,
    required this.endDate,
    this.reason = '',
  });

  final String? id;
  final DateTime startDate;
  final DateTime endDate;
  final String reason;
}

class TimeOffSection extends StatefulWidget {
  const TimeOffSection({
    super.key,
    required this.initialEntries,
    required this.onChanged,
  });

  final List<TimeOffEntry> initialEntries;
  final ValueChanged<List<TimeOffEntry>> onChanged;

  @override
  State<TimeOffSection> createState() => _TimeOffSectionState();
}

class _TimeOffSectionState extends State<TimeOffSection> {
  late List<TimeOffEntry> _entries;

  @override
  void initState() {
    super.initState();
    _entries = List<TimeOffEntry>.of(widget.initialEntries);
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> _editEntry({int? index}) async {
    final existing = index == null ? null : _entries[index];
    final today = DateUtils.dateOnly(DateTime.now());

    final initialStart = existing?.startDate ?? today;

    final start = await showDatePicker(
      context: context,
      initialDate: initialStart.isBefore(today) ? today : initialStart,
      firstDate: today,
      lastDate: DateTime(today.year + 5),
      helpText: 'Select first day off',
    );

    if (!mounted || start == null) return;

    final initialEnd = existing?.endDate ?? start;

    final end = await showDatePicker(
      context: context,
      initialDate: initialEnd.isBefore(start) ? start : initialEnd,
      firstDate: start,
      lastDate: DateTime(today.year + 5),
      helpText: 'Select last day off',
    );

    if (!mounted || end == null) return;

    final reasonController = TextEditingController(
      text: existing?.reason ?? '',
    );

    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(index == null ? 'Add time off' : 'Edit time off'),
          content: TextField(
            controller: reasonController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Reason (optional)',
              hintText: 'e.g. Personal leave',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, reasonController.text.trim()),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    reasonController.dispose();

    if (!mounted || reason == null) return;

    final entry = TimeOffEntry(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      startDate: DateUtils.dateOnly(start),
      endDate: DateUtils.dateOnly(end),
      reason: reason,
    );

    setState(() {
      if (index == null) {
        _entries.add(entry);
      } else {
        _entries[index] = entry;
      }

      _entries.sort((a, b) => a.startDate.compareTo(b.startDate));
    });

    widget.onChanged(List<TimeOffEntry>.of(_entries));
  }

  void _removeEntry(int index) {
    setState(() {
      _entries.removeAt(index);
    });

    widget.onChanged(List<TimeOffEntry>.of(_entries));

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Time off removed.')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _editEntry,
            icon: const Icon(Icons.add),
            label: const Text('Add time off'),
          ),
        ),
        if (_entries.isEmpty)
          AppCard(
            child: Text(
              'No planned time off.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          for (var i = 0; i < _entries.length; i++) ...[
            AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.event_busy_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatDate(_entries[i].startDate) ==
                                  _formatDate(_entries[i].endDate)
                              ? _formatDate(_entries[i].startDate)
                              : '${_formatDate(_entries[i].startDate)}'
                                    ' \u2013 '
                                    '${_formatDate(_entries[i].endDate)}',
                          style: theme.textTheme.titleSmall,
                        ),
                        if (_entries[i].reason.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            _entries[i].reason,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit time off',
                    onPressed: () => _editEntry(index: i),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Remove time off',
                    onPressed: () => _removeEntry(i),
                    icon: Icon(
                      Icons.delete_outline,
                      color: theme.colorScheme.error,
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
