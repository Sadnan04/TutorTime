import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/tutor.dart';

class TutorCard extends StatelessWidget {
  const TutorCard({super.key, required this.tutor, required this.onTap});

  final Tutor tutor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: colorScheme.secondaryContainer,
                child: Text(
                  tutor.initials,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tutor.name, style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${tutor.sessionMinutes}-minute sessions',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (!tutor.hasAvailableSlots) ...[
                Chip(
                  label: const Text('No slots'),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  side: BorderSide.none,
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: tutor.subjects.map((subject) {
              return Chip(
                label: Text(subject),
                visualDensity: VisualDensity.compact,
                backgroundColor: colorScheme.secondaryContainer,
                side: BorderSide.none,
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(tutor.biographyPreview, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          Text('Hourly note', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            tutor.hourlyNote.isEmpty ? 'No note added.' : tutor.hourlyNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
