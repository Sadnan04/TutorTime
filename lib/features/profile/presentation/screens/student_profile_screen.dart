import 'package:flutter/material.dart';

import '../../../../core/domain/booking_status.dart';
import '../../../../core/domain/student_profile.dart';
import '../../../../core/providers/auth_scope.dart';
import '../../../../core/providers/availability_scope.dart';
import '../../../../core/providers/booking_scope.dart';
import '../../../../core/providers/slot_scope.dart';
import '../../../../core/providers/tutor_discovery_scope.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_error_state.dart';
import '../../../../core/widgets/app_section_header.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../navigation/presentation/widgets/role_navigation.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_stat_card.dart';

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _educationController = TextEditingController();
  final _goalsController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isEditing = false;
  bool _profileLoadScheduled = false;
  String? _loadError;

  StudentProfile? _profile;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_profileLoadScheduled) {
      _profileLoadScheduled = true;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadProfile();
        }
      });
    }
  }

  @override
  void dispose() {
    _educationController.dispose();
    _goalsController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final auth = AuthScope.of(context);
      final profile = await auth.getStudentProfile();

      if (!mounted) return;

      setState(() {
        _profile = profile;
        _loadError = profile == null ? auth.errorMessage : null;
        _isLoading = false;

        if (profile != null) {
          _educationController.text = profile.educationLevel;
          _goalsController.text = profile.learningGoals.join(', ');
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _loadError = 'Could not load student profile: $error';
      });
    }
  }

  void _retryLoad() {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    _loadProfile();
  }

  void _startEditing() {
    setState(() {
      _educationController.text = _profile?.educationLevel ?? '';
      _goalsController.text = _profile?.learningGoals.join(', ') ?? '';
      _isEditing = true;
    });
  }

  void _cancelEditing() {
    setState(() {
      _educationController.text = _profile?.educationLevel ?? '';
      _goalsController.text = _profile?.learningGoals.join(', ') ?? '';
      _isEditing = false;
    });

    _showMessage('Changes discarded.');
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = AuthScope.of(context);
    final user = auth.currentUser;

    if (user == null) {
      _showMessage('Please sign in again.');
      return;
    }

    final goals = _goalsController.text
        .split(',')
        .map((goal) => goal.trim())
        .where((goal) => goal.isNotEmpty)
        .toList();

    final profile = StudentProfile(
      userId: user.id,
      educationLevel: _educationController.text.trim(),
      learningGoals: goals,
    );

    setState(() => _isSaving = true);

    try {
      final saved = await auth.saveStudentProfile(profile);

      if (!mounted) return;

      if (saved) {
        setState(() {
          _profile = profile;
          _isEditing = false;
          _isSaving = false;
        });

        _showMessage('Student profile saved successfully.');
      } else {
        setState(() => _isSaving = false);
        _showMessage(auth.errorMessage ?? 'Could not save student profile.');
      }
    } catch (error) {
      if (!mounted) return;

      setState(() => _isSaving = false);
      _showMessage('Could not save profile: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleLogout() async {
    final auth = AuthScope.of(context);
    final success = await auth.signOut();

    if (!mounted) return;

    if (success) {
      TutorDiscoveryScope.maybeOf(context)?.reset();
      AvailabilityScope.maybeOf(context)?.reset();
      SlotScope.maybeOf(context)?.reset();
      BookingScope.maybeOf(context)?.reset();

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const AuthGate()),
        (route) => false,
      );
    } else {
      _showMessage(auth.errorMessage ?? 'Logout failed. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final user = auth.currentUser;
    final displayName = (user?.name.trim().isNotEmpty ?? false)
        ? user!.name.trim()
        : 'Unknown user';
    final bookingProvider = BookingScope.maybeOf(context);
    final sessionsBooked = bookingProvider == null
        ? 0
        : bookingProvider.studentBookings
              .where((booking) => booking.status != BookingStatus.cancelled)
              .length;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null) {
      return AppErrorState(
        title: 'Unable to load profile',
        message: _loadError!,
        onRetry: _retryLoad,
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProfileHeader(
                name: displayName,
                role: 'Student',
                onPhotoTap: () =>
                    _showMessage('Photo upload is not available yet.'),
              ),
              const SizedBox(height: AppSpacing.md),
              ProfileStatCard(
                label: 'Sessions booked',
                value: '$sessionsBooked',
                icon: Icons.event_available_rounded,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppSectionHeader(
                title: 'Learning profile',
                subtitle: _isEditing
                    ? 'Tell tutors about your education and goals.'
                    : 'Your education details and learning goals.',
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
                              label: 'Education level',
                              controller: _educationController,
                              hintText: 'e.g. Undergraduate',
                              isRequired: true,
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Education level is required.'
                                  : null,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextField(
                              label: 'Learning goals',
                              controller: _goalsController,
                              hintText: 'e.g. Mathematics, Exam preparation',
                              helperText:
                                  'Separate multiple goals with commas.',
                              isRequired: true,
                              maxLines: 3,
                              validator: (value) {
                                final goals = (value ?? '')
                                    .split(',')
                                    .where((goal) => goal.trim().isNotEmpty);

                                return goals.isEmpty
                                    ? 'Please add at least one learning goal.'
                                    : null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppButton(
                              label: 'Save profile',
                              icon: Icons.check_rounded,
                              isExpanded: true,
                              isLoading: _isSaving,
                              onPressed: _isSaving ? null : _saveProfile,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            AppButton(
                              label: 'Cancel',
                              variant: AppButtonVariant.secondary,
                              isExpanded: true,
                              onPressed: _isSaving ? null : _cancelEditing,
                            ),
                          ],
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _detailItem('Full name', displayName),
                          const SizedBox(height: AppSpacing.md),
                          _detailItem('Account role', 'Student'),
                          const SizedBox(height: AppSpacing.md),
                          _detailItem(
                            'Education level',
                            _profile?.educationLevel ?? 'Not added yet',
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _detailItem(
                            'Learning goals',
                            _profile == null
                                ? 'Not added yet'
                                : _profile!.learningGoals.join(', '),
                          ),
                          if (_profile == null) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Complete your learning profile so tutors can understand your goals.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Logout',
                icon: Icons.logout_rounded,
                variant: AppButtonVariant.secondary,
                isExpanded: true,
                isLoading: auth.isLoading,
                onPressed: auth.isLoading ? null : _handleLogout,
              ),
            ],
          ),
        ),
      ),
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
