import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/question.dart';
import '../models/question_feedback.dart';
import '../repositories/doctrine_repository.dart';
import '../services/matching_service.dart';
import 'results_screen.dart';

class QuestionEngineScreen extends StatefulWidget {
  const QuestionEngineScreen({
    super.key,
    required this.repository,
    required this.username,
    required this.questions,
    this.initialResponses = const {},
  });

  final DoctrineRepository repository;
  final String username;
  final List<Question> questions;
  final Map<String, QuestionResponse> initialResponses;

  @override
  State<QuestionEngineScreen> createState() => _QuestionEngineScreenState();
}

class _QuestionEngineScreenState extends State<QuestionEngineScreen> {
  int _currentIndex = 0;
  late final Map<String, QuestionResponse> _responses;
  late final Set<String> _savedQuestionIds;
  final Set<String> _dirtyQuestionIds = <String>{};
  late List<Question> _allQuestions;
  late List<Question> _activeQuestions;
  late Map<String, int> _randomOrderById;
  DoctrinalDomain? _selectedDomain;
  late QuestionAnswerFilter _answerFilter;
  QuestionSortMode _sortMode = QuestionSortMode.random;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _responses = Map<String, QuestionResponse>.of(widget.initialResponses);
    _savedQuestionIds = Set<String>.of(widget.initialResponses.keys);
    _allQuestions = List<Question>.of(widget.questions);
    _regenerateRandomOrder();

    final hasUnanswered = _allQuestions.any(
      (q) => !_responses.containsKey(q.id),
    );
    _answerFilter = hasUnanswered
        ? QuestionAnswerFilter.unanswered
        : QuestionAnswerFilter.answered;
    _activeQuestions = _computeFilteredQuestions();
  }

  void _regenerateRandomOrder() {
    final ids = [for (final q in _allQuestions) q.id]..shuffle(math.Random());
    _randomOrderById = {
      for (var i = 0; i < ids.length; i++) ids[i]: i,
    };
  }

  List<Question> _computeFilteredQuestions({
    DoctrinalDomain? domain,
    bool useProvidedDomain = false,
    QuestionAnswerFilter? answerFilter,
    QuestionSortMode? sortMode,
  }) {
    final targetDomain = useProvidedDomain ? domain : _selectedDomain;
    final targetFilter = answerFilter ?? _answerFilter;
    final targetSort = sortMode ?? _sortMode;

    var list = _allQuestions.where((q) {
      if (targetDomain != null && q.domain != targetDomain) return false;
      final isAnswered = _responses.containsKey(q.id);
      return switch (targetFilter) {
        QuestionAnswerFilter.unanswered => !isAnswered,
        QuestionAnswerFilter.answered => isAnswered,
        QuestionAnswerFilter.all => true,
      };
    }).toList();

    if (targetSort == QuestionSortMode.random) {
      list.sort(
        (a, b) => (_randomOrderById[a.id] ?? 0).compareTo(
          _randomOrderById[b.id] ?? 0,
        ),
      );
      return list;
    }

    return Question.sortList(list, targetSort);
  }

  void _applyFilters({
    DoctrinalDomain? domain,
    bool updateDomain = false,
    QuestionAnswerFilter? answerFilter,
    QuestionSortMode? sortMode,
    bool reshuffleIfRandom = false,
    String? jumpToQuestionId,
  }) {
    setState(() {
      if (updateDomain) {
        _selectedDomain = domain;
      }
      if (answerFilter != null) {
        _answerFilter = answerFilter;
      }
      if (sortMode != null) {
        _sortMode = sortMode;
      }
      if (reshuffleIfRandom && _sortMode == QuestionSortMode.random) {
        _regenerateRandomOrder();
      }

      final previousId =
          jumpToQuestionId ??
          (_activeQuestions.isNotEmpty &&
                  _currentIndex < _activeQuestions.length
              ? _activeQuestions[_currentIndex].id
              : null);

      _activeQuestions = _computeFilteredQuestions();

      if (_activeQuestions.isEmpty) {
        _currentIndex = 0;
      } else if (previousId != null) {
        final foundIdx = _activeQuestions.indexWhere((q) => q.id == previousId);
        _currentIndex = foundIdx >= 0 ? foundIdx : 0;
      } else {
        _currentIndex = 0;
      }
    });
  }

  int get _unansweredTotalCount =>
      _allQuestions.where((q) => !_responses.containsKey(q.id)).length;

  int get _answeredTotalCount =>
      _allQuestions.where((q) => _responses.containsKey(q.id)).length;

  Question? get _currentQuestion =>
      _activeQuestions.isEmpty ? null : _activeQuestions[_currentIndex];
  bool get _isFirstQuestion => _currentIndex == 0;
  bool get _isLastQuestion =>
      _activeQuestions.isEmpty || _currentIndex >= _activeQuestions.length - 1;
  QuestionResponse? get _currentResponse =>
      _currentQuestion == null ? null : _responses[_currentQuestion!.id];

  void _selectMyAnswer(int optionIndex) {
    final current = _currentQuestion;
    if (current == null) return;
    setState(() {
      final existing = _currentResponse;
      if (existing == null) {
        _responses[current.id] = QuestionResponse(
          myAnswerIndex: optionIndex,
        );
      } else {
        final updatedAcceptable = {...existing.acceptableAnswerIndices}
          ..remove(optionIndex);
        _responses[current.id] = existing.copyWith(
          myAnswerIndex: optionIndex,
          acceptableAnswerIndices: updatedAcceptable,
        );
      }
      _dirtyQuestionIds.add(current.id);
    });
  }

  void _toggleAcceptableAnswer(int optionIndex) {
    final current = _currentQuestion;
    final existing = _currentResponse;
    if (current == null ||
        existing == null ||
        optionIndex == existing.myAnswerIndex) {
      return;
    }

    setState(() {
      final updatedAcceptable = {...existing.acceptableAnswerIndices};
      if (!updatedAcceptable.add(optionIndex)) {
        updatedAcceptable.remove(optionIndex);
      }
      _responses[current.id] = existing.copyWith(
        acceptableAnswerIndices: updatedAcceptable,
      );
      _dirtyQuestionIds.add(current.id);
    });
  }

  void _updateImportance(double sliderValue) {
    final current = _currentQuestion;
    final existing = _currentResponse;
    if (current == null || existing == null) return;

    final level = QuestionImportance.values[sliderValue.round()];
    setState(() {
      _responses[current.id] = existing.copyWith(importance: level);
      _dirtyQuestionIds.add(current.id);
    });
  }

  Future<bool> _persistQuestionIfDirty(String questionId) async {
    if (!_dirtyQuestionIds.contains(questionId)) return true;

    final response = _responses[questionId];
    final wasPreviouslySaved = _savedQuestionIds.contains(questionId);

    try {
      if (response != null) {
        await widget.repository.saveSingleUserResponse(questionId, response);
        _savedQuestionIds.add(questionId);
        if (!wasPreviouslySaved && mounted) {
          _allQuestions = _allQuestions
              .map(
                (q) => q.id == questionId
                    ? q.copyWith(answerCount: q.answerCount + 1)
                    : q,
              )
              .toList();
          _activeQuestions = _activeQuestions
              .map(
                (q) => q.id == questionId
                    ? q.copyWith(answerCount: q.answerCount + 1)
                    : q,
              )
              .toList();
        }
      } else if (wasPreviouslySaved) {
        await widget.repository.deleteSingleUserResponse(questionId);
        _savedQuestionIds.remove(questionId);
        if (mounted) {
          _allQuestions = _allQuestions
              .map(
                (q) => q.id == questionId && q.answerCount > 0
                    ? q.copyWith(answerCount: q.answerCount - 1)
                    : q,
              )
              .toList();
          _activeQuestions = _activeQuestions
              .map(
                (q) => q.id == questionId && q.answerCount > 0
                    ? q.copyWith(answerCount: q.answerCount - 1)
                    : q,
              )
              .toList();
        }
      }
      _dirtyQuestionIds.remove(questionId);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _persistAllDirty({bool showErrorOnFailure = false}) async {
    if (_dirtyQuestionIds.isEmpty) return;
    final idsToSave = List<String>.of(_dirtyQuestionIds);
    var hadFailure = false;
    for (final id in idsToSave) {
      final ok = await _persistQuestionIfDirty(id);
      if (!ok) hadFailure = true;
    }
    if (hadFailure && showErrorOnFailure && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not sync an answer to the cloud right now.',
          ),
        ),
      );
    }
  }

  Future<void> _handlePrevious() async {
    if (_isFirstQuestion || _isSaving) return;
    final current = _currentQuestion;
    if (current != null && _dirtyQuestionIds.contains(current.id)) {
      setState(() => _isSaving = true);
      await _persistQuestionIfDirty(current.id);
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _currentIndex--;
      });
      return;
    }
    setState(() {
      _currentIndex--;
    });
  }

  Future<void> _finishAssessment() async {
    setState(() {
      _isSaving = true;
    });

    await _persistAllDirty(showErrorOnFailure: true);

    if (!mounted) return;

    final matches = MatchingService.calculateMatches(
      questions: _allQuestions,
      responses: _responses,
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (context) => ResultsScreen(
          repository: widget.repository,
          username: widget.username,
          matches: matches,
          questions: _allQuestions,
          userResponses: Map<String, QuestionResponse>.unmodifiable(
            _responses,
          ),
        ),
      ),
    );
  }

  Future<void> _openFeedbackSheet() async {
    final current = _currentQuestion;
    if (current == null) return;
    final submittedCategory =
        await showModalBottomSheet<QuestionFeedbackCategory?>(
          context: context,
          isScrollControlled: true,
          builder: (sheetContext) => _QuestionFeedbackSheet(
            repository: widget.repository,
            question: current,
          ),
        );

    if (submittedCategory != null && mounted) {
      setState(() {
        final updated = current.copyWith(
          feedbackCount: current.feedbackCount + 1,
          openInappropriateFlags:
              current.openInappropriateFlags +
              (submittedCategory == QuestionFeedbackCategory.inappropriate
                  ? 1
                  : 0),
          openMisleadingFlags:
              current.openMisleadingFlags +
              (submittedCategory == QuestionFeedbackCategory.leadingWording
                  ? 1
                  : 0),
        );
        _allQuestions = _allQuestions
            .map((q) => q.id == current.id ? updated : q)
            .toList();
        _activeQuestions = _activeQuestions
            .map((q) => q.id == current.id ? updated : q)
            .toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thanks! Your feedback was sent to the admins.'),
        ),
      );
    }
  }

  Future<void> _openTopicBrowser() async {
    final current = _currentQuestion;
    if (current != null && _dirtyQuestionIds.contains(current.id)) {
      await _persistQuestionIfDirty(current.id);
      if (!mounted) return;
    }

    final result = await showModalBottomSheet<_QuestionBrowserSelection?>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _QuestionBrowserSheet(
        allQuestions: _allQuestions,
        responses: _responses,
        randomOrderById: _randomOrderById,
        initialDomain: _selectedDomain,
        initialAnswerFilter: _answerFilter,
        initialSortMode: _sortMode,
        currentQuestionId: _currentQuestion?.id,
      ),
    );

    if (result == null || !mounted) return;
    _applyFilters(
      domain: result.domain,
      updateDomain: true,
      answerFilter: result.answerFilter,
      sortMode: result.sortMode,
      jumpToQuestionId: result.selectedQuestionId,
    );
  }

  Future<void> _handleSkip() async {
    final current = _currentQuestion;
    if (current == null || _isSaving) return;

    final hadSaved = _savedQuestionIds.contains(current.id);
    setState(() {
      _responses.remove(current.id);
      if (hadSaved) {
        _dirtyQuestionIds.add(current.id);
      } else {
        _dirtyQuestionIds.remove(current.id);
      }
      _isSaving = hadSaved;
    });

    if (hadSaved) {
      await _persistQuestionIfDirty(current.id);
      if (!mounted) return;
      setState(() => _isSaving = false);
    }

    if (_isLastQuestion) {
      await _finishAssessment();
      return;
    }

    setState(() {
      _currentIndex++;
    });
  }

  Future<void> _handleNext() async {
    final current = _currentQuestion;
    if (current == null || _currentResponse == null || _isSaving) return;

    if (_isLastQuestion) {
      await _finishAssessment();
      return;
    }

    setState(() => _isSaving = true);
    final saved = await _persistQuestionIfDirty(current.id);
    if (!mounted) return;
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not sync that answer right now; will retry.'),
        ),
      );
    }
    setState(() {
      _isSaving = false;
      _currentIndex++;
    });
  }

  Future<void> _handleBackNavigation() async {
    if (_isSaving) return;
    if (_dirtyQuestionIds.isNotEmpty) {
      setState(() => _isSaving = true);
      await _persistAllDirty();
      if (!mounted) return;
      setState(() => _isSaving = false);
    }
    if (mounted) {
      Navigator.pop(context);
    }
  }

  String _flagSummaryLabel(Question q) {
    if (q.openInappropriateFlags > 0 && q.openMisleadingFlags > 0) {
      return 'Flagged (${q.openFlagCount})';
    }
    if (q.openInappropriateFlags > 0) {
      return 'Flagged: Inappropriate';
    }
    return 'Flagged: Misleading';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalQuestions = _activeQuestions.length;
    final progress = totalQuestions == 0
        ? 1.0
        : (_currentIndex + 1) / totalQuestions;
    final current = _currentQuestion;
    final response = _currentResponse;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBackNavigation();
      },
      child: Scaffold(
        appBar: AppBar(
        title: Text(
          totalQuestions == 0
              ? 'No Matching Questions'
              : 'Question ${_currentIndex + 1} of $totalQuestions',
        ),
        centerTitle: true,
        actions: [
          if (current != null)
            TextButton(
              onPressed: _isSaving ? null : _handleSkip,
              child: const Text('Skip'),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LinearProgressIndicator(value: progress),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        selected:
                            _answerFilter == QuestionAnswerFilter.unanswered,
                        onSelected: _isSaving
                            ? null
                            : (_) async {
                                await _persistAllDirty();
                                if (!mounted) return;
                                _applyFilters(
                                  answerFilter: QuestionAnswerFilter.unanswered,
                                );
                              },
                        label: Text('Unanswered ($_unansweredTotalCount)'),
                      ),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        selected:
                            _answerFilter == QuestionAnswerFilter.answered,
                        onSelected: _isSaving
                            ? null
                            : (_) async {
                                await _persistAllDirty();
                                if (!mounted) return;
                                _applyFilters(
                                  answerFilter: QuestionAnswerFilter.answered,
                                );
                              },
                        label: Text('Review Answered ($_answeredTotalCount)'),
                      ),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        selected: _answerFilter == QuestionAnswerFilter.all,
                        onSelected: _isSaving
                            ? null
                            : (_) async {
                                await _persistAllDirty();
                                if (!mounted) return;
                                _applyFilters(
                                  answerFilter: QuestionAnswerFilter.all,
                                );
                              },
                        label: const Text('All'),
                      ),
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(Icons.topic_outlined, size: 16),
                        label: Text(
                          _selectedDomain == null
                              ? 'Focus on Topic'
                              : _selectedDomain!.displayName,
                        ),
                        onPressed: _isSaving ? null : _openTopicBrowser,
                      ),
                      PopupMenuButton<QuestionSortMode>(
                        enabled: !_isSaving,
                        initialValue: _sortMode,
                        onSelected: (mode) => _applyFilters(
                          sortMode: mode,
                          reshuffleIfRandom: mode == QuestionSortMode.random,
                        ),
                        itemBuilder: (context) => [
                          for (final mode in QuestionSortMode.values)
                            PopupMenuItem<QuestionSortMode>(
                              value: mode,
                              child: Row(
                                children: [
                                  Icon(
                                    mode == _sortMode
                                        ? Icons.check
                                        : (mode == QuestionSortMode.random
                                              ? Icons.shuffle
                                              : Icons.sort),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(mode.label),
                                ],
                              ),
                            ),
                        ],
                        child: Chip(
                          visualDensity: VisualDensity.compact,
                          avatar: Icon(
                            _sortMode == QuestionSortMode.random
                                ? Icons.shuffle
                                : Icons.sort,
                            size: 16,
                          ),
                          label: Text('Sort: ${_sortMode.shortLabel}'),
                        ),
                      ),
                    ],
                  ),
                ),
                if (current == null)
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Card(
                          elevation: 0,
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _answerFilter == QuestionAnswerFilter.answered
                                      ? Icons.quiz_outlined
                                      : Icons.check_circle_outline,
                                  size: 48,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _answerFilter == QuestionAnswerFilter.answered
                                      ? 'No answered questions yet'
                                      : 'All caught up!',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _answerFilter == QuestionAnswerFilter.answered
                                      ? (_selectedDomain != null
                                            ? 'You haven\'t answered any questions in ${_selectedDomain!.displayName} yet.'
                                            : 'Answer a few questions first to review or update them here.')
                                      : (_selectedDomain != null
                                            ? 'You\'ve answered every question in ${_selectedDomain!.displayName}.'
                                            : 'You\'ve answered every available question!'),
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    if (_answerFilter ==
                                        QuestionAnswerFilter.answered)
                                      ElevatedButton(
                                        onPressed: () => _applyFilters(
                                          answerFilter:
                                              QuestionAnswerFilter.unanswered,
                                        ),
                                        child: const Text(
                                          'Answer Unanswered Questions',
                                        ),
                                      )
                                    else ...[
                                      OutlinedButton(
                                        onPressed: () => _applyFilters(
                                          domain: null,
                                          updateDomain: true,
                                          answerFilter:
                                              QuestionAnswerFilter.answered,
                                        ),
                                        child: const Text(
                                          'Review Answered Questions',
                                        ),
                                      ),
                                      ElevatedButton(
                                        onPressed: _isSaving
                                            ? null
                                            : _finishAssessment,
                                        child: const Text('See Results'),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else ...[
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Chip(
                                label: Text(current.domain.displayName),
                                avatar: Icon(
                                  Icons.category_outlined,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              Chip(
                                label: Text(current.topic),
                                avatar: Icon(
                                  Icons.auto_stories_outlined,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              if (current.isCommunitySubmitted)
                                Chip(
                                  label: Text(
                                    'By ${current.submittedBy}',
                                  ),
                                  avatar: const Icon(
                                    Icons.people_outline,
                                    size: 18,
                                  ),
                                ),
                              if (current.answerCount > 0)
                                Chip(
                                  label: Text('${current.answerCount} answered'),
                                  avatar: const Icon(
                                    Icons.how_to_vote_outlined,
                                    size: 16,
                                  ),
                                ),
                              if (current.isFlagged)
                                Chip(
                                  backgroundColor:
                                      theme.colorScheme.errorContainer,
                                  avatar: Icon(
                                    Icons.warning_amber_rounded,
                                    size: 16,
                                    color: theme.colorScheme.onErrorContainer,
                                  ),
                                  label: Text(
                                    _flagSummaryLabel(current),
                                    style: TextStyle(
                                      color: theme.colorScheme.onErrorContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.flag_outlined,
                                  size: 16,
                                ),
                                label: const Text('Feedback / Flag'),
                                onPressed: _isSaving
                                    ? null
                                    : _openFeedbackSheet,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            current.prompt,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            '1. Your belief',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...current.options.asMap().entries.map((
                          entry,
                        ) {
                          final optionIndex = entry.key;
                          final option = entry.value;
                          final isSelected =
                              response?.myAnswerIndex == optionIndex;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              elevation: 0,
                              clipBehavior: Clip.antiAlias,
                              color: isSelected
                                  ? theme.colorScheme.primaryContainer
                                  : theme.colorScheme.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: isSelected
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.outlineVariant,
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: InkWell(
                                key: ValueKey<String>(
                                  'own_option_$optionIndex',
                                ),
                                onTap: () => _selectMyAnswer(optionIndex),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        isSelected
                                            ? Icons.radio_button_checked
                                            : Icons.radio_button_unchecked,
                                        color: isSelected
                                            ? theme.colorScheme.primary
                                            : theme.colorScheme.outline,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          option.text,
                                          style: theme.textTheme.bodyLarge
                                              ?.copyWith(
                                                color: isSelected
                                                    ? theme
                                                          .colorScheme
                                                          .onPrimaryContainer
                                                    : theme
                                                          .colorScheme
                                                          .onSurface,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                        if (response != null) ...[
                          const Divider(height: 32),
                          Text(
                            '2. Also acceptable in a match (optional)',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Your own view is automatically a full match. Select any other positions you\'d still consider a match (80% credit).',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...current.options
                              .asMap()
                              .entries
                              .where(
                                (entry) => entry.key != response.myAnswerIndex,
                              )
                              .map((entry) {
                                final optionIndex = entry.key;
                                final option = entry.value;
                                final isAcceptable = response
                                    .acceptableAnswerIndices
                                    .contains(optionIndex);

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Card(
                                    elevation: 0,
                                    clipBehavior: Clip.antiAlias,
                                    color: isAcceptable
                                        ? theme.colorScheme.secondaryContainer
                                        : theme.colorScheme.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: BorderSide(
                                        color: isAcceptable
                                            ? theme.colorScheme.secondary
                                            : theme.colorScheme.outlineVariant,
                                        width: isAcceptable ? 1.5 : 1,
                                      ),
                                    ),
                                    child: InkWell(
                                      key: ValueKey<String>(
                                        'acceptable_${current.id}_$optionIndex',
                                      ),
                                      onTap: () =>
                                          _toggleAcceptableAnswer(optionIndex),
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Icon(
                                              isAcceptable
                                                  ? Icons.check_box
                                                  : Icons
                                                        .check_box_outline_blank,
                                              color: isAcceptable
                                                  ? theme.colorScheme.secondary
                                                  : theme.colorScheme.outline,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                option.text,
                                                style: theme
                                                    .textTheme
                                                    .bodyMedium
                                                    ?.copyWith(
                                                      color: isAcceptable
                                                          ? theme
                                                                .colorScheme
                                                                .onSecondaryContainer
                                                          : theme
                                                                .colorScheme
                                                                .onSurface,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                          const Divider(height: 32),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(
                                '3. Importance to you',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              Text(
                                '${response.importance.label} (${response.importance.multiplier}x)',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Slider(
                            value: response.importance.index.toDouble(),
                            min: 0,
                            max: (QuestionImportance.values.length - 1)
                                .toDouble(),
                            divisions: QuestionImportance.values.length - 1,
                            label: response.importance.label,
                            onChanged: _updateImportance,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                QuestionImportance.irrelevant.label,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                QuestionImportance.essential.label,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isFirstQuestion || _isSaving
                              ? null
                              : _handlePrevious,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Previous'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: response == null || _isSaving
                              ? null
                              : _handleNext,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(_isLastQuestion ? 'See Results' : 'Next'),
                        ),
                      ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _QuestionBrowserSelection {
  const _QuestionBrowserSelection({
    required this.domain,
    required this.answerFilter,
    required this.sortMode,
    this.selectedQuestionId,
  });

  final DoctrinalDomain? domain;
  final QuestionAnswerFilter answerFilter;
  final QuestionSortMode sortMode;
  final String? selectedQuestionId;
}

class _QuestionBrowserSheet extends StatefulWidget {
  const _QuestionBrowserSheet({
    required this.allQuestions,
    required this.responses,
    required this.randomOrderById,
    required this.initialDomain,
    required this.initialAnswerFilter,
    required this.initialSortMode,
    required this.currentQuestionId,
  });

  final List<Question> allQuestions;
  final Map<String, QuestionResponse> responses;
  final Map<String, int> randomOrderById;
  final DoctrinalDomain? initialDomain;
  final QuestionAnswerFilter initialAnswerFilter;
  final QuestionSortMode initialSortMode;
  final String? currentQuestionId;

  @override
  State<_QuestionBrowserSheet> createState() => _QuestionBrowserSheetState();
}

class _QuestionBrowserSheetState extends State<_QuestionBrowserSheet> {
  late DoctrinalDomain? _domain;
  late QuestionAnswerFilter _answerFilter;
  late QuestionSortMode _sortMode;

  @override
  void initState() {
    super.initState();
    _domain = widget.initialDomain;
    _answerFilter = widget.initialAnswerFilter;
    _sortMode = widget.initialSortMode;
  }

  List<Question> get _filteredQuestions {
    final filtered = widget.allQuestions.where((q) {
      if (_domain != null && q.domain != _domain) return false;
      final isAnswered = widget.responses.containsKey(q.id);
      return switch (_answerFilter) {
        QuestionAnswerFilter.unanswered => !isAnswered,
        QuestionAnswerFilter.answered => isAnswered,
        QuestionAnswerFilter.all => true,
      };
    }).toList();
    if (_sortMode == QuestionSortMode.random) {
      filtered.sort(
        (a, b) => (widget.randomOrderById[a.id] ?? 0).compareTo(
          widget.randomOrderById[b.id] ?? 0,
        ),
      );
      return filtered;
    }
    return Question.sortList(filtered, _sortMode);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final questions = _filteredQuestions;

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Focus on a Topic & Filter',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(
                          context,
                          _QuestionBrowserSelection(
                            domain: _domain,
                            answerFilter: _answerFilter,
                            sortMode: _sortMode,
                          ),
                        );
                      },
                      child: const Text('Apply'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final filter in QuestionAnswerFilter.values)
                      ChoiceChip(
                        selected: _answerFilter == filter,
                        onSelected: (_) =>
                            setState(() => _answerFilter = filter),
                        label: Text(filter.label),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final mode in QuestionSortMode.values)
                      ChoiceChip(
                        selected: _sortMode == mode,
                        onSelected: (_) => setState(() => _sortMode = mode),
                        label: Text(mode.shortLabel),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        selected: _domain == null,
                        onSelected: (_) => setState(() => _domain = null),
                        label: const Text('All Domains'),
                      ),
                      const SizedBox(width: 6),
                      for (final d in DoctrinalDomain.values) ...[
                        ChoiceChip(
                          selected: _domain == d,
                          onSelected: (_) => setState(() => _domain = d),
                          label: Text(d.displayName),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                const Divider(height: 20),
                Expanded(
                  child: questions.isEmpty
                      ? Center(
                          child: Text(
                            'No questions match the current filter.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          itemCount: questions.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 6),
                          itemBuilder: (context, index) {
                            final q = questions[index];
                            final isAnswered = widget.responses.containsKey(
                              q.id,
                            );
                            final isCurrent = q.id == widget.currentQuestionId;

                            return Card(
                              elevation: 0,
                              margin: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: isCurrent
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.outlineVariant,
                                  width: isCurrent ? 1.6 : 1,
                                ),
                              ),
                              child: ListTile(
                                dense: true,
                                leading: Icon(
                                  isAnswered
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  color: isAnswered
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.outline,
                                ),
                                title: Text(
                                  q.topic,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  [
                                    q.domain.displayName,
                                    '${q.answerCount} answered',
                                    if (q.feedbackCount > 0)
                                      '${q.feedbackCount} feedback',
                                    if (q.isFlagged)
                                      'Flagged (${q.openFlagCount})',
                                  ].join(' · '),
                                ),
                                onTap: () {
                                  Navigator.pop(
                                    context,
                                    _QuestionBrowserSelection(
                                      domain: _domain,
                                      answerFilter: _answerFilter,
                                      sortMode: _sortMode,
                                      selectedQuestionId: q.id,
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QuestionFeedbackSheet extends StatefulWidget {
  const _QuestionFeedbackSheet({
    required this.repository,
    required this.question,
  });

  final DoctrineRepository repository;
  final Question question;

  @override
  State<_QuestionFeedbackSheet> createState() => _QuestionFeedbackSheetState();
}

class _QuestionFeedbackSheetState extends State<_QuestionFeedbackSheet> {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  QuestionFeedbackCategory _selectedCategory =
      QuestionFeedbackCategory.generalWording;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    try {
      await widget.repository.submitQuestionFeedback(
        questionId: widget.question.id,
        category: _selectedCategory,
        comment: _commentController.text,
      );
      if (mounted) {
        Navigator.pop(context, _selectedCategory);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not submit feedback right now.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Question Feedback & Flagging',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Topic: ${widget.question.topic}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                for (final category in QuestionFeedbackCategory.values)
                  Card(
                    elevation: 0,
                    clipBehavior: Clip.antiAlias,
                    margin: const EdgeInsets.only(bottom: 8),
                    color: _selectedCategory == category
                        ? theme.colorScheme.primaryContainer
                        : theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: _selectedCategory == category
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: InkWell(
                      onTap: _isSubmitting
                          ? null
                          : () {
                              setState(() => _selectedCategory = category);
                            },
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              _selectedCategory == category
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              color: _selectedCategory == category
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outline,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    category.label,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    category.description,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _commentController,
                  maxLines: 3,
                  minLines: 2,
                  decoration: InputDecoration(
                    labelText:
                        _selectedCategory ==
                            QuestionFeedbackCategory.generalWording
                        ? 'Your Feedback *'
                        : 'Details / Suggested Wording (optional)',
                    hintText:
                        'Share what feels unclear, leading, or how it could be worded better...',
                  ),
                  validator: (value) {
                    if (_selectedCategory ==
                            QuestionFeedbackCategory.generalWording &&
                        (value == null || value.trim().length < 5)) {
                      return 'Please include a short note explaining your feedback.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.send_outlined),
                  label: Text(
                    _isSubmitting ? 'Submitting...' : 'Submit Feedback',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
