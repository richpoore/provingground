import 'package:flutter_test/flutter_test.dart';

import 'package:doctrine_discovered/data/sample_questions.dart';
import 'package:doctrine_discovered/models/match_profile.dart';
import 'package:doctrine_discovered/models/question.dart';
import 'package:doctrine_discovered/services/matching_service.dart';

void main() {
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
      'scores individuals and official staff equally with 100% own / 80% acceptable credit',
      () {
        final spiritualGifts = sampleQuestions.firstWhere(
          (q) => q.id == 'spiritual_gifts',
        );

        final exactPerson = MatchProfile.fromSingleAnswers(
          id: 'p1',
          name: 'Exact Match Person',
          kind: MatchKind.person,
          subtitle: 'Austin, TX',
          bio: 'Bio',
          answerSource: AnswerSource.individual,
          answers: const {'spiritual_gifts': 2},
        );
        final acceptableStaffChurch = MatchProfile.fromSingleAnswers(
          id: 'c1',
          name: 'Acceptable Staff Church',
          kind: MatchKind.church,
          subtitle: 'Austin, TX',
          bio: 'Bio',
          answerSource: AnswerSource.officialStaff,
          answers: const {'spiritual_gifts': 1},
        );
        final differentPerson = MatchProfile.fromSingleAnswers(
          id: 'p2',
          name: 'Different View Person',
          kind: MatchKind.person,
          subtitle: 'Austin, TX',
          bio: 'Bio',
          answerSource: AnswerSource.individual,
          answers: const {'spiritual_gifts': 0},
        );

        final results = MatchingService.calculateProfileMatches(
          questions: [spiritualGifts],
          userResponses: const {
            'spiritual_gifts': QuestionResponse(
              myAnswerIndex: 2,
              acceptableAnswerIndices: {1},
              importance: QuestionImportance.very,
            ),
          },
          profiles: [differentPerson, acceptableStaffChurch, exactPerson],
        );

        expect(results[0].profile.id, 'p1');
        expect(results[0].compatibility, closeTo(1.0, 0.001));
        expect(results[1].profile.id, 'c1');
        expect(results[1].compatibility, closeTo(0.8, 0.001));
        expect(results[2].profile.id, 'p2');
        expect(results[2].compatibility, closeTo(0.0, 0.001));
      },
    );

    test(
      'compiles affiliated church member answers into weighted compatibility',
      () {
        final spiritualGifts = sampleQuestions.firstWhere(
          (q) => q.id == 'spiritual_gifts',
        );

        // 2 members answer 2 (100% match), 1 member answers 1 (80% match),
        // 1 member answers 0 (0% match):
        // Expected compatibility = (0.5 * 1.0) + (0.25 * 0.8) + (0.25 * 0.0) = 0.70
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

        expect(compiledChurch.answerSource, AnswerSource.compiledMembers);
        expect(compiledChurch.affiliatedMemberCount, 4);
        expect(compiledChurch.sourceLabel, 'Compiled · 4 members');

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

        expect(results.single.compatibility, closeTo(0.70, 0.001));
      },
    );
  });
}
