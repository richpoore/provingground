import 'package:material_ui/material_ui.dart';

import '../models/question.dart';
import '../models/question_feedback.dart';
import '../models/user_profile.dart';
import '../repositories/doctrine_repository.dart';
import '../theme/app_theme.dart';
import 'admin_feedback_screen.dart';
import 'login_screen.dart';
import 'match_discovery_screen.dart';
import 'profile_screen.dart';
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
  UserProfile? _profile;
  List<Question> _questions = const [];
  Map<String, QuestionResponse> _savedResponses = const {};
  int _veteranThreshold = 10;
  int _openFeedbackCount = 0;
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
        widget.repository.fetchCurrentProfile(),
        widget.repository.fetchQuestions(),
        widget.repository.fetchUserResponses(),
        widget.repository.fetchVeteranThreshold(),
      ]);
      final profile = results[0] as UserProfile;
      var openFeedback = 0;
      if (profile.role.isAdmin) {
        final allFeedback = await widget.repository.fetchAllQuestionFeedback();
        openFeedback = allFeedback
            .where((f) => f.status == QuestionFeedbackStatus.open)
            .length;
      }
      if (!mounted) return;
      AppThemeScope.maybeOf(context)?.setPreference(profile.themePreference);
      setState(() {
        _profile = profile;
        _questions = results[1] as List<Question>;
        _savedResponses = results[2] as Map<String, QuestionResponse>;
        _veteranThreshold = results[3] as int;
        _openFeedbackCount = openFeedback;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load questions from the database.';
        _isLoading = false;
      });
    }
  }

  String get _displayUsername => _profile?.username ?? widget.username;

  Future<void> _handleLogout() async {
    await widget.repository.signOut();
    if (!mounted) return;
    AppThemeScope.maybeOf(context)?.setPreference(AppThemePreference.system);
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
          username: _displayUsername,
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
          username: _displayUsername,
          questions: _questions,
          userResponses: _savedResponses,
        ),
      ),
    );
  }

  Future<void> _openProfile() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) => ProfileScreen(repository: widget.repository),
      ),
    );
    if (updated == true && mounted) {
      await _loadData();
    }
  }

  Future<void> _openSubmitQuestion() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) => SubmitQuestionScreen(
          repository: widget.repository,
          username: _displayUsername,
        ),
      ),
    );
    if (added == true && mounted) {
      await _loadData();
    }
  }

  Future<void> _openAdminFeedback() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) => AdminFeedbackScreen(
          repository: widget.repository,
          username: _displayUsername,
        ),
      ),
    );
    if (mounted) {
      await _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final questionCount = _questions.length;
    final answeredCount = _savedResponses.length;
    final role = _profile?.role ?? UserRole.member;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                AppTheme.logoMarkAsset,
                width: 28,
                height: 28,
                fit: BoxFit.cover,
                semanticLabel: 'Doctrine Discovered logo',
              ),
            ),
            const SizedBox(width: 10),
            const Text('Doctrine Discovered'),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Profile & Settings',
            onPressed: _openProfile,
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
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
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        AppTheme.logoMarkAsset,
                        width: 76,
                        height: 76,
                        fit: BoxFit.cover,
                        semanticLabel: 'Doctrine Discovered logo',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Welcome, $_displayUsername!',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_profile != null) ...[
                    const SizedBox(height: 8),
                    Center(
                      child: Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: Icon(
                          role.isAdmin
                              ? Icons.shield_outlined
                              : role.canSubmitQuestions
                              ? Icons.workspace_premium
                              : Icons.person_outline,
                          size: 16,
                        ),
                        label: Text(role.displayName),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'You are signed in and ready to begin your theological discovery journey.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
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
                                answeredCount == 0
                                    ? 'Start Question Engine'
                                    : (answeredCount < questionCount
                                          ? 'Continue Questions (${questionCount - answeredCount} left)'
                                          : 'Review / Update Answers'),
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
                              onPressed: _openProfile,
                              icon: const Icon(Icons.tune_outlined),
                              label: const Text('Profile & Settings'),
                            ),
                            const SizedBox(height: 10),
                            if (role.canSubmitQuestions)
                              OutlinedButton.icon(
                                onPressed: _openSubmitQuestion,
                                icon: const Icon(Icons.add_comment_outlined),
                                label: const Text('Contribute a Question'),
                              )
                            else
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Answer $_veteranThreshold questions to unlock Veteran status and submit community questions ($answeredCount/$_veteranThreshold).',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            if (role.isAdmin) ...[
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: _openAdminFeedback,
                                icon: const Icon(Icons.admin_panel_settings_outlined),
                                label: Text(
                                  _openFeedbackCount > 0
                                      ? 'Admin Dashboard ($_openFeedbackCount open)'
                                      : 'Admin Dashboard',
                                ),
                              ),
                            ],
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
