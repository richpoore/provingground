import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/match_profile.dart';
import '../models/question.dart';
import '../models/question_feedback.dart';
import '../models/user_profile.dart';
import 'doctrine_repository.dart';

class SupabaseDoctrineRepository implements DoctrineRepository {
  SupabaseDoctrineRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  AuthUserSession? _currentSession;

  @override
  AuthUserSession? get currentSession => _currentSession;

  @override
  Stream<AuthUserSession?> get authStateChanges =>
      _client.auth.onAuthStateChange.asyncMap((state) async {
        final user = state.session?.user;
        if (user == null) {
          _currentSession = null;
          return null;
        }
        return _loadSessionForUser(user);
      });

  Future<AuthUserSession> _loadSessionForUser(User user) async {
    final profileRow = await _client
        .from('profiles')
        .select('username')
        .eq('id', user.id)
        .maybeSingle();

    final fallbackUsername =
        (user.userMetadata?['username'] as String?)?.trim() ??
        user.email?.split('@').first ??
        'believer';

    final username =
        (profileRow?['username'] as String?)?.trim() ?? fallbackUsername;

    final session = AuthUserSession(
      userId: user.id,
      username: username,
      email: user.email ?? '',
    );
    _currentSession = session;
    return session;
  }

  @override
  Future<AuthUserSession?> restoreSession() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      _currentSession = null;
      return null;
    }
    return _loadSessionForUser(user);
  }

  @override
  Future<AuthUserSession> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('Sign in did not return a user.');
    }
    return _loadSessionForUser(user);
  }

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String username,
  }) async {
    final trimmedUsername = username.trim();
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      emailRedirectTo: kIsWeb ? Uri.base.origin : null,
      data: {'username': trimmedUsername},
    );

    if (response.session != null && response.user != null) {
      final session = await _loadSessionForUser(response.user!);
      return SignUpResult(session: session);
    }

    return const SignUpResult(needsEmailConfirmation: true);
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
    _currentSession = null;
  }

  @override
  Future<UserProfile> fetchCurrentProfile() async {
    final session = _currentSession ?? await restoreSession();
    if (session == null) {
      throw StateError('Not signed in.');
    }

    final results = await Future.wait<dynamic>([
      _client
          .from('profiles')
          .select(
            'id, username, display_name, address, city, state, zip_code, '
            'show_location_publicly, show_address_publicly, '
            'denomination_background, looking_for, phone, show_phone_publicly, '
            'social_links, show_social_links_publicly, subtitle, bio, '
            'affiliated_church_id, is_discoverable, theme_preference',
          )
          .eq('id', session.userId)
          .single(),
      _client
          .from('user_roles')
          .select('role')
          .eq('user_id', session.userId)
          .maybeSingle(),
    ]);

    final profileRow = results[0] as Map<String, dynamic>;
    final roleRow = results[1] as Map<String, dynamic>?;

    final username = (profileRow['username'] as String).trim();
    _currentSession = AuthUserSession(
      userId: session.userId,
      username: username,
      email: _client.auth.currentUser?.email ?? session.email,
    );

    final rawLinks =
        profileRow['social_links'] as Map<String, dynamic>? ?? const {};
    final socialLinks = <String, String>{
      for (final entry in rawLinks.entries)
        if (entry.value is String && (entry.value as String).trim().isNotEmpty)
          entry.key: (entry.value as String).trim(),
    };

    return UserProfile(
      id: profileRow['id'] as String,
      username: username,
      email: _currentSession!.email,
      displayName: profileRow['display_name'] as String? ?? '',
      address: profileRow['address'] as String? ?? '',
      city: profileRow['city'] as String? ?? '',
      state: profileRow['state'] as String? ?? '',
      zipCode: profileRow['zip_code'] as String? ?? '',
      showLocationPublicly:
          profileRow['show_location_publicly'] as bool? ?? false,
      showAddressPublicly:
          profileRow['show_address_publicly'] as bool? ?? false,
      denominationBackground:
          profileRow['denomination_background'] as String? ?? '',
      lookingFor: profileRow['looking_for'] as String? ?? '',
      phone: profileRow['phone'] as String? ?? '',
      showPhonePublicly: profileRow['show_phone_publicly'] as bool? ?? false,
      socialLinks: socialLinks,
      showSocialLinksPublicly:
          profileRow['show_social_links_publicly'] as bool? ?? false,
      subtitle: profileRow['subtitle'] as String? ?? '',
      bio: profileRow['bio'] as String? ?? '',
      isDiscoverable: profileRow['is_discoverable'] as bool? ?? true,
      affiliatedChurchId: profileRow['affiliated_church_id'] as String?,
      themePreference: AppThemePreference.fromDb(
        profileRow['theme_preference'] as String?,
      ),
      role: UserRole.fromString(roleRow?['role'] as String?),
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
    final session = _currentSession ?? await restoreSession();
    if (session == null) {
      throw StateError('Not signed in.');
    }

    final trimmedEmail = email.trim();
    if (trimmedEmail.isNotEmpty &&
        trimmedEmail.toLowerCase() != session.email.toLowerCase()) {
      await _client.auth.updateUser(UserAttributes(email: trimmedEmail));
    }

    final trimmedCity = city.trim();
    final trimmedState = state.trim();
    final trimmedDenom = denominationBackground.trim();
    final trimmedSubtitle = subtitle.trim();
    final location = trimmedCity.isNotEmpty && trimmedState.isNotEmpty
        ? '$trimmedCity, $trimmedState'
        : (trimmedCity.isNotEmpty ? trimmedCity : trimmedState);
    final includePublicLocation = showLocationPublicly || showAddressPublicly;
    final computedSubtitle = trimmedSubtitle.isNotEmpty
        ? trimmedSubtitle
        : [
            if (includePublicLocation && location.isNotEmpty) location,
            if (trimmedDenom.isNotEmpty) trimmedDenom,
          ].join(' · ');

    final cleanedLinks = <String, String>{
      for (final entry in socialLinks.entries)
        if (entry.value.trim().isNotEmpty) entry.key: entry.value.trim(),
    };

    await _client
        .from('profiles')
        .update({
          'username': username.trim(),
          'display_name': displayName.trim(),
          'address': address.trim(),
          'city': trimmedCity,
          'state': trimmedState,
          'zip_code': zipCode.trim(),
          'show_location_publicly': showLocationPublicly,
          'show_address_publicly': showAddressPublicly,
          'denomination_background': trimmedDenom,
          'looking_for': lookingFor.trim(),
          'phone': phone.trim(),
          'show_phone_publicly': showPhonePublicly,
          'social_links': cleanedLinks,
          'show_social_links_publicly': showSocialLinksPublicly,
          'subtitle': computedSubtitle,
          'bio': bio.trim(),
          'is_discoverable': isDiscoverable,
          'affiliated_church_id': affiliatedChurchId,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', session.userId);

    return fetchCurrentProfile();
  }

  @override
  Future<void> updateThemePreference(AppThemePreference preference) async {
    final session = _currentSession ?? await restoreSession();
    if (session == null) return;
    await _client
        .from('profiles')
        .update({
          'theme_preference': preference.name,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', session.userId);
  }

  @override
  Future<int> fetchVeteranThreshold() async {
    final row = await _client
        .from('app_settings')
        .select('value_int')
        .eq('key', 'veteran_question_threshold')
        .maybeSingle();
    return (row?['value_int'] as num?)?.toInt() ?? 10;
  }

  @override
  Future<List<ManagedUserRole>> fetchManageableUsers() async {
    final session = _currentSession ?? await restoreSession();
    if (session == null) return const [];

    final rows = await _client
        .from('user_roles')
        .select('user_id, role, profiles!user_roles_user_id_fkey(username)')
        .neq('user_id', session.userId)
        .order('role', ascending: true);

    return (rows as List<dynamic>).map((raw) {
      final row = raw as Map<String, dynamic>;
      final profile = row['profiles'] as Map<String, dynamic>?;
      return ManagedUserRole(
        userId: row['user_id'] as String,
        username: profile?['username'] as String? ?? 'Unknown',
        role: UserRole.fromString(row['role'] as String?),
      );
    }).toList();
  }

  @override
  Future<void> setUserRole({
    required String targetUserId,
    required UserRole role,
  }) async {
    await _client.rpc(
      'admin_set_user_role',
      params: {
        'target_user_id': targetUserId,
        'new_role': role.name,
      },
    );
  }

  @override
  Future<List<Question>> fetchQuestions() async {
    final rows = await _client
        .from('questions')
        .select(
          'id, topic, prompt, doctrinal_domain, is_core, sort_order, '
          'submitted_by_username, answer_count, feedback_count, '
          'open_inappropriate_flags, open_misleading_flags, '
          'question_options(option_index, option_text, tradition_weights)',
        )
        .order('is_core', ascending: false)
        .order('sort_order', ascending: true)
        .order('created_at', ascending: true);

    return (rows as List<dynamic>).map((raw) {
      final row = raw as Map<String, dynamic>;
      final rawOptions =
          (row['question_options'] as List<dynamic>? ?? const [])
              .cast<Map<String, dynamic>>()
            ..sort(
              (a, b) => (a['option_index'] as int).compareTo(
                b['option_index'] as int,
              ),
            );

      final options = rawOptions.map((opt) {
        final weightsJson =
            opt['tradition_weights'] as Map<String, dynamic>? ?? const {};
        final weights = <TheologicalTradition, int>{};
        weightsJson.forEach((key, value) {
          final tradition = _parseTradition(key);
          if (tradition != null && value is num) {
            weights[tradition] = value.toInt();
          }
        });
        return AnswerOption(
          text: opt['option_text'] as String,
          weights: weights,
        );
      }).toList();

      return Question(
        id: row['id'] as String,
        topic: row['topic'] as String,
        prompt: row['prompt'] as String,
        domain: DoctrinalDomain.fromDb(row['doctrinal_domain'] as String?),
        options: options,
        submittedBy: row['submitted_by_username'] as String?,
        answerCount: (row['answer_count'] as num?)?.toInt() ?? 0,
        feedbackCount: (row['feedback_count'] as num?)?.toInt() ?? 0,
        openInappropriateFlags:
            (row['open_inappropriate_flags'] as num?)?.toInt() ?? 0,
        openMisleadingFlags:
            (row['open_misleading_flags'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }

  @override
  Future<Question> submitQuestion({
    required String topic,
    required String prompt,
    required List<String> optionTexts,
    DoctrinalDomain domain = DoctrinalDomain.ecclesiology,
  }) async {
    final session = _currentSession ?? await restoreSession();
    if (session == null) {
      throw StateError('You must be signed in to submit a question.');
    }

    final questionId = 'community_${DateTime.now().microsecondsSinceEpoch}';
    final trimmedTopic = topic.trim();
    final trimmedPrompt = prompt.trim();

    await _client.from('questions').insert({
      'id': questionId,
      'topic': trimmedTopic,
      'prompt': trimmedPrompt,
      'doctrinal_domain': domain.dbValue,
      'is_core': false,
      'submitted_by': session.userId,
      'submitted_by_username': session.username,
    });

    final optionRows = [
      for (var i = 0; i < optionTexts.length; i++)
        {
          'question_id': questionId,
          'option_index': i,
          'option_text': optionTexts[i].trim(),
          'tradition_weights': const <String, int>{},
        },
    ];
    await _client.from('question_options').insert(optionRows);

    return Question(
      id: questionId,
      topic: trimmedTopic,
      prompt: trimmedPrompt,
      domain: domain,
      submittedBy: session.username,
      options: [
        for (final text in optionTexts) AnswerOption(text: text.trim()),
      ],
    );
  }

  @override
  Future<Question> updateQuestion({
    required String questionId,
    required String topic,
    required String prompt,
    required List<String> optionTexts,
    DoctrinalDomain? domain,
  }) async {
    final trimmedTopic = topic.trim();
    final trimmedPrompt = prompt.trim();

    await _client
        .from('questions')
        .update({
          'topic': trimmedTopic,
          'prompt': trimmedPrompt,
          if (domain != null) 'doctrinal_domain': domain.dbValue,
        })
        .eq('id', questionId);

    final existingOptionRows = await _client
        .from('question_options')
        .select('option_index')
        .eq('question_id', questionId);

    final existingIndices = (existingOptionRows as List<dynamic>)
        .map((r) => ((r as Map<String, dynamic>)['option_index'] as num).toInt())
        .toSet();

    for (var i = 0; i < optionTexts.length; i++) {
      final text = optionTexts[i].trim();
      if (existingIndices.contains(i)) {
        await _client
            .from('question_options')
            .update({'option_text': text})
            .eq('question_id', questionId)
            .eq('option_index', i);
      } else {
        await _client.from('question_options').insert({
          'question_id': questionId,
          'option_index': i,
          'option_text': text,
          'tradition_weights': const <String, int>{},
        });
      }
    }

    final refreshed = await fetchQuestions();
    return refreshed.firstWhere((q) => q.id == questionId);
  }

  @override
  Future<void> submitQuestionFeedback({
    required String questionId,
    required QuestionFeedbackCategory category,
    required String comment,
  }) async {
    final session = _currentSession ?? await restoreSession();
    if (session == null) {
      throw StateError('You must be signed in to submit feedback.');
    }

    await _client.from('question_feedback').insert({
      'question_id': questionId,
      'user_id': session.userId,
      'username': session.username,
      'category': category.dbValue,
      'comment': comment.trim(),
      'status': 'open',
    });
  }

  @override
  Future<List<QuestionFeedback>> fetchAllQuestionFeedback() async {
    final rows = await _client
        .from('question_feedback')
        .select(
          'id, question_id, user_id, username, category, comment, status, created_at',
        )
        .order('created_at', ascending: false);

    return (rows as List<dynamic>).map((raw) {
      final row = raw as Map<String, dynamic>;
      return QuestionFeedback(
        id: (row['id'] as num).toInt(),
        questionId: row['question_id'] as String,
        userId: row['user_id'] as String,
        username: row['username'] as String? ?? 'Unknown',
        category: QuestionFeedbackCategory.fromDb(row['category'] as String?),
        comment: row['comment'] as String? ?? '',
        status: QuestionFeedbackStatus.fromDb(row['status'] as String?),
        createdAt:
            DateTime.tryParse(row['created_at'] as String? ?? '') ??
            DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<void> updateQuestionFeedbackStatus({
    required int feedbackId,
    required QuestionFeedbackStatus status,
  }) async {
    final session = _currentSession ?? await restoreSession();
    final isOpen = status == QuestionFeedbackStatus.open;

    await _client
        .from('question_feedback')
        .update({
          'status': status.dbValue,
          'resolved_at': isOpen ? null : DateTime.now().toUtc().toIso8601String(),
          'resolved_by': isOpen ? null : session?.userId,
        })
        .eq('id', feedbackId);
  }

  @override
  Future<Map<String, QuestionResponse>> fetchUserResponses() async {
    final session = _currentSession ?? await restoreSession();
    if (session == null) return const {};

    final rows = await _client
        .from('user_responses')
        .select(
          'question_id, my_option_index, acceptable_option_indices, importance',
        )
        .eq('user_id', session.userId);

    final result = <String, QuestionResponse>{};
    for (final raw in rows as List<dynamic>) {
      final row = raw as Map<String, dynamic>;
      final questionId = row['question_id'] as String;
      final acceptableList =
          (row['acceptable_option_indices'] as List<dynamic>? ?? const [])
              .map((e) => (e as num).toInt())
              .toSet();
      result[questionId] = QuestionResponse(
        myAnswerIndex: (row['my_option_index'] as num).toInt(),
        acceptableAnswerIndices: acceptableList,
        importance: _parseImportance(row['importance'] as String?),
      );
    }
    return result;
  }

  @override
  Future<void> saveSingleUserResponse(
    String questionId,
    QuestionResponse response,
  ) async {
    final session = _currentSession ?? await restoreSession();
    if (session == null) return;

    await _client.from('user_responses').upsert(
      {
        'user_id': session.userId,
        'question_id': questionId,
        'my_option_index': response.myAnswerIndex,
        'acceptable_option_indices': response.acceptableAnswerIndices.toList()
          ..sort(),
        'importance': response.importance.name,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: 'user_id,question_id',
    );
  }

  @override
  Future<void> deleteSingleUserResponse(String questionId) async {
    final session = _currentSession ?? await restoreSession();
    if (session == null) return;

    await _client
        .from('user_responses')
        .delete()
        .eq('user_id', session.userId)
        .eq('question_id', questionId);
  }

  @override
  Future<void> saveUserResponses(
    Map<String, QuestionResponse> responses, {
    required List<String> allQuestionIds,
  }) async {
    final session = _currentSession ?? await restoreSession();
    if (session == null) return;

    if (responses.isNotEmpty) {
      final upsertRows = responses.entries.map((entry) {
        final r = entry.value;
        return {
          'user_id': session.userId,
          'question_id': entry.key,
          'my_option_index': r.myAnswerIndex,
          'acceptable_option_indices': r.acceptableAnswerIndices.toList()
            ..sort(),
          'importance': r.importance.name,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        };
      }).toList();

      await _client
          .from('user_responses')
          .upsert(upsertRows, onConflict: 'user_id,question_id');
    }

    final skippedIds = allQuestionIds
        .where((id) => !responses.containsKey(id))
        .toList();
    if (skippedIds.isNotEmpty) {
      await _client
          .from('user_responses')
          .delete()
          .eq('user_id', session.userId)
          .inFilter('question_id', skippedIds);
    }
  }

  Map<String, Map<int, double>> _normalizeCounts(
    Map<String, Map<int, int>> countsByQuestion,
  ) {
    final distributions = <String, Map<int, double>>{};
    countsByQuestion.forEach((qId, optionCounts) {
      final total = optionCounts.values.fold<int>(0, (sum, c) => sum + c);
      if (total <= 0) return;
      distributions[qId] = {
        for (final entry in optionCounts.entries)
          entry.key: entry.value / total,
      };
    });
    return distributions;
  }

  MatchProfile _mapChurchRow(Map<String, dynamic> row) {
    final answerRows = (row['church_answers'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();

    final officialCounts = <String, Map<int, int>>{};
    final compiledCounts = <String, Map<int, int>>{};

    for (final ans in answerRows) {
      final qId = ans['question_id'] as String;
      final optIdx = (ans['option_index'] as num).toInt();
      final count = (ans['answer_count'] as num).toInt();
      if (count <= 0) continue;

      final target = ans['source_type'] == 'official'
          ? officialCounts
          : compiledCounts;
      final qMap = target.putIfAbsent(qId, () => <int, int>{});
      qMap[optIdx] = (qMap[optIdx] ?? 0) + count;
    }

    return MatchProfile.church(
      id: row['id'] as String,
      name: row['name'] as String,
      subtitle: row['subtitle'] as String? ?? '',
      bio: row['bio'] as String? ?? '',
      verificationStatus: ChurchVerificationStatus.fromDb(
        row['verification_status'] as String?,
      ),
      affiliatedMemberCount:
          (row['affiliated_member_count'] as num?)?.toInt() ?? 0,
      createdBy: row['created_by'] as String?,
      claimedBy: row['claimed_by'] as String?,
      parentChurchId: row['parent_church_id'] as String?,
      allowCommunityCampuses:
          row['allow_community_campuses'] as bool? ?? true,
      churchDetails: ChurchDetails(
        address: row['address'] as String? ?? '',
        city: row['city'] as String? ?? '',
        state: row['state'] as String? ?? '',
        zipCode: row['zip_code'] as String? ?? '',
        denomination: row['denomination'] as String? ?? '',
        phone: row['phone'] as String? ?? '',
        websiteUrl: row['website_url'] as String? ?? '',
        googleBusinessUrl: row['google_business_url'] as String? ?? '',
      ),
      officialAnswerDistributions: _normalizeCounts(officialCounts),
      compiledAnswerDistributions: _normalizeCounts(compiledCounts),
    );
  }

  static const String _churchSelectColumns =
      'id, name, address, city, state, zip_code, subtitle, bio, denomination, '
      'phone, website_url, google_business_url, verification_status, '
      'affiliated_member_count, created_by, claimed_by, parent_church_id, '
      'allow_community_campuses, '
      'church_answers(source_type, question_id, option_index, answer_count)';

  String _buildChurchSubtitle({
    required String city,
    required String state,
    required String denomination,
  }) {
    final location = city.isNotEmpty && state.isNotEmpty
        ? '$city, $state'
        : (city.isNotEmpty ? city : state);
    final parts = <String>[
      if (location.isNotEmpty) location,
      if (denomination.isNotEmpty) denomination,
    ];
    return parts.join(' · ');
  }

  @override
  Future<List<MatchProfile>> fetchChurches() async {
    final churchRows = await _client
        .from('churches')
        .select(_churchSelectColumns)
        .order('name', ascending: true);

    final rawChurches = (churchRows as List<dynamic>)
        .map((raw) => _mapChurchRow(raw as Map<String, dynamic>))
        .toList();

    final byId = <String, MatchProfile>{
      for (final church in rawChurches) church.id: church,
    };

    return rawChurches.map((church) {
      final parentId = church.parentChurchId;
      if (parentId != null && byId.containsKey(parentId)) {
        return church.withInheritedParent(byId[parentId]!);
      }
      return church;
    }).toList();
  }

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
    final session = _currentSession ?? await restoreSession();
    if (session == null) {
      throw StateError('You must be signed in to add a church.');
    }

    final trimmedName = name.trim();
    final trimmedCity = city.trim();
    final trimmedState = state.trim();
    final trimmedDenomination = denomination.trim();
    final computedSubtitle = _buildChurchSubtitle(
      city: trimmedCity,
      state: trimmedState,
      denomination: trimmedDenomination,
    );

    final slugBase = trimmedName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final slug =
        '${slugBase.isEmpty ? 'church' : slugBase}-${DateTime.now().millisecondsSinceEpoch}';

    final inserted = await _client
        .from('churches')
        .insert({
          'slug': slug,
          'name': trimmedName,
          'address': address.trim(),
          'city': trimmedCity,
          'state': trimmedState,
          'zip_code': zipCode.trim(),
          'subtitle': computedSubtitle,
          'denomination': trimmedDenomination,
          'phone': phone.trim(),
          'website_url': websiteUrl.trim(),
          'google_business_url': googleBusinessUrl.trim(),
          'bio': bio.trim(),
          'parent_church_id': ?parentChurchId,
          'answer_source': 'compiled_members',
          'verification_status': 'unverified',
          'affiliated_member_count': 0,
          'created_by': session.userId,
        })
        .select('id')
        .single();

    final churchId = inserted['id'] as String;

    if (affiliateCreator) {
      await _client
          .from('profiles')
          .update({
            'affiliated_church_id': churchId,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', session.userId);
    }

    final refreshed = await _client
        .from('churches')
        .select(_churchSelectColumns)
        .eq('id', churchId)
        .single();

    return _mapChurchRow(refreshed);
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
    final trimmedName = name.trim();
    final trimmedCity = city.trim();
    final trimmedState = state.trim();
    final trimmedDenomination = denomination.trim();
    final computedSubtitle = _buildChurchSubtitle(
      city: trimmedCity,
      state: trimmedState,
      denomination: trimmedDenomination,
    );

    final updates = <String, dynamic>{
      'name': trimmedName,
      'address': address.trim(),
      'city': trimmedCity,
      'state': trimmedState,
      'zip_code': zipCode.trim(),
      'subtitle': computedSubtitle,
      'denomination': trimmedDenomination,
      'phone': phone.trim(),
      'website_url': websiteUrl.trim(),
      'google_business_url': googleBusinessUrl.trim(),
      'bio': bio.trim(),
    };
    if (updateParentChurch) {
      updates['parent_church_id'] = parentChurchId;
    }
    if (allowCommunityCampuses != null) {
      updates['allow_community_campuses'] = allowCommunityCampuses;
    }

    await _client.from('churches').update(updates).eq('id', churchId);

    final refreshed = await _client
        .from('churches')
        .select(_churchSelectColumns)
        .eq('id', churchId)
        .single();

    return _mapChurchRow(refreshed);
  }

  @override
  Future<void> setChurchParent({
    required String churchId,
    required String? parentChurchId,
  }) async {
    await _client
        .from('churches')
        .update({'parent_church_id': parentChurchId})
        .eq('id', churchId);
  }

  @override
  Future<List<MatchProfile>> fetchMatchProfiles() async {
    final churches = await fetchChurches();

    final people = <MatchProfile>[];
    if (_client.auth.currentUser != null) {
      final rpcRows = await _client.rpc('get_discoverable_people_matches');
      for (final raw in rpcRows as List<dynamic>) {
        final row = raw as Map<String, dynamic>;
        final rawPublicAnswers =
            row['public_answers'] as Map<String, dynamic>? ?? const {};
        final publicAnswers = <String, int>{
          for (final entry in rawPublicAnswers.entries)
            entry.key: (entry.value as num).toInt(),
        };

        final rawLinks =
            row['social_links'] as Map<String, dynamic>? ?? const {};
        final publicSocialLinks = <String, String>{
          for (final entry in rawLinks.entries)
            if (entry.value is String &&
                (entry.value as String).trim().isNotEmpty)
              entry.key: (entry.value as String).trim(),
        };

        final personDetails = PersonDetails(
          displayName: row['display_name'] as String? ?? '',
          address: row['address'] as String? ?? '',
          city: row['city'] as String? ?? '',
          state: row['state'] as String? ?? '',
          zipCode: row['zip_code'] as String? ?? '',
          denominationBackground:
              row['denomination_background'] as String? ?? '',
          lookingFor: row['looking_for'] as String? ?? '',
          phone: row['phone'] as String? ?? '',
          socialLinks: publicSocialLinks,
        );

        final rawSubtitle = (row['subtitle'] as String?)?.trim() ?? '';
        final fallbackSubtitle = [
          if (personDetails.locationLabel.isNotEmpty)
            personDetails.locationLabel,
          if (personDetails.denominationBackground.isNotEmpty)
            personDetails.denominationBackground,
        ].join(' · ');

        people.add(
          MatchProfile.fromServerPerson(
            id: row['profile_id'] as String,
            name: personDetails.displayName.isNotEmpty
                ? '${personDetails.displayName} (@${row['username']})'
                : row['username'] as String,
            subtitle: rawSubtitle.isNotEmpty
                ? rawSubtitle
                : (fallbackSubtitle.isNotEmpty
                      ? fallbackSubtitle
                      : 'Community Member'),
            bio: (row['bio'] as String?)?.isNotEmpty == true
                ? row['bio'] as String
                : 'Open to theological matching and conversation.',
            publicAnswers: publicAnswers,
            youMatchThem: (row['you_match_them'] as num?)?.toDouble() ?? 0.0,
            rawYouMatchThem:
                (row['raw_you_match_them'] as num?)?.toDouble() ?? 0.0,
            personDetails: personDetails,
          ),
        );
      }
    }

    return [...churches, ...people];
  }

  @override
  Future<Set<String>> fetchConnectedIds() async {
    final session = _currentSession ?? await restoreSession();
    if (session == null) return <String>{};

    final rows = await _client
        .from('match_connections')
        .select('target_kind, target_church_id, target_user_id')
        .eq('user_id', session.userId);

    final connected = <String>{};
    for (final raw in rows as List<dynamic>) {
      final row = raw as Map<String, dynamic>;
      final targetId = row['target_kind'] == 'church'
          ? row['target_church_id'] as String?
          : row['target_user_id'] as String?;
      if (targetId != null) {
        connected.add(targetId);
      }
    }
    return connected;
  }

  @override
  Future<void> setConnection({
    required MatchProfile profile,
    required bool connected,
  }) async {
    final session = _currentSession ?? await restoreSession();
    if (session == null) return;

    final isChurch = profile.kind == MatchKind.church;
    if (connected) {
      await _client.from('match_connections').insert({
        'user_id': session.userId,
        'target_kind': isChurch ? 'church' : 'person',
        if (isChurch)
          'target_church_id': profile.id
        else
          'target_user_id': profile.id,
        'status': isChurch ? 'saved' : 'sent',
      });
    } else {
      final query = _client
          .from('match_connections')
          .delete()
          .eq('user_id', session.userId);
      if (isChurch) {
        await query.eq('target_church_id', profile.id);
      } else {
        await query.eq('target_user_id', profile.id);
      }
    }
  }

  TheologicalTradition? _parseTradition(String name) {
    for (final value in TheologicalTradition.values) {
      if (value.name == name) return value;
    }
    return null;
  }

  QuestionImportance _parseImportance(String? name) {
    for (final value in QuestionImportance.values) {
      if (value.name == name) return value;
    }
    return QuestionImportance.somewhat;
  }
}
