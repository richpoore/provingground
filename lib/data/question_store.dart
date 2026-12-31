import '../models/question.dart';
import 'sample_questions.dart';

/// In-memory question repository for Milestone 4.
/// Later, this can be backed by a remote API without changing the UI screens.
class QuestionRepository {
  QuestionRepository._();

  static final List<Question> _questions = List<Question>.of(sampleQuestions);

  /// Unmodifiable view of all active questions (core + community-submitted).
  static List<Question> get questions => List<Question>.unmodifiable(_questions);

  /// Adds a newly submitted veteran/community question to the live pool.
  static void addQuestion(Question question) {
    _questions.add(question);
  }

  /// Restores the initial curated questions (useful in automated tests).
  static void reset() {
    _questions
      ..clear()
      ..addAll(sampleQuestions);
  }
}
