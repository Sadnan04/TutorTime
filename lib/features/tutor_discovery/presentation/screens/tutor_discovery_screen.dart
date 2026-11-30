import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../data/mock_tutors.dart';
import '../../domain/tutor.dart';
import '../widgets/tutor_card.dart';
import 'tutor_details_screen.dart';

class TutorDiscoveryScreen extends StatefulWidget {
  const TutorDiscoveryScreen({super.key});

  @override
  State<TutorDiscoveryScreen> createState() => _TutorDiscoveryScreenState();
}

class _TutorDiscoveryScreenState extends State<TutorDiscoveryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedSubject;

  List<String> get _subjects {
    final subjects = mockTutors
        .expand((tutor) => tutor.subjects)
        .toSet()
        .toList();
    subjects.sort();
    return subjects;
  }

  List<Tutor> get _filteredTutors {
    final query = _searchQuery.trim().toLowerCase();
    return mockTutors.where((tutor) {
      final matchesSearch =
          query.isEmpty ||
          tutor.name.toLowerCase().contains(query) ||
          tutor.subjects.any(
            (subject) => subject.toLowerCase().contains(query),
          );
      final matchesSubject =
          _selectedSubject == null || tutor.subjects.contains(_selectedSubject);
      return matchesSearch && matchesSubject;
    }).toList();
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
      _selectedSubject = null;
      _searchController.clear();
    });
  }

  void _openDetails(Tutor tutor) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TutorDetailsScreen(tutor: tutor)),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tutors = _filteredTutors;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Discover tutors', style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Find a tutor who matches your learning goals.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Search tutors',
            controller: _searchController,
            hintText: 'Search by name or subject',
            prefixIcon: const Icon(Icons.search_rounded),
            onChanged: (value) {
              setState(() => _searchQuery = value);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            initialValue: _selectedSubject,
            decoration: const InputDecoration(
              labelText: 'Filter by subject',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text('All subjects'),
              ),
              ..._subjects.map(
                (subject) => DropdownMenuItem<String>(
                  value: subject,
                  child: Text(subject),
                ),
              ),
            ],
            onChanged: (value) {
              setState(() => _selectedSubject = value);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          if ((_searchQuery.isNotEmpty || _selectedSubject != null) &&
              tutors.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _clearFilters,
                icon: const Icon(Icons.clear_rounded),
                label: const Text('Clear filters'),
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: tutors.isEmpty
                ? AppEmptyState(
                    title: 'No tutors found',
                    message:
                        'Try another name or subject, or clear your filters.',
                    icon: Icons.search_off_rounded,
                    actionLabel: 'Clear filters',
                    onAction: _clearFilters,
                  )
                : ListView.separated(
                    itemCount: tutors.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      final tutor = tutors[index];
                      return TutorCard(
                        tutor: tutor,
                        onTap: () => _openDetails(tutor),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
