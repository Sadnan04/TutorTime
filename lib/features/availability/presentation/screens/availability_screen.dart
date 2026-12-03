import 'package:flutter/material.dart';

import '../../../../core/domain/availability_interval.dart' as core;
import '../../../../core/domain/booking.dart';
import '../../../../core/domain/time_off.dart';
import '../../../../core/domain/user_role.dart';
import '../../../../core/domain/weekly_availability.dart';
import '../../../../core/providers/auth_scope.dart';
import '../../../../core/providers/availability_provider.dart';
import '../../../../core/providers/availability_scope.dart';
import '../../../../core/providers/booking_scope.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_section_header.dart';
import '../../../booking_management/presentation/widgets/cancellation_reason_dialog.dart';
import '../../domain/availability_interval.dart' as editor;
import '../widgets/time_off_section.dart';
import '../widgets/weekly_availability_section.dart';

class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key});

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _supportedTimeZones = [
    'Asia/Dhaka',
    'UTC',
    'Asia/Kolkata',
    'Asia/Singapore',
    'Europe/London',
    'America/New_York',
    'America/Los_Angeles',
    'Australia/Sydney',
  ];

  int _editorRevision = 0;
  String? _requestedTutorId;
  String _savedTimeZoneId = 'Asia/Dhaka';
  String _timeZoneId = 'Asia/Dhaka';
  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;
  String? _saveError;

  AvailabilityProvider? _availabilityProvider;

  Map<String, List<editor.AvailabilityInterval>> _savedAvailability = {};
  Map<String, List<editor.AvailabilityInterval>> _workingAvailability = {};
  List<TimeOffEntry> _savedTimeOff = [];
  List<TimeOffEntry> _workingTimeOff = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final authProvider = AuthScope.maybeOf(context);
    final user = authProvider?.currentUser;
    final tutorId = user?.role == UserRole.tutor ? user!.id : null;

    _availabilityProvider = AvailabilityScope.maybeOf(context);

    if (tutorId != _requestedTutorId) {
      _requestedTutorId = tutorId;
      _loadError = null;

      if (tutorId == null) {
        _isLoading = false;
        _savedAvailability = _emptyAvailability();
        _workingAvailability = _copyAvailability(_savedAvailability);
        _savedTimeOff = [];
        _workingTimeOff = [];
      } else {
        _isLoading = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _requestedTutorId == tutorId) {
            _loadAvailability(tutorId);
          }
        });
      }
    }
  }

  Map<String, List<editor.AvailabilityInterval>> _emptyAvailability() {
    return {for (final day in _weekdays) day: <editor.AvailabilityInterval>[]};
  }

  Map<String, List<editor.AvailabilityInterval>> _copyAvailability(
    Map<String, List<editor.AvailabilityInterval>> source,
  ) {
    return {
      for (final entry in source.entries)
        entry.key: List<editor.AvailabilityInterval>.of(entry.value),
    };
  }

  Future<void> _loadAvailability(String tutorId) async {
    final provider = _availabilityProvider;

    if (provider == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = 'Availability service is unavailable.';
        });
      }
      return;
    }

    await provider.loadAvailability(tutorId);

    if (!mounted || _requestedTutorId != tutorId) return;

    setState(() {
      _isLoading = false;
      _loadError = provider.errorMessage;

      if (_loadError == null) {
        _syncEditorsFromProvider(provider);
      }
    });
  }

  void _syncEditorsFromProvider(AvailabilityProvider provider) {
    final availability = _emptyAvailability();

    for (final record in provider.weeklyAvailability) {
      if (record.dayOfWeek < 1 || record.dayOfWeek > 7) continue;

      availability[_weekdays[record.dayOfWeek - 1]] = record.intervals
          .map(
            (interval) => editor.AvailabilityInterval(
              startMinutes: interval.startMinute,
              endMinutes: interval.endMinute,
            ),
          )
          .toList();
    }

    if (provider.weeklyAvailability.isNotEmpty) {
      _savedTimeZoneId = provider.weeklyAvailability.first.timeZoneId;
      _timeZoneId = _savedTimeZoneId;
    }

    final timeOff = provider.timeOffs.map((record) {
      final exclusiveEnd = DateTime(
        record.endAt.year,
        record.endAt.month,
        record.endAt.day,
      );

      return TimeOffEntry(
        id: record.id,
        startDate: DateTime(
          record.startAt.year,
          record.startAt.month,
          record.startAt.day,
        ),
        endDate: exclusiveEnd.subtract(const Duration(days: 1)),
        reason: record.reason ?? '',
      );
    }).toList();

    timeOff.sort((a, b) => a.startDate.compareTo(b.startDate));

    _savedAvailability = _copyAvailability(availability);
    _workingAvailability = _copyAvailability(availability);
    _savedTimeOff = List<TimeOffEntry>.of(timeOff);
    _workingTimeOff = List<TimeOffEntry>.of(timeOff);
    _editorRevision++;
  }

  DateTime _utcDate(DateTime date) {
    return DateTime.utc(date.year, date.month, date.day);
  }

  List<TimeOff> _buildCandidateTimeOffs(String tutorId) {
    return _workingTimeOff.map((entry) {
      final startAt = _utcDate(entry.startDate);
      final endAt = _utcDate(entry.endDate.add(const Duration(days: 1)));

      return TimeOff(
        id: entry.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        tutorId: tutorId,
        startAt: startAt,
        endAt: endAt,
        reason: entry.reason.trim().isEmpty ? null : entry.reason.trim(),
      );
    }).toList();
  }

  Future<void> _refreshConflicts() async {
    final tutorId = _requestedTutorId;
    final provider = _availabilityProvider;
    if (tutorId == null || provider == null) return;

    final conflicts = await provider.checkTimeOffConflicts(
      tutorId: tutorId,
      candidateTimeOffs: _buildCandidateTimeOffs(tutorId),
    );
    if (!mounted) return;
    if (conflicts.isEmpty && _saveError != null) {
      setState(() => _saveError = null);
    }
  }

  Future<void> _cancelConflictingBooking(Booking booking) async {
    final tutorId = _requestedTutorId;
    if (tutorId == null || _isSaving) return;

    final bookingProvider = BookingScope.maybeOf(context);
    if (bookingProvider == null) {
      _showMessage('Booking service is unavailable.');
      return;
    }

    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const CancellationReasonDialog(
        title: 'Cancel conflicting session',
        fieldLabel: 'Required cancellation reason',
      ),
    );

    if (reason == null || !mounted) return;

    try {
      await bookingProvider.cancelByTutor(
        bookingId: booking.id,
        tutorId: tutorId,
        reason: reason,
      );
      if (!mounted) return;
      await _refreshConflicts();
      if (!mounted) return;
      _showMessage('Conflicting booking cancelled.');
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        bookingProvider.errorMessage ??
            error.toString().replaceFirst('Bad state: ', ''),
      );
    }
  }

  Future<void> _saveChanges() async {
    final tutorId = _requestedTutorId;
    final provider = _availabilityProvider;

    if (tutorId == null || provider == null || _isSaving) return;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      final candidateTimeOffs = _buildCandidateTimeOffs(tutorId);
      final conflicts = await provider.checkTimeOffConflicts(
        tutorId: tutorId,
        candidateTimeOffs: candidateTimeOffs,
      );

      if (conflicts.isNotEmpty) {
        throw StateError(
          'Resolve ${conflicts.length} conflicting active booking(s) '
          'before saving time off.',
        );
      }

      for (var day = 0; day < _weekdays.length; day++) {
        final intervals = _workingAvailability[_weekdays[day]] ?? [];

        final record = WeeklyAvailability(
          tutorId: tutorId,
          dayOfWeek: day + 1,
          intervals: intervals
              .map(
                (interval) => core.AvailabilityInterval(
                  startMinute: interval.startMinutes,
                  endMinute: interval.endMinutes,
                ),
              )
              .toList(),
          timeZoneId: _timeZoneId,
        );

        final saved = await provider.saveWeeklyAvailability(record);

        if (!saved) {
          throw StateError(
            provider.errorMessage ?? 'Could not save weekly availability.',
          );
        }
      }

      final originalIds = _savedTimeOff
          .map((entry) => entry.id)
          .whereType<String>()
          .toSet();

      final workingIds = _workingTimeOff
          .map((entry) => entry.id)
          .whereType<String>()
          .toSet();

      for (final removedId in originalIds.difference(workingIds)) {
        final deleted = await provider.deleteTimeOff(
          timeOffId: removedId,
          tutorId: tutorId,
        );

        if (!deleted) {
          throw StateError(
            provider.errorMessage ?? 'Could not remove planned time off.',
          );
        }
      }

      for (final record in candidateTimeOffs) {
        final saved = await provider.saveTimeOff(record);

        if (!saved) {
          throw StateError(
            provider.errorMessage ?? 'Could not save planned time off.',
          );
        }
      }

      await provider.loadAvailability(tutorId);

      if (!mounted) return;

      if (provider.errorMessage != null) {
        throw StateError(provider.errorMessage!);
      }

      setState(() {
        _syncEditorsFromProvider(provider);
        _isSaving = false;
      });
      provider.clearConflicts();

      _showMessage('Availability saved locally.');
    } catch (error) {
      if (!mounted) return;

      final message = error
          .toString()
          .replaceFirst('Bad state: ', '')
          .replaceFirst('Invalid argument(s): ', '');
      setState(() {
        _isSaving = false;
        _saveError = message;
      });

      _showMessage(message);
    }
  }

  void _cancelChanges() {
    if (_isSaving) return;

    setState(() {
      _editorRevision++;
      _timeZoneId = _savedTimeZoneId;
      _saveError = null;
      _workingAvailability = _copyAvailability(_savedAvailability);
      _workingTimeOff = List<TimeOffEntry>.of(_savedTimeOff);
    });
    _availabilityProvider?.clearConflicts();

    _showMessage('Unsaved changes discarded.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _messageView(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }

  Widget _buildConflictsCard(BuildContext context, List<Booking> conflicts) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final localizations = MaterialLocalizations.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: colors.error),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Conflicting active bookings (${conflicts.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Cancel affected sessions before saving time off. Existing bookings are never removed automatically.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          for (final booking in conflicts) ...[
            Builder(
              builder: (context) {
                final localStart = booking.startAt.toLocal();
                final localEnd = booking.endAt.toLocal();
                final dateLabel = localizations.formatMediumDate(localStart);
                final startLabel = localizations.formatTimeOfDay(
                  TimeOfDay.fromDateTime(localStart),
                );
                final endLabel = localizations.formatTimeOfDay(
                  TimeOfDay.fromDateTime(localEnd),
                );

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              booking.subject,
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              '$dateLabel • $startLabel – $endLabel',
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              'Student: ${booking.studentId}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _isSaving
                            ? null
                            : () => _cancelConflictingBooking(booking),
                        child: const Text('Cancel booking'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final conflicts = _availabilityProvider?.conflictingBookings ?? const [];

    if (_requestedTutorId == null) {
      return _messageView(
        'Please sign in with a tutor account to manage availability.',
      );
    }

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Retry',
                onPressed: () => _loadAvailability(_requestedTutorId!),
              ),
            ],
          ),
        ),
      );
    }

    final timeZoneOptions = <String>[
      ..._supportedTimeZones,
      if (!_supportedTimeZones.contains(_timeZoneId)) _timeZoneId,
    ];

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
                title: 'Scheduling timezone',
                subtitle:
                    'Weekly teaching hours use your selected IANA timezone.',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                child: DropdownButtonFormField<String>(
                  initialValue: _timeZoneId,
                  decoration: const InputDecoration(
                    labelText: 'Timezone ID',
                    border: OutlineInputBorder(),
                  ),
                  items: timeZoneOptions
                      .map(
                        (zone) => DropdownMenuItem<String>(
                          value: zone,
                          child: Text(zone),
                        ),
                      )
                      .toList(),
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() => _timeZoneId = value);
                        },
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
                  _refreshConflicts();
                },
              ),
              if (conflicts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _buildConflictsCard(context, conflicts),
              ],
              const SizedBox(height: AppSpacing.xl),
              if (_saveError != null) ...[
                Text(
                  _saveError!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppButton(
                label: 'Save availability',
                icon: Icons.check_rounded,
                isExpanded: true,
                isLoading: _isSaving,
                onPressed: _isSaving ? null : _saveChanges,
              ),
              const SizedBox(height: AppSpacing.xs),
              AppButton(
                label: 'Cancel changes',
                variant: AppButtonVariant.secondary,
                isExpanded: true,
                onPressed: _isSaving ? null : _cancelChanges,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Changes are saved locally for this prototype.',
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
