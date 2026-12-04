import 'package:flutter/material.dart';

import '../../../../core/domain/booking_status.dart';
import '../../../../core/domain/tutor_profile.dart';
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

class TutorProfileScreen extends StatefulWidget {
  const TutorProfileScreen({super.key});

  @override
  State<TutorProfileScreen> createState() => _TutorProfileScreenState();
}

class _TutorProfileScreenState extends State<TutorProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectsController = TextEditingController();
  final _bioController = TextEditingController();
  final _hourlyRateController = TextEditingController();
  final _currencyController = TextEditingController(text: 'BDT');

  TutorProfile? _profile;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isEditing = false;
  bool _profileLoadScheduled = false;
  String? _loadError;
  int _selectedSessionMinutes = 60;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_profileLoadScheduled) return;

    _profileLoadScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadProfile();
      }
    });
  }

  @override
  void dispose() {
    _subjectsController.dispose();
    _bioController.dispose();
    _hourlyRateController.dispose();
    _currencyController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final auth = AuthScope.of(context);

    try {
      final profile = await auth.getTutorProfile();

      if (!mounted) return;

      setState(() {
        _profile = profile;
        _loadError = profile == null ? auth.errorMessage : null;
        _isLoading = false;
        _loadSavedValues();
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _loadError = 'Could not load tutor profile: $error';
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

  void _loadSavedValues() {
    _subjectsController.text = _profile?.subjects.join(', ') ?? '';
    _bioController.text = _profile?.biography ?? '';
    _hourlyRateController.text = _profile?.hourlyRate.toString() ?? '';
    _currencyController.text = _profile?.currency ?? 'BDT';
    _selectedSessionMinutes = _profile?.sessionMinutes ?? 60;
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

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = AuthScope.of(context);
    final user = auth.currentUser;

    if (user == null) {
      _showMessage('Please sign in again.');
      return;
    }

    final rate = double.tryParse(_hourlyRateController.text.trim());

    if (rate == null || !rate.isFinite || rate <= 0) {
      _showMessage('Enter a valid hourly rate.');
      return;
    }

    if (_selectedSessionMinutes != 30 && _selectedSessionMinutes != 60) {
      _showMessage('Session duration must be 30 or 60 minutes.');
      return;
    }

    final subjects = _subjectsController.text
        .split(',')
        .map((subject) => subject.trim())
        .where((subject) => subject.isNotEmpty)
        .toList();

    final profile = TutorProfile(
      userId: user.id,
      subjects: subjects,
      biography: _bioController.text.trim(),
      sessionMinutes: _selectedSessionMinutes,
      hourlyRate: rate,
      currency: _currencyController.text.trim().toUpperCase(),
    );

    setState(() => _isSaving = true);

    try {
      final saved = await auth.saveTutorProfile(profile);

      if (!mounted) return;

      if (saved) {
        setState(() {
          _profile = profile;
          _isEditing = false;
          _isSaving = false;
        });

        _showMessage('Tutor profile saved successfully.');
      } else {
        setState(() => _isSaving = false);
        _showMessage(auth.errorMessage ?? 'Could not save tutor profile.');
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
    final sessionsTaught = bookingProvider == null
        ? 0
        : bookingProvider.tutorBookings
              .where((booking) => booking.status == BookingStatus.completed)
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
                name: displayName,
                role: 'Tutor',
                onPhotoTap: () =>
                    _showMessage('Photo upload is not available yet.'),
              ),
              const SizedBox(height: AppSpacing.md),
              ProfileStatCard(
                label: 'Sessions taught',
                value: '$sessionsTaught',
                icon: Icons.school_rounded,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppSectionHeader(
                title: 'Teaching profile',
                subtitle: _isEditing
                    ? 'Update your subjects and teaching preferences.'
                    : 'Your subjects, biography and session pricing.',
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
                    ? _buildEditForm()
                    : _buildProfileDetails(displayName),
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

  Widget _buildEditForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Subjects',
            controller: _subjectsController,
            hintText: 'e.g. Mathematics, Physics',
            helperText: 'Separate multiple subjects with commas.',
            isRequired: true,
            validator: (value) {
              final subjects = (value ?? '')
                  .split(',')
                  .where((subject) => subject.trim().isNotEmpty);
              return subjects.isEmpty
                  ? 'Please add at least one subject.'
                  : null;
            },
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
          const SizedBox(height: AppSpacing.md),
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
            onSelectionChanged: _isSaving
                ? null
                : (selection) {
                    setState(() {
                      _selectedSessionMinutes = selection.first;
                    });
                  },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Hourly rate',
            controller: _hourlyRateController,
            hintText: 'e.g. 500',
            isRequired: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (value) {
              final rate = double.tryParse(value?.trim() ?? '');
              if (rate == null || !rate.isFinite || rate <= 0) {
                return 'Enter a valid rate greater than zero.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Currency',
            controller: _currencyController,
            hintText: 'e.g. BDT',
            isRequired: true,
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Currency is required.'
                : null,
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
    );
  }

  Widget _buildProfileDetails(String name) {
    final profile = _profile;

    if (profile == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _detailItem('Full name', name),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Your teaching profile is not complete yet. Add your subjects, biography and hourly rate.',
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Complete profile',
            icon: Icons.edit_outlined,
            isExpanded: true,
            onPressed: _startEditing,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _detailItem('Full name', name),
        const SizedBox(height: AppSpacing.md),
        _detailItem('Account role', 'Tutor'),
        const SizedBox(height: AppSpacing.md),
        _detailItem('Subjects', profile.subjects.join(', ')),
        const SizedBox(height: AppSpacing.md),
        _detailItem('Biography', profile.biography),
        const SizedBox(height: AppSpacing.md),
        _detailItem('Session duration', '${profile.sessionMinutes} minutes'),
        const SizedBox(height: AppSpacing.md),
        _detailItem(
          'Hourly rate',
          '${profile.currency} ${profile.hourlyRate.toStringAsFixed(2)}',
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
