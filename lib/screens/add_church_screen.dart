import 'package:material_ui/material_ui.dart';

import '../models/match_profile.dart';
import '../models/user_profile.dart';
import '../repositories/doctrine_repository.dart';

class AddChurchScreen extends StatefulWidget {
  const AddChurchScreen({
    super.key,
    required this.repository,
    this.existingChurches = const [],
    this.initialChurch,
    this.initialParentChurchId,
    this.currentUser,
    this.defaultAffiliate = true,
  });

  final DoctrineRepository repository;
  final List<MatchProfile> existingChurches;

  /// When provided, this screen opens in Edit mode for an existing church.
  final MatchProfile? initialChurch;

  /// Optional pre-selected parent church ID when adding a campus from a parent
  /// church's detail page.
  final String? initialParentChurchId;

  /// Current signed-in user (used to check whether the user can manage the
  /// parent church's community-campus lock or add campuses to locked parents).
  final UserProfile? currentUser;

  /// Initial checked state for the "Affiliate my profile" checkbox when
  /// creating a new church (set to `false` when adding from the Admin tab).
  final bool defaultAffiliate;

  @override
  State<AddChurchScreen> createState() => _AddChurchScreenState();
}

class _AddChurchScreenState extends State<AddChurchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _denominationController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipController = TextEditingController();
  final _phoneController = TextEditingController();
  final _websiteController = TextEditingController();
  final _googleBusinessController = TextEditingController();
  final _bioController = TextEditingController();

  late bool _affiliateCreator;
  String? _selectedParentChurchId;
  late bool _allowCommunityCampuses;
  bool _parentChanged = false;
  bool _isSubmitting = false;
  List<MatchProfile> _similarChurches = const [];

  bool get _isEditing => widget.initialChurch != null;

  bool get _hasChildCampuses =>
      _isEditing &&
      widget.existingChurches.any(
        (c) => c.parentChurchId == widget.initialChurch!.id,
      );

  bool get _canManageCampusSetting =>
      _isEditing &&
      _selectedParentChurchId == null &&
      widget.initialChurch!.canManageCampusSetting(widget.currentUser);

  List<MatchProfile> get _eligibleParentChurches {
    final editingId = widget.initialChurch?.id;
    final candidates = widget.existingChurches.where((c) {
      if (c.kind != MatchKind.church) return false;
      if (c.isCampus) return false;
      if (editingId != null && c.id == editingId) return false;
      if (c.id == _selectedParentChurchId) return true;
      if (widget.currentUser != null) {
        return c.canAddCampusBy(widget.currentUser);
      }
      return c.allowCommunityCampuses;
    }).toList()..sort((a, b) => a.name.compareTo(b.name));
    return candidates;
  }

  MatchProfile? _findChurchById(String? id) {
    if (id == null) return null;
    for (final c in widget.existingChurches) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _affiliateCreator = widget.defaultAffiliate;
    final existing = widget.initialChurch;
    _selectedParentChurchId =
        existing?.parentChurchId ?? widget.initialParentChurchId;
    _allowCommunityCampuses = existing?.allowCommunityCampuses ?? true;

    if (existing != null) {
      final details = existing.churchDetails;
      _nameController.text = existing.name;
      _denominationController.text = details?.denomination ?? '';
      _addressController.text = details?.address ?? '';
      _cityController.text = details?.city ?? '';
      _stateController.text = details?.state ?? '';
      _zipController.text = details?.zipCode ?? '';
      _phoneController.text = details?.phone ?? '';
      _websiteController.text = details?.websiteUrl ?? '';
      _googleBusinessController.text = details?.googleBusinessUrl ?? '';
      _bioController.text = existing.bio;
    } else if (widget.initialParentChurchId != null) {
      final parent = _findChurchById(widget.initialParentChurchId);
      if (parent != null) {
        final parentDenom = parent.churchDetails?.denomination ?? '';
        if (parentDenom.isNotEmpty) {
          _denominationController.text = parentDenom;
        }
      }
    }
    _nameController.addListener(_checkForSimilarChurches);
  }

  @override
  void dispose() {
    _nameController
      ..removeListener(_checkForSimilarChurches)
      ..dispose();
    _denominationController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipController.dispose();
    _phoneController.dispose();
    _websiteController.dispose();
    _googleBusinessController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _checkForSimilarChurches() {
    if (_isEditing) return;
    final query = _nameController.text.trim().toLowerCase();
    if (query.length < 3) {
      if (_similarChurches.isNotEmpty) {
        setState(() => _similarChurches = const []);
      }
      return;
    }

    final matches = widget.existingChurches
        .where((c) => c.name.toLowerCase().contains(query))
        .take(3)
        .toList();
    setState(() => _similarChurches = matches);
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

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final MatchProfile saved;
      if (_isEditing) {
        saved = await widget.repository.updateChurch(
          churchId: widget.initialChurch!.id,
          name: _nameController.text.trim(),
          address: _addressController.text.trim(),
          city: _cityController.text.trim(),
          state: _stateController.text.trim(),
          zipCode: _zipController.text.trim(),
          denomination: _denominationController.text.trim(),
          phone: _phoneController.text.trim(),
          websiteUrl: _normalizeUrl(_websiteController.text),
          googleBusinessUrl: _normalizeUrl(_googleBusinessController.text),
          bio: _bioController.text.trim(),
          parentChurchId: _selectedParentChurchId,
          updateParentChurch: _parentChanged,
          allowCommunityCampuses: _canManageCampusSetting
              ? _allowCommunityCampuses
              : null,
        );
      } else {
        saved = await widget.repository.createChurch(
          name: _nameController.text.trim(),
          address: _addressController.text.trim(),
          city: _cityController.text.trim(),
          state: _stateController.text.trim(),
          zipCode: _zipController.text.trim(),
          denomination: _denominationController.text.trim(),
          phone: _phoneController.text.trim(),
          websiteUrl: _normalizeUrl(_websiteController.text),
          googleBusinessUrl: _normalizeUrl(_googleBusinessController.text),
          bio: _bioController.text.trim(),
          parentChurchId: _selectedParentChurchId,
          affiliateCreator: _affiliateCreator,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Updated "${saved.name}"!'
                : (_affiliateCreator
                      ? 'Added "${saved.name}" and affiliated your profile with it!'
                      : 'Added "${saved.name}" to the church directory!'),
          ),
        ),
      );
      Navigator.pop(context, saved);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Could not update the church. You may not have permission to edit it.'
                : 'Could not add the church right now. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedParent = _findChurchById(_selectedParentChurchId);
    final eligibleParents = _eligibleParentChurches;
    final isAddingCampus = !_isEditing && _selectedParentChurchId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing
              ? 'Edit Church'
              : (isAddingCampus ? 'Add a Campus' : 'Add a Church'),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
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
                    Text(
                      _isEditing
                          ? 'Edit Church Details'
                          : (isAddingCampus
                                ? 'Add a Campus Location'
                                : 'Add a Local Church'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isEditing
                          ? 'Only Church Name, City, and State are required—fill in as many optional details as you have.'
                          : (isAddingCampus && selectedParent != null
                                ? 'Adding a campus under ${selectedParent.name}. Official staff beliefs are inherited from the parent church automatically.'
                                : 'Only Church Name, City, and State are required. New churches start as Unverified and become Community Verified once 3+ members affiliate.'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: isAddingCampus
                            ? 'Campus Name *'
                            : 'Church Name *',
                        hintText: isAddingCampus
                            ? 'e.g. Mission City Church — North Campus'
                            : 'e.g. Trinity Bible Church',
                        prefixIcon: const Icon(Icons.church_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().length < 3) {
                          return 'Please enter the church name (at least 3 characters).';
                        }
                        return null;
                      },
                    ),
                    if (_similarChurches.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Card(
                        elevation: 0,
                        color: theme.colorScheme.secondaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Similar churches already listed:',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSecondaryContainer,
                                ),
                              ),
                              const SizedBox(height: 4),
                              for (final church in _similarChurches)
                                Text(
                                  '• ${church.name} (${church.subtitle})',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color:
                                        theme.colorScheme.onSecondaryContainer,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _denominationController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Denomination or Tradition (optional)',
                        hintText:
                            'e.g. Reformed, Baptist, Catholic, Lutheran, Non-Denominational',
                        prefixIcon: Icon(Icons.account_balance_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Location fields strictly in order: Address -> City -> State -> ZIP
                    TextFormField(
                      controller: _addressController,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.streetAddress,
                      decoration: const InputDecoration(
                        labelText: 'Street Address (optional)',
                        hintText: 'e.g. 123 Main St',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _cityController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'City *',
                        hintText: 'e.g. Austin',
                        prefixIcon: Icon(Icons.location_city_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter the city.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _stateController,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'State *',
                              hintText: 'e.g. TX',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter the state.';
                              }
                              return null;
                            },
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
                              hintText: 'e.g. 78701',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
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
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _websiteController,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Website (optional)',
                        hintText: 'e.g. https://trinitybible.org',
                        prefixIcon: Icon(Icons.language_outlined),
                      ),
                      validator: (value) =>
                          _validateOptionalUrl(value, 'website URL'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _googleBusinessController,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Google Business Page Link (optional)',
                        hintText: 'e.g. https://maps.google.com/...',
                        prefixIcon: Icon(Icons.map_outlined),
                      ),
                      validator: (value) =>
                          _validateOptionalUrl(value, 'Google Business link'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _bioController,
                      maxLines: 3,
                      minLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Short Description (optional)',
                        hintText:
                            'e.g. Neighborhood church focused on Scripture, prayer, and community.',
                      ),
                    ),
                    if (!_hasChildCampuses && eligibleParents.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Card(
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        child: ExpansionTile(
                          initiallyExpanded: _selectedParentChurchId != null,
                          shape: const Border(),
                          collapsedShape: const Border(),
                          leading: const Icon(Icons.account_tree_outlined),
                          title: const Text('Multi-Campus Church? (Optional)'),
                          subtitle: Text(
                            selectedParent != null
                                ? 'Campus of ${selectedParent.name}'
                                : 'Most churches can leave this blank (None).',
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            16,
                          ),
                          children: [
                            InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Parent Church',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String?>(
                                  value: eligibleParents.any(
                                    (c) => c.id == _selectedParentChurchId,
                                  )
                                      ? _selectedParentChurchId
                                      : null,
                                  isExpanded: true,
                                  onChanged: _isSubmitting
                                      ? null
                                      : (value) {
                                          setState(() {
                                            _selectedParentChurchId = value;
                                            _parentChanged = true;
                                          });
                                        },
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('None — Standalone church'),
                                    ),
                                    for (final parent in eligibleParents)
                                      DropdownMenuItem<String?>(
                                        value: parent.id,
                                        child: Text(
                                          parent.churchDetails?.cityStateZip
                                                      .isNotEmpty ==
                                                  true
                                              ? '${parent.name} (${parent.churchDetails!.cityStateZip})'
                                              : parent.name,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Leave as "None" for standalone churches. Campuses inherit official doctrinal answers from their parent church while keeping their own address and member scores.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_canManageCampusSetting) ...[
                      const SizedBox(height: 12),
                      Card(
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        child: SwitchListTile(
                          value: _allowCommunityCampuses,
                          onChanged: _isSubmitting
                              ? null
                              : (value) {
                                  setState(() {
                                    _allowCommunityCampuses = value;
                                  });
                                },
                          title: const Text(
                            'Allow community members to add campuses',
                          ),
                          subtitle: const Text(
                            'Turn this off once all campuses are listed so only church staff or admins can add campuses.',
                          ),
                        ),
                      ),
                    ],
                    if (!_isEditing) ...[
                      const SizedBox(height: 16),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _affiliateCreator,
                        onChanged: _isSubmitting
                            ? null
                            : (value) {
                                setState(() {
                                  _affiliateCreator = value ?? true;
                                });
                              },
                        title: const Text(
                          'Affiliate my profile with this church',
                        ),
                        subtitle: Text(
                          isAddingCampus
                              ? 'Your answers will contribute to both this campus and the parent church\'s compiled score.'
                              : 'Your answered questions will immediately contribute to this church\'s compiled member score.',
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _handleSubmit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      icon: Icon(
                        _isEditing
                            ? Icons.save_outlined
                            : Icons.add_business_outlined,
                      ),
                      label: Text(
                        _isSubmitting
                            ? (_isEditing ? 'Saving...' : 'Adding...')
                            : (_isEditing
                                  ? 'Save Changes'
                                  : (isAddingCampus
                                        ? 'Add Campus'
                                        : 'Add Church')),
                      ),
                    ),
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
