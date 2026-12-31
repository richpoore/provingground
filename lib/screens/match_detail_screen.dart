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
  });

  final ProfileMatchResult result;
  final bool isConnected;
  final VoidCallback onToggleConnected;
  final DoctrineRepository? repository;
  final UserProfile? currentUser;

  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  late bool _isConnected;
  late MatchProfile _profile;
  bool _churchWasUpdated = false;

  @override
  void initState() {
    super.initState();
    _isConnected = widget.isConnected;
    _profile = widget.result.profile;
  }

  bool get _canEditChurch =>
      widget.repository != null && _profile.canBeEditedBy(widget.currentUser);

  Future<void> _openEditChurch() async {
    final repo = widget.repository;
    if (repo == null) return;

    final updated = await Navigator.push<MatchProfile?>(
      context,
      MaterialPageRoute<MatchProfile?>(
        builder: (context) => AddChurchScreen(
          repository: repo,
          initialChurch: _profile,
        ),
      ),
    );

    if (updated != null && mounted) {
      setState(() {
        _profile = updated;
        _churchWasUpdated = true;
      });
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
                subtitle: Text(details.denomination),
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
            if (details.websiteUrl.isNotEmpty)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.language_outlined),
                title: const Text('Website'),
                subtitle: Text(
                  details.websiteUrl,
                  maxLines: 1,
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
                          if (profile.bio.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text(
                              profile.bio,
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
                      ((profile.churchDetails?.hasAnyInfo ?? false) ||
                          _canEditChurch)) ...[
                    const SizedBox(height: 16),
                    _buildChurchDetailsCard(
                      context,
                      profile.churchDetails ?? const ChurchDetails(),
                    ),
                  ] else if (!isChurch &&
                      (profile.personDetails?.hasAnyInfo ?? false)) ...[
                    const SizedBox(height: 16),
                    _buildPersonDetailsCard(context, profile.personDetails!),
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
