import 'question.dart';

enum MatchKind {
  church(label: 'Church'),
  person(label: 'Person');

  const MatchKind({required this.label});

  final String label;
}

enum AnswerSource {
  individual(
    badgeLabel: 'Member Profile',
    description: 'Answers provided directly by this person.',
  ),
  officialStaff(
    badgeLabel: 'Official Staff',
    description: 'Official doctrinal answers verified by church staff.',
  ),
  compiledMembers(
    badgeLabel: 'Compiled Members',
    description:
        'Positions compiled from affiliated members who attend this church.',
  );

  const AnswerSource({
    required this.badgeLabel,
    required this.description,
  });

  final String badgeLabel;
  final String description;
}

/// Unified profile representing either a Person or a Church that can be matched
/// against the current user's [QuestionResponse] map.
class MatchProfile {
  const MatchProfile({
    required this.id,
    required this.name,
    required this.kind,
    required this.subtitle,
    required this.bio,
    required this.answerSource,
    required this.answerDistributions,
    this.responses,
    this.precomputedYouMatchThem,
    this.precomputedRawYouMatchThem,
    this.affiliatedMemberCount,
  });

  /// Creates an individual user profile with full local [QuestionResponse]s
  /// (used for local testing / offline mode).
  factory MatchProfile.person({
    required String id,
    required String name,
    required String subtitle,
    required String bio,
    required Map<String, QuestionResponse> responses,
  }) {
    final distributions = <String, Map<int, double>>{
      for (final entry in responses.entries)
        entry.key: {entry.value.myAnswerIndex: 1.0},
    };
    return MatchProfile(
      id: id,
      name: name,
      kind: MatchKind.person,
      subtitle: subtitle,
      bio: bio,
      answerSource: AnswerSource.individual,
      answerDistributions: distributions,
      responses: responses,
    );
  }

  /// Creates an individual user profile from server-computed RPC data where
  /// the other user's private acceptable-answer preferences stay on the server.
  factory MatchProfile.fromServerPerson({
    required String id,
    required String name,
    required String subtitle,
    required String bio,
    required Map<String, int> publicAnswers,
    required double youMatchThem,
    required double rawYouMatchThem,
  }) {
    final distributions = <String, Map<int, double>>{
      for (final entry in publicAnswers.entries) entry.key: {entry.value: 1.0},
    };
    return MatchProfile(
      id: id,
      name: name,
      kind: MatchKind.person,
      subtitle: subtitle,
      bio: bio,
      answerSource: AnswerSource.individual,
      answerDistributions: distributions,
      precomputedYouMatchThem: youMatchThem,
      precomputedRawYouMatchThem: rawYouMatchThem,
    );
  }

  /// Creates a profile where each question has a single chosen answer (100%
  /// share)—used for official church staff profiles (or one-way profiles).
  factory MatchProfile.fromSingleAnswers({
    required String id,
    required String name,
    required MatchKind kind,
    required String subtitle,
    required String bio,
    required AnswerSource answerSource,
    required Map<String, int> answers,
  }) {
    final distributions = <String, Map<int, double>>{
      for (final entry in answers.entries) entry.key: {entry.value: 1.0},
    };
    return MatchProfile(
      id: id,
      name: name,
      kind: kind,
      subtitle: subtitle,
      bio: bio,
      answerSource: answerSource,
      answerDistributions: distributions,
    );
  }

  /// Creates a church profile by compiling answer distributions across a list
  /// of affiliated members' answer maps (questionId -> chosenOptionIndex).
  factory MatchProfile.compiledFromMembers({
    required String id,
    required String name,
    required String subtitle,
    required String bio,
    required List<Map<String, int>> memberAnswers,
  }) {
    final countsByQuestion = <String, Map<int, int>>{};
    final totalsByQuestion = <String, int>{};

    for (final answers in memberAnswers) {
      answers.forEach((questionId, optionIndex) {
        final optionCounts = countsByQuestion.putIfAbsent(
          questionId,
          () => <int, int>{},
        );
        optionCounts[optionIndex] = (optionCounts[optionIndex] ?? 0) + 1;
        totalsByQuestion[questionId] = (totalsByQuestion[questionId] ?? 0) + 1;
      });
    }

    final distributions = <String, Map<int, double>>{};
    countsByQuestion.forEach((questionId, optionCounts) {
      final total = totalsByQuestion[questionId] ?? 1;
      distributions[questionId] = {
        for (final entry in optionCounts.entries) entry.key: entry.value / total,
      };
    });

    return MatchProfile(
      id: id,
      name: name,
      kind: MatchKind.church,
      subtitle: subtitle,
      bio: bio,
      answerSource: AnswerSource.compiledMembers,
      answerDistributions: distributions,
      affiliatedMemberCount: memberAnswers.length,
    );
  }

  final String id;
  final String name;
  final MatchKind kind;
  final String subtitle;
  final String bio;
  final AnswerSource answerSource;

  /// Maps `questionId -> { optionIndex: share (0.0..1.0) }`.
  final Map<String, Map<int, double>> answerDistributions;

  /// Full preferences for local two-way matching (tests / offline mode).
  final Map<String, QuestionResponse>? responses;

  /// Server-computed reverse directional score ("how well you match them")
  /// returned by the privacy-safe Supabase RPC.
  final double? precomputedYouMatchThem;
  final double? precomputedRawYouMatchThem;

  /// Number of affiliated members when [answerSource] is
  /// [AnswerSource.compiledMembers].
  final int? affiliatedMemberCount;

  String get sourceLabel {
    if (answerSource == AnswerSource.compiledMembers &&
        affiliatedMemberCount != null) {
      return 'Compiled · $affiliatedMemberCount members';
    }
    return answerSource.badgeLabel;
  }
}
