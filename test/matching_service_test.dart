import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:doctrine_discovered/data/sample_questions.dart';
import 'package:doctrine_discovered/models/match_profile.dart';
import 'package:doctrine_discovered/models/question.dart';
import 'package:doctrine_discovered/services/matching_service.dart';

void main() {
  group('MatchingService.applyConfidencePenalty', () {
    test('dampens low-overlap matches by 1 / (n + 1)', () {
      expect(MatchingService.applyConfidencePenalty(1.0, 0), 0.0);
      expect(MatchingService.applyConfidencePenalty(1.0, 1), closeTo(0.5, 0.001));
      expect(
        MatchingService.applyConfidencePenalty(1.0, 5),
        closeTo(5 / 6, 0.001),
      );
      expect(MatchingService.applyConfidencePenalty(0.0, 5), 0.0);
    });
  });

  group('MatchingService.calculateMatches', () {
    test(
      'gives 100% credit for own belief and 80% for acceptable alternatives without double-counting',
      () {
        final spiritualGifts = sampleQuestions.firstWhere(
          (q) => q.id == 'spiritual_gifts',
        );

        final matches = MatchingService.calculateMatches(
          questions: [spiritualGifts],
          responses: const {
            'spiritual_gifts': QuestionResponse(
              myAnswerIndex: 2,
              acceptableAnswerIndices: {1},
              importance: QuestionImportance.very, // 3x
            ),
          },
        );

        final byTradition = {for (final m in matches) m.tradition: m};

        expect(
          byTradition[TheologicalTradition.reformed]!.score,
          closeTo(9.0, 0.001),
        );
        expect(
          byTradition[TheologicalTradition.lutheran]!.score,
          closeTo(7.2, 0.001),
        );
        expect(
          byTradition[TheologicalTradition.baptist]!.score,
          closeTo(6.0, 0.001),
        );
        expect(
          byTradition[TheologicalTradition.catholic]!.score,
          closeTo(4.8, 0.001),
        );
        expect(
          byTradition[TheologicalTradition.pentecostal]!.score,
          closeTo(0.0, 0.001),
        );
        expect(matches.first.tradition, TheologicalTradition.reformed);
      },
    );

    test(
      'applies importance multipliers (Irrelevant = 0x, Essential = 5x)',
      () {
        final matches = MatchingService.calculateMatches(
          questions: sampleQuestions,
          responses: const {
            'authority': QuestionResponse(
              myAnswerIndex: 1,
              importance: QuestionImportance.essential,
            ),
            'baptism': QuestionResponse(
              myAnswerIndex: 1,
              importance: QuestionImportance.irrelevant,
            ),
          },
        );

        final byTradition = {for (final m in matches) m.tradition: m};
        expect(matches.first.tradition, TheologicalTradition.catholic);
        expect(
          byTradition[TheologicalTradition.catholic]!.score,
          closeTo(20.0, 0.001),
        );
        expect(
          byTradition[TheologicalTradition.reformed]!.score,
          closeTo(0.0, 0.001),
        );
      },
    );

    test('returns 0% for every tradition when all questions are irrelevant', () {
      final matches = MatchingService.calculateMatches(
        questions: sampleQuestions,
        responses: const {
          'authority': QuestionResponse(
            myAnswerIndex: 0,
            importance: QuestionImportance.irrelevant,
          ),
        },
      );

      expect(matches.length, TheologicalTradition.values.length);
      for (final match in matches) {
        expect(match.score, 0.0);
        expect(match.percentage, 0.0);
      }
    });
  });

  group('MatchingService.calculateProfileMatches', () {
    test(
      'computes asymmetric directional scores, geometric mutual score, and sort modes',
      () {
        final twoQuestions = sampleQuestions.take(2).toList();
        final q0 = twoQuestions[0].id;
        final q1 = twoQuestions[1].id;

        // Current user picks 0 on both, accepts 1 on q0.
        final userResponses = <String, QuestionResponse>{
          q0: const QuestionResponse(
            myAnswerIndex: 0,
            acceptableAnswerIndices: {1},
            importance: QuestionImportance.very,
          ),
          q1: const QuestionResponse(
            myAnswerIndex: 0,
            importance: QuestionImportance.very,
          ),
        };

        // Person A matches user strongly (100% on q1, 80% on q0 -> raw 0.90),
        // but does NOT accept user's answer on q0 (0% on q0, 100% on q1 -> raw 0.50).
        final asymmetricPerson = MatchProfile.person(
          id: 'p_asymmetric',
          name: 'Asymmetric Person',
          subtitle: 'Austin, TX',
          bio: 'Bio',
          responses: {
            q0: const QuestionResponse(
              myAnswerIndex: 1,
              importance: QuestionImportance.very,
            ),
            q1: const QuestionResponse(
              myAnswerIndex: 0,
              importance: QuestionImportance.very,
            ),
          },
        );

        // Person B matches user slightly less (80% on q0, 100% on q1? Make it
        // 80% on q0 & 80% on q1 -> raw 0.80), AND user also matches Person B at
        // 80% on both (mutual higher than asymmetricPerson!).
        final mutualPerson = MatchProfile.person(
          id: 'p_mutual',
          name: 'Mutual Person',
          subtitle: 'Austin, TX',
          bio: 'Bio',
          responses: {
            q0: const QuestionResponse(
              myAnswerIndex: 1,
              acceptableAnswerIndices: {0},
              importance: QuestionImportance.very,
            ),
            q1: const QuestionResponse(
              myAnswerIndex: 0,
              acceptableAnswerIndices: {1},
              importance: QuestionImportance.very,
            ),
          },
        );

        // Confidence penalty for 2 shared questions = 1/3 (~0.3333).
        final resultsByMutual = MatchingService.calculateProfileMatches(
          questions: twoQuestions,
          userResponses: userResponses,
          profiles: [asymmetricPerson, mutualPerson],
          sortMode: MatchSortMode.mutual,
        );

        final asym = resultsByMutual.firstWhere(
          (r) => r.profile.id == 'p_asymmetric',
        );
        expect(asym.rawMatchesYou, closeTo(0.90, 0.001));
        expect(asym.rawYouMatchThem, closeTo(0.50, 0.001));
        expect(asym.matchesYou, closeTo(0.90 - 1 / 3, 0.001));
        expect(asym.youMatchThem, closeTo(0.50 - 1 / 3, 0.001));
        expect(
          asym.mutualMatch,
          closeTo(math.sqrt(asym.matchesYou * asym.youMatchThem!), 0.001),
        );

        // Under Mutual sort, mutualPerson outranks asymmetricPerson.
        expect(resultsByMutual.first.profile.id, 'p_mutual');

        // Re-sorting by Matches You puts both tied on matchesYou (both 0.90 - 1/3),
        // alphabetical tiebreaker puts Asymmetric Person first.
        final resultsByMatchesYou = MatchingService.sortProfileMatches(
          resultsByMutual,
          MatchSortMode.matchesYou,
        );
        expect(resultsByMatchesYou.first.profile.id, 'p_asymmetric');
      },
    );

    test(
      'compiles affiliated church member answers with confidence scaling',
      () {
        final spiritualGifts = sampleQuestions.firstWhere(
          (q) => q.id == 'spiritual_gifts',
        );

        // 2 members answer 2 (100%), 1 answers 1 (80%), 1 answers 0 (0%):
        // Raw = (0.5 * 1.0) + (0.25 * 0.8) = 0.70.
        // With 1 shared question, confidence penalty = 1/2 = 0.50 -> adjusted = 0.20.
        final compiledChurch = MatchProfile.compiledFromMembers(
          id: 'c_compiled',
          name: 'Compiled Church',
          subtitle: 'Austin, TX',
          bio: 'Bio',
          memberAnswers: const [
            {'spiritual_gifts': 2},
            {'spiritual_gifts': 2},
            {'spiritual_gifts': 1},
            {'spiritual_gifts': 0},
          ],
        );

        final results = MatchingService.calculateProfileMatches(
          questions: [spiritualGifts],
          userResponses: const {
            'spiritual_gifts': QuestionResponse(
              myAnswerIndex: 2,
              acceptableAnswerIndices: {1},
              importance: QuestionImportance.essential,
            ),
          },
          profiles: [compiledChurch],
        );

        final result = results.single;
        expect(result.isTwoWay, isFalse);
        expect(result.youMatchThem, isNull);
        expect(result.sharedQuestionCount, 1);
        expect(result.rawMatchesYou, closeTo(0.70, 0.001));
        expect(result.matchesYou, closeTo(0.20, 0.001));
        expect(result.mutualMatch, closeTo(0.20, 0.001));
      },
    );

    test(
      'calculates both official staff and compiled member scores on the same church',
      () {
        final spiritualGifts = sampleQuestions.firstWhere(
          (q) => q.id == 'spiritual_gifts',
        );

        final dualChurch = MatchProfile.church(
          id: 'c_dual',
          name: 'Dual Score Church',
          subtitle: 'Austin, TX · Reformed',
          bio: 'Bio',
          verificationStatus: ChurchVerificationStatus.claimed,
          affiliatedMemberCount: 4,
          // Official staff matches user's exact belief (option 2 -> 100% raw -> 50% adjusted for n=1)
          officialAnswerDistributions: const {
            'spiritual_gifts': {2: 1.0},
          },
          // Compiled members are split 50% exact (2) and 50% acceptable (1) -> 90% raw -> 40% adjusted
          compiledAnswerDistributions: const {
            'spiritual_gifts': {2: 0.5, 1: 0.5},
          },
        );

        final results = MatchingService.calculateProfileMatches(
          questions: [spiritualGifts],
          userResponses: const {
            'spiritual_gifts': QuestionResponse(
              myAnswerIndex: 2,
              acceptableAnswerIndices: {1},
              importance: QuestionImportance.essential,
            ),
          },
          profiles: [dualChurch],
        );

        final result = results.single;
        expect(result.hasDualChurchScores, isTrue);
        expect(result.officialMatchesYou, closeTo(0.50, 0.001));
        expect(result.compiledMatchesYou, closeTo(0.40, 0.001));
      },
    );
  });

  group('Core question bank coverage', () {
    test('includes at least 2 curated questions for all 10 doctrinal domains', () {
      expect(DoctrinalDomain.values.length, 10);
      final ids = <String>{};
      for (final domain in DoctrinalDomain.values) {
        final domainQuestions = sampleQuestions
            .where((q) => q.domain == domain)
            .toList();
        expect(
          domainQuestions.length,
          greaterThanOrEqualTo(2),
          reason: '${domain.displayName} should have at least 2 core questions',
        );
        for (final q in domainQuestions) {
          expect(ids.add(q.id), isTrue, reason: 'Duplicate question id ${q.id}');
          expect(q.options.length, greaterThanOrEqualTo(3));
        }
      }
    });

    test('sorts questions by domain, answer count, feedback count, and flags', () {
      const opts = [AnswerOption(text: 'A'), AnswerOption(text: 'B')];
      const qFlagged = Question(
        id: 'q_flagged',
        topic: 'Flagged Q',
        prompt: 'Prompt',
        domain: DoctrinalDomain.eschatology,
        options: opts,
        answerCount: 2,
        feedbackCount: 3,
        openInappropriateFlags: 1,
        openMisleadingFlags: 1,
      );
      const qPopular = Question(
        id: 'q_popular',
        topic: 'Popular Q',
        prompt: 'Prompt',
        domain: DoctrinalDomain.christology,
        options: opts,
        answerCount: 50,
        feedbackCount: 1,
      );
      const qFeedback = Question(
        id: 'q_feedback',
        topic: 'Feedback Q',
        prompt: 'Prompt',
        domain: DoctrinalDomain.theologyProper,
        options: opts,
        answerCount: 10,
        feedbackCount: 8,
      );

      final list = [qFlagged, qPopular, qFeedback];

      expect(
        Question.sortList(list, QuestionSortMode.domain).map((q) => q.id),
        ['q_feedback', 'q_popular', 'q_flagged'],
      );
      expect(
        Question.sortList(list, QuestionSortMode.mostAnswered).map((q) => q.id),
        ['q_popular', 'q_feedback', 'q_flagged'],
      );
      expect(
        Question.sortList(list, QuestionSortMode.mostFeedback).map((q) => q.id),
        ['q_feedback', 'q_flagged', 'q_popular'],
      );
      expect(
        Question.sortList(list, QuestionSortMode.flaggedFirst).map((q) => q.id),
        ['q_flagged', 'q_feedback', 'q_popular'],
      );
    });
  });
}
