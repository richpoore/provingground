import 'package:flutter_test/flutter_test.dart';

import 'package:doctrine_discovered/data/sample_questions.dart';
import 'package:doctrine_discovered/models/question.dart';
import 'package:doctrine_discovered/services/matching_service.dart';

void main() {
  group('MatchingService.calculateMatches', () {
    test(
      'gives 100% credit for own belief and 80% for acceptable alternatives without double-counting',
      () {
        // Spiritual Gifts question:
        // Option 1: Catholic 2, Lutheran 3, Baptist 2
        // Option 2: Reformed 3, Baptist 2
        final spiritualGifts = sampleQuestions.firstWhere(
          (q) => q.id == 'spiritual_gifts',
        );

        final matches = MatchingService.calculateMatches(
          questions: [spiritualGifts],
          responses: const {
            'spiritual_gifts': QuestionResponse(
              myAnswerIndex: 2, // Reformed 3 (100%), Baptist 2 (100%)
              acceptableAnswerIndices: {
                1,
              }, // Catholic 2 (80%), Lutheran 3 (80%), Baptist 2 (80%)
              importance: QuestionImportance.very, // 3x
            ),
          },
        );

        final byTradition = {for (final m in matches) m.tradition: m};

        // Reformed: 3 * 1.0 * 3 = 9.0
        expect(byTradition[TheologicalTradition.reformed]!.score, closeTo(9.0, 0.001));
        // Lutheran: 3 * 0.8 * 3 = 7.2
        expect(byTradition[TheologicalTradition.lutheran]!.score, closeTo(7.2, 0.001));
        // Baptist: max(2 * 1.0, 2 * 0.8) * 3 = 6.0 (not double-counted!)
        expect(byTradition[TheologicalTradition.baptist]!.score, closeTo(6.0, 0.001));
        // Catholic: 2 * 0.8 * 3 = 4.8
        expect(byTradition[TheologicalTradition.catholic]!.score, closeTo(4.8, 0.001));
        // Pentecostal: 0.0
        expect(byTradition[TheologicalTradition.pentecostal]!.score, closeTo(0.0, 0.001));

        expect(matches.first.tradition, TheologicalTradition.reformed);
      },
    );

    test('applies importance multipliers (Irrelevant = 0x, Essential = 5x)', () {
      final matches = MatchingService.calculateMatches(
        questions: sampleQuestions,
        responses: const {
          // Essential Catholic answer (4 * 1.0 * 5 = 20.0)
          'authority': QuestionResponse(
            myAnswerIndex: 1,
            importance: QuestionImportance.essential,
          ),
          // Irrelevant Reformed answer (4 * 1.0 * 0 = 0.0)
          'baptism': QuestionResponse(
            myAnswerIndex: 1,
            importance: QuestionImportance.irrelevant,
          ),
        },
      );

      final byTradition = {for (final m in matches) m.tradition: m};
      expect(matches.first.tradition, TheologicalTradition.catholic);
      expect(byTradition[TheologicalTradition.catholic]!.score, closeTo(20.0, 0.001));
      expect(byTradition[TheologicalTradition.reformed]!.score, closeTo(0.0, 0.001));
    });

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
}
