import '../data/sample_matches.dart';
import '../data/sample_questions.dart';
import '../models/match_profile.dart';
import '../models/question.dart';
import '../models/question_feedback.dart';
import '../models/user_profile.dart';
import 'doctrine_repository.dart';

/// Fast, offline in-memory implementation of [DoctrineRepository] used by
/// automated widget tests.
class InMemoryDoctrineRepository implements DoctrineRepository {
  InMemoryDoctrineRepository({
    List<Question>? initialQuestions,
    List<MatchProfile>? initialProfiles,
    UserRole initialRole = UserRole.veteran,
    this.veteranThreshold = 10,
  }) : _questions = List<Question>.of(initialQuestions ?? sampleQuestions),
       _profiles = List<MatchProfile>.of(
         initialProfiles ?? sampleMatchProfiles,
       ),
       _role = initialRole;

  final List<Question> _questions;
  final List<MatchProfile> _profiles;
  final Map<String, QuestionResponse> _responses = {};
  final Set<String> _connectedIds = {};
  final List<QuestionFeedback> _feedback = [];
  int _nextFeedbackId = 1;
  int _nextChurchId = 1;
  int _nextQuestionId = 1;
  final int veteranThreshold;

  AuthUserSession? _session;
  UserRole _role;
  String _displayName = '';
  String _address = '';
  String _city = '';
  String _state = '';
  String _zipCode = '';
  bool _showLocationPublicly = false;
  bool _showAddressPublicly = false;
  String _denominationBackground = '';
  String _lookingFor = '';
  String _phone = '';
  bool _showPhonePublicly = false;
  Map<String, String> _socialLinks = const {};
  bool _showSocialLinksPublicly = false;
  String _subtitle = '';
  String _bio = '';
  bool _isDiscoverable = true;
  String? _affiliatedChurchId;
  AppThemePreference _themePreference = AppThemePreference.system;

  final List<ManagedUserRole> _managedUsers = [
    const ManagedUserRole(
      userId: 'person_hannah',
      username: 'Hannah M.',
      role: UserRole.member,
    ),
  ];

  @override
  AuthUserSession? get currentSession => _session;

  @override
  Stream<AuthUserSession?> get authStateChanges => const Stream.empty();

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
  Future<UserProfile> fetchCurrentProfile() async {
    final session = _session;
    if (session == null) throw StateError('Not signed in.');
    return UserProfile(
      id: session.userId,
      username: session.username,
      email: session.email,
      displayName: _displayName,
      address: _address,
      city: _city,
      state: _state,
      zipCode: _zipCode,
      showLocationPublicly: _showLocationPublicly,
      showAddressPublicly: _showAddressPublicly,
      denominationBackground: _denominationBackground,
      lookingFor: _lookingFor,
      phone: _phone,
      showPhonePublicly: _showPhonePublicly,
      socialLinks: Map<String, String>.unmodifiable(_socialLinks),
      showSocialLinksPublicly: _showSocialLinksPublicly,
      subtitle: _subtitle,
      bio: _bio,
      isDiscoverable: _isDiscoverable,
      role: _role,
      affiliatedChurchId: _affiliatedChurchId,
      themePreference: _themePreference,
    );
  }

  @override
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
  }) async {
    final session = _session;
    if (session == null) throw StateError('Not signed in.');
    _session = AuthUserSession(
      userId: session.userId,
      username: username.trim(),
      email: email.trim(),
    );
    _displayName = displayName.trim();
    _address = address.trim();
    _city = city.trim();
    _state = state.trim();
    _zipCode = zipCode.trim();
    _showLocationPublicly = showLocationPublicly;
    _showAddressPublicly = showAddressPublicly;
    _denominationBackground = denominationBackground.trim();
    _lookingFor = lookingFor.trim();
    _phone = phone.trim();
    _showPhonePublicly = showPhonePublicly;
    _socialLinks = {
      for (final entry in socialLinks.entries)
        if (entry.value.trim().isNotEmpty) entry.key: entry.value.trim(),
    };
    _showSocialLinksPublicly = showSocialLinksPublicly;
    _subtitle = subtitle.trim();
    _bio = bio.trim();
    _isDiscoverable = isDiscoverable;
    _affiliatedChurchId = affiliatedChurchId;
    return fetchCurrentProfile();
  }

  @override
  Future<void> updateThemePreference(AppThemePreference preference) async {
    _themePreference = preference;
  }

  @override
  Future<int> fetchVeteranThreshold() async => veteranThreshold;

  @override
  Future<List<ManagedUserRole>> fetchManageableUsers() async =>
      List<ManagedUserRole>.unmodifiable(_managedUsers);

  @override
  Future<void> setUserRole({
    required String targetUserId,
    required UserRole role,
  }) async {
    final idx = _managedUsers.indexWhere((u) => u.userId == targetUserId);
    if (idx != -1) {
      final existing = _managedUsers[idx];
      _managedUsers[idx] = ManagedUserRole(
        userId: existing.userId,
        username: existing.username,
        role: role,
      );
    }
  }

  @override
  Future<List<Question>> fetchQuestions() async {
    return _questions.map((q) {
      final answeredByUser = _responses.containsKey(q.id) ? 1 : 0;
      final qFeedback = _feedback.where((f) => f.questionId == q.id).toList();
      final openInappropriate = qFeedback
          .where(
            (f) =>
                f.status == QuestionFeedbackStatus.open &&
                f.category == QuestionFeedbackCategory.inappropriate,
          )
          .length;
      final openMisleading = qFeedback
          .where(
            (f) =>
                f.status == QuestionFeedbackStatus.open &&
                f.category == QuestionFeedbackCategory.leadingWording,
          )
          .length;

      return q.copyWith(
        answerCount: q.answerCount + answeredByUser,
        feedbackCount: q.feedbackCount + qFeedback.length,
        openInappropriateFlags: q.openInappropriateFlags + openInappropriate,
        openMisleadingFlags: q.openMisleadingFlags + openMisleading,
      );
    }).toList(growable: false);
  }

  @override
  Future<Question> submitQuestion({
    required String topic,
    required String prompt,
    required List<String> optionTexts,
    DoctrinalDomain domain = DoctrinalDomain.ecclesiology,
  }) async {
    if (!_role.canSubmitQuestions) {
      throw StateError('Veteran or Admin privileges required.');
    }
    final question = Question(
      id: 'community_${_nextQuestionId++}',
      topic: topic.trim(),
      prompt: prompt.trim(),
      domain: domain,
      submittedBy: _session?.username ?? 'veteran',
      options: [
        for (final text in optionTexts) AnswerOption(text: text.trim()),
      ],
    );
    _questions.add(question);
    return question;
  }

  @override
  Future<Question> updateQuestion({
    required String questionId,
    required String topic,
    required String prompt,
    required List<String> optionTexts,
    DoctrinalDomain? domain,
  }) async {
    if (!_role.isAdmin) {
      throw StateError('Admin privileges required.');
    }
    final idx = _questions.indexWhere((q) => q.id == questionId);
    if (idx == -1) {
      throw StateError('Question not found.');
    }
    final existing = _questions[idx];
    final updatedOptions = <AnswerOption>[
      for (var i = 0; i < optionTexts.length; i++)
        AnswerOption(
          text: optionTexts[i].trim(),
          weights: i < existing.options.length
              ? existing.options[i].weights
              : const {},
        ),
    ];
    final updated = Question(
      id: existing.id,
      topic: topic.trim(),
      prompt: prompt.trim(),
      domain: domain ?? existing.domain,
      submittedBy: existing.submittedBy,
      options: updatedOptions,
    );
    _questions[idx] = updated;
    return updated;
  }

  @override
  Future<void> submitQuestionFeedback({
    required String questionId,
    required QuestionFeedbackCategory category,
    required String comment,
  }) async {
    _feedback.insert(
      0,
      QuestionFeedback(
        id: _nextFeedbackId++,
        questionId: questionId,
        userId: _session?.userId ?? 'local_user',
        username: _session?.username ?? 'member',
        category: category,
        comment: comment.trim(),
        status: QuestionFeedbackStatus.open,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<List<QuestionFeedback>> fetchAllQuestionFeedback() async =>
      List<QuestionFeedback>.unmodifiable(_feedback);

  @override
  Future<void> updateQuestionFeedbackStatus({
    required int feedbackId,
    required QuestionFeedbackStatus status,
  }) async {
    final idx = _feedback.indexWhere((f) => f.id == feedbackId);
    if (idx != -1) {
      _feedback[idx] = _feedback[idx].copyWith(status: status);
    }
  }

  @override
  Future<Map<String, QuestionResponse>> fetchUserResponses() async =>
      Map<String, QuestionResponse>.of(_responses);

  @override
  Future<void> saveSingleUserResponse(
    String questionId,
    QuestionResponse response,
  ) async {
    _responses[questionId] = response;
    if (_role == UserRole.member && _responses.length >= veteranThreshold) {
      _role = UserRole.veteran;
    }
  }

  @override
  Future<void> deleteSingleUserResponse(String questionId) async {
    _responses.remove(questionId);
  }

  @override
  Future<void> saveUserResponses(
    Map<String, QuestionResponse> responses, {
    required List<String> allQuestionIds,
  }) async {
    _responses
      ..clear()
      ..addAll(responses);
    if (_role == UserRole.member && _responses.length >= veteranThreshold) {
      _role = UserRole.veteran;
    }
  }

  List<MatchProfile> _resolvedProfiles() {
    final churchesById = <String, MatchProfile>{
      for (final p in _profiles)
        if (p.kind == MatchKind.church) p.id: p,
    };
    return _profiles.map((p) {
      final parentId = p.parentChurchId;
      if (parentId != null && churchesById.containsKey(parentId)) {
        return p.withInheritedParent(churchesById[parentId]!);
      }
      return p;
    }).toList(growable: false);
  }

  @override
  Future<List<MatchProfile>> fetchChurches() async => _resolvedProfiles()
      .where((p) => p.kind == MatchKind.church)
      .toList(growable: false);

  @override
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
  }) async {
    if (parentChurchId != null) {
      final parentIdx = _profiles.indexWhere((p) => p.id == parentChurchId);
      if (parentIdx == -1) {
        throw StateError('Parent church not found.');
      }
      final parent = _profiles[parentIdx];
      final currentUser = _session != null ? await fetchCurrentProfile() : null;
      if (!parent.canAddCampusBy(currentUser)) {
        throw StateError(
          'This parent church does not allow community members to add campuses.',
        );
      }
    }

    final compiledDist = affiliateCreator
        ? <String, Map<int, double>>{
            for (final entry in _responses.entries)
              entry.key: {entry.value.myAnswerIndex: 1.0},
          }
        : const <String, Map<int, double>>{};

    final trimmedCity = city.trim();
    final trimmedState = state.trim();
    final trimmedDenom = denomination.trim();
    final location = trimmedCity.isNotEmpty && trimmedState.isNotEmpty
        ? '$trimmedCity, $trimmedState'
        : (trimmedCity.isNotEmpty ? trimmedCity : trimmedState);
    final subtitle = [
      if (location.isNotEmpty) location,
      if (trimmedDenom.isNotEmpty) trimmedDenom,
    ].join(' · ');

    final church = MatchProfile.church(
      id: 'church_${_nextChurchId++}',
      name: name.trim(),
      subtitle: subtitle,
      bio: bio.trim(),
      verificationStatus: ChurchVerificationStatus.unverified,
      affiliatedMemberCount: affiliateCreator ? 1 : 0,
      createdBy: _session?.userId,
      parentChurchId: parentChurchId,
      churchDetails: ChurchDetails(
        address: address.trim(),
        city: trimmedCity,
        state: trimmedState,
        zipCode: zipCode.trim(),
        denomination: trimmedDenom,
        phone: phone.trim(),
        websiteUrl: websiteUrl.trim(),
        googleBusinessUrl: googleBusinessUrl.trim(),
      ),
      compiledAnswerDistributions: compiledDist,
    );
    _profiles.add(church);

    if (affiliateCreator) {
      _affiliatedChurchId = church.id;
      if (parentChurchId != null) {
        final parentIdx = _profiles.indexWhere((p) => p.id == parentChurchId);
        if (parentIdx != -1) {
          final parent = _profiles[parentIdx];
          final mergedCompiled = <String, Map<int, double>>{
            ...parent.compiledAnswerDistributions,
            for (final entry in compiledDist.entries)
              if (!parent.compiledAnswerDistributions.containsKey(entry.key))
                entry.key: entry.value,
          };
          _profiles[parentIdx] = MatchProfile.church(
            id: parent.id,
            name: parent.name,
            subtitle: parent.subtitle,
            bio: parent.bio,
            verificationStatus:
                parent.verificationStatus ?? ChurchVerificationStatus.unverified,
            affiliatedMemberCount: (parent.affiliatedMemberCount ?? 0) + 1,
            createdBy: parent.createdBy,
            claimedBy: parent.claimedBy,
            parentChurchId: parent.parentChurchId,
            allowCommunityCampuses: parent.allowCommunityCampuses,
            churchDetails: parent.churchDetails,
            officialAnswerDistributions: parent.officialAnswerDistributions,
            compiledAnswerDistributions: mergedCompiled,
          );
        }
      }
    }

    return _resolvedProfiles().firstWhere((p) => p.id == church.id);
  }

  @override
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
  }) async {
    final idx = _profiles.indexWhere((p) => p.id == churchId);
    if (idx == -1) {
      throw StateError('Church not found.');
    }
    final existing = _profiles[idx];

    final effectiveParentId = updateParentChurch
        ? parentChurchId
        : existing.parentChurchId;

    if (updateParentChurch &&
        effectiveParentId != null &&
        effectiveParentId != existing.parentChurchId) {
      final parentIdx = _profiles.indexWhere((p) => p.id == effectiveParentId);
      if (parentIdx == -1 || effectiveParentId == churchId) {
        throw StateError('Invalid parent church.');
      }
      final parent = _profiles[parentIdx];
      final currentUser = _session != null ? await fetchCurrentProfile() : null;
      if (!parent.canAddCampusBy(currentUser)) {
        throw StateError(
          'This parent church does not allow community members to add campuses.',
        );
      }
    }

    final trimmedCity = city.trim();
    final trimmedState = state.trim();
    final trimmedDenom = denomination.trim();
    final location = trimmedCity.isNotEmpty && trimmedState.isNotEmpty
        ? '$trimmedCity, $trimmedState'
        : (trimmedCity.isNotEmpty ? trimmedCity : trimmedState);
    final subtitle = [
      if (location.isNotEmpty) location,
      if (trimmedDenom.isNotEmpty) trimmedDenom,
    ].join(' · ');

    final updated = MatchProfile.church(
      id: existing.id,
      name: name.trim(),
      subtitle: subtitle,
      bio: bio.trim(),
      verificationStatus:
          existing.verificationStatus ?? ChurchVerificationStatus.unverified,
      affiliatedMemberCount: existing.affiliatedMemberCount ?? 0,
      createdBy: existing.createdBy,
      claimedBy: existing.claimedBy,
      parentChurchId: effectiveParentId,
      allowCommunityCampuses:
          allowCommunityCampuses ?? existing.allowCommunityCampuses,
      churchDetails: ChurchDetails(
        address: address.trim(),
        city: trimmedCity,
        state: trimmedState,
        zipCode: zipCode.trim(),
        denomination: trimmedDenom,
        phone: phone.trim(),
        websiteUrl: websiteUrl.trim(),
        googleBusinessUrl: googleBusinessUrl.trim(),
      ),
      officialAnswerDistributions: existing.officialAnswerDistributions,
      compiledAnswerDistributions: existing.compiledAnswerDistributions,
    );
    _profiles[idx] = updated;
    return _resolvedProfiles().firstWhere((p) => p.id == churchId);
  }

  @override
  Future<void> setChurchParent({
    required String churchId,
    required String? parentChurchId,
  }) async {
    final idx = _profiles.indexWhere((p) => p.id == churchId);
    if (idx == -1) {
      throw StateError('Church not found.');
    }
    final existing = _profiles[idx];
    if (parentChurchId == existing.parentChurchId) return;

    if (parentChurchId != null) {
      final parentIdx = _profiles.indexWhere((p) => p.id == parentChurchId);
      if (parentIdx == -1 || parentChurchId == churchId) {
        throw StateError('Invalid parent church.');
      }
      final parent = _profiles[parentIdx];
      final currentUser = _session != null ? await fetchCurrentProfile() : null;
      if (!parent.canAddCampusBy(currentUser)) {
        throw StateError(
          'This parent church does not allow community members to add campuses.',
        );
      }
    }

    _profiles[idx] = MatchProfile.church(
      id: existing.id,
      name: existing.name,
      subtitle: existing.subtitle,
      bio: existing.bio,
      verificationStatus:
          existing.verificationStatus ?? ChurchVerificationStatus.unverified,
      affiliatedMemberCount: existing.affiliatedMemberCount ?? 0,
      createdBy: existing.createdBy,
      claimedBy: existing.claimedBy,
      parentChurchId: parentChurchId,
      allowCommunityCampuses: existing.allowCommunityCampuses,
      churchDetails: existing.churchDetails,
      officialAnswerDistributions: existing.officialAnswerDistributions,
      compiledAnswerDistributions: existing.compiledAnswerDistributions,
    );
  }

  @override
  Future<List<MatchProfile>> fetchMatchProfiles() async =>
      List<MatchProfile>.unmodifiable(_resolvedProfiles());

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
