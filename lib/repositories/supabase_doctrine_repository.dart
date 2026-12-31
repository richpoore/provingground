import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/match_profile.dart';
import '../models/question.dart';
import 'doctrine_repository.dart';

class SupabaseDoctrineRepository implements DoctrineRepository {
  SupabaseDoctrineRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  AuthUserSession? _currentSession;

  @override
  AuthUserSession? get currentSession => _currentSession;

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
  Future<List<Question>> fetchQuestions() async {
    final rows = await _client
        .from('questions')
        .select(
          'id, topic, prompt, is_core, sort_order, submitted_by_username, '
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
        options: options,
        submittedBy: row['submitted_by_username'] as String?,
      );
    }).toList();
  }

  @override
  Future<Question> submitQuestion({
    required String topic,
    required String prompt,
    required List<String> optionTexts,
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
      submittedBy: session.username,
      options: [
        for (final text in optionTexts) AnswerOption(text: text.trim()),
      ],
    );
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

  @override
  Future<List<MatchProfile>> fetchMatchProfiles() async {
    final churchRows = await _client
        .from('churches')
        .select(
          'id, name, subtitle, bio, answer_source, affiliated_member_count, '
          'church_answers(question_id, option_index, answer_count)',
        )
        .order('name', ascending: true);

    final churches = (churchRows as List<dynamic>).map((raw) {
      final row = raw as Map<String, dynamic>;
      final answerRows =
          (row['church_answers'] as List<dynamic>? ?? const [])
              .cast<Map<String, dynamic>>();

      final countsByQuestion = <String, Map<int, int>>{};
      final totalsByQuestion = <String, int>{};

      for (final ans in answerRows) {
        final qId = ans['question_id'] as String;
        final optIdx = (ans['option_index'] as num).toInt();
        final count = (ans['answer_count'] as num).toInt();
        if (count <= 0) continue;

        final qMap = countsByQuestion.putIfAbsent(qId, () => <int, int>{});
        qMap[optIdx] = (qMap[optIdx] ?? 0) + count;
        totalsByQuestion[qId] = (totalsByQuestion[qId] ?? 0) + count;
      }

      final distributions = <String, Map<int, double>>{};
      countsByQuestion.forEach((qId, optionCounts) {
        final total = totalsByQuestion[qId] ?? 1;
        distributions[qId] = {
          for (final entry in optionCounts.entries)
            entry.key: entry.value / total,
        };
      });

      final source = row['answer_source'] == 'official_staff'
          ? AnswerSource.officialStaff
          : AnswerSource.compiledMembers;

      return MatchProfile(
        id: row['id'] as String,
        name: row['name'] as String,
        kind: MatchKind.church,
        subtitle: row['subtitle'] as String? ?? '',
        bio: row['bio'] as String? ?? '',
        answerSource: source,
        answerDistributions: distributions,
        affiliatedMemberCount:
            source == AnswerSource.compiledMembers
                ? (row['affiliated_member_count'] as num?)?.toInt()
                : null,
      );
    }).toList();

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

        people.add(
          MatchProfile.fromServerPerson(
            id: row['profile_id'] as String,
            name: row['username'] as String,
            subtitle: (row['subtitle'] as String?)?.isNotEmpty == true
                ? row['subtitle'] as String
                : 'Community Member',
            bio: (row['bio'] as String?)?.isNotEmpty == true
                ? row['bio'] as String
                : 'Open to theological matching and conversation.',
            publicAnswers: publicAnswers,
            youMatchThem: (row['you_match_them'] as num?)?.toDouble() ?? 0.0,
            rawYouMatchThem:
                (row['raw_you_match_them'] as num?)?.toDouble() ?? 0.0,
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
        if (isChurch) 'target_church_id': profile.id else 'target_user_id': profile.id,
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
