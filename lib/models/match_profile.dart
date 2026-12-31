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
    this.affiliatedMemberCount,
  });

  /// Creates a profile where each question has a single chosen answer (100%
  /// share)—used for individual people and official church staff profiles.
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
  /// For individuals and official staff answers, the chosen option has share 1.0.
  /// For compiled churches, shares represent the fraction of affiliated members
  /// holding each view.
  final Map<String, Map<int, double>> answerDistributions;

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
