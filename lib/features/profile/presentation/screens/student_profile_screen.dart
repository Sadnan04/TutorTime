import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_section_header.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_stat_card.dart';

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController(text: 'Sadnan');
  String _savedName = 'Sadnan';
  bool _isEditing = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _startEditing() {
    setState(() {
      _nameController.text = _savedName;
      _isEditing = true;
    });
  }

  void _cancelEditing() {
    setState(() {
      _nameController.text = _savedName;
      _isEditing = false;
    });
    _showMessage('Changes discarded.');
  }

  void _saveProfile() {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _savedName = _nameController.text.trim();
      _nameController.text = _savedName;
      _isEditing = false;
    });

    _showMessage('Profile updated for this session only.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProfileHeader(
                name: _savedName,
                role: 'Student',
                onPhotoTap: () =>
                    _showMessage('Photo selection is a UI preview only.'),
              ),
              const SizedBox(height: AppSpacing.xl),
              const AppSectionHeader(
                title: 'Learning activity',
                subtitle: 'A snapshot of your tutoring activity.',
              ),
              const SizedBox(height: AppSpacing.sm),
              const ProfileStatCard(
                label: 'Sessions booked',
                value: '12',
                icon: Icons.event_available_rounded,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppSectionHeader(
                title: 'Personal information',
                subtitle: _isEditing
                    ? 'Update your display name.'
                    : 'Your student profile details.',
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
                child: _isEditing
                    ? Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppTextField(
                              label: 'Full name',
                              controller: _nameController,
                              hintText: 'Enter your full name',
                              isRequired: true,
                              textInputAction: TextInputAction.done,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Please enter your name.';
                                }
                                if (value.trim().length < 2) {
                                  return 'Name must contain at least 2 characters.';
                                }
                                return null;
                              },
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
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Full name',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _savedName,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Account role',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Student',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ],
                      ),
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
}
