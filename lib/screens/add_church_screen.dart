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
    this.isCreatingParent = false,
    this.prefillCity = '',
    this.prefillState = '',
    this.prefillDenomination = '',
    this.prefillPhone = '',
    this.prefillWebsiteUrl = '',
    this.prefillBio = '',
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

  /// True when launched inline from a child campus to create its parent church.
  final bool isCreatingParent;

  /// Optional shared-attribute prefills when launching inline parent creation.
  final String prefillCity;
  final String prefillState;
  final String prefillDenomination;
  final String prefillPhone;
  final String prefillWebsiteUrl;
  final String prefillBio;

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

  late List<MatchProfile> _availableChurches;
  late bool _affiliateCreator;
  String? _selectedParentChurchId;
  late bool _allowCommunityCampuses;
  bool _parentChanged = false;
  late Set<String> _initialChildIds;
  late Set<String> _selectedChildIds;
  bool _isSubmitting = false;
  List<MatchProfile> _similarChurches = const [];

  bool get _isEditing => widget.initialChurch != null;

  bool get _hasSelectedChildren => _selectedChildIds.isNotEmpty;

  bool get _canManageCampusSetting =>
      _isEditing &&
      _selectedParentChurchId == null &&
      widget.initialChurch!.canManageCampusSetting(widget.currentUser);

  List<MatchProfile> get _eligibleParentChurches {
    final editingId = widget.initialChurch?.id;
    final candidates = _availableChurches.where((c) {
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

  /// Existing standalone churches (plus already-linked children when editing)
  /// that the current user has permission to link under this parent church.
  List<MatchProfile> get _eligibleChildChurches {
    final editingId = widget.initialChurch?.id;
    return _availableChurches.where((c) {
      if (c.kind != MatchKind.church) return false;
      if (editingId != null && c.id == editingId) return false;
      final isAlreadyChild = editingId != null && c.parentChurchId == editingId;
      if (c.isCampus && !isAlreadyChild) return false;
      // Avoid 3-level hierarchies: exclude churches that already have children.
      final hasOwnChildren = _availableChurches.any(
        (other) => other.parentChurchId == c.id,
      );
      if (hasOwnChildren) return false;
      if (widget.currentUser != null &&
          !c.canBeEditedBy(
            widget.currentUser,
            parentChurch: isAlreadyChild ? widget.initialChurch : null,
          )) {
        return false;
      }
      return true;
    }).toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  MatchProfile? _findChurchById(String? id) {
    if (id == null) return null;
    for (final c in _availableChurches) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _availableChurches = List<MatchProfile>.of(widget.existingChurches);
    _affiliateCreator = widget.isCreatingParent
        ? false
        : widget.defaultAffiliate;
    final existing = widget.initialChurch;
    _selectedParentChurchId = widget.isCreatingParent
        ? null
        : (existing?.parentChurchId ?? widget.initialParentChurchId);
    _allowCommunityCampuses = existing?.allowCommunityCampuses ?? true;

    _initialChildIds = existing == null
        ? <String>{}
        : _availableChurches
              .where((c) => c.parentChurchId == existing.id)
              .map((c) => c.id)
              .toSet();
    _selectedChildIds = Set<String>.of(_initialChildIds);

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
    } else if (widget.isCreatingParent) {
      _cityController.text = widget.prefillCity;
      _stateController.text = widget.prefillState;
      _denominationController.text = widget.prefillDenomination;
      _phoneController.text = widget.prefillPhone;
      _websiteController.text = widget.prefillWebsiteUrl;
      _bioController.text = widget.prefillBio;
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

    final matches = _availableChurches
        .where((c) => c.name.toLowerCase().contains(query))
        .take(3)
        .toList();
    setState(() => _similarChurches = matches);
  }

  Future<void> _openCreateParentChurch() async {
    final createdParent = await Navigator.push<MatchProfile?>(
      context,
      MaterialPageRoute<MatchProfile?>(
        builder: (context) => AddChurchScreen(
          repository: widget.repository,
          existingChurches: _availableChurches,
          currentUser: widget.currentUser,
          isCreatingParent: true,
          defaultAffiliate: false,
          prefillCity: _cityController.text.trim(),
          prefillState: _stateController.text.trim(),
          prefillDenomination: _denominationController.text.trim(),
          prefillPhone: _phoneController.text.trim(),
          prefillWebsiteUrl: _websiteController.text.trim(),
          prefillBio: _bioController.text.trim(),
        ),
      ),
    );

    if (createdParent == null || !mounted) return;
    setState(() {
      _availableChurches.add(createdParent);
      _selectedParentChurchId = createdParent.id;
      _parentChanged = true;
      _selectedChildIds.clear();

      // Clear shared fields that now match the parent exactly so this campus
      // inherits them live (while keeping Address, City, State, ZIP, and
      // Google Business Page independent).
      final parentDetails = createdParent.churchDetails;
      if (parentDetails != null) {
        if (parentDetails.websiteUrl.isNotEmpty &&
            _normalizeUrl(_websiteController.text) ==
                parentDetails.websiteUrl) {
          _websiteController.clear();
        }
        if (parentDetails.denomination.isNotEmpty &&
            _denominationController.text.trim() == parentDetails.denomination) {
          _denominationController.clear();
        }
        if (parentDetails.phone.isNotEmpty &&
            _phoneController.text.trim() == parentDetails.phone) {
          _phoneController.clear();
        }
      }
      if (createdParent.bio.isNotEmpty &&
          _bioController.text.trim() == createdParent.bio) {
        _bioController.clear();
      }
    });
  }

  Future<void> _openSelectExistingCampuses() async {
    final candidates = _eligibleChildChurches;
    final draft = Set<String>.of(_selectedChildIds);
    var searchQuery = '';

    final confirmed = await showModalBottomSheet<Set<String>?>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = candidates.where((c) {
              if (searchQuery.trim().isEmpty) return true;
              final q = searchQuery.toLowerCase();
              return c.name.toLowerCase().contains(q) ||
                  c.subtitle.toLowerCase().contains(q);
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
                      'Select Existing Campuses',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose existing churches to link as campuses under this parent church.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: filtered.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('No matching churches found.'),
                              ),
                            )
                          : ListView(
                              shrinkWrap: true,
                              children: [
                                for (final church in filtered)
                                  CheckboxListTile(
                                    value: draft.contains(church.id),
                                    onChanged: (checked) {
                                      setModalState(() {
                                        if (checked == true) {
                                          draft.add(church.id);
                                        } else {
                                          draft.remove(church.id);
                                        }
                                      });
                                    },
                                    title: Text(church.name),
                                    subtitle: church.subtitle.isNotEmpty
                                        ? Text(church.subtitle)
                                        : null,
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () => Navigator.pop(sheetContext, draft),
                          child: Text('Done (${draft.length})'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (confirmed != null && mounted) {
      setState(() {
        _selectedChildIds = confirmed;
      });
    }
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

      if (_selectedParentChurchId == null && !widget.isCreatingParent) {
        final addedChildren = _selectedChildIds.difference(_initialChildIds);
        final removedChildren = _initialChildIds.difference(_selectedChildIds);
        for (final childId in addedChildren) {
          await widget.repository.setChurchParent(
            churchId: childId,
            parentChurchId: saved.id,
          );
        }
        for (final childId in removedChildren) {
          await widget.repository.setChurchParent(
            churchId: childId,
            parentChurchId: null,
          );
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Updated "${saved.name}"!'
                : (widget.isCreatingParent
                      ? 'Created parent church "${saved.name}"!'
                      : (_affiliateCreator
                            ? 'Added "${saved.name}" and affiliated your profile with it!'
                            : 'Added "${saved.name}" to the church directory!')),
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

  String? _sharedFieldHelper(
    MatchProfile? parent,
    String parentValue,
    String label,
  ) {
    if (parent == null) return null;
    if (parentValue.isNotEmpty) {
      return 'Leave blank to share from ${parent.name}: $parentValue';
    }
    return 'Leave blank to inherit from ${parent.name} if added later.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedParent = _findChurchById(_selectedParentChurchId);
    final parentDetails = selectedParent?.churchDetails;
    final eligibleParents = _eligibleParentChurches;
    final eligibleChildren = _eligibleChildChurches;
    final isAddingCampus = !_isEditing && _selectedParentChurchId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing
              ? 'Edit Church'
              : (widget.isCreatingParent
                    ? 'Create Parent Church'
                    : (isAddingCampus ? 'Add a Campus' : 'Add a Church')),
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
                          : (widget.isCreatingParent
                                ? 'Create a Parent Church'
                                : (isAddingCampus
                                      ? 'Add a Campus Location'
                                      : 'Add a Local Church')),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isEditing
                          ? 'Only Church Name, City, and State are required—fill in as many optional details as you have.'
                          : (widget.isCreatingParent
                                ? 'Shared details like Website, Denomination, Phone, and Description will automatically apply to campuses that leave them blank.'
                                : (isAddingCampus && selectedParent != null
                                      ? 'Adding a campus under ${selectedParent.name}. Official beliefs and shared info (Website, Denomination, Phone, Description) inherit automatically when left blank.'
                                      : 'Only Church Name, City, and State are required. New churches start as Unverified and become Community Verified once 3+ members affiliate.')),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: widget.isCreatingParent
                            ? 'Parent Church Name *'
                            : (isAddingCampus
                                  ? 'Campus Name *'
                                  : 'Church Name *'),
                        hintText: widget.isCreatingParent
                            ? 'e.g. Mission City Church'
                            : (isAddingCampus
                                  ? 'e.g. Mission City Church — North Campus'
                                  : 'e.g. Trinity Bible Church'),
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
                      decoration: InputDecoration(
                        labelText: 'Denomination or Tradition (optional)',
                        hintText:
                            'e.g. Reformed, Baptist, Catholic, Lutheran, Non-Denominational',
                        helperText: _sharedFieldHelper(
                          selectedParent,
                          parentDetails?.denomination ?? '',
                          'denomination',
                        ),
                        helperMaxLines: 2,
                        prefixIcon: const Icon(Icons.account_balance_outlined),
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
                      decoration: InputDecoration(
                        labelText: 'Phone Number (optional)',
                        hintText: 'e.g. (512) 555-0142',
                        helperText: _sharedFieldHelper(
                          selectedParent,
                          parentDetails?.phone ?? '',
                          'phone',
                        ),
                        helperMaxLines: 2,
                        prefixIcon: const Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _websiteController,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: 'Website (optional)',
                        hintText: 'e.g. https://trinitybible.org',
                        helperText: _sharedFieldHelper(
                          selectedParent,
                          parentDetails?.websiteUrl ?? '',
                          'website',
                        ),
                        helperMaxLines: 2,
                        prefixIcon: const Icon(Icons.language_outlined),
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
                      decoration: InputDecoration(
                        labelText: 'Short Description (optional)',
                        hintText:
                            'e.g. Neighborhood church focused on Scripture, prayer, and community.',
                        helperText: _sharedFieldHelper(
                          selectedParent,
                          selectedParent?.bio ?? '',
                          'description',
                        ),
                        helperMaxLines: 2,
                      ),
                    ),
                    if (!widget.isCreatingParent) ...[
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
                          initiallyExpanded:
                              _selectedParentChurchId != null ||
                              _hasSelectedChildren,
                          shape: const Border(),
                          collapsedShape: const Border(),
                          leading: const Icon(Icons.account_tree_outlined),
                          title: const Text('Multi-Campus Church? (Optional)'),
                          subtitle: Text(
                            selectedParent != null
                                ? 'Campus of ${selectedParent.name}'
                                : (_hasSelectedChildren
                                      ? 'Parent of ${_selectedChildIds.length} ${_selectedChildIds.length == 1 ? 'campus' : 'campuses'}'
                                      : 'Most churches can leave this blank (None).'),
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            16,
                          ),
                          children: [
                            if (!_hasSelectedChildren) ...[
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
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: OutlinedButton.icon(
                                  onPressed: _isSubmitting
                                      ? null
                                      : _openCreateParentChurch,
                                  icon: const Icon(
                                    Icons.add_business_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Create New Parent Church'),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Leave as "None" for standalone churches. Campuses inherit official beliefs and shared fields (Website, Denomination, Phone, Description) when left blank, while keeping their own address & Maps link.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            if (_selectedParentChurchId == null &&
                                eligibleChildren.isNotEmpty) ...[
                              if (!_hasSelectedChildren)
                                const Divider(height: 24),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Child Campuses',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _isSubmitting
                                        ? null
                                        : _openSelectExistingCampuses,
                                    icon: const Icon(
                                      Icons.checklist_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _selectedChildIds.isEmpty
                                          ? 'Select Existing Campuses'
                                          : 'Manage (${_selectedChildIds.length})',
                                    ),
                                  ),
                                ],
                              ),
                              if (_selectedChildIds.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    for (final childId in _selectedChildIds)
                                      if (_findChurchById(childId) != null)
                                        InputChip(
                                          label: Text(
                                            _findChurchById(childId)!.name,
                                          ),
                                          onDeleted: _isSubmitting
                                              ? null
                                              : () {
                                                  setState(() {
                                                    _selectedChildIds.remove(
                                                      childId,
                                                    );
                                                  });
                                                },
                                        ),
                                  ],
                                ),
                              ] else ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Already added campus locations earlier? Select them here to group them under this parent church.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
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
                                  : (widget.isCreatingParent
                                        ? 'Create Parent Church'
                                        : (isAddingCampus
                                              ? 'Add Campus'
                                              : 'Add Church'))),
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
