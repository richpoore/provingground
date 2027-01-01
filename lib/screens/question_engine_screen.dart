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
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _responses = Map<String, QuestionResponse>.of(widget.initialResponses);
  }

  Question get _currentQuestion => widget.questions[_currentIndex];
  bool get _isFirstQuestion => _currentIndex == 0;
  bool get _isLastQuestion => _currentIndex == widget.questions.length - 1;
  QuestionResponse? get _currentResponse => _responses[_currentQuestion.id];

  void _selectMyAnswer(int optionIndex) {
    setState(() {
      final existing = _currentResponse;
      if (existing == null) {
        _responses[_currentQuestion.id] = QuestionResponse(
          myAnswerIndex: optionIndex,
        );
      } else {
        final updatedAcceptable = {...existing.acceptableAnswerIndices}
          ..remove(optionIndex);
        _responses[_currentQuestion.id] = existing.copyWith(
          myAnswerIndex: optionIndex,
          acceptableAnswerIndices: updatedAcceptable,
        );
      }
    });
  }

  void _toggleAcceptableAnswer(int optionIndex) {
    final existing = _currentResponse;
    if (existing == null || optionIndex == existing.myAnswerIndex) return;

    setState(() {
      final updatedAcceptable = {...existing.acceptableAnswerIndices};
      if (!updatedAcceptable.add(optionIndex)) {
        updatedAcceptable.remove(optionIndex);
      }
      _responses[_currentQuestion.id] = existing.copyWith(
        acceptableAnswerIndices: updatedAcceptable,
      );
    });
  }

  void _updateImportance(double sliderValue) {
    final existing = _currentResponse;
    if (existing == null) return;

    final level = QuestionImportance.values[sliderValue.round()];
    setState(() {
      _responses[_currentQuestion.id] = existing.copyWith(importance: level);
    });
  }

  void _handlePrevious() {
    if (_isFirstQuestion || _isSaving) return;
    setState(() {
      _currentIndex--;
    });
  }

  Future<void> _finishAssessment() async {
    setState(() {
      _isSaving = true;
    });

    try {
      await widget.repository.saveUserResponses(
        _responses,
        allQuestionIds: [for (final q in widget.questions) q.id],
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not sync answers to the cloud right now; showing local results.',
            ),
          ),
        );
      }
    }

    if (!mounted) return;

    final matches = MatchingService.calculateMatches(
      questions: widget.questions,
      responses: _responses,
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (context) => ResultsScreen(
          repository: widget.repository,
          username: widget.username,
          matches: matches,
          questions: widget.questions,
          userResponses: Map<String, QuestionResponse>.unmodifiable(
            _responses,
          ),
        ),
      ),
    );
  }

  Future<void> _openFeedbackSheet() async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _QuestionFeedbackSheet(
        repository: widget.repository,
        question: _currentQuestion,
      ),
    );

    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thanks! Your feedback was sent to the admins.'),
        ),
      );
    }
  }

  Future<void> _handleSkip() async {
    if (_isSaving) return;
    setState(() {
      _responses.remove(_currentQuestion.id);
    });

    if (_isLastQuestion) {
      await _finishAssessment();
      return;
    }

    setState(() {
      _currentIndex++;
    });
  }

  Future<void> _handleNext() async {
    if (_currentResponse == null || _isSaving) return;

    if (_isLastQuestion) {
      await _finishAssessment();
      return;
    }

    setState(() {
      _currentIndex++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalQuestions = widget.questions.length;
    final progress = (_currentIndex + 1) / totalQuestions;
    final response = _currentResponse;

    return Scaffold(
      appBar: AppBar(
        title: Text('Question ${_currentIndex + 1} of $totalQuestions'),
        centerTitle: true,
        actions: [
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
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Chip(
                              label: Text(_currentQuestion.domain.displayName),
                              avatar: Icon(
                                Icons.category_outlined,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            Chip(
                              label: Text(_currentQuestion.topic),
                              avatar: Icon(
                                Icons.auto_stories_outlined,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            if (_currentQuestion.isCommunitySubmitted)
                              Chip(
                                label: Text(
                                  'By ${_currentQuestion.submittedBy}',
                                ),
                                avatar: const Icon(
                                  Icons.people_outline,
                                  size: 18,
                                ),
                              ),
                            ActionChip(
                              avatar: const Icon(Icons.flag_outlined, size: 16),
                              label: const Text('Feedback / Flag'),
                              onPressed: _isSaving ? null : _openFeedbackSheet,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _currentQuestion.prompt,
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
                        ..._currentQuestion.options.asMap().entries.map((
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
                          ..._currentQuestion.options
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
                                        'acceptable_${_currentQuestion.id}_$optionIndex',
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
            ),
          ),
        ),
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
        Navigator.pop(context, true);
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
