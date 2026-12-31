import 'package:material_ui/material_ui.dart';

import '../models/match_profile.dart';
import '../models/user_profile.dart';
import '../repositories/doctrine_repository.dart';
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
  final _subtitleController = TextEditingController();
  final _bioController = TextEditingController();

  UserProfile? _profile;
  List<MatchProfile> _churches = const [];
  List<ManagedUserRole> _managedUsers = const [];
  int _answeredCount = 0;
  int _veteranThreshold = 10;

  bool _isDiscoverable = true;
  String? _selectedChurchId;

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
    _subtitleController.dispose();
    _bioController.dispose();
    super.dispose();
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
        _subtitleController.text = profile.subtitle;
        _bioController.text = profile.bio;
        _isDiscoverable = profile.isDiscoverable;
        _selectedChurchId = profile.affiliatedChurchId;
        _isLoading = false;
      });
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

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final updated = await widget.repository.updateCurrentProfile(
        username: _usernameController.text.trim(),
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
        const SnackBar(content: Text('Profile saved!')),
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

  Future<void> _openEditSelectedChurch() async {
    final church = _selectedChurch;
    if (church == null) return;

    final updated = await Navigator.push<MatchProfile?>(
      context,
      MaterialPageRoute<MatchProfile?>(
        builder: (context) => AddChurchScreen(
          repository: widget.repository,
          initialChurch: church,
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
                              leading: const Icon(Icons.church_outlined),
                              title: Text(church.name),
                              subtitle: Text(
                                '${church.subtitle} · ${church.verificationStatus?.badgeLabel ?? ''}',
                              ),
                              selected: _selectedChurchId == church.id,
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
        title: const Text('My Profile & Church'),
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
                          const SizedBox(height: 20),
                          TextFormField(
                            controller: _usernameController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Username',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().length < 6) {
                                return 'Username must be at least 6 characters.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _subtitleController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Location / Tagline',
                              hintText: 'e.g. Austin, TX · Church history fan',
                              prefixIcon: Icon(Icons.place_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _bioController,
                            maxLines: 3,
                            minLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Bio',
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
                                  ? Text(
                                      '${_selectedChurch!.subtitle} · ${_selectedChurch!.verificationStatus?.badgeLabel ?? ''}',
                                    )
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
                                  _selectedChurch!.canBeEditedBy(profile))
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
