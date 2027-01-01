import 'package:material_ui/material_ui.dart';

import '../models/match_profile.dart';
import '../models/question.dart';
import '../models/user_profile.dart';
import '../repositories/doctrine_repository.dart';
import '../services/matching_service.dart';
import 'add_church_screen.dart';
import 'match_detail_screen.dart';

class MatchDiscoveryScreen extends StatefulWidget {
  const MatchDiscoveryScreen({
    super.key,
    required this.repository,
    required this.username,
    required this.questions,
    required this.userResponses,
  });

  final DoctrineRepository repository;
  final String username;
  final List<Question> questions;
  final Map<String, QuestionResponse> userResponses;

  @override
  State<MatchDiscoveryScreen> createState() => _MatchDiscoveryScreenState();
}

class _MatchDiscoveryScreenState extends State<MatchDiscoveryScreen> {
  MatchSortMode _sortMode = MatchSortMode.mutual;
  List<ProfileMatchResult> _allResults = const [];
  Set<String> _connectedIds = <String>{};
  UserProfile? _currentUser;
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  Future<void> _loadMatches() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final results = await Future.wait<dynamic>([
        widget.repository.fetchMatchProfiles(),
        widget.repository.fetchConnectedIds(),
        widget.repository.fetchCurrentProfile(),
      ]);
      if (!mounted) return;
      final profiles = results[0] as List<MatchProfile>;
      final connected = results[1] as Set<String>;
      final currentUser = results[2] as UserProfile;

      setState(() {
        _allResults = MatchingService.calculateProfileMatches(
          questions: widget.questions,
          userResponses: widget.userResponses,
          profiles: profiles,
          sortMode: _sortMode,
        );
        _connectedIds = connected;
        _currentUser = currentUser;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load matches from the database.';
        _isLoading = false;
      });
    }
  }

  void _updateSortMode(MatchSortMode mode) {
    if (mode == _sortMode) return;
    setState(() {
      _sortMode = mode;
      _allResults = MatchingService.sortProfileMatches(_allResults, _sortMode);
    });
  }

  Future<void> _toggleConnected(MatchProfile profile) async {
    final nowConnected = !_connectedIds.contains(profile.id);
    setState(() {
      if (nowConnected) {
        _connectedIds.add(profile.id);
      } else {
        _connectedIds.remove(profile.id);
      }
    });

    try {
      await widget.repository.setConnection(
        profile: profile,
        connected: nowConnected,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (nowConnected) {
          _connectedIds.remove(profile.id);
        } else {
          _connectedIds.add(profile.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update connection in the database.'),
        ),
      );
    }
  }

  List<MatchProfile> get _allChurches => _allResults
      .where((r) => r.profile.kind == MatchKind.church)
      .map((r) => r.profile)
      .toList();

  List<ProfileMatchResult> _campusesFor(String parentChurchId) => _allResults
      .where(
        (r) =>
            r.profile.kind == MatchKind.church &&
            r.profile.parentChurchId == parentChurchId,
      )
      .toList();

  Future<void> _openDetail(ProfileMatchResult result) async {
    final parentId = result.profile.id;
    final churchUpdated = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) => MatchDetailScreen(
          result: result,
          isConnected: _connectedIds.contains(result.profile.id),
          onToggleConnected: () => _toggleConnected(result.profile),
          repository: widget.repository,
          currentUser: _currentUser,
          campusResults: _campusesFor(parentId),
          allChurches: _allChurches,
          connectedIds: _connectedIds,
          onToggleProfileConnected: _toggleConnected,
          onRefreshCampuses: () async {
            await _loadMatches();
            return _campusesFor(parentId);
          },
        ),
      ),
    );
    if (churchUpdated == true && mounted) {
      await _loadMatches();
    }
  }

  Future<void> _openAddChurch() async {
    final created = await Navigator.push<MatchProfile?>(
      context,
      MaterialPageRoute<MatchProfile?>(
        builder: (context) => AddChurchScreen(
          repository: widget.repository,
          existingChurches: _allChurches,
          currentUser: _currentUser,
        ),
      ),
    );
    if (created != null && mounted) {
      await _loadMatches();
    }
  }

  IconData _verificationIcon(ChurchVerificationStatus status) {
    return switch (status) {
      ChurchVerificationStatus.claimed => Icons.verified,
      ChurchVerificationStatus.communityVerified => Icons.verified_user_outlined,
      ChurchVerificationStatus.unverified => Icons.hourglass_bottom_outlined,
    };
  }

  IconData _sourceIcon(AnswerSource source) {
    return switch (source) {
      AnswerSource.officialStaff => Icons.verified_outlined,
      AnswerSource.compiledMembers => Icons.groups_outlined,
      AnswerSource.individual => Icons.person_outline,
    };
  }

  Widget _buildMatchList(
    BuildContext context,
    List<ProfileMatchResult> results, {
    required String emptyMessage,
  }) {
    final theme = Theme.of(context);

    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          itemCount: results.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final result = results[index];
            final profile = result.profile;
            final matchesYouPercent = (result.matchesYou * 100).round();
            final youMatchThemPercent = result.youMatchThem == null
                ? null
                : (result.youMatchThem! * 100).round();
            final mutualPercent = (result.mutualMatch * 100).round();
            final isConnected = _connectedIds.contains(profile.id);
            final isChurch = profile.kind == MatchKind.church;
            final campuses = isChurch
                ? _campusesFor(profile.id)
                : const <ProfileMatchResult>[];
            final sharedLabel = result.sharedQuestionCount == 1
                ? '1 shared question'
                : '${result.sharedQuestionCount} shared questions';

            return Card(
              elevation: 0,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: InkWell(
                onTap: () => _openDetail(result),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            backgroundColor: isChurch
                                ? theme.colorScheme.primaryContainer
                                : theme.colorScheme.secondaryContainer,
                            child: Icon(
                              isChurch
                                  ? Icons.church_outlined
                                  : Icons.person_outline,
                              color: isChurch
                                  ? theme.colorScheme.onPrimaryContainer
                                  : theme.colorScheme.onSecondaryContainer,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  profile.subtitle,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              result.sharedQuestionCount == 0
                                  ? 'No answers yet'
                                  : '$matchesYouPercent% matches you',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (youMatchThemPercent != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'You match them $youMatchThemPercent% · Mutual $mutualPercent%',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ] else if (result.hasDualChurchScores) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Official Staff ${(result.officialMatchesYou! * 100).round()}% · Compiled Members (${profile.affiliatedMemberCount ?? 0}) ${(result.compiledMatchesYou! * 100).round()}%',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      if (profile.bio.isNotEmpty)
                        Text(
                          profile.bio,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (isChurch && profile.verificationStatus != null)
                            Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: Icon(
                                _verificationIcon(profile.verificationStatus!),
                                size: 16,
                              ),
                              label: Text(
                                profile.verificationStatus!.badgeLabel,
                              ),
                            ),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            avatar: Icon(
                              _sourceIcon(profile.answerSource),
                              size: 16,
                            ),
                            label: Text(profile.sourceLabel),
                          ),
                          if (isChurch && campuses.isNotEmpty)
                            Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: const Icon(
                                Icons.account_tree_outlined,
                                size: 16,
                              ),
                              label: Text(
                                campuses.length == 1
                                    ? '1 campus'
                                    : '${campuses.length} campuses',
                              ),
                            ),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            avatar: const Icon(Icons.quiz_outlined, size: 16),
                            label: Text(sharedLabel),
                          ),
                          if (isConnected)
                            Chip(
                              visualDensity: VisualDensity.compact,
                              backgroundColor:
                                  theme.colorScheme.tertiaryContainer,
                              avatar: Icon(
                                isChurch
                                    ? Icons.bookmark_added_outlined
                                    : Icons.mark_chat_read_outlined,
                                size: 16,
                                color: theme.colorScheme.onTertiaryContainer,
                              ),
                              label: Text(
                                isChurch ? 'Saved' : 'Invitation Sent',
                                style: TextStyle(
                                  color: theme.colorScheme.onTertiaryContainer,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final churchIds = _allResults
        .where((r) => r.profile.kind == MatchKind.church)
        .map((r) => r.profile.id)
        .toSet();
    bool isGroupedCampus(ProfileMatchResult r) =>
        r.profile.isCampus && churchIds.contains(r.profile.parentChurchId);

    final topLevelResults = _allResults
        .where((r) => !isGroupedCampus(r))
        .toList();
    final churchResults = topLevelResults
        .where((r) => r.profile.kind == MatchKind.church)
        .toList();
    final personResults = topLevelResults
        .where((r) => r.profile.kind == MatchKind.person)
        .toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Discover Matches'),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'Add a Church',
              onPressed: _openAddChurch,
              icon: const Icon(Icons.add_business_outlined),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'All'),
              Tab(text: 'Churches'),
              Tab(text: 'People'),
            ],
          ),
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
                        onPressed: _loadMatches,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : Column(
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            Text(
                              'Sort by',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            SegmentedButton<MatchSortMode>(
                              showSelectedIcon: false,
                              segments: const [
                                ButtonSegment<MatchSortMode>(
                                  value: MatchSortMode.mutual,
                                  label: Text('Mutual'),
                                  icon: Icon(Icons.sync_alt, size: 16),
                                ),
                                ButtonSegment<MatchSortMode>(
                                  value: MatchSortMode.matchesYou,
                                  label: Text('Matches You'),
                                  icon: Icon(
                                    Icons.person_search_outlined,
                                    size: 16,
                                  ),
                                ),
                              ],
                              selected: {_sortMode},
                              onSelectionChanged: (selection) {
                                _updateSortMode(selection.first);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildMatchList(
                          context,
                          topLevelResults,
                          emptyMessage: 'No matches available yet.',
                        ),
                        _buildMatchList(
                          context,
                          churchResults,
                          emptyMessage: 'No churches found yet.',
                        ),
                        _buildMatchList(
                          context,
                          personResults,
                          emptyMessage:
                              'No other members have joined yet. Invite a friend or create a second test account to see two-way people matching in action!',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
