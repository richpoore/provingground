import 'package:material_ui/material_ui.dart';

import '../data/sample_matches.dart';
import '../models/match_profile.dart';
import '../models/question.dart';
import '../services/matching_service.dart';
import 'match_detail_screen.dart';

class MatchDiscoveryScreen extends StatefulWidget {
  const MatchDiscoveryScreen({
    super.key,
    required this.username,
    required this.questions,
    required this.userResponses,
    this.profiles,
  });

  final String username;
  final List<Question> questions;
  final Map<String, QuestionResponse> userResponses;
  final List<MatchProfile>? profiles;

  @override
  State<MatchDiscoveryScreen> createState() => _MatchDiscoveryScreenState();
}

class _MatchDiscoveryScreenState extends State<MatchDiscoveryScreen> {
  late final List<ProfileMatchResult> _allResults;
  final Set<String> _connectedIds = {};

  @override
  void initState() {
    super.initState();
    _allResults = MatchingService.calculateProfileMatches(
      questions: widget.questions,
      userResponses: widget.userResponses,
      profiles: widget.profiles ?? sampleMatchProfiles,
    );
  }

  void _toggleConnected(MatchProfile profile) {
    setState(() {
      if (!_connectedIds.add(profile.id)) {
        _connectedIds.remove(profile.id);
      }
    });
  }

  void _openDetail(ProfileMatchResult result) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => MatchDetailScreen(
          result: result,
          isConnected: _connectedIds.contains(result.profile.id),
          onToggleConnected: () => _toggleConnected(result.profile),
        ),
      ),
    );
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
    List<ProfileMatchResult> results,
  ) {
    final theme = Theme.of(context);

    if (results.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No matches found in this category yet.'),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: results.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final result = results[index];
            final profile = result.profile;
            final percent = (result.compatibility * 100).round();
            final isConnected = _connectedIds.contains(profile.id);
            final isChurch = profile.kind == MatchKind.church;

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
                              '$percent% match',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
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
                          Chip(
                            visualDensity: VisualDensity.compact,
                            avatar: Icon(
                              _sourceIcon(profile.answerSource),
                              size: 16,
                            ),
                            label: Text(profile.sourceLabel),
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
    final churchResults = _allResults
        .where((r) => r.profile.kind == MatchKind.church)
        .toList();
    final personResults = _allResults
        .where((r) => r.profile.kind == MatchKind.person)
        .toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Discover Matches'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'All'),
              Tab(text: 'Churches'),
              Tab(text: 'People'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildMatchList(context, _allResults),
            _buildMatchList(context, churchResults),
            _buildMatchList(context, personResults),
          ],
        ),
      ),
    );
  }
}
