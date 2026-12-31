import 'dart:math' as math;

import '../models/match_profile.dart';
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

class QuestionComparison {
  const QuestionComparison({
    required this.question,
    required this.userResponse,
    required this.targetDistribution,
    required this.compatibility,
  });

  final Question question;
  final QuestionResponse userResponse;
  final Map<int, double> targetDistribution;

  /// Compatibility on this specific question from the current user's
  /// perspective (0.0 to 1.0).
  final double compatibility;

  /// Returns the option index with the highest share in [targetDistribution].
  int? get primaryTargetOptionIndex {
    if (targetDistribution.isEmpty) return null;
    MapEntry<int, double>? best;
    for (final entry in targetDistribution.entries) {
      if (best == null || entry.value > best.value) {
        best = entry;
      }
    }
    return best?.key;
  }
}

enum MatchSortMode {
  mutual(label: 'Mutual'),
  matchesYou(label: 'Matches You');

  const MatchSortMode({required this.label});

  final String label;
}

class ProfileMatchResult {
  const ProfileMatchResult({
    required this.profile,
    required this.matchesYou,
    required this.rawMatchesYou,
    required this.youMatchThem,
    required this.rawYouMatchThem,
    required this.mutualMatch,
    required this.sharedQuestionCount,
    required this.comparisons,
  });

  final MatchProfile profile;

  /// Confidence-adjusted directional score: how well [profile] satisfies the
  /// current user's preferences (0.0 to 1.0).
  final double matchesYou;

  /// Unadjusted directional score before the shared-question confidence penalty.
  final double rawMatchesYou;

  /// Confidence-adjusted reverse score: how well the current user satisfies
  /// [profile]'s preferences (`null` for profiles without two-way preferences,
  /// such as churches).
  final double? youMatchThem;

  /// Unadjusted reverse score (`null` when [youMatchThem] is `null`).
  final double? rawYouMatchThem;

  /// Geometric mean of [matchesYou] and [youMatchThem] when two-way preferences
  /// exist; equals [matchesYou] for one-way profiles like churches.
  final double mutualMatch;

  /// Number of questions both sides answered.
  final int sharedQuestionCount;

  final List<QuestionComparison> comparisons;

  bool get isTwoWay => youMatchThem != null;
}

class MatchingService {
  static const double ownAnswerCredit = 1.0;
  static const double acceptableAnswerCredit = 0.8;

  /// Dampens low-overlap matches using OkCupid's `raw - 1 / (n + 1)` penalty
  /// so agreeing on only 1 shared question never looks like an inflated 100%.
  static double applyConfidencePenalty(double rawScore, int sharedWeightedCount) {
    if (sharedWeightedCount <= 0 || rawScore <= 0.0) return 0.0;
    final penalty = 1.0 / (sharedWeightedCount + 1);
    return (rawScore - penalty).clamp(0.0, 1.0);
  }

  /// Calculates a ranked list of theological tradition matches from the user's
  /// responses (keyed by [Question.id]).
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

  /// Calculates compatibility against a list of [MatchProfile]s (works for
  /// people with two-way preferences, official church staff, and member-compiled
  /// churches) and sorts by [sortMode].
  static List<ProfileMatchResult> calculateProfileMatches({
    required List<Question> questions,
    required Map<String, QuestionResponse> userResponses,
    required List<MatchProfile> profiles,
    MatchSortMode sortMode = MatchSortMode.mutual,
  }) {
    final results = profiles.map((profile) {
      var userEarned = 0.0;
      var userMax = 0.0;
      var userWeightedShared = 0;

      var targetEarned = 0.0;
      var targetMax = 0.0;
      var targetWeightedShared = 0;

      final comparisons = <QuestionComparison>[];

      for (final question in questions) {
        final userResp = userResponses[question.id];
        final targetDist = profile.answerDistributions[question.id];
        if (userResp == null || targetDist == null || targetDist.isEmpty) {
          continue;
        }

        // Direction 1: How well does [profile] satisfy the current user?
        var qCompatibilityForUser = 0.0;
        targetDist.forEach((optionIndex, share) {
          if (optionIndex == userResp.myAnswerIndex) {
            qCompatibilityForUser += share * ownAnswerCredit;
          } else if (userResp.acceptableAnswerIndices.contains(optionIndex)) {
            qCompatibilityForUser += share * acceptableAnswerCredit;
          }
        });
        qCompatibilityForUser = qCompatibilityForUser.clamp(0.0, 1.0);

        comparisons.add(
          QuestionComparison(
            question: question,
            userResponse: userResp,
            targetDistribution: targetDist,
            compatibility: qCompatibilityForUser,
          ),
        );

        final userMultiplier = userResp.importance.multiplier;
        if (userMultiplier > 0) {
          userEarned += qCompatibilityForUser * userMultiplier;
          userMax += userMultiplier;
          userWeightedShared++;
        }

        // Direction 2 (People): How well does the current user satisfy [profile]?
        final targetResp = profile.responses?[question.id];
        if (targetResp != null) {
          final targetMultiplier = targetResp.importance.multiplier;
          if (targetMultiplier > 0) {
            final qCompatibilityForTarget =
                userResp.myAnswerIndex == targetResp.myAnswerIndex
                    ? ownAnswerCredit
                    : (targetResp.acceptableAnswerIndices.contains(
                            userResp.myAnswerIndex,
                          )
                          ? acceptableAnswerCredit
                          : 0.0);
            targetEarned += qCompatibilityForTarget * targetMultiplier;
            targetMax += targetMultiplier;
            targetWeightedShared++;
          }
        }
      }

      final rawMatchesYou = userMax == 0.0 ? 0.0 : userEarned / userMax;
      final matchesYou = applyConfidencePenalty(
        rawMatchesYou,
        userWeightedShared,
      );

      final hasLocalTwoWay = profile.responses != null;
      final hasServerTwoWay = profile.precomputedYouMatchThem != null;
      final double? rawYouMatchThem = hasServerTwoWay
          ? profile.precomputedRawYouMatchThem
          : (hasLocalTwoWay
                ? (targetMax == 0.0 ? 0.0 : targetEarned / targetMax)
                : null);
      final double? youMatchThem = hasServerTwoWay
          ? profile.precomputedYouMatchThem
          : (rawYouMatchThem == null
                ? null
                : applyConfidencePenalty(
                    rawYouMatchThem,
                    targetWeightedShared,
                  ));

      final mutualMatch = youMatchThem == null
          ? matchesYou
          : math.sqrt(matchesYou * youMatchThem);

      return ProfileMatchResult(
        profile: profile,
        matchesYou: matchesYou,
        rawMatchesYou: rawMatchesYou,
        youMatchThem: youMatchThem,
        rawYouMatchThem: rawYouMatchThem,
        mutualMatch: mutualMatch,
        sharedQuestionCount: comparisons.length,
        comparisons: comparisons,
      );
    }).toList();

    return sortProfileMatches(results, sortMode);
  }

  /// Returns a newly sorted copy of [results] according to [sortMode].
  static List<ProfileMatchResult> sortProfileMatches(
    List<ProfileMatchResult> results,
    MatchSortMode sortMode,
  ) {
    final sorted = List<ProfileMatchResult>.of(results);
    sorted.sort((a, b) {
      final primaryA = sortMode == MatchSortMode.mutual
          ? a.mutualMatch
          : a.matchesYou;
      final primaryB = sortMode == MatchSortMode.mutual
          ? b.mutualMatch
          : b.matchesYou;
      final primaryCompare = primaryB.compareTo(primaryA);
      if (primaryCompare != 0) return primaryCompare;

      final secondaryCompare = b.matchesYou.compareTo(a.matchesYou);
      if (secondaryCompare != 0) return secondaryCompare;
      return a.profile.name.compareTo(b.profile.name);
    });
    return sorted;
  }
}
