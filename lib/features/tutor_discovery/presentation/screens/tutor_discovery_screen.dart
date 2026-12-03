import 'package:flutter/material.dart';

import '../../../../core/providers/tutor_discovery_scope.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_text_field.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        TutorDiscoveryScope.of(context).loadTutors();
      }
    });
  }

  List<Tutor> _toUiTutors() {
    final provider = TutorDiscoveryScope.of(context);
    return provider.tutors.map((item) {
      return Tutor(
        id: item.userId,
        name: item.name,
        subjects: item.subjects,
        biography: item.biography,
        sessionMinutes: item.sessionMinutes,
        hourlyNote:
            '${item.currency} ${item.hourlyRate.toStringAsFixed(0)}/hour',
        hasAvailableSlots: item.hasAvailableSlots,
      );
    }).toList();
  }

  void _loadTutors() {
    TutorDiscoveryScope.of(context)
        .loadTutors(searchQuery: _searchQuery, subject: _selectedSubject);
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
      _selectedSubject = null;
      _searchController.clear();
    });
    _loadTutors();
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
    final provider = TutorDiscoveryScope.of(context);
    final tutors = _toUiTutors();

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
              _searchQuery = value;
              _loadTutors();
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
              ...provider.availableSubjects.map(
                (subject) => DropdownMenuItem<String>(
                  value: subject,
                  child: Text(subject),
                ),
              ),
            ],
            onChanged: (value) {
              setState(() => _selectedSubject = value);
              _loadTutors();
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
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : provider.errorMessage != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline_rounded, size: 40),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          provider.errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        FilledButton(
                          onPressed: _loadTutors,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  )
                : tutors.isEmpty
                ? AppEmptyState(
                    title: 'No tutors found',
                    message:
                        'Try another name or subject, or clear your filters.',
                    icon: Icons.search_off_rounded,
                    actionLabel: 'Clear filters',
                    onAction: _clearFilters,
                  )
                : ListView.separated(
                    itemCount: tutors.length + (provider.hasMore ? 1 : 0),
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      if (index >= tutors.length) {
                        return Center(
                          child: provider.isLoadingMore
                              ? const Padding(
                                  padding: EdgeInsets.all(AppSpacing.sm),
                                  child: CircularProgressIndicator(),
                                )
                              : OutlinedButton(
                                  onPressed: provider.loadMore,
                                  child: const Text('Load more'),
                                ),
                        );
                      }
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
