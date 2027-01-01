import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/match_profile.dart';
import '../models/question.dart';
import '../models/user_profile.dart';
import '../repositories/doctrine_repository.dart';
import '../services/matching_service.dart';
import 'add_church_screen.dart';

class MatchDetailScreen extends StatefulWidget {
  const MatchDetailScreen({
    super.key,
    required this.result,
    required this.isConnected,
    required this.onToggleConnected,
    this.repository,
    this.currentUser,
    this.campusResults = const [],
    this.parentChurch,
    this.allChurches = const [],
    this.connectedIds = const {},
    this.onToggleProfileConnected,
    this.onRefreshCampuses,
  });

  final ProfileMatchResult result;
  final bool isConnected;
  final VoidCallback onToggleConnected;
  final DoctrineRepository? repository;
  final UserProfile? currentUser;

  /// Child campuses belonging to this church (non-empty for multi-campus parent
  /// churches).
  final List<ProfileMatchResult> campusResults;

  /// Parent church when this screen is displaying a campus.
  final MatchProfile? parentChurch;

  /// Full church list passed into [AddChurchScreen] for editing/adding campuses.
  final List<MatchProfile> allChurches;

  /// Currently saved/connected profile IDs (used when opening a child campus).
  final Set<String> connectedIds;

  /// Toggles connection state for an arbitrary child campus profile.
  final Future<void> Function(MatchProfile profile)? onToggleProfileConnected;

  /// Refreshes parent matches and returns updated child campus results.
  final Future<List<ProfileMatchResult>> Function()? onRefreshCampuses;

  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  late bool _isConnected;
  late MatchProfile _profile;
  MatchProfile? _parentChurch;
  late List<MatchProfile> _allChurches;
  late List<ProfileMatchResult> _campuses;
  late Set<String> _connectedIds;
  bool _churchWasUpdated = false;

  @override
  void initState() {
    super.initState();
    _isConnected = widget.isConnected;
    _profile = widget.result.profile;
    _parentChurch = widget.parentChurch;
    _allChurches = List<MatchProfile>.of(widget.allChurches);
    _campuses = List<ProfileMatchResult>.of(widget.campusResults);
    _connectedIds = Set<String>.of(widget.connectedIds);
  }

  bool get _canEditChurch =>
      widget.repository != null &&
      _profile.canBeEditedBy(
        widget.currentUser,
        parentChurch: _parentChurch,
      );

  bool get _canAddCampus =>
      widget.repository != null && _profile.canAddCampusBy(widget.currentUser);

  List<MatchProfile> get _eligibleExistingCampuses {
    return _allChurches.where((c) {
      if (c.kind != MatchKind.church) return false;
      if (c.id == _profile.id) return false;
      if (c.isCampus) return false;
      final hasOwnChildren = _allChurches.any(
        (other) => other.parentChurchId == c.id,
      );
      if (hasOwnChildren) return false;
      if (widget.currentUser != null && !c.canBeEditedBy(widget.currentUser)) {
        return false;
      }
      return true;
    }).toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<void> _refreshChurchesAndCampuses() async {
    final repo = widget.repository;
    if (repo != null) {
      final freshChurches = await repo.fetchChurches();
      if (mounted) {
        _allChurches = freshChurches;
        for (final c in freshChurches) {
          if (c.id == _profile.id) {
            _profile = c;
          }
          if (_profile.parentChurchId != null &&
              c.id == _profile.parentChurchId) {
            _parentChurch = c;
          }
        }
      }
    }
    if (widget.onRefreshCampuses != null) {
      final refreshed = await widget.onRefreshCampuses!();
      if (mounted) {
        setState(() {
          _campuses = refreshed;
        });
      }
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openEditChurch() async {
    final repo = widget.repository;
    if (repo == null) return;

    final updated = await Navigator.push<MatchProfile?>(
      context,
      MaterialPageRoute<MatchProfile?>(
        builder: (context) => AddChurchScreen(
          repository: repo,
          existingChurches: _allChurches,
          initialChurch: _profile,
          currentUser: widget.currentUser,
        ),
      ),
    );

    if (updated != null && mounted) {
      _churchWasUpdated = true;
      await _refreshChurchesAndCampuses();
      if (!mounted) return;
      final parent = _parentChurch;
      final resolved = parent != null && updated.parentChurchId == parent.id
          ? updated.withInheritedParent(parent)
          : _profile;
      setState(() {
        _profile = resolved;
      });
    }
  }

  Future<void> _openAddCampus() async {
    final repo = widget.repository;
    if (repo == null) return;

    final created = await Navigator.push<MatchProfile?>(
      context,
      MaterialPageRoute<MatchProfile?>(
        builder: (context) => AddChurchScreen(
          repository: repo,
          existingChurches: _allChurches,
          initialParentChurchId: _profile.id,
          currentUser: widget.currentUser,
        ),
      ),
    );

    if (created != null && mounted) {
      _churchWasUpdated = true;
      await _refreshChurchesAndCampuses();
    }
  }

  Future<void> _openLinkExistingCampuses() async {
    final repo = widget.repository;
    if (repo == null) return;

    final candidates = _eligibleExistingCampuses;
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No standalone churches you can edit are available to link.',
          ),
        ),
      );
      return;
    }

    final selectedIds = <String>{};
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
                      'Link Existing Campuses',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Select existing churches to group as campuses under ${_profile.name}.',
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
                                    value: selectedIds.contains(church.id),
                                    onChanged: (checked) {
                                      setModalState(() {
                                        if (checked == true) {
                                          selectedIds.add(church.id);
                                        } else {
                                          selectedIds.remove(church.id);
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
                          onPressed: selectedIds.isEmpty
                              ? null
                              : () => Navigator.pop(sheetContext, selectedIds),
                          child: Text(
                            selectedIds.isEmpty
                                ? 'Link Selected'
                                : 'Link (${selectedIds.length})',
                          ),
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

    if (confirmed == null || confirmed.isEmpty || !mounted) return;

    try {
      for (final childId in confirmed) {
        await repo.setChurchParent(
          churchId: childId,
          parentChurchId: _profile.id,
        );
      }
      if (!mounted) return;
      _churchWasUpdated = true;
      await _refreshChurchesAndCampuses();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Linked ${confirmed.length} ${confirmed.length == 1 ? 'campus' : 'campuses'} under ${_profile.name}.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not link the selected campuses right now.'),
        ),
      );
    }
  }

  Future<void> _openCreateParentChurch() async {
    final repo = widget.repository;
    if (repo == null) return;

    final details = _profile.churchDetails ?? const ChurchDetails();
    final createdParent = await Navigator.push<MatchProfile?>(
      context,
      MaterialPageRoute<MatchProfile?>(
        builder: (context) => AddChurchScreen(
          repository: repo,
          existingChurches: _allChurches,
          currentUser: widget.currentUser,
          isCreatingParent: true,
          defaultAffiliate: false,
          prefillCity: details.city,
          prefillState: details.state,
          prefillDenomination: details.denomination,
          prefillPhone: details.phone,
          prefillWebsiteUrl: details.websiteUrl,
          prefillBio: _profile.bio,
        ),
      ),
    );

    if (createdParent == null || !mounted) return;

    try {
      final parentDetails = createdParent.churchDetails ?? const ChurchDetails();
      // Link this church as a campus and clear shared fields that now match
      // the parent so they inherit live, while preserving campus location data.
      await repo.updateChurch(
        churchId: _profile.id,
        name: _profile.name,
        address: details.address,
        city: details.city,
        state: details.state,
        zipCode: details.zipCode,
        googleBusinessUrl: details.googleBusinessUrl,
        denomination: details.denomination == parentDetails.denomination
            ? ''
            : details.denomination,
        phone: details.phone == parentDetails.phone ? '' : details.phone,
        websiteUrl: details.websiteUrl == parentDetails.websiteUrl
            ? ''
            : details.websiteUrl,
        bio: _profile.bio == createdParent.bio ? '' : _profile.bio,
        parentChurchId: createdParent.id,
        updateParentChurch: true,
      );

      if (!mounted) return;
      _churchWasUpdated = true;
      _parentChurch = createdParent;
      await _refreshChurchesAndCampuses();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Created "${createdParent.name}" and linked "${_profile.name}" as a campus!',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Parent church created, but could not automatically link this campus.',
          ),
        ),
      );
    }
  }

  Future<void> _openCampusDetail(ProfileMatchResult campusResult) async {
    final campusProfile = campusResult.profile;
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) => MatchDetailScreen(
          result: campusResult,
          isConnected: _connectedIds.contains(campusProfile.id),
          onToggleConnected: () {
            setState(() {
              if (_connectedIds.contains(campusProfile.id)) {
                _connectedIds.remove(campusProfile.id);
              } else {
                _connectedIds.add(campusProfile.id);
              }
            });
            widget.onToggleProfileConnected?.call(campusProfile);
          },
          repository: widget.repository,
          currentUser: widget.currentUser,
          parentChurch: _profile,
          allChurches: _allChurches,
        ),
      ),
    );

    if (updated == true && mounted) {
      _churchWasUpdated = true;
      await _refreshChurchesAndCampuses();
    }
  }

  void _handleActionTap() {
    widget.onToggleConnected();
    setState(() {
      _isConnected = !_isConnected;
    });

    final profile = _profile;
    final isChurch = profile.kind == MatchKind.church;
    final message = isChurch
        ? (_isConnected
              ? 'Saved ${profile.name} to your churches.'
              : 'Removed ${profile.name} from saved churches.')
        : (_isConnected
              ? 'Match invitation sent to ${profile.name}! Chat arrives in a future milestone.'
              : 'Cancelled invitation to ${profile.name}.');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openExternalLink(String rawUri) async {
    final uri = Uri.tryParse(rawUri);
    if (uri == null) return;
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $rawUri')),
      );
    }
  }

  Widget _buildChurchDetailsCard(
    BuildContext context,
    ChurchDetails details,
  ) {
    final theme = Theme.of(context);
    final parentName = _parentChurch?.name ?? _profile.parentChurchName;

    String withSharedLabel(String value, bool inherited) {
      if (!inherited || parentName == null) return value;
      return '$value · Shared with $parentName';
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Church Information',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_canEditChurch)
                  TextButton.icon(
                    onPressed: _openEditChurch,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (details.denomination.isNotEmpty)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.account_balance_outlined),
                title: const Text('Denomination / Tradition'),
                subtitle: Text(
                  withSharedLabel(
                    details.denomination,
                    _profile.isDenominationInherited,
                  ),
                ),
              ),
            if (details.formattedFullAddress.isNotEmpty)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.location_on_outlined),
                title: const Text('Address'),
                subtitle: Text(details.formattedFullAddress),
              ),
            if (details.phone.isNotEmpty)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.phone_outlined),
                title: const Text('Phone'),
                subtitle: Text(
                  withSharedLabel(details.phone, _profile.isPhoneInherited),
                ),
                trailing: const Icon(Icons.call_made, size: 18),
                onTap: () {
                  final digits = details.phone.replaceAll(
                    RegExp(r'[^0-9+]'),
                    '',
                  );
                  if (digits.isNotEmpty) {
                    _openExternalLink('tel:$digits');
                  }
                },
              ),
            if (details.websiteUrl.isNotEmpty)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.language_outlined),
                title: const Text('Website'),
                subtitle: Text(
                  withSharedLabel(
                    details.websiteUrl,
                    _profile.isWebsiteInherited,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => _openExternalLink(details.websiteUrl),
              ),
            if (details.googleBusinessUrl.isNotEmpty)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.map_outlined),
                title: const Text('Google Business Page'),
                subtitle: const Text('Open in Google Maps'),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => _openExternalLink(details.googleBusinessUrl),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCampusesCard(BuildContext context) {
    final theme = Theme.of(context);
    final canLinkExisting =
        _canAddCampus && _eligibleExistingCampuses.isNotEmpty;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  _campuses.isEmpty
                      ? 'Multi-Campus / Campuses'
                      : 'Campuses (${_campuses.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Wrap(
                  spacing: 4,
                  children: [
                    if (canLinkExisting)
                      TextButton.icon(
                        onPressed: _openLinkExistingCampuses,
                        icon: const Icon(Icons.link, size: 18),
                        label: const Text('Link Existing'),
                      ),
                    if (_canAddCampus)
                      TextButton.icon(
                        onPressed: _openAddCampus,
                        icon: const Icon(
                          Icons.add_location_alt_outlined,
                          size: 18,
                        ),
                        label: const Text('Add Campus'),
                      ),
                  ],
                ),
              ],
            ),
            if (_campuses.isEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Add or link campuses if this is a parent church, or create a parent church if this location is one campus of a larger church.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (_canEditChurch) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _openCreateParentChurch,
                    icon: const Icon(Icons.account_tree_outlined, size: 18),
                    label: const Text('Create Parent Church'),
                  ),
                ),
              ],
            ] else ...[
              const SizedBox(height: 8),
              for (final campusResult in _campuses) ...[
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(
                    campusResult.profile.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    [
                      if (campusResult.profile.churchDetails?.cityStateZip
                              .isNotEmpty ==
                          true)
                        campusResult.profile.churchDetails!.cityStateZip
                      else if (campusResult.profile.subtitle.isNotEmpty)
                        campusResult.profile.subtitle,
                      '${campusResult.profile.affiliatedMemberCount ?? 0} ${(campusResult.profile.affiliatedMemberCount ?? 0) == 1 ? 'member' : 'members'}',
                      if (campusResult.sharedQuestionCount > 0)
                        '${(campusResult.matchesYou * 100).round()}% match',
                    ].join(' · '),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openCampusDetail(campusResult),
                ),
              ],
              if (!_profile.allowCommunityCampuses) ...[
                const SizedBox(height: 4),
                Text(
                  'Campus additions are managed by church staff.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPersonDetailsCard(
    BuildContext context,
    PersonDetails details,
  ) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Member Information',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (details.displayName.isNotEmpty)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Name'),
                subtitle: Text(details.displayName),
              ),
            if (details.address.isNotEmpty || details.zipCode.isNotEmpty)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.home_outlined),
                title: const Text('Address'),
                subtitle: Text(details.formattedFullAddress),
              )
            else if (details.locationLabel.isNotEmpty)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.location_city_outlined),
                title: const Text('Location'),
                subtitle: Text(details.locationLabel),
              ),
            if (details.denominationBackground.isNotEmpty)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.account_balance_outlined),
                title: const Text('Theological Background'),
                subtitle: Text(details.denominationBackground),
              ),
            if (details.lookingFor.isNotEmpty)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.forum_outlined),
                title: const Text('Looking For'),
                subtitle: Text(details.lookingFor),
              ),
            if (details.phone.isNotEmpty)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.phone_outlined),
                title: const Text('Phone'),
                subtitle: Text(details.phone),
                trailing: const Icon(Icons.call_made, size: 18),
                onTap: () {
                  final digits = details.phone.replaceAll(
                    RegExp(r'[^0-9+]'),
                    '',
                  );
                  if (digits.isNotEmpty) {
                    _openExternalLink('tel:$digits');
                  }
                },
              ),
            for (final entry in details.socialLinks.entries)
              if (entry.value.trim().isNotEmpty)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_socialIcon(entry.key)),
                  title: Text(_socialLabel(entry.key)),
                  subtitle: Text(
                    entry.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _openExternalLink(entry.value),
                ),
          ],
        ),
      ),
    );
  }

  String _socialLabel(String key) {
    return switch (key) {
      'website' => 'Website / Blog',
      'instagram' => 'Instagram',
      'facebook' => 'Facebook',
      'x' => 'X / Twitter',
      _ => key,
    };
  }

  IconData _socialIcon(String key) {
    return switch (key) {
      'website' => Icons.language_outlined,
      'instagram' => Icons.camera_alt_outlined,
      'facebook' => Icons.public,
      'x' => Icons.alternate_email,
      _ => Icons.link,
    };
  }

  String _comparisonLabel(QuestionComparison comparison) {
    if (comparison.userResponse.importance == QuestionImportance.irrelevant) {
      return 'Not Weighted';
    }
    final percent = (comparison.compatibility * 100).round();
    if (percent == 100) return 'Exact Match · 100%';
    if (percent == 80) return 'Acceptable · 80%';
    if (percent > 0) return 'Partial · $percent%';
    return 'Different View · 0%';
  }

  Widget _buildScoreBar({
    required BuildContext context,
    required String label,
    required double value,
  }) {
    final theme = Theme.of(context);
    final percent = (value * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$percent%',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = widget.result;
    final profile = _profile;
    final isChurch = profile.kind == MatchKind.church;
    final matchesYouPercent = (result.matchesYou * 100).round();
    final mutualPercent = (result.mutualMatch * 100).round();
    final sharedText = result.sharedQuestionCount == 1
        ? '1 shared question'
        : '${result.sharedQuestionCount} shared questions';

    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.pop(context, _churchWasUpdated);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(profile.name),
          centerTitle: true,
          actions: [
            if (_canEditChurch)
              IconButton(
                tooltip: 'Edit Church',
                onPressed: _openEditChurch,
                icon: const Icon(Icons.edit_outlined),
              ),
          ],
        ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    elevation: 0,
                    color: theme.colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: theme.colorScheme.primary,
                                child: Icon(
                                  isChurch
                                      ? Icons.church_outlined
                                      : Icons.person_outline,
                                  color: theme.colorScheme.onPrimary,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      profile.name,
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: theme
                                                .colorScheme
                                                .onPrimaryContainer,
                                          ),
                                    ),
                                    Text(
                                      profile.subtitle,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onPrimaryContainer,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '$matchesYouPercent%',
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.primary,
                                        ),
                                  ),
                                  Text(
                                    'matches you',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (profile.isCampus &&
                              (_parentChurch != null ||
                                  profile.parentChurchName != null)) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(
                                  Icons.account_tree_outlined,
                                  size: 16,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Campus of ${_parentChurch?.name ?? profile.parentChurchName} · Official beliefs & shared details inherited from parent church',
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: theme
                                              .colorScheme
                                              .onPrimaryContainer,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (profile.effectiveBio.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text(
                              profile.effectiveBio,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          if (isChurch && profile.verificationStatus != null)
                            Row(
                              children: [
                                Icon(
                                  profile.verificationStatus ==
                                          ChurchVerificationStatus.claimed
                                      ? Icons.verified
                                      : profile.verificationStatus ==
                                            ChurchVerificationStatus
                                                .communityVerified
                                      ? Icons.verified_user_outlined
                                      : Icons.hourglass_bottom_outlined,
                                  size: 18,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${profile.verificationStatus!.badgeLabel} — ${profile.verificationStatus!.description}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            Row(
                              children: [
                                const Icon(Icons.person_outline, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${profile.sourceLabel} — ${profile.answerSource.description}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 0,
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (result.hasDualChurchScores) ...[
                            _buildScoreBar(
                              context: context,
                              label: 'Official Staff Match',
                              value: result.officialMatchesYou!,
                            ),
                            const SizedBox(height: 14),
                            _buildScoreBar(
                              context: context,
                              label:
                                  'Compiled Members Match (${profile.affiliatedMemberCount ?? 0})',
                              value: result.compiledMatchesYou!,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Showing both official staff answers and live member-compiled scores (confidence-adjusted).',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ] else if (result.youMatchThem != null) ...[
                            _buildScoreBar(
                              context: context,
                              label: 'How well ${profile.name} matches you',
                              value: result.matchesYou,
                            ),
                            const SizedBox(height: 14),
                            _buildScoreBar(
                              context: context,
                              label: 'How well you match ${profile.name}',
                              value: result.youMatchThem!,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Mutual Match: $mutualPercent% · Based on $sharedText (confidence-adjusted)',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ] else ...[
                            _buildScoreBar(
                              context: context,
                              label: isChurch && profile.hasOfficialAnswers
                                  ? 'Official Staff Match'
                                  : isChurch
                                  ? 'Compiled Members Match (${profile.affiliatedMemberCount ?? 0})'
                                  : 'How well ${profile.name} matches you',
                              value: result.matchesYou,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Based on $sharedText (confidence-adjusted)',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (isChurch &&
                      (profile.effectiveChurchDetails.hasAnyInfo ||
                          _canEditChurch)) ...[
                    const SizedBox(height: 16),
                    _buildChurchDetailsCard(
                      context,
                      profile.effectiveChurchDetails,
                    ),
                  ] else if (!isChurch &&
                      (profile.personDetails?.hasAnyInfo ?? false)) ...[
                    const SizedBox(height: 16),
                    _buildPersonDetailsCard(context, profile.personDetails!),
                  ],
                  if (isChurch &&
                      !profile.isCampus &&
                      (_campuses.isNotEmpty ||
                          _canAddCampus ||
                          _canEditChurch)) ...[
                    const SizedBox(height: 16),
                    _buildCampusesCard(context),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _handleActionTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isConnected
                          ? theme.colorScheme.secondaryContainer
                          : theme.colorScheme.primary,
                      foregroundColor: _isConnected
                          ? theme.colorScheme.onSecondaryContainer
                          : theme.colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    icon: Icon(
                      isChurch
                          ? (_isConnected
                                ? Icons.bookmark_added
                                : Icons.bookmark_add_outlined)
                          : (_isConnected
                                ? Icons.mark_chat_read_outlined
                                : Icons.person_add_alt_1_outlined),
                    ),
                    label: Text(
                      isChurch
                          ? (_isConnected ? 'Church Saved' : 'Save Church')
                          : (_isConnected
                                ? 'Invitation Sent'
                                : 'Invite to Match & Chat'),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Topic-by-Topic Comparison',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (result.comparisons.isEmpty)
                    Text(
                      'No shared answered questions yet. Answer more questions (or affiliate members with this church) to compare views.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ...result.comparisons.map((comparison) {
                    final question = comparison.question;
                    final userOption =
                        question.options[comparison.userResponse.myAnswerIndex];
                    final sortedDistEntries =
                        comparison.targetDistribution.entries.toList()
                          ..sort((a, b) => b.value.compareTo(a.value));
                    final sortedCompiledEntries =
                        comparison.compiledDistribution.entries.toList()
                          ..sort((a, b) => b.value.compareTo(a.value));

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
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
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    question.topic,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    _comparisonLabel(comparison),
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: theme.colorScheme.primary,
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Your importance: ${comparison.userResponse.importance.label} (${comparison.userResponse.importance.multiplier}x)',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const Divider(height: 20),
                              Text(
                                'Your view',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                userOption.text,
                                style: theme.textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                isChurch && profile.hasOfficialAnswers
                                    ? 'Official church staff view'
                                    : (isChurch
                                          ? 'Compiled church member views'
                                          : '${profile.name}\'s view'),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ...sortedDistEntries.map((entry) {
                                final optionText =
                                    question.options[entry.key].text;
                                final sharePercent = (entry.value * 100)
                                    .round();
                                final showShare =
                                    isChurch && !profile.hasOfficialAnswers;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    showShare
                                        ? '$sharePercent% — $optionText'
                                        : optionText,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                );
                              }),
                              if (sortedCompiledEntries.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'Compiled church member views',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                ...sortedCompiledEntries.map((entry) {
                                  final optionText =
                                      question.options[entry.key].text;
                                  final sharePercent = (entry.value * 100)
                                      .round();
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      '$sharePercent% — $optionText',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  );
                                }),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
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
