enum QuestionFeedbackCategory {
  inappropriate(
    dbValue: 'inappropriate',
    label: 'Inappropriate',
    description: 'Flag as offensive, spam, or inappropriate for the platform.',
    isFlag: true,
  ),
  leadingWording(
    dbValue: 'leading_wording',
    label: 'Misleading / Leading Wording',
    description:
        'Flag as misleading, biased, or steering away from historic Christian faith.',
    isFlag: true,
  ),
  generalWording(
    dbValue: 'general_wording',
    label: 'General / Wording Feedback',
    description: 'Suggest clearer, fairer, or more balanced wording.',
    isFlag: false,
  );

  const QuestionFeedbackCategory({
    required this.dbValue,
    required this.label,
    required this.description,
    required this.isFlag,
  });

  final String dbValue;
  final String label;
  final String description;

  /// True for formal moderation flags (Inappropriate or Misleading), false for
  /// general wording suggestions.
  final bool isFlag;

  static QuestionFeedbackCategory fromDb(String? value) {
    for (final category in QuestionFeedbackCategory.values) {
      if (category.dbValue == value) return category;
    }
    return QuestionFeedbackCategory.generalWording;
  }
}

enum QuestionFeedbackStatus {
  open(dbValue: 'open', label: 'Open'),
  resolved(dbValue: 'resolved', label: 'Resolved'),
  dismissed(dbValue: 'dismissed', label: 'Dismissed');

  const QuestionFeedbackStatus({
    required this.dbValue,
    required this.label,
  });

  final String dbValue;
  final String label;

  static QuestionFeedbackStatus fromDb(String? value) {
    for (final status in QuestionFeedbackStatus.values) {
      if (status.dbValue == value) return status;
    }
    return QuestionFeedbackStatus.open;
  }
}

class QuestionFeedback {
  const QuestionFeedback({
    required this.id,
    required this.questionId,
    required this.userId,
    required this.username,
    required this.category,
    required this.comment,
    required this.status,
    required this.createdAt,
  });

  final int id;
  final String questionId;
  final String userId;
  final String username;
  final QuestionFeedbackCategory category;
  final String comment;
  final QuestionFeedbackStatus status;
  final DateTime createdAt;

  QuestionFeedback copyWith({QuestionFeedbackStatus? status}) {
    return QuestionFeedback(
      id: id,
      questionId: questionId,
      userId: userId,
      username: username,
      category: category,
      comment: comment,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}
