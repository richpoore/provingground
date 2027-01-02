import '../models/match_profile.dart';
import '../models/question.dart';
import '../models/question_feedback.dart';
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

  /// Emits when the underlying auth state changes (for example, after clicking
  /// an email confirmation link on Flutter Web).
  Stream<AuthUserSession?> get authStateChanges;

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
    required String displayName,
    required String email,
    String address = '',
    String city = '',
    String state = '',
    String zipCode = '',
    bool showLocationPublicly = false,
    bool showAddressPublicly = false,
    String denominationBackground = '',
    String lookingFor = '',
    String phone = '',
    bool showPhonePublicly = false,
    Map<String, String> socialLinks = const {},
    bool showSocialLinksPublicly = false,
    required String subtitle,
    required String bio,
    required bool isDiscoverable,
    String? affiliatedChurchId,
  });

  Future<void> updateThemePreference(AppThemePreference preference);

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
    DoctrinalDomain domain = DoctrinalDomain.ecclesiology,
  });

  Future<Question> updateQuestion({
    required String questionId,
    required String topic,
    required String prompt,
    required List<String> optionTexts,
    DoctrinalDomain? domain,
  });

  Future<void> submitQuestionFeedback({
    required String questionId,
    required QuestionFeedbackCategory category,
    required String comment,
  });

  Future<List<QuestionFeedback>> fetchAllQuestionFeedback();

  Future<void> updateQuestionFeedbackStatus({
    required int feedbackId,
    required QuestionFeedbackStatus status,
  });

  Future<Map<String, QuestionResponse>> fetchUserResponses();

  Future<void> saveSingleUserResponse(
    String questionId,
    QuestionResponse response,
  );

  Future<void> deleteSingleUserResponse(String questionId);

  Future<void> saveUserResponses(
    Map<String, QuestionResponse> responses, {
    required List<String> allQuestionIds,
  });

  Future<List<MatchProfile>> fetchChurches();

  Future<MatchProfile> createChurch({
    required String name,
    String address = '',
    required String city,
    required String state,
    String zipCode = '',
    String denomination = '',
    String phone = '',
    String websiteUrl = '',
    String googleBusinessUrl = '',
    String bio = '',
    String? parentChurchId,
    required bool affiliateCreator,
  });

  Future<MatchProfile> updateChurch({
    required String churchId,
    required String name,
    String address = '',
    required String city,
    required String state,
    String zipCode = '',
    String denomination = '',
    String phone = '',
    String websiteUrl = '',
    String googleBusinessUrl = '',
    String bio = '',
    String? parentChurchId,
    bool updateParentChurch = false,
    bool? allowCommunityCampuses,
  });

  /// Links an existing church to [parentChurchId] (or detaches it when `null`)
  /// without modifying the church's own address or contact details.
  Future<void> setChurchParent({
    required String churchId,
    required String? parentChurchId,
  });

  Future<List<MatchProfile>> fetchMatchProfiles();

  Future<Set<String>> fetchConnectedIds();

  Future<void> setConnection({
    required MatchProfile profile,
    required bool connected,
  });
}
