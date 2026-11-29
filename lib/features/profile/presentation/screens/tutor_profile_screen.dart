import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_section_header.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_stat_card.dart';

class TutorProfileScreen extends StatefulWidget {
  const TutorProfileScreen({super.key});

  @override
  State<TutorProfileScreen> createState() => _TutorProfileScreenState();
}

class _TutorProfileScreenState extends State<TutorProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController(text: 'Rayhanul Islam');
  final _subjectsController = TextEditingController(
    text: 'Mathematics, Physics',
  );
  final _bioController = TextEditingController(
    text: 'I enjoy helping students understand challenging concepts through practical examples.',
  );
  final _hourlyNoteController = TextEditingController(
    text: 'Please contact me to discuss session arrangements.',
  );

  String _savedName = 'Rayhanul Islam';
  String _savedSubjects = 'Mathematics, Physics';
  String _savedBio =
      'I enjoy helping students understand challenging concepts through practical examples.';
  String _savedHourlyNote =
      'Please contact me to discuss session arrangements.';
  int _savedSessionMinutes = 60;
  int _selectedSessionMinutes = 60;
  bool _isEditing = false;

  @override
  void dispose() {
    _nameController.dispose();
    _subjectsController.dispose();
    _bioController.dispose();
    _hourlyNoteController.dispose();
    super.dispose();
  }

  void _loadSavedValues() {
    _nameController.text = _savedName;
    _subjectsController.text = _savedSubjects;
    _bioController.text = _savedBio;
    _hourlyNoteController.text = _savedHourlyNote;
    _selectedSessionMinutes = _savedSessionMinutes;
  }

  void _startEditing() {
    setState(() {
      _loadSavedValues();
      _isEditing = true;
    });
  }

  void _cancelEditing() {
    setState(() {
      _loadSavedValues();
      _isEditing = false;
    });
    _showMessage('Changes discarded.');
  }

  void _saveProfile() {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _savedName = _nameController.text.trim();
      _savedSubjects = _subjectsController.text.trim();
      _savedBio = _bioController.text.trim();
      _savedHourlyNote = _hourlyNoteController.text.trim();
      _savedSessionMinutes = _selectedSessionMinutes;
      _loadSavedValues();
      _isEditing = false;
    });

    _showMessage('Tutor profile updated for this session only.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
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
              ProfileHeader(
                name: _savedName,
                role: 'Tutor',
                onPhotoTap: () =>
                    _showMessage('Photo selection is a UI preview only.'),
              ),
              const SizedBox(height: AppSpacing.xl),
              const AppSectionHeader(
                title: 'Teaching activity',
                subtitle: 'A snapshot of your tutoring activity.',
              ),
              const SizedBox(height: AppSpacing.sm),
              const ProfileStatCard(
                label: 'Sessions taught',
                value: '24',
                icon: Icons.school_rounded,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppSectionHeader(
                title: 'Tutor information',
                subtitle: _isEditing
                    ? 'Update your teaching profile.'
                    : 'Your subjects and teaching preferences.',
                trailing: _isEditing
                    ? null
                    : IconButton(
                        tooltip: 'Edit profile',
                        onPressed: _startEditing,
                        icon: const Icon(Icons.edit_outlined),
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                child: _isEditing ? _buildEditForm() : _buildProfileDetails(),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Log out',
                icon: Icons.logout_rounded,
                variant: AppButtonVariant.destructive,
                isExpanded: true,
                onPressed: () => _showMessage(
                  'Logout is a prototype action. Authentication is not connected yet.',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Prototype profile: changes are not saved to an account or database.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Full name',
            controller: _nameController,
            hintText: 'Enter your full name',
            isRequired: true,
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Please enter your name.'
                : value.trim().length < 2
                ? 'Name must contain at least 2 characters.'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Subjects',
            controller: _subjectsController,
            hintText: 'e.g. Mathematics, Physics',
            helperText: 'Separate multiple subjects with commas.',
            isRequired: true,
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Please add at least one subject.'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Biography',
            controller: _bioController,
            hintText: 'Tell students about your teaching experience.',
            isRequired: true,
            maxLines: 4,
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Please add a short biography.'
                : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Session duration',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment<int>(value: 30, label: Text('30 minutes')),
              ButtonSegment<int>(value: 60, label: Text('60 minutes')),
            ],
            selected: {_selectedSessionMinutes},
            onSelectionChanged: (selection) {
              setState(() {
                _selectedSessionMinutes = selection.first;
              });
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Hourly note',
            controller: _hourlyNoteController,
            hintText: 'Add an informational note for students',
            helperText:
                'Informational only. This is not a payment or pricing field.',
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Save changes',
            icon: Icons.check_rounded,
            isExpanded: true,
            onPressed: _saveProfile,
          ),
          const SizedBox(height: AppSpacing.xs),
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.secondary,
            isExpanded: true,
            onPressed: _cancelEditing,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _detailItem('Full name', _savedName),
        const SizedBox(height: AppSpacing.md),
        _detailItem('Account role', 'Tutor'),
        const SizedBox(height: AppSpacing.md),
        _detailItem('Subjects', _savedSubjects),
        const SizedBox(height: AppSpacing.md),
        _detailItem('Biography', _savedBio),
        const SizedBox(height: AppSpacing.md),
        _detailItem('Session duration', '$_savedSessionMinutes minutes'),
        const SizedBox(height: AppSpacing.md),
        _detailItem(
          'Hourly note',
          _savedHourlyNote.isEmpty ? 'No note added.' : _savedHourlyNote,
        ),
      ],
    );
  }

  Widget _detailItem(String label, String value) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}
