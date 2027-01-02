import 'dart:math' as math;

/// The 10 foundational pillars of systematic theology used to organize
/// questions in The Proving Ground and power the 10-pillar radar visualization.
enum DoctrinalDomain {
  theologyProper(
    dbValue: 'theology_proper',
    displayName: 'Theology Proper',
    subtitle: 'Doctrine of God',
  ),
  christology(
    dbValue: 'christology',
    displayName: 'Christology',
    subtitle: 'Doctrine of Christ',
  ),
  pneumatology(
    dbValue: 'pneumatology',
    displayName: 'Pneumatology',
    subtitle: 'Doctrine of the Holy Spirit',
  ),
  bibliology(
    dbValue: 'bibliology',
    displayName: 'Bibliology',
    subtitle: 'Doctrine of Scripture',
  ),
  soteriology(
    dbValue: 'soteriology',
    displayName: 'Soteriology',
    subtitle: 'Doctrine of Salvation',
  ),
  ecclesiology(
    dbValue: 'ecclesiology',
    displayName: 'Ecclesiology',
    subtitle: 'Doctrine of the Church',
  ),
  angelology(
    dbValue: 'angelology',
    displayName: 'Angelology',
    subtitle: 'Doctrine of Angels & Demons',
  ),
  anthropology(
    dbValue: 'anthropology',
    displayName: 'Anthropology',
    subtitle: 'Doctrine of Man',
  ),
  hamartiology(
    dbValue: 'hamartiology',
    displayName: 'Hamartiology',
    subtitle: 'Doctrine of Sin',
  ),
  eschatology(
    dbValue: 'eschatology',
    displayName: 'Eschatology',
    subtitle: 'Doctrine of Last Things',
  );

  const DoctrinalDomain({
    required this.dbValue,
    required this.displayName,
    required this.subtitle,
  });

  final String dbValue;
  final String displayName;
  final String subtitle;

  static DoctrinalDomain fromDb(String? value) {
    for (final domain in DoctrinalDomain.values) {
      if (domain.dbValue == value) return domain;
    }
    return DoctrinalDomain.ecclesiology;
  }
}

enum TheologicalTradition {
  reformed(
    displayName: 'Reformed',
    summary:
        'Emphasizes the sovereignty of God, covenant theology, and the authority of Scripture.',
  ),
  catholic(
    displayName: 'Catholic',
    summary:
        'Centers on historic apostolic tradition, the seven sacraments, and liturgical worship.',
  ),
  lutheran(
    displayName: 'Lutheran',
    summary:
        'Focuses on justification by grace through faith, liturgical worship, and Law & Gospel.',
  ),
  baptist(
    displayName: 'Baptist',
    summary:
        'Highlights believer\'s baptism, local church autonomy, and personal faith in Christ.',
  ),
  pentecostal(
    displayName: 'Pentecostal',
    summary:
        'Emphasizes vibrant worship, personal renewal, and the active gifts of the Holy Spirit.',
  );

  const TheologicalTradition({
    required this.displayName,
    required this.summary,
  });

  final String displayName;
  final String summary;
}

enum QuestionImportance {
  irrelevant(label: 'Irrelevant', multiplier: 0),
  somewhat(label: 'Somewhat Important', multiplier: 1),
  very(label: 'Very Important', multiplier: 3),
  essential(label: 'Essential', multiplier: 5);

  const QuestionImportance({
    required this.label,
    required this.multiplier,
  });

  final String label;
  final int multiplier;
}

class QuestionResponse {
  const QuestionResponse({
    required this.myAnswerIndex,
    this.acceptableAnswerIndices = const {},
    this.importance = QuestionImportance.somewhat,
  });

  /// The index of the option representing the user's own belief (100% credit).
  final int myAnswerIndex;

  /// Indices of *other* options the user also considers an acceptable match
  /// (80% credit).
  final Set<int> acceptableAnswerIndices;

  /// How strongly this question is weighted in the overall match score.
  final QuestionImportance importance;

  QuestionResponse copyWith({
    int? myAnswerIndex,
    Set<int>? acceptableAnswerIndices,
    QuestionImportance? importance,
  }) {
    return QuestionResponse(
      myAnswerIndex: myAnswerIndex ?? this.myAnswerIndex,
      acceptableAnswerIndices:
          acceptableAnswerIndices ?? this.acceptableAnswerIndices,
      importance: importance ?? this.importance,
    );
  }
}

class AnswerOption {
  const AnswerOption({
    required this.text,
    this.weights = const {},
  });

  final String text;
  final Map<TheologicalTradition, int> weights;
}

enum QuestionAnswerFilter {
  unanswered(label: 'Unanswered'),
  answered(label: 'Review Answered'),
  all(label: 'All');

  const QuestionAnswerFilter({required this.label});

  final String label;
}

enum QuestionSortMode {
  random(label: 'Random Order', shortLabel: 'Random'),
  domain(label: 'Doctrinal Domain', shortLabel: 'Domain'),
  mostAnswered(label: 'Most Answered', shortLabel: 'Answered'),
  mostFeedback(label: 'Most Feedback', shortLabel: 'Feedback'),
  flaggedFirst(label: 'Flagged First', shortLabel: 'Flagged');

  const QuestionSortMode({
    required this.label,
    required this.shortLabel,
  });

  final String label;
  final String shortLabel;
}

class Question {
  const Question({
    required this.id,
    required this.topic,
    required this.prompt,
    required this.options,
    this.domain = DoctrinalDomain.ecclesiology,
    this.submittedBy,
    this.answerCount = 0,
    this.feedbackCount = 0,
    this.openInappropriateFlags = 0,
    this.openMisleadingFlags = 0,
  });

  final String id;
  final String topic;
  final String prompt;
  final List<AnswerOption> options;
  final DoctrinalDomain domain;

  /// Username of the veteran user who submitted this question, or `null` for
  /// curated core questions.
  final String? submittedBy;

  /// Total number of users who have answered this question.
  final int answerCount;

  /// Total number of feedback/flag items submitted on this question.
  final int feedbackCount;

  /// Open flags categorizing this question as inappropriate.
  final int openInappropriateFlags;

  /// Open flags categorizing this question as misleading / leading wording.
  final int openMisleadingFlags;

  bool get isCommunitySubmitted => submittedBy != null;
  int get openFlagCount => openInappropriateFlags + openMisleadingFlags;
  bool get isFlagged => openFlagCount > 0;

  Question copyWith({
    String? topic,
    String? prompt,
    List<AnswerOption>? options,
    DoctrinalDomain? domain,
    int? answerCount,
    int? feedbackCount,
    int? openInappropriateFlags,
    int? openMisleadingFlags,
  }) {
    return Question(
      id: id,
      topic: topic ?? this.topic,
      prompt: prompt ?? this.prompt,
      options: options ?? this.options,
      domain: domain ?? this.domain,
      submittedBy: submittedBy,
      answerCount: answerCount ?? this.answerCount,
      feedbackCount: feedbackCount ?? this.feedbackCount,
      openInappropriateFlags:
          openInappropriateFlags ?? this.openInappropriateFlags,
      openMisleadingFlags: openMisleadingFlags ?? this.openMisleadingFlags,
    );
  }

  /// Returns a sorted copy of [questions] according to [mode] with stable,
  /// predictable tie-breakers (or shuffled when [mode] is
  /// [QuestionSortMode.random]).
  static List<Question> sortList(
    List<Question> questions,
    QuestionSortMode mode, {
    math.Random? random,
  }) {
    final sorted = List<Question>.of(questions);
    if (mode == QuestionSortMode.random) {
      sorted.shuffle(random ?? math.Random());
      return sorted;
    }

    final originalIndex = <String, int>{
      for (var i = 0; i < questions.length; i++) questions[i].id: i,
    };

    sorted.sort((a, b) {
      int compare = switch (mode) {
        QuestionSortMode.random => 0,
        QuestionSortMode.domain => a.domain.index.compareTo(b.domain.index),
        QuestionSortMode.mostAnswered => b.answerCount.compareTo(a.answerCount),
        QuestionSortMode.mostFeedback => b.feedbackCount.compareTo(
          a.feedbackCount,
        ),
        QuestionSortMode.flaggedFirst => () {
          final flagCmp = b.openFlagCount.compareTo(a.openFlagCount);
          if (flagCmp != 0) return flagCmp;
          return b.feedbackCount.compareTo(a.feedbackCount);
        }(),
      };
      if (compare != 0) return compare;

      // Secondary tie-breaker: doctrinal domain order, then original order.
      compare = a.domain.index.compareTo(b.domain.index);
      if (compare != 0) return compare;
      return (originalIndex[a.id] ?? 0).compareTo(originalIndex[b.id] ?? 0);
    });

    return sorted;
  }
}
