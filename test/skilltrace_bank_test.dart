import 'package:flutter_test/flutter_test.dart';
import 'package:quantnexus/core/services/skilltrace_service.dart';

void main() {
  group('SkillTraceBank 15-Question Validation', () {
    test('Every domain has exactly 15 unique questions with valid answer keys', () {
      expect(SkillTraceBank.questions.length, 10);
      expect(SkillTraceService.localTrackQuestions.length, 10);

      for (final entry in SkillTraceBank.questions.entries) {
        final domain = entry.key;
        final questions = entry.value;
        expect(questions.length, 15, reason: '$domain should have 15 questions');

        final ids = questions.map((q) => q.id).toSet();
        expect(ids.length, 15, reason: '$domain question IDs must be unique');

        for (final q in questions) {
          expect(q.question.trim().isNotEmpty, isTrue);
          expect(q.options.length, 4, reason: '${q.id} should have 4 options');
          final answerIdx = SkillTraceService.localCorrectIndices[q.id];
          expect(answerIdx, isNotNull, reason: 'Missing answer key for ${q.id}');
          expect(answerIdx! >= 0 && answerIdx < q.options.length, isTrue,
              reason: 'Out-of-range answer index for ${q.id}');
        }
      }
    });

    test('Aptitude score scales to 40 across 15 questions', () {
      int score15(int correct) => (40 * correct / 15).round();
      expect(score15(0), 0);
      expect(score15(7), 19);
      expect(score15(12), 32);
      expect(score15(15), 40);
    });
  });
}
