import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_section_header.dart';
import '../../domain/availability_interval.dart';
import '../widgets/time_off_section.dart';
import '../widgets/weekly_availability_section.dart';

class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key});

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  int _editorRevision = 0;
  late Map<String, List<AvailabilityInterval>> _savedAvailability;
  late Map<String, List<AvailabilityInterval>> _workingAvailability;

  late List<TimeOffEntry> _savedTimeOff;
  late List<TimeOffEntry> _workingTimeOff;

  @override
  void initState() {
    super.initState();

    _savedAvailability = {
      'Monday': [
        const AvailabilityInterval(startMinutes: 9 * 60, endMinutes: 12 * 60),
        const AvailabilityInterval(startMinutes: 14 * 60, endMinutes: 17 * 60),
      ],
      'Tuesday': [
        const AvailabilityInterval(startMinutes: 10 * 60, endMinutes: 13 * 60),
      ],
      'Wednesday': [],
      'Thursday': [
        const AvailabilityInterval(startMinutes: 9 * 60, endMinutes: 12 * 60),
      ],
      'Friday': [
        const AvailabilityInterval(startMinutes: 14 * 60, endMinutes: 18 * 60),
      ],
      'Saturday': [],
      'Sunday': [],
    };

    _workingAvailability = _copyAvailability(_savedAvailability);

    _savedTimeOff = [
      TimeOffEntry(
        startDate: DateUtils.dateOnly(
          DateTime.now().add(const Duration(days: 14)),
        ),
        endDate: DateUtils.dateOnly(
          DateTime.now().add(const Duration(days: 15)),
        ),
        reason: 'Personal leave',
      ),
    ];

    _workingTimeOff = List<TimeOffEntry>.of(_savedTimeOff);
  }

  Map<String, List<AvailabilityInterval>> _copyAvailability(
    Map<String, List<AvailabilityInterval>> source,
  ) {
    return {
      for (final entry in source.entries)
        entry.key: List<AvailabilityInterval>.of(entry.value),
    };
  }

  void _saveChanges() {
    setState(() {
      _savedAvailability = _copyAvailability(_workingAvailability);
      _savedTimeOff = List<TimeOffEntry>.of(_workingTimeOff);
      _workingAvailability = _copyAvailability(_savedAvailability);
      _workingTimeOff = List<TimeOffEntry>.of(_savedTimeOff);
    });

    _showMessage(
      'Availability updated for this session only. Changes are not stored permanently.',
    );
  }

  void _cancelChanges() {
    setState(() {
      _editorRevision++;
      _workingAvailability = _copyAvailability(_savedAvailability);
      _workingTimeOff = List<TimeOffEntry>.of(_savedTimeOff);
    });

    _showMessage('Unsaved changes discarded.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      primary: true,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Set your regular teaching hours and planned days off.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const AppSectionHeader(
                title: 'Weekly availability',
                subtitle: 'Add one or more teaching intervals for each day.',
              ),
              const SizedBox(height: AppSpacing.md),
              WeeklyAvailabilitySection(
                key: ValueKey('weekly-availability-$_editorRevision'),
                initialAvailability: _workingAvailability,
                onChanged: (availability) {
                  _workingAvailability = _copyAvailability(availability);
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              const AppSectionHeader(
                title: 'Planned time off',
                subtitle: 'Mark dates when you are unavailable to teach.',
              ),
              const SizedBox(height: AppSpacing.md),
              TimeOffSection(
                key: ValueKey('time-off-$_editorRevision'),
                initialEntries: _workingTimeOff,
                onChanged: (entries) {
                  _workingTimeOff = List<TimeOffEntry>.of(entries);
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Save availability',
                icon: Icons.check_rounded,
                isExpanded: true,
                onPressed: _saveChanges,
              ),
              const SizedBox(height: AppSpacing.xs),
              AppButton(
                label: 'Cancel changes',
                variant: AppButtonVariant.secondary,
                isExpanded: true,
                onPressed: _cancelChanges,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Prototype only: changes remain in this screen session and are not saved to a database.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
