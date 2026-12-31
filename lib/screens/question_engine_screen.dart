import 'package:material_ui/material_ui.dart';

import '../data/sample_questions.dart';
import '../models/question.dart';
import '../services/matching_service.dart';
import 'results_screen.dart';

class QuestionEngineScreen extends StatefulWidget {
  const QuestionEngineScreen({
    super.key,
    required this.username,
    this.questions = sampleQuestions,
  });

  final String username;
  final List<Question> questions;

  @override
  State<QuestionEngineScreen> createState() => _QuestionEngineScreenState();
}

class _QuestionEngineScreenState extends State<QuestionEngineScreen> {
  int _currentIndex = 0;
  final Map<String, QuestionResponse> _responses = {};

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
        // Remove the newly chosen own answer from acceptable alternatives so
        // it can never appear in both lists.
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
    if (_isFirstQuestion) return;
    setState(() {
      _currentIndex--;
    });
  }

  void _handleNext() {
    if (_currentResponse == null) return;

    if (_isLastQuestion) {
      final matches = MatchingService.calculateMatches(
        questions: widget.questions,
        responses: _responses,
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (context) => ResultsScreen(
            username: widget.username,
            matches: matches,
            questions: widget.questions,
            userResponses: Map<String, QuestionResponse>.unmodifiable(
              _responses,
            ),
          ),
        ),
      );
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
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Chip(
                            label: Text(_currentQuestion.topic),
                            avatar: Icon(
                              Icons.auto_stories_outlined,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                          ),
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
                          onPressed: _isFirstQuestion ? null : _handlePrevious,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Previous'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: response == null ? null : _handleNext,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: Text(_isLastQuestion ? 'See Results' : 'Next'),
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
