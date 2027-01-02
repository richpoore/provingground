import 'package:material_ui/material_ui.dart';

import '../models/match_profile.dart';
import '../models/question.dart';
import '../models/question_feedback.dart';
import '../models/user_profile.dart';
import '../repositories/doctrine_repository.dart';
import 'add_church_screen.dart';
import 'submit_question_screen.dart';

class AdminFeedbackScreen extends StatefulWidget {
  const AdminFeedbackScreen({
    super.key,
    required this.repository,
    required this.username,
  });

  final DoctrineRepository repository;
  final String username;

  @override
  State<AdminFeedbackScreen> createState() => _AdminFeedbackScreenState();
}

class _AdminFeedbackScreenState extends State<AdminFeedbackScreen> {
  List<QuestionFeedback> _feedback = const [];
  List<Question> _questions = const [];
  List<MatchProfile> _churches = const [];
  UserProfile? _currentUser;
  bool _onlyOpen = true;
  QuestionSortMode _questionSortMode = QuestionSortMode.domain;
  DoctrinalDomain? _questionDomainFilter;
  bool _flaggedQuestionsOnly = false;
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final results = await Future.wait<dynamic>([
        widget.repository.fetchAllQuestionFeedback(),
        widget.repository.fetchQuestions(),
        widget.repository.fetchChurches(),
        widget.repository.fetchCurrentProfile(),
      ]);
      if (!mounted) return;
      setState(() {
        _feedback = results[0] as List<QuestionFeedback>;
        _questions = results[1] as List<Question>;
        _churches = results[2] as List<MatchProfile>;
        _currentUser = results[3] as UserProfile;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load admin data.';
        _isLoading = false;
      });
    }
  }

  Future<void> _editChurch(MatchProfile church) async {
    final updated = await Navigator.push<MatchProfile?>(
      context,
      MaterialPageRoute<MatchProfile?>(
        builder: (context) => AddChurchScreen(
          repository: widget.repository,
          existingChurches: _churches,
          initialChurch: church,
          currentUser: _currentUser,
        ),
      ),
    );
    if (updated != null && mounted) {
      await _loadData();
    }
  }

  Future<void> _addChurchWithoutAffiliation() async {
    final created = await Navigator.push<MatchProfile?>(
      context,
      MaterialPageRoute<MatchProfile?>(
        builder: (context) => AddChurchScreen(
          repository: widget.repository,
          existingChurches: _churches,
          currentUser: _currentUser,
          defaultAffiliate: false,
        ),
      ),
    );
    if (created != null && mounted) {
      await _loadData();
    }
  }

  Question? _findQuestion(String questionId) {
    for (final q in _questions) {
      if (q.id == questionId) return q;
    }
    return null;
  }

  Future<void> _editQuestion(Question question) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) => SubmitQuestionScreen(
          repository: widget.repository,
          username: widget.username,
          initialQuestion: question,
        ),
      ),
    );
    if (updated == true && mounted) {
      await _loadData();
    }
  }

  Future<void> _setStatus(
    QuestionFeedback item,
    QuestionFeedbackStatus status,
  ) async {
    try {
      await widget.repository.updateQuestionFeedbackStatus(
        feedbackId: item.id,
        status: status,
      );
      final freshQuestions = await widget.repository.fetchQuestions();
      if (!mounted) return;
      setState(() {
        _feedback = _feedback
            .map((f) => f.id == item.id ? f.copyWith(status: status) : f)
            .toList();
        _questions = freshQuestions;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Marked feedback as ${status.label}.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update feedback status.')),
      );
    }
  }

  Color _categoryColor(ThemeData theme, QuestionFeedbackCategory category) {
    return switch (category) {
      QuestionFeedbackCategory.inappropriate => theme.colorScheme.errorContainer,
      QuestionFeedbackCategory.leadingWording =>
        theme.colorScheme.tertiaryContainer,
      QuestionFeedbackCategory.generalWording =>
        theme.colorScheme.secondaryContainer,
    };
  }

  Color _categoryTextColor(ThemeData theme, QuestionFeedbackCategory category) {
    return switch (category) {
      QuestionFeedbackCategory.inappropriate =>
        theme.colorScheme.onErrorContainer,
      QuestionFeedbackCategory.leadingWording =>
        theme.colorScheme.onTertiaryContainer,
      QuestionFeedbackCategory.generalWording =>
        theme.colorScheme.onSecondaryContainer,
    };
  }

  Widget _buildFeedbackTab(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _onlyOpen
        ? _feedback
              .where((f) => f.status == QuestionFeedbackStatus.open)
              .toList()
        : _feedback;

    return Column(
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
                    'Showing ${filtered.length} ${filtered.length == 1 ? 'item' : 'items'}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment<bool>(value: true, label: Text('Open')),
                      ButtonSegment<bool>(value: false, label: Text('All')),
                    ],
                    selected: {_onlyOpen},
                    onSelectionChanged: (selection) {
                      setState(() => _onlyOpen = selection.first);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _onlyOpen
                          ? 'No open question feedback right now.'
                          : 'No question feedback has been submitted yet.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final question = _findQuestion(item.questionId);
                        final isOpen =
                            item.status == QuestionFeedbackStatus.open;

                        return Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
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
                                  spacing: 8,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      backgroundColor: _categoryColor(
                                        theme,
                                        item.category,
                                      ),
                                      label: Text(
                                        item.category.label,
                                        style: TextStyle(
                                          color: _categoryTextColor(
                                            theme,
                                            item.category,
                                          ),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(item.status.label),
                                    ),
                                    Text(
                                      'by @${item.username}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  question?.topic ?? item.questionId,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (question != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    question.prompt,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                                if (item.comment.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: theme
                                          .colorScheme
                                          .surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      item.comment,
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (question != null)
                                      ElevatedButton.icon(
                                        onPressed: () =>
                                            _editQuestion(question),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                        ),
                                        label: const Text('Edit Question'),
                                      ),
                                    if (isOpen) ...[
                                      OutlinedButton.icon(
                                        onPressed: () => _setStatus(
                                          item,
                                          QuestionFeedbackStatus.resolved,
                                        ),
                                        icon: const Icon(
                                          Icons.check_circle_outline,
                                          size: 18,
                                        ),
                                        label: const Text('Resolve'),
                                      ),
                                      TextButton(
                                        onPressed: () => _setStatus(
                                          item,
                                          QuestionFeedbackStatus.dismissed,
                                        ),
                                        child: const Text('Dismiss'),
                                      ),
                                    ] else
                                      TextButton(
                                        onPressed: () => _setStatus(
                                          item,
                                          QuestionFeedbackStatus.open,
                                        ),
                                        child: const Text('Reopen'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildQuestionsTab(BuildContext context) {
    final theme = Theme.of(context);
    final flaggedCount = _questions.where((q) => q.isFlagged).length;

    final filtered = _questions.where((q) {
      if (_questionDomainFilter != null && q.domain != _questionDomainFilter) {
        return false;
      }
      if (_flaggedQuestionsOnly && !q.isFlagged) return false;
      return true;
    }).toList();

    final sorted = Question.sortList(filtered, _questionSortMode);

    return Column(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Text(
                        'Showing ${sorted.length} of ${_questions.length} questions',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          FilterChip(
                            selected: _flaggedQuestionsOnly,
                            onSelected: (selected) {
                              setState(() => _flaggedQuestionsOnly = selected);
                            },
                            avatar: const Icon(
                              Icons.flag_outlined,
                              size: 16,
                            ),
                            label: Text('Flagged ($flaggedCount)'),
                          ),
                          PopupMenuButton<QuestionSortMode>(
                            initialValue: _questionSortMode,
                            onSelected: (mode) {
                              setState(() => _questionSortMode = mode);
                            },
                            itemBuilder: (context) => [
                              for (final mode in QuestionSortMode.values.where(
                                (m) => m != QuestionSortMode.random,
                              ))
                                PopupMenuItem<QuestionSortMode>(
                                  value: mode,
                                  child: Row(
                                    children: [
                                      Icon(
                                        mode == _questionSortMode
                                            ? Icons.check
                                            : Icons.sort,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(mode.label),
                                    ],
                                  ),
                                ),
                            ],
                            child: Chip(
                              avatar: const Icon(Icons.sort, size: 18),
                              label: Text(
                                'Sort: ${_questionSortMode.shortLabel}',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          selected: _questionDomainFilter == null,
                          onSelected: (_) {
                            setState(() => _questionDomainFilter = null);
                          },
                          label: const Text('All Domains'),
                        ),
                        const SizedBox(width: 6),
                        for (final domain in DoctrinalDomain.values) ...[
                          ChoiceChip(
                            selected: _questionDomainFilter == domain,
                            onSelected: (_) {
                              setState(() => _questionDomainFilter = domain);
                            },
                            label: Text(domain.displayName),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: sorted.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _flaggedQuestionsOnly
                          ? 'No flagged questions match this filter.'
                          : 'No questions match this filter.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: sorted.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final question = sorted[index];

                        return Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: question.isFlagged
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.outlineVariant,
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            title: Text(
                              question.topic,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(question.prompt),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(question.domain.displayName),
                                    ),
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        '${question.answerCount} answered',
                                      ),
                                    ),
                                    if (question.feedbackCount > 0)
                                      Chip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          '${question.feedbackCount} feedback',
                                        ),
                                      ),
                                    if (question.openInappropriateFlags > 0)
                                      Chip(
                                        visualDensity: VisualDensity.compact,
                                        backgroundColor:
                                            theme.colorScheme.errorContainer,
                                        label: Text(
                                          'Inappropriate (${question.openInappropriateFlags})',
                                          style: TextStyle(
                                            color: theme
                                                .colorScheme
                                                .onErrorContainer,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    if (question.openMisleadingFlags > 0)
                                      Chip(
                                        visualDensity: VisualDensity.compact,
                                        backgroundColor:
                                            theme.colorScheme.tertiaryContainer,
                                        label: Text(
                                          'Misleading (${question.openMisleadingFlags})',
                                          style: TextStyle(
                                            color: theme
                                                .colorScheme
                                                .onTertiaryContainer,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${question.options.length} options'
                                  '${question.isCommunitySubmitted ? ' · By ${question.submittedBy}' : ' · Core'}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            trailing: IconButton(
                              tooltip: 'Edit Question',
                              onPressed: () => _editQuestion(question),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildChurchesTab(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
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
                    '${_churches.length} ${_churches.length == 1 ? 'church' : 'churches'}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _addChurchWithoutAffiliation,
                    icon: const Icon(Icons.add_business_outlined, size: 18),
                    label: const Text('Add Church'),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: _churches.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No churches in the directory yet.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _churches.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final church = _churches[index];
                        final status = church.verificationStatus?.badgeLabel;
                        final location =
                            church.churchDetails?.cityStateZip ??
                            church.subtitle;
                        final denom =
                            church.churchDetails?.denomination ?? '';
                        MatchProfile? parentChurch;
                        if (church.parentChurchId != null) {
                          for (final c in _churches) {
                            if (c.id == church.parentChurchId) {
                              parentChurch = c;
                              break;
                            }
                          }
                        }
                        final campusCount = _churches
                            .where((c) => c.parentChurchId == church.id)
                            .length;

                        return Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: Icon(
                              church.isCampus
                                  ? Icons.location_on_outlined
                                  : Icons.church_outlined,
                            ),
                            title: Text(
                              church.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (parentChurch != null)
                                  Text(
                                    'Campus of ${parentChurch.name}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                if (location.isNotEmpty || denom.isNotEmpty)
                                  Text(
                                    [
                                      if (location.isNotEmpty) location,
                                      if (denom.isNotEmpty) denom,
                                    ].join(' · '),
                                  ),
                                const SizedBox(height: 4),
                                Text(
                                  [
                                    ?status,
                                    church.sourceLabel,
                                    if (campusCount > 0)
                                      '$campusCount ${campusCount == 1 ? 'campus' : 'campuses'}',
                                    if (!church.isCampus &&
                                        !church.allowCommunityCampuses)
                                      'Campuses locked',
                                  ].join(' · '),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            trailing: IconButton(
                              tooltip: 'Edit ${church.name}',
                              onPressed: () => _editChurch(church),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            onTap: () => _editChurch(church),
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Feedback'),
              Tab(text: 'Questions'),
              Tab(text: 'Churches'),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_loadError!),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _loadData,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            : TabBarView(
                children: [
                  _buildFeedbackTab(context),
                  _buildQuestionsTab(context),
                  _buildChurchesTab(context),
                ],
              ),
      ),
    );
  }
}
