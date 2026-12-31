import 'package:material_ui/material_ui.dart';

import '../models/question.dart';
import '../repositories/doctrine_repository.dart';
import 'login_screen.dart';
import 'match_discovery_screen.dart';
import 'question_engine_screen.dart';
import 'submit_question_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.repository,
    required this.username,
  });

  final DoctrineRepository repository;
  final String username;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  List<Question> _questions = const [];
  Map<String, QuestionResponse> _savedResponses = const {};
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
        widget.repository.fetchQuestions(),
        widget.repository.fetchUserResponses(),
      ]);
      if (!mounted) return;
      setState(() {
        _questions = results[0] as List<Question>;
        _savedResponses = results[1] as Map<String, QuestionResponse>;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load questions from the database.';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleLogout() async {
    await widget.repository.signOut();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (context) => LoginScreen(repository: widget.repository),
      ),
    );
  }

  Future<void> _startQuestionEngine() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) => QuestionEngineScreen(
          repository: widget.repository,
          username: widget.username,
          questions: _questions,
          initialResponses: _savedResponses,
        ),
      ),
    );
    if (mounted) {
      await _loadData();
    }
  }

  void _openMatches() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => MatchDiscoveryScreen(
          repository: widget.repository,
          username: widget.username,
          questions: _questions,
          userResponses: _savedResponses,
        ),
      ),
    );
  }

  Future<void> _openSubmitQuestion() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) => SubmitQuestionScreen(
          repository: widget.repository,
          username: widget.username,
        ),
      ),
    );
    if (added == true && mounted) {
      await _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final questionCount = _questions.length;
    final answeredCount = _savedResponses.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Doctrine Discovered'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.waving_hand_rounded,
                    size: 56,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Welcome, ${widget.username}!',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You are signed in and ready to begin your theological discovery journey.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 28),
                  if (_isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_loadError != null)
                    Card(
                      elevation: 0,
                      color: theme.colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text(
                              _loadError!,
                              style: TextStyle(
                                color: theme.colorScheme.onErrorContainer,
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: _loadData,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Card(
                      elevation: 0,
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Theological Assessment',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              answeredCount > 0
                                  ? 'You\'ve answered $answeredCount of $questionCount questions. Update your answers anytime or jump straight to your matches.'
                                  : 'Answer $questionCount questions about Scripture, sacraments, and worship to match with churches and people.',
                              style: theme.textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _questions.isEmpty
                                  ? null
                                  : _startQuestionEngine,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.colorScheme.primary,
                                foregroundColor: theme.colorScheme.onPrimary,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                              icon: const Icon(Icons.quiz_outlined),
                              label: Text(
                                answeredCount > 0
                                    ? 'Review / Update Answers'
                                    : 'Start Question Engine',
                              ),
                            ),
                            if (answeredCount > 0) ...[
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: _openMatches,
                                icon: const Icon(Icons.explore_outlined),
                                label: const Text('Explore Matches'),
                              ),
                            ],
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _openSubmitQuestion,
                              icon: const Icon(Icons.add_comment_outlined),
                              label: const Text('Contribute a Question'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: _handleLogout,
                    icon: const Icon(Icons.logout),
                    label: const Text('Log Out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
