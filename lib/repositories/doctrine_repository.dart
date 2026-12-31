import '../models/match_profile.dart';
import '../models/question.dart';
import '../models/user_profile.dart';

class AuthUserSession {
  const AuthUserSession({
    required this.userId,
    required this.username,
    required this.email,
  });

  final String userId;
  final String username;
  final String email;
}

class SignUpResult {
  const SignUpResult({
    this.session,
    this.needsEmailConfirmation = false,
  });

  final AuthUserSession? session;
  final bool needsEmailConfirmation;
}

/// Abstract data & auth contract for Doctrine Discovered.
///
/// The production app uses [SupabaseDoctrineRepository], while automated widget
/// tests inject [InMemoryDoctrineRepository] so tests run offline and fast.
abstract class DoctrineRepository {
  AuthUserSession? get currentSession;

  Future<AuthUserSession?> restoreSession();

  Future<AuthUserSession> signIn({
    required String email,
    required String password,
  });

  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String username,
  });

  Future<void> signOut();

  Future<UserProfile> fetchCurrentProfile();

  Future<UserProfile> updateCurrentProfile({
    required String username,
    required String subtitle,
    required String bio,
    required bool isDiscoverable,
    String? affiliatedChurchId,
  });

  Future<int> fetchVeteranThreshold();

  Future<List<ManagedUserRole>> fetchManageableUsers();

  Future<void> setUserRole({
    required String targetUserId,
    required UserRole role,
  });

  Future<List<Question>> fetchQuestions();

  Future<Question> submitQuestion({
    required String topic,
    required String prompt,
    required List<String> optionTexts,
  });

  Future<Map<String, QuestionResponse>> fetchUserResponses();

  Future<void> saveUserResponses(
    Map<String, QuestionResponse> responses, {
    required List<String> allQuestionIds,
  });

  Future<List<MatchProfile>> fetchChurches();

  Future<MatchProfile> createChurch({
    required String name,
    required String city,
    String denomination = '',
    String address = '',
    String phone = '',
    String websiteUrl = '',
    String googleBusinessUrl = '',
    String bio = '',
    required bool affiliateCreator,
  });

  Future<MatchProfile> updateChurch({
    required String churchId,
    required String name,
    required String city,
    String denomination = '',
    String address = '',
    String phone = '',
    String websiteUrl = '',
    String googleBusinessUrl = '',
    String bio = '',
  });

  Future<List<MatchProfile>> fetchMatchProfiles();

  Future<Set<String>> fetchConnectedIds();

  Future<void> setConnection({
    required MatchProfile profile,
    required bool connected,
  });
}
