import 'package:material_ui/material_ui.dart';

import '../models/question.dart';
import '../repositories/doctrine_repository.dart';

class SubmitQuestionScreen extends StatefulWidget {
  const SubmitQuestionScreen({
    super.key,
    required this.repository,
    required this.username,
    this.initialQuestion,
  });

  final DoctrineRepository repository;
  final String username;

  /// When provided (Admin only), opens this screen in Edit mode.
  final Question? initialQuestion;

  @override
  State<SubmitQuestionScreen> createState() => _SubmitQuestionScreenState();
}

class _SubmitQuestionScreenState extends State<SubmitQuestionScreen> {
  static const int _minOptions = 2;
  static const int _maxOptions = 4;

  final _formKey = GlobalKey<FormState>();
  final _topicController = TextEditingController();
  final _promptController = TextEditingController();
  final List<TextEditingController> _optionControllers = [];

  DoctrinalDomain _selectedDomain = DoctrinalDomain.ecclesiology;
  bool _isSubmitting = false;

  bool get _isEditing => widget.initialQuestion != null;
  int get _lockedOptionCount => widget.initialQuestion?.options.length ?? 0;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialQuestion;
    if (existing != null) {
      _selectedDomain = existing.domain;
      _topicController.text = existing.topic;
      _promptController.text = existing.prompt;
      for (final option in existing.options) {
        _optionControllers.add(TextEditingController(text: option.text));
      }
    } else {
      for (var i = 0; i < 3; i++) {
        _optionControllers.add(TextEditingController());
      }
    }
  }

  @override
  void dispose() {
    _topicController.dispose();
    _promptController.dispose();
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addOption() {
    if (_optionControllers.length >= _maxOptions) return;
    setState(() {
      _optionControllers.add(TextEditingController());
    });
  }

  void _removeOption(int index) {
    if (_optionControllers.length <= _minOptions) return;
    if (_isEditing && index < _lockedOptionCount) return;
    setState(() {
      final removed = _optionControllers.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final optionTexts = [
        for (final controller in _optionControllers) controller.text.trim(),
      ];

      final Question saved;
      if (_isEditing) {
        saved = await widget.repository.updateQuestion(
          questionId: widget.initialQuestion!.id,
          topic: _topicController.text.trim(),
          prompt: _promptController.text.trim(),
          optionTexts: optionTexts,
          domain: _selectedDomain,
        );
      } else {
        saved = await widget.repository.submitQuestion(
          topic: _topicController.text.trim(),
          prompt: _promptController.text.trim(),
          optionTexts: optionTexts,
          domain: _selectedDomain,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Updated "${saved.topic}"!'
                : 'Added "${saved.topic}" to the live question pool!',
          ),
        ),
      );
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Could not update this question. Admin privileges are required.'
                : 'Could not save your question. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Question' : 'Contribute a Question'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _isEditing
                          ? 'Admin Question Editor'
                          : 'Veteran Question Submission',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isEditing
                          ? 'Polish wording clearly and neutrally. Existing options stay in place so past user answers remain aligned; you may also add new options.'
                          : 'Write clear, respectful, neutral answer choices so believers across traditions feel represented.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Doctrinal Domain',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<DoctrinalDomain>(
                          value: _selectedDomain,
                          isExpanded: true,
                          onChanged: _isSubmitting
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => _selectedDomain = value);
                                  }
                                },
                          items: [
                            for (final domain in DoctrinalDomain.values)
                              DropdownMenuItem<DoctrinalDomain>(
                                value: domain,
                                child: Text(
                                  '${domain.displayName} (${domain.subtitle})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _topicController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Topic',
                        hintText: 'e.g. Church Governance',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a short topic name.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _promptController,
                      maxLines: 3,
                      minLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Question Prompt',
                        hintText:
                            'e.g. How should a local church be governed?',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().length < 10) {
                          return 'Please enter a question (at least 10 characters).';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Answer Options ($_minOptions–$_maxOptions)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_optionControllers.length < _maxOptions)
                          TextButton.icon(
                            onPressed: _isSubmitting ? null : _addOption,
                            icon: const Icon(Icons.add),
                            label: const Text('Add Option'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < _optionControllers.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _optionControllers[i],
                                decoration: InputDecoration(
                                  labelText: 'Option ${i + 1}',
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter text for Option ${i + 1}.';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            if (_optionControllers.length > _minOptions &&
                                (!_isEditing || i >= _lockedOptionCount))
                              IconButton(
                                tooltip: 'Remove option',
                                onPressed: _isSubmitting
                                    ? null
                                    : () => _removeOption(i),
                                icon: const Icon(Icons.delete_outline),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _handleSubmit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      icon: Icon(
                        _isEditing ? Icons.save_outlined : Icons.publish_outlined,
                      ),
                      label: Text(
                        _isSubmitting
                            ? (_isEditing ? 'Saving...' : 'Submitting...')
                            : (_isEditing ? 'Save Question' : 'Submit Question'),
                      ),
                    ),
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
