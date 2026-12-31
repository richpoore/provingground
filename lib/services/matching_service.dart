import 'dart:math' as math;

import '../models/question.dart';

class TraditionMatch {
  const TraditionMatch({
    required this.tradition,
    required this.score,
    required this.percentage,
  });

  final TheologicalTradition tradition;
  final double score;

  /// Match share normalized between 0.0 and 1.0.
  final double percentage;
}

class MatchingService {
  static const double ownAnswerCredit = 1.0;
  static const double acceptableAnswerCredit = 0.8;

  /// Calculates a ranked list of theological tradition matches from the user's
  /// responses (keyed by [Question.id]).
  ///
  /// For each question, the user's own belief awards 100% of an option's weight
  /// and any selected acceptable alternatives award 80%, multiplied by the
  /// question's [QuestionImportance.multiplier]. Using the highest credit per
  /// tradition on a single question avoids double-counting when a tradition
  /// appears in both the user's belief and an acceptable alternative.
  static List<TraditionMatch> calculateMatches({
    required List<Question> questions,
    required Map<String, QuestionResponse> responses,
  }) {
    final scores = <TheologicalTradition, double>{
      for (final tradition in TheologicalTradition.values) tradition: 0.0,
    };

    for (final question in questions) {
      final response = responses[question.id];
      if (response == null) continue;

      final multiplier = response.importance.multiplier;
      if (multiplier == 0) continue;

      final questionBest = <TheologicalTradition, double>{};

      void applyOption(int index, double credit) {
        if (index < 0 || index >= question.options.length) return;
        final option = question.options[index];
        option.weights.forEach((tradition, points) {
          final weighted = points * credit * multiplier;
          final previous = questionBest[tradition] ?? 0.0;
          questionBest[tradition] = math.max(previous, weighted);
        });
      }

      applyOption(response.myAnswerIndex, ownAnswerCredit);
      for (final altIndex in response.acceptableAnswerIndices) {
        if (altIndex == response.myAnswerIndex) continue;
        applyOption(altIndex, acceptableAnswerCredit);
      }

      questionBest.forEach((tradition, points) {
        scores[tradition] = (scores[tradition] ?? 0.0) + points;
      });
    }

    final totalPoints = scores.values.fold<double>(0.0, (sum, pts) => sum + pts);

    final matches = scores.entries.map((entry) {
      final percentage = totalPoints == 0.0 ? 0.0 : entry.value / totalPoints;
      return TraditionMatch(
        tradition: entry.key,
        score: entry.value,
        percentage: percentage,
      );
    }).toList();

    matches.sort((a, b) {
      final scoreCompare = b.score.compareTo(a.score);
      if (scoreCompare != 0) return scoreCompare;
      return a.tradition.displayName.compareTo(b.tradition.displayName);
    });

    return matches;
  }
}
