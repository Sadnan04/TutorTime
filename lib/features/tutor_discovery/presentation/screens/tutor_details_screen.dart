import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/tutor.dart';

class TutorDetailsScreen extends StatelessWidget {
  const TutorDetailsScreen({super.key, required this.tutor});

  final Tutor tutor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Tutor details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: colors.secondaryContainer,
                    child: Text(
                      tutor.name
                          .trim()
                          .split(RegExp(r'\s+'))
                          .map((part) => part[0])
                          .take(2)
                          .join()
                          .toUpperCase(),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(tutor.name, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${tutor.sessionMinutes}-minute sessions',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Subjects', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: tutor.subjects
                  .map(
                    (subject) => Chip(
                      label: Text(subject),
                      backgroundColor: colors.secondaryContainer,
                      side: BorderSide.none,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('About the tutor', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(tutor.biography, style: theme.textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.lg),
            Text('Session information', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Session duration', style: theme.textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.xxs),
                  Text('${tutor.sessionMinutes} minutes'),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Hourly note (informational only)',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(tutor.hourlyNote),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'This note is for general information only. It is not a rate or payment feature.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Continue to booking',
              isExpanded: true,
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Booking is not available in this prototype yet.',
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}
