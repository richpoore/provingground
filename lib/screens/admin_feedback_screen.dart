import 'package:material_ui/material_ui.dart';

import '../models/question.dart';
import '../models/question_feedback.dart';
import '../repositories/doctrine_repository.dart';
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
  bool _onlyOpen = true;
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
      ]);
      if (!mounted) return;
      setState(() {
        _feedback = results[0] as List<QuestionFeedback>;
        _questions = results[1] as List<Question>;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load question feedback.';
        _isLoading = false;
      });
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
      if (!mounted) return;
      setState(() {
        _feedback = _feedback
            .map((f) => f.id == item.id ? f.copyWith(status: status) : f)
            .toList();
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

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: _questions.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final question = _questions[index];
            final openCount = _feedback
                .where(
                  (f) =>
                      f.questionId == question.id &&
                      f.status == QuestionFeedbackStatus.open,
                )
                .length;

            return Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                title: Text(
                  question.topic,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(question.prompt),
                    const SizedBox(height: 6),
                    Text(
                      '${question.options.length} options'
                      '${question.isCommunitySubmitted ? ' · By ${question.submittedBy}' : ' · Core'}'
                      '${openCount > 0 ? ' · $openCount open feedback' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: openCount > 0
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurfaceVariant,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Question Feedback & Editor'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Feedback Queue'),
              Tab(text: 'All Questions'),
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
                ],
              ),
      ),
    );
  }
}
