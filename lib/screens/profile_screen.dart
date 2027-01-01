import 'package:material_ui/material_ui.dart';

import '../models/match_profile.dart';
import '../models/user_profile.dart';
import '../repositories/doctrine_repository.dart';
import '../theme/app_theme.dart';
import 'add_church_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.repository,
  });

  final DoctrineRepository repository;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipController = TextEditingController();
  final _denominationController = TextEditingController();
  final _lookingForController = TextEditingController();
  final _phoneController = TextEditingController();
  final _websiteController = TextEditingController();
  final _instagramController = TextEditingController();
  final _facebookController = TextEditingController();
  final _xController = TextEditingController();
  final _subtitleController = TextEditingController();
  final _bioController = TextEditingController();

  UserProfile? _profile;
  List<MatchProfile> _churches = const [];
  List<ManagedUserRole> _managedUsers = const [];
  int _answeredCount = 0;
  int _veteranThreshold = 10;

  bool _isDiscoverable = true;
  bool _showLocationPublicly = false;
  bool _showAddressPublicly = false;
  bool _showPhonePublicly = false;
  bool _showSocialLinksPublicly = false;
  String? _selectedChurchId;
  AppThemePreference _themePreference = AppThemePreference.system;

  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _displayNameController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipController.dispose();
    _denominationController.dispose();
    _lookingForController.dispose();
    _phoneController.dispose();
    _websiteController.dispose();
    _instagramController.dispose();
    _facebookController.dispose();
    _xController.dispose();
    _subtitleController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  String _normalizeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return 'https://$trimmed';
  }

  String? _validateOptionalUrl(String? value, String label) {
    if (value == null || value.trim().isEmpty) return null;
    final normalized = _normalizeUrl(value);
    final uri = Uri.tryParse(normalized);
    if (uri == null ||
        !uri.hasScheme ||
        uri.host.isEmpty ||
        !uri.host.contains('.')) {
      return 'Please enter a valid $label (e.g. https://example.org).';
    }
    return null;
  }

  Future<void> _loadProfileData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final results = await Future.wait<dynamic>([
        widget.repository.fetchCurrentProfile(),
        widget.repository.fetchChurches(),
        widget.repository.fetchUserResponses(),
        widget.repository.fetchVeteranThreshold(),
      ]);

      final profile = results[0] as UserProfile;
      final churches = results[1] as List<MatchProfile>;
      final responses = results[2] as Map<String, dynamic>;
      final threshold = results[3] as int;

      var managedUsers = const <ManagedUserRole>[];
      if (profile.role.isAdmin) {
        managedUsers = await widget.repository.fetchManageableUsers();
      }

      if (!mounted) return;
      setState(() {
        _profile = profile;
        _churches = churches;
        _answeredCount = responses.length;
        _veteranThreshold = threshold;
        _managedUsers = managedUsers;

        _usernameController.text = profile.username;
        _displayNameController.text = profile.displayName.isNotEmpty
            ? profile.displayName
            : profile.username;
        _emailController.text = profile.email;
        _addressController.text = profile.address;
        _cityController.text = profile.city;
        _stateController.text = profile.state;
        _zipController.text = profile.zipCode;
        _denominationController.text = profile.denominationBackground;
        _lookingForController.text = profile.lookingFor;
        _phoneController.text = profile.phone;
        _websiteController.text = profile.socialLinks['website'] ?? '';
        _instagramController.text = profile.socialLinks['instagram'] ?? '';
        _facebookController.text = profile.socialLinks['facebook'] ?? '';
        _xController.text = profile.socialLinks['x'] ?? '';
        _subtitleController.text = profile.subtitle;
        _bioController.text = profile.bio;
        _isDiscoverable = profile.isDiscoverable;
        _showLocationPublicly = profile.showLocationPublicly;
        _showAddressPublicly = profile.showAddressPublicly;
        _showPhonePublicly = profile.showPhonePublicly;
        _showSocialLinksPublicly = profile.showSocialLinksPublicly;
        _selectedChurchId = profile.affiliatedChurchId;
        _themePreference = profile.themePreference;
        _isLoading = false;
      });
      AppThemeScope.maybeOf(context)?.setPreference(profile.themePreference);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load your profile right now.';
        _isLoading = false;
      });
    }
  }

  MatchProfile? get _selectedChurch {
    if (_selectedChurchId == null) return null;
    for (final church in _churches) {
      if (church.id == _selectedChurchId) return church;
    }
    return null;
  }

  MatchProfile? _parentFor(MatchProfile church) {
    final parentId = church.parentChurchId;
    if (parentId == null) return null;
    for (final candidate in _churches) {
      if (candidate.id == parentId) return candidate;
    }
    return null;
  }

  String _churchSubtitleLabel(MatchProfile church) {
    final parent = _parentFor(church);
    final status = church.verificationStatus?.badgeLabel ?? '';
    return [
      if (parent != null) 'Campus of ${parent.name}',
      if (church.subtitle.isNotEmpty) church.subtitle,
      if (status.isNotEmpty) status,
    ].join(' · ');
  }

  Future<void> _updateThemePreference(AppThemePreference next) async {
    if (next == _themePreference) return;
    final previous = _themePreference;
    setState(() => _themePreference = next);
    AppThemeScope.maybeOf(context)?.setPreference(next);

    try {
      await widget.repository.updateThemePreference(next);
    } catch (_) {
      if (!mounted) return;
      setState(() => _themePreference = previous);
      AppThemeScope.maybeOf(context)?.setPreference(previous);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your theme preference right now.'),
        ),
      );
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final previousEmail = _profile?.email.trim().toLowerCase() ?? '';
    final submittedEmail = _emailController.text.trim();
    final emailChanged =
        submittedEmail.isNotEmpty &&
        submittedEmail.toLowerCase() != previousEmail;

    try {
      final socialLinks = <String, String>{
        if (_websiteController.text.trim().isNotEmpty)
          'website': _normalizeUrl(_websiteController.text),
        if (_instagramController.text.trim().isNotEmpty)
          'instagram': _normalizeUrl(_instagramController.text),
        if (_facebookController.text.trim().isNotEmpty)
          'facebook': _normalizeUrl(_facebookController.text),
        if (_xController.text.trim().isNotEmpty)
          'x': _normalizeUrl(_xController.text),
      };

      final updated = await widget.repository.updateCurrentProfile(
        username: _usernameController.text.trim(),
        displayName: _displayNameController.text.trim(),
        email: submittedEmail,
        address: _addressController.text.trim(),
        city: _cityController.text.trim(),
        state: _stateController.text.trim(),
        zipCode: _zipController.text.trim(),
        showLocationPublicly: _showLocationPublicly,
        showAddressPublicly: _showAddressPublicly,
        denominationBackground: _denominationController.text.trim(),
        lookingFor: _lookingForController.text.trim(),
        phone: _phoneController.text.trim(),
        showPhonePublicly: _showPhonePublicly,
        socialLinks: socialLinks,
        showSocialLinksPublicly: _showSocialLinksPublicly,
        subtitle: _subtitleController.text.trim(),
        bio: _bioController.text.trim(),
        isDiscoverable: _isDiscoverable,
        affiliatedChurchId: _selectedChurchId,
      );

      if (!mounted) return;
      setState(() {
        _profile = updated;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            emailChanged
                ? 'Profile saved! Check your inbox to confirm your new email address.'
                : 'Profile saved!',
          ),
        ),
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      final message = error.toString().toLowerCase().contains('unique')
          ? 'That username is already taken. Please try another.'
          : 'Could not save your profile. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _openAddChurch() async {
    final created = await Navigator.push<MatchProfile?>(
      context,
      MaterialPageRoute<MatchProfile?>(
        builder: (context) => AddChurchScreen(
          repository: widget.repository,
          existingChurches: _churches,
          currentUser: _profile,
        ),
      ),
    );
    if (created != null && mounted) {
      final refreshedChurches = await widget.repository.fetchChurches();
      final refreshedProfile = await widget.repository.fetchCurrentProfile();
      if (!mounted) return;
      setState(() {
        _churches = refreshedChurches;
        _profile = refreshedProfile;
        _selectedChurchId = refreshedProfile.affiliatedChurchId ?? created.id;
      });
    }
  }

  Future<void> _openEditChurch(MatchProfile church) async {
    final updated = await Navigator.push<MatchProfile?>(
      context,
      MaterialPageRoute<MatchProfile?>(
        builder: (context) => AddChurchScreen(
          repository: widget.repository,
          existingChurches: _churches,
          initialChurch: church,
          currentUser: _profile,
        ),
      ),
    );
    if (updated != null && mounted) {
      final refreshedChurches = await widget.repository.fetchChurches();
      if (!mounted) return;
      setState(() {
        _churches = refreshedChurches;
      });
    }
  }

  Future<void> _openEditSelectedChurch() async {
    final church = _selectedChurch;
    if (church == null) return;
    await _openEditChurch(church);
  }

  Future<void> _openChurchPicker() async {
    final picked = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        var searchQuery = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = _churches.where((church) {
              if (searchQuery.trim().isEmpty) return true;
              final q = searchQuery.toLowerCase();
              return church.name.toLowerCase().contains(q) ||
                  church.subtitle.toLowerCase().contains(q);
            }).toList();

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Select Your Church',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Search churches',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (value) {
                        setModalState(() => searchQuery = value);
                      },
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          ListTile(
                            leading: const Icon(Icons.close),
                            title: const Text('None / Currently Exploring'),
                            selected: _selectedChurchId == null,
                            onTap: () => Navigator.pop(sheetContext, ''),
                          ),
                          for (final church in filtered)
                            ListTile(
                              leading: Icon(
                                church.isCampus
                                    ? Icons.location_on_outlined
                                    : Icons.church_outlined,
                              ),
                              title: Text(church.name),
                              subtitle: Text(_churchSubtitleLabel(church)),
                              selected: _selectedChurchId == church.id,
                              trailing: church.canBeEditedBy(
                                _profile,
                                parentChurch: _parentFor(church),
                              )
                                  ? IconButton(
                                      tooltip: 'Edit ${church.name}',
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () {
                                        Navigator.pop(
                                          sheetContext,
                                          '__edit__:${church.id}',
                                        );
                                      },
                                    )
                                  : null,
                              onTap: () =>
                                  Navigator.pop(sheetContext, church.id),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetContext, '__add__');
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Don\'t see your church? Add it'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted || picked == null) return;
    if (picked == '__add__') {
      await _openAddChurch();
      return;
    }
    if (picked.startsWith('__edit__:')) {
      final churchId = picked.substring('__edit__:'.length);
      for (final church in _churches) {
        if (church.id == churchId) {
          await _openEditChurch(church);
          return;
        }
      }
      return;
    }
    setState(() {
      _selectedChurchId = picked.isEmpty ? null : picked;
    });
  }

  Future<void> _toggleManagedUserRole(ManagedUserRole user) async {
    final targetRole = user.role == UserRole.veteran
        ? UserRole.member
        : UserRole.veteran;
    try {
      await widget.repository.setUserRole(
        targetUserId: user.userId,
        role: targetRole,
      );
      final updatedList = await widget.repository.fetchManageableUsers();
      if (!mounted) return;
      setState(() => _managedUsers = updatedList);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Updated ${user.username} to ${targetRole.displayName}.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update that user\'s role right now.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = _profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Settings'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_loadError!),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _loadProfileData,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (profile != null)
                            Card(
                              elevation: 0,
                              color: theme.colorScheme.primaryContainer,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        Text(
                                          'Account Role',
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onPrimaryContainer,
                                              ),
                                        ),
                                        Chip(
                                          visualDensity: VisualDensity.compact,
                                          avatar: Icon(
                                            profile.role.isAdmin
                                                ? Icons.shield_outlined
                                                : profile
                                                      .role
                                                      .canSubmitQuestions
                                                ? Icons.workspace_premium
                                                : Icons.person_outline,
                                            size: 16,
                                          ),
                                          label: Text(profile.role.displayName),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    if (profile.role.canSubmitQuestions)
                                      Text(
                                        'You can submit new theological questions to the community pool.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onPrimaryContainer,
                                            ),
                                      )
                                    else ...[
                                      Text(
                                        'Answer $_veteranThreshold questions to automatically unlock Veteran status and add community questions ($_answeredCount/$_veteranThreshold).',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onPrimaryContainer,
                                            ),
                                      ),
                                      const SizedBox(height: 8),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: (_answeredCount /
                                                  _veteranThreshold)
                                              .clamp(0.0, 1.0),
                                          minHeight: 6,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),
                          Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: theme.colorScheme.outlineVariant,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Appearance',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Defaults to your device theme. Switch between Dark Mode and Light Mode anytime.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SegmentedButton<AppThemePreference>(
                                    showSelectedIcon: false,
                                    segments: const [
                                      ButtonSegment<AppThemePreference>(
                                        value: AppThemePreference.system,
                                        label: Text('System'),
                                        icon: Icon(
                                          Icons.brightness_auto_outlined,
                                          size: 18,
                                        ),
                                      ),
                                      ButtonSegment<AppThemePreference>(
                                        value: AppThemePreference.light,
                                        label: Text('Light'),
                                        icon: Icon(
                                          Icons.light_mode_outlined,
                                          size: 18,
                                        ),
                                      ),
                                      ButtonSegment<AppThemePreference>(
                                        value: AppThemePreference.dark,
                                        label: Text('Dark'),
                                        icon: Icon(
                                          Icons.dark_mode_outlined,
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                    selected: {_themePreference},
                                    onSelectionChanged: (selection) {
                                      _updateThemePreference(selection.first);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Basic Information',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Only Name and Email are required. Your email address is always kept private.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _displayNameController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Name *',
                              hintText: 'e.g. Rich',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your name.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Email Address *',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your email address.';
                              }
                              if (!value.contains('@') ||
                                  !value.contains('.')) {
                                return 'Please enter a valid email address.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _usernameController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Username (handle)',
                              prefixIcon: Icon(Icons.alternate_email),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().length < 3) {
                                return 'Username must be at least 3 characters.';
                              }
                              return null;
                            },
                          ),
                          const Divider(height: 32),
                          Text(
                            'Address & Location (Optional)',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Used for future "matches near me" distance matching. Both location and address stay private unless you opt in below.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),
                          // Strictly ordered: Home Address -> City -> State -> ZIP
                          TextFormField(
                            controller: _addressController,
                            textInputAction: TextInputAction.next,
                            keyboardType: TextInputType.streetAddress,
                            decoration: const InputDecoration(
                              labelText: 'Home Address (optional)',
                              hintText: 'e.g. 123 Main St',
                              prefixIcon: Icon(Icons.home_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _cityController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'City (optional)',
                              hintText: 'e.g. San Antonio',
                              prefixIcon: Icon(Icons.location_city_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _stateController,
                                  textInputAction: TextInputAction.next,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  decoration: const InputDecoration(
                                    labelText: 'State (optional)',
                                    hintText: 'e.g. TX',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _zipController,
                                  textInputAction: TextInputAction.next,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'ZIP Code (optional)',
                                    hintText: 'e.g. 78205',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _showLocationPublicly,
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    setState(() {
                                      _showLocationPublicly = value;
                                      if (!value) {
                                        _showAddressPublicly = false;
                                      }
                                    });
                                  },
                            title: const Text(
                              'Show location (City, State) publicly',
                            ),
                            subtitle: const Text(
                              'When off, your city and state are hidden from other users.',
                            ),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _showAddressPublicly,
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    setState(() {
                                      _showAddressPublicly = value;
                                      if (value) {
                                        _showLocationPublicly = true;
                                      }
                                    });
                                  },
                            title: const Text(
                              'Show home address & ZIP publicly',
                            ),
                            subtitle: const Text(
                              'When off, your street address and ZIP code are hidden from all other users.',
                            ),
                          ),
                          const Divider(height: 32),
                          Text(
                            'About You (Optional)',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _denominationController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText:
                                  'Theological Background / Denomination (optional)',
                              hintText:
                                  'e.g. Reformed, Baptist, Exploring Anglican',
                              prefixIcon: Icon(Icons.account_balance_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _lookingForController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Looking For (optional)',
                              hintText:
                                  'e.g. Local church, theological discussion, both',
                              prefixIcon: Icon(Icons.forum_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _subtitleController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Short Tagline (optional)',
                              hintText:
                                  'Leave blank to auto-fill from City, State & Background',
                              prefixIcon: Icon(Icons.short_text),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _bioController,
                            maxLines: 3,
                            minLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Bio (optional)',
                              hintText:
                                  'Share a bit about your faith journey or what you\'re looking for in a church.',
                            ),
                          ),
                          const SizedBox(height: 12),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _isDiscoverable,
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    setState(() => _isDiscoverable = value);
                                  },
                            title: const Text(
                              'Discoverable by other members',
                            ),
                            subtitle: const Text(
                              'Allow others to match with your profile and invite you to start a conversation.',
                            ),
                          ),
                          const Divider(height: 32),
                          Text(
                            'Contact & Social Links (Optional)',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Phone and social links stay private by default—toggle visibility below if you want matched members to see them.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _phoneController,
                            textInputAction: TextInputAction.next,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Phone Number (optional)',
                              hintText: 'e.g. (512) 555-0142',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _showPhonePublicly,
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    setState(() => _showPhonePublicly = value);
                                  },
                            title: const Text('Show phone number publicly'),
                            subtitle: const Text(
                              'When off, your phone number is hidden from all other users.',
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _websiteController,
                            textInputAction: TextInputAction.next,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              labelText: 'Website or Blog (optional)',
                              hintText: 'e.g. https://myblog.com',
                              prefixIcon: Icon(Icons.language_outlined),
                            ),
                            validator: (value) =>
                                _validateOptionalUrl(value, 'website URL'),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _instagramController,
                            textInputAction: TextInputAction.next,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              labelText: 'Instagram Link (optional)',
                              hintText: 'e.g. https://instagram.com/yourhandle',
                              prefixIcon: Icon(Icons.camera_alt_outlined),
                            ),
                            validator: (value) =>
                                _validateOptionalUrl(value, 'Instagram URL'),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _facebookController,
                            textInputAction: TextInputAction.next,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              labelText: 'Facebook Link (optional)',
                              hintText: 'e.g. https://facebook.com/yourprofile',
                              prefixIcon: Icon(Icons.public),
                            ),
                            validator: (value) =>
                                _validateOptionalUrl(value, 'Facebook URL'),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _xController,
                            textInputAction: TextInputAction.next,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              labelText: 'X / Twitter Link (optional)',
                              hintText: 'e.g. https://x.com/yourhandle',
                              prefixIcon: Icon(Icons.alternate_email),
                            ),
                            validator: (value) =>
                                _validateOptionalUrl(value, 'X / Twitter URL'),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _showSocialLinksPublicly,
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    setState(
                                      () => _showSocialLinksPublicly = value,
                                    );
                                  },
                            title: const Text('Show social links publicly'),
                            subtitle: const Text(
                              'When off, your social links are hidden from all other users.',
                            ),
                          ),
                          const Divider(height: 32),
                          Text(
                            'Church Affiliation',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Affiliating with your home church contributes your answers to its compiled member match score.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: theme.colorScheme.outlineVariant,
                              ),
                            ),
                            child: ListTile(
                              leading: const Icon(Icons.church_outlined),
                              title: Text(
                                _selectedChurch?.name ??
                                    'No church selected (Exploring)',
                              ),
                              subtitle: _selectedChurch != null
                                  ? Text(_churchSubtitleLabel(_selectedChurch!))
                                  : null,
                              trailing: TextButton(
                                onPressed: _isSaving ? null : _openChurchPicker,
                                child: Text(
                                  _selectedChurch == null ? 'Choose' : 'Change',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              TextButton.icon(
                                onPressed: _isSaving ? null : _openAddChurch,
                                icon: const Icon(Icons.add_business_outlined),
                                label: const Text('Add a New Church'),
                              ),
                              if (_selectedChurch != null &&
                                  _selectedChurch!.canBeEditedBy(
                                    profile,
                                    parentChurch: _parentFor(_selectedChurch!),
                                  ))
                                TextButton.icon(
                                  onPressed: _isSaving
                                      ? null
                                      : _openEditSelectedChurch,
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Edit Church Details'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: _isSaving ? null : _handleSave,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.colorScheme.primary,
                              foregroundColor: theme.colorScheme.onPrimary,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            icon: const Icon(Icons.save_outlined),
                            label: Text(
                              _isSaving ? 'Saving...' : 'Save Profile',
                            ),
                          ),
                          if (profile != null && profile.role.isAdmin) ...[
                            const Divider(height: 40),
                            Text(
                              'Admin: Manage Veteran Roles',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (_managedUsers.isEmpty)
                              Text(
                                'No other signed-up users yet.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              )
                            else
                              for (final user in _managedUsers)
                                Card(
                                  elevation: 0,
                                  margin: const EdgeInsets.only(top: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: theme.colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child: ListTile(
                                    leading: const Icon(Icons.person_outline),
                                    title: Text(user.username),
                                    subtitle: Text(
                                      'Role: ${user.role.displayName}',
                                    ),
                                    trailing: user.role == UserRole.admin
                                        ? const Chip(label: Text('Admin'))
                                        : OutlinedButton(
                                            onPressed: () =>
                                                _toggleManagedUserRole(user),
                                            child: Text(
                                              user.role == UserRole.veteran
                                                  ? 'Set Member'
                                                  : 'Promote Veteran',
                                            ),
                                          ),
                                  ),
                                ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
