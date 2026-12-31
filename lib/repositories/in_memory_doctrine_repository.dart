import '../data/sample_matches.dart';
import '../data/sample_questions.dart';
import '../models/match_profile.dart';
import '../models/question.dart';
import 'doctrine_repository.dart';

/// Fast, offline in-memory implementation of [DoctrineRepository] used by
/// automated widget tests.
class InMemoryDoctrineRepository implements DoctrineRepository {
  InMemoryDoctrineRepository({
    List<Question>? initialQuestions,
    List<MatchProfile>? initialProfiles,
  }) : _questions = List<Question>.of(initialQuestions ?? sampleQuestions),
       _profiles = List<MatchProfile>.of(
         initialProfiles ?? sampleMatchProfiles,
       );

  final List<Question> _questions;
  final List<MatchProfile> _profiles;
  final Map<String, QuestionResponse> _responses = {};
  final Set<String> _connectedIds = {};
  AuthUserSession? _session;

  @override
  AuthUserSession? get currentSession => _session;

  @override
  Future<AuthUserSession?> restoreSession() async => _session;

  @override
  Future<AuthUserSession> signIn({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    final derivedUsername = trimmedEmail.contains('@')
        ? trimmedEmail.split('@').first
        : trimmedEmail;
    _session = AuthUserSession(
      userId: 'local_user',
      username: derivedUsername,
      email: trimmedEmail,
    );
    return _session!;
  }

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String username,
  }) async {
    _session = AuthUserSession(
      userId: 'local_user',
      username: username.trim(),
      email: email.trim(),
    );
    return SignUpResult(session: _session);
  }

  @override
  Future<void> signOut() async {
    _session = null;
  }

  @override
  Future<List<Question>> fetchQuestions() async =>
      List<Question>.unmodifiable(_questions);

  @override
  Future<Question> submitQuestion({
    required String topic,
    required String prompt,
    required List<String> optionTexts,
  }) async {
    final question = Question(
      id: 'community_${DateTime.now().microsecondsSinceEpoch}',
      topic: topic.trim(),
      prompt: prompt.trim(),
      submittedBy: _session?.username ?? 'veteran',
      options: [
        for (final text in optionTexts) AnswerOption(text: text.trim()),
      ],
    );
    _questions.add(question);
    return question;
  }

  @override
  Future<Map<String, QuestionResponse>> fetchUserResponses() async =>
      Map<String, QuestionResponse>.of(_responses);

  @override
  Future<void> saveUserResponses(
    Map<String, QuestionResponse> responses, {
    required List<String> allQuestionIds,
  }) async {
    _responses
      ..clear()
      ..addAll(responses);
  }

  @override
  Future<List<MatchProfile>> fetchMatchProfiles() async =>
      List<MatchProfile>.unmodifiable(_profiles);

  @override
  Future<Set<String>> fetchConnectedIds() async => Set<String>.of(_connectedIds);

  @override
  Future<void> setConnection({
    required MatchProfile profile,
    required bool connected,
  }) async {
    if (connected) {
      _connectedIds.add(profile.id);
    } else {
      _connectedIds.remove(profile.id);
    }
  }
}
