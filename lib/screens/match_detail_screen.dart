import 'package:material_ui/material_ui.dart';

import '../models/match_profile.dart';
import '../models/question.dart';
import '../services/matching_service.dart';

class MatchDetailScreen extends StatefulWidget {
  const MatchDetailScreen({
    super.key,
    required this.result,
    required this.isConnected,
    required this.onToggleConnected,
  });

  final ProfileMatchResult result;
  final bool isConnected;
  final VoidCallback onToggleConnected;

  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  late bool _isConnected;

  @override
  void initState() {
    super.initState();
    _isConnected = widget.isConnected;
  }

  void _handleActionTap() {
    widget.onToggleConnected();
    setState(() {
      _isConnected = !_isConnected;
    });

    final profile = widget.result.profile;
    final isChurch = profile.kind == MatchKind.church;
    final message = isChurch
        ? (_isConnected
              ? 'Saved ${profile.name} to your churches.'
              : 'Removed ${profile.name} from saved churches.')
        : (_isConnected
              ? 'Match invitation sent to ${profile.name}! Chat arrives in Milestone 4.'
              : 'Cancelled invitation to ${profile.name}.');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = widget.result.profile;
    final isChurch = profile.kind == MatchKind.church;
    final overallPercent = (widget.result.compatibility * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: Text(profile.name),
        centerTitle: true,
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
                              Text(
                                '$overallPercent%',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            profile.bio,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(
                                profile.answerSource ==
                                        AnswerSource.officialStaff
                                    ? Icons.verified_outlined
                                    : profile.answerSource ==
                                          AnswerSource.compiledMembers
                                    ? Icons.groups_outlined
                                    : Icons.person_outline,
                                size: 18,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${profile.sourceLabel} — ${profile.answerSource.description}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onPrimaryContainer,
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
                  ...widget.result.comparisons.map((comparison) {
                    final question = comparison.question;
                    final userOption =
                        question.options[comparison.userResponse.myAnswerIndex];
                    final sortedDistEntries =
                        comparison.targetDistribution.entries.toList()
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
                                profile.answerSource ==
                                        AnswerSource.compiledMembers
                                    ? 'Compiled church member views'
                                    : (isChurch
                                          ? 'Official church staff view'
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
                                    profile.answerSource ==
                                    AnswerSource.compiledMembers;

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
    );
  }
}
