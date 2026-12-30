import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/core/utils/validators.dart';
import 'package:mentorio/features/auth/presentation/widgets/auth_form_fields.dart';
import 'package:mentorio/features/profile/data/models/user_profile_model.dart';
import 'package:mentorio/features/profile/presentation/controllers/profile_controller.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Accessible, cross-platform profile editor saving name, photo, contact
/// details, career interests, education, and employment to Firebase.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    required this.profileController,
    required this.onSaved,
    required this.onCancel,
    super.key,
  });

  final ProfileController profileController;
  final VoidCallback onSaved;
  final VoidCallback onCancel;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _bioController;
  late final TextEditingController _phoneController;
  late final TextEditingController _locationController;
  late final TextEditingController _websiteController;
  late final TextEditingController _degreeController;
  late final TextEditingController _institutionController;
  late final TextEditingController _jobTitleController;
  late final TextEditingController _companyController;
  final TextEditingController _interestInputController =
      TextEditingController();

  late List<String> _interests;
  Uint8List? _pendingPhotoBytes;
  String? _pendingPhotoName;
  bool _removePhoto = false;
  String? _errorMessage;
  String? _successMessage;

  static const List<String> _suggestedInterests = <String>[
    'Flutter Development',
    'Clean Architecture',
    'UI/UX Design',
    'Product Management',
    'Cloud & DevOps',
    'Data Science',
    'Leadership',
  ];

  @override
  void initState() {
    super.initState();
    final current = widget.profileController.profile;
    _nameController = TextEditingController(text: current.name);
    _bioController = TextEditingController(text: current.bio);
    _phoneController = TextEditingController(text: current.phone);
    _locationController = TextEditingController(text: current.location);
    _websiteController = TextEditingController(text: current.websiteUrl);
    _degreeController = TextEditingController(text: current.educationDegree);
    _institutionController =
        TextEditingController(text: current.educationInstitution);
    _jobTitleController = TextEditingController(text: current.employmentTitle);
    _companyController = TextEditingController(text: current.employmentCompany);
    _interests = List<String>.from(
      current.careerInterests.isNotEmpty
          ? current.careerInterests
          : current.goals,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _websiteController.dispose();
    _degreeController.dispose();
    _institutionController.dispose();
    _jobTitleController.dispose();
    _companyController.dispose();
    _interestInputController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true, // Required for cross-platform Android & Web uploads.
      );
      if (result == null || result.files.isEmpty) {
        return;
      }

      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        setState(() {
          _errorMessage =
              'Could not read the selected image. Please try another file.';
        });
        return;
      }

      final validationError = ProfileController.validatePhoto(bytes, file.name);
      if (validationError != null) {
        setState(() => _errorMessage = validationError);
        return;
      }

      setState(() {
        _pendingPhotoBytes = bytes;
        _pendingPhotoName = file.name;
        _removePhoto = false;
      });
    } on Exception catch (_) {
      setState(() {
        _errorMessage = 'Unable to open the image picker. Please try again.';
      });
    }
  }

  void _addInterest([String? preset]) {
    final value = (preset ?? _interestInputController.text).trim();
    if (value.isEmpty) {
      return;
    }
    final alreadyExists = _interests.any(
      (item) => item.toLowerCase() == value.toLowerCase(),
    );
    if (!alreadyExists) {
      setState(() => _interests.add(value));
    }
    if (preset == null) {
      _interestInputController.clear();
    }
  }

  void _removeInterest(String interest) {
    setState(() => _interests.remove(interest));
  }

  Future<void> _save() async {
    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final current = widget.profileController.profile;
    final updated = current.copyWith(
      name: _nameController.text.trim(),
      bio: _bioController.text.trim(),
      phone: _phoneController.text.trim(),
      location: _locationController.text.trim(),
      websiteUrl: _websiteController.text.trim(),
      careerInterests: List<String>.unmodifiable(_interests),
      goals: List<String>.unmodifiable(_interests),
      educationDegree: _degreeController.text.trim(),
      educationInstitution: _institutionController.text.trim(),
      employmentTitle: _jobTitleController.text.trim(),
      employmentCompany: _companyController.text.trim(),
    );

    final result = await widget.profileController.saveProfile(
      updatedProfile: updated,
      newPhotoBytes: _pendingPhotoBytes,
      newPhotoFileName: _pendingPhotoName,
      removePhoto: _removePhoto,
    );
    if (!mounted) {
      return;
    }

    switch (result) {
      case ErrorResult<UserProfileModel>(:final failure):
        setState(() => _errorMessage = failure.message);
      case Success<UserProfileModel>():
        final destination = widget.profileController.isFirebaseConfigured
            ? 'Firebase'
            : 'local preview';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile saved to $destination successfully.')),
        );
        widget.onSaved();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        leading: IconButton(
          tooltip: 'Cancel editing',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.profileController.isSaving ? null : widget.onCancel,
        ),
      ),
      body: ResponsiveContentContainer(
        maxWidth: 860,
        child: ListenableBuilder(
          listenable: widget.profileController,
          builder: (context, _) {
            final current = widget.profileController.profile;
            final isSaving = widget.profileController.isSaving;
            final displayBytes = _removePhoto
                ? null
                : (_pendingPhotoBytes ??
                    widget.profileController.localPhotoBytes);
            final displayUrl =
                _removePhoto || _pendingPhotoBytes != null ? null : current.photoUrl;
            final hasPhoto = displayBytes != null ||
                (displayUrl != null && displayUrl.isNotEmpty);

            return SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // --- Profile photo ---
                    const AppSectionHeader(
                      title: 'Profile Photo',
                      subtitle: 'JPG, PNG, or WebP up to 5 MB.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Wrap(
                        spacing: AppSpacing.lg,
                        runSpacing: AppSpacing.md,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          AppAvatar(
                            name: _nameController.text.isNotEmpty
                                ? _nameController.text
                                : current.name,
                            photoUrl: displayUrl,
                            imageBytes: displayBytes,
                            radius: 44,
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.sm,
                                children: <Widget>[
                                  AppButton(
                                    label: hasPhoto
                                        ? 'Change Photo'
                                        : 'Upload Photo',
                                    icon: Icons.photo_camera_outlined,
                                    variant: AppButtonVariant.tonal,
                                    onPressed: isSaving ? null : _pickPhoto,
                                  ),
                                  if (hasPhoto)
                                    AppButton(
                                      label: 'Remove',
                                      icon: Icons.delete_outline_rounded,
                                      variant: AppButtonVariant.text,
                                      onPressed: isSaving
                                          ? null
                                          : () {
                                              setState(() {
                                                _pendingPhotoBytes = null;
                                                _pendingPhotoName = null;
                                                _removePhoto = true;
                                              });
                                            },
                                    ),
                                ],
                              ),
                              if (isSaving &&
                                  widget.profileController.uploadProgress > 0 &&
                                  widget.profileController.uploadProgress <
                                      1) ...<Widget>[
                                const SizedBox(height: AppSpacing.sm),
                                SizedBox(
                                  width: 220,
                                  child: LinearProgressIndicator(
                                    value: widget
                                        .profileController.uploadProgress,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Basic information ---
                    const AppSectionHeader(
                      title: 'Basic Information',
                      subtitle: 'Visible to your mentors and peers.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        children: <Widget>[
                          TextFormField(
                            controller: _nameController,
                            enabled: !isSaving,
                            textCapitalization: TextCapitalization.words,
                            style: theme.textTheme.bodyLarge,
                            decoration: const InputDecoration(
                              labelText: 'Full Name',
                              hintText: 'Alex Morgan',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                            validator: (value) => Validators.minLength(
                              value,
                              2,
                              fieldName: 'Full name',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _bioController,
                            enabled: !isSaving,
                            maxLines: 3,
                            style: theme.textTheme.bodyLarge,
                            decoration: const InputDecoration(
                              labelText: 'Short Bio',
                              hintText:
                                  'Share your goals, background, or what you hope to learn.',
                              prefixIcon: Icon(Icons.notes_rounded),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Contact details ---
                    const AppSectionHeader(
                      title: 'Contact Details',
                      subtitle: 'Keep your contact information up to date.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        children: <Widget>[
                          TextFormField(
                            initialValue: current.email,
                            enabled: false,
                            style: theme.textTheme.bodyLarge,
                            decoration: const InputDecoration(
                              labelText: 'Sign-In Email (read-only)',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _phoneController,
                            enabled: !isSaving,
                            keyboardType: TextInputType.phone,
                            style: theme.textTheme.bodyLarge,
                            decoration: const InputDecoration(
                              labelText: 'Phone Number',
                              hintText: '+1 555 010 2030',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return null;
                              }
                              return Validators.phone(value);
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _locationController,
                            enabled: !isSaving,
                            style: theme.textTheme.bodyLarge,
                            decoration: const InputDecoration(
                              labelText: 'City / Location',
                              hintText: 'Bengaluru, India',
                              prefixIcon: Icon(Icons.location_on_outlined),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _websiteController,
                            enabled: !isSaving,
                            keyboardType: TextInputType.url,
                            style: theme.textTheme.bodyLarge,
                            decoration: const InputDecoration(
                              labelText: 'Website or LinkedIn URL',
                              hintText: 'https://linkedin.com/in/your-name',
                              prefixIcon: Icon(Icons.link_rounded),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Career interests ---
                    const AppSectionHeader(
                      title: 'Career Interests',
                      subtitle: 'Select suggestions or add your own topics.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (_interests.isNotEmpty) ...<Widget>[
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: _interests
                                  .map(
                                    (interest) => InputChip(
                                      label: Text(interest),
                                      onDeleted: isSaving
                                          ? null
                                          : () => _removeInterest(interest),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: TextField(
                                  controller: _interestInputController,
                                  enabled: !isSaving,
                                  style: theme.textTheme.bodyLarge,
                                  decoration: const InputDecoration(
                                    labelText: 'Add a career interest',
                                    hintText: 'e.g. Mobile Architecture',
                                  ),
                                  onSubmitted: (_) => _addInterest(),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              AppButton(
                                label: 'Add',
                                icon: Icons.add_rounded,
                                variant: AppButtonVariant.tonal,
                                onPressed: isSaving ? null : _addInterest,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Quick add:',
                            style: theme.textTheme.labelMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: _suggestedInterests
                                .where((item) => !_interests.contains(item))
                                .map(
                                  (item) => ActionChip(
                                    avatar: const Icon(Icons.add, size: 18),
                                    label: Text(item),
                                    onPressed: isSaving
                                        ? null
                                        : () => _addInterest(item),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Education & employment ---
                    const AppSectionHeader(
                      title: 'Education & Employment',
                      subtitle: 'Share your studies or current workplace.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        children: <Widget>[
                          TextFormField(
                            controller: _degreeController,
                            enabled: !isSaving,
                            style: theme.textTheme.bodyLarge,
                            decoration: const InputDecoration(
                              labelText: 'Degree / Qualification',
                              hintText: 'B.Tech in Computer Science',
                              prefixIcon: Icon(Icons.school_outlined),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _institutionController,
                            enabled: !isSaving,
                            style: theme.textTheme.bodyLarge,
                            decoration: const InputDecoration(
                              labelText: 'School / University',
                              hintText: 'State Institute of Technology',
                              prefixIcon: Icon(Icons.account_balance_outlined),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          const Divider(),
                          const SizedBox(height: AppSpacing.lg),
                          TextFormField(
                            controller: _jobTitleController,
                            enabled: !isSaving,
                            style: theme.textTheme.bodyLarge,
                            decoration: const InputDecoration(
                              labelText: 'Job Title / Role',
                              hintText: 'Product Engineer',
                              prefixIcon: Icon(Icons.work_outline_rounded),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _companyController,
                            enabled: !isSaving,
                            style: theme.textTheme.bodyLarge,
                            decoration: const InputDecoration(
                              labelText: 'Company / Organization',
                              hintText: 'Mentorio Labs',
                              prefixIcon: Icon(Icons.business_outlined),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_successMessage != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.lg),
                      AuthSuccessBanner(message: _successMessage!),
                    ],
                    if (_errorMessage != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.lg),
                      AuthErrorBanner(message: _errorMessage!),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: <Widget>[
                        SizedBox(
                          width: isMobile ? double.infinity : 220,
                          child: AppButton(
                            label: 'Save Changes',
                            icon: Icons.save_outlined,
                            isLarge: true,
                            isLoading: isSaving,
                            onPressed: _save,
                          ),
                        ),
                        SizedBox(
                          width: isMobile ? double.infinity : null,
                          child: AppButton(
                            label: 'Cancel',
                            variant: AppButtonVariant.outlined,
                            isLarge: true,
                            onPressed: isSaving ? null : widget.onCancel,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
