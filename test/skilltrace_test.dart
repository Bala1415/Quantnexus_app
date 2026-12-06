import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quantnexus/core/models/user_model.dart';
import 'package:quantnexus/core/services/user_service.dart';
import 'package:quantnexus/features/student/presentation/student_screens.dart';

int scoreAptitude(int correct) {
  return (40 * correct / 3).round();
}

bool checkPassed(int totalScore) {
  return totalScore >= 75;
}

int calculateLevel(int totalScore) {
  return totalScore >= 90 ? 2 : 1;
}

bool isRetakeAllowed(DateTime lastAttemptDate, DateTime currentDate) {
  final diffDays = currentDate.difference(lastAttemptDate).inDays;
  return diffDays >= 7;
}

void main() {
  group('SkillTrace Scoring Unit Tests', () {
    test('Aptitude scoring calculation', () {
      expect(scoreAptitude(0), 0);
      expect(scoreAptitude(1), 13);
      expect(scoreAptitude(2), 27);
      expect(scoreAptitude(3), 40);
    });

    test('Passing threshold: 75/100 passes, <75 fails', () {
      expect(checkPassed(74), isFalse);
      expect(checkPassed(75), isTrue);
      expect(checkPassed(88), isTrue);
    });

    test('Readiness level: score >= 90 is Level 2, else Level 1', () {
      expect(calculateLevel(89), 1);
      expect(calculateLevel(90), 2);
      expect(calculateLevel(96), 2);
    });

    test('7-Day rule: under 7 days is refused, 7+ days is allowed', () {
      final lastDate = DateTime(2026, 11, 14);
      // 5 days later
      expect(isRetakeAllowed(lastDate, DateTime(2026, 11, 19)), isFalse);
      // 6 days later
      expect(isRetakeAllowed(lastDate, DateTime(2026, 11, 20)), isFalse);
      // 7 days later
      expect(isRetakeAllowed(lastDate, DateTime(2026, 11, 21)), isTrue);
      // 10 days later
      expect(isRetakeAllowed(lastDate, DateTime(2026, 11, 24)), isTrue);
    });
  });

  group('Student Projects Gate Widget Tests', () {
    testWidgets('Locked projects screen shown when student has not passed SkillTrace',
        (WidgetTester tester) async {
      const unpassedUser = AppUser(
        uid: 'user_1',
        role: 'student',
        name: 'Test Student',
        hasPassedSkillTrace: false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProfileProvider.overrideWith((ref) => Stream.value(unpassedUser)),
          ],
          child: const MaterialApp(
            home: StudentProjectsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Projects unlock after SkillTrace AI'), findsOneWidget);
      expect(find.text('Start SkillTrace AI'), findsOneWidget);
      expect(find.text('Available Micro-Internships (Locked)'), findsOneWidget);
      expect(find.byIcon(Icons.lock), findsWidgets);
    });

    testWidgets('Unlocked projects screen shown when student has passed SkillTrace',
        (WidgetTester tester) async {
      const passedUser = AppUser(
        uid: 'user_2',
        role: 'student',
        name: 'Passed Student',
        hasPassedSkillTrace: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProfileProvider.overrideWith((ref) => Stream.value(passedUser)),
          ],
          child: const MaterialApp(
            home: StudentProjectsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Projects unlock after SkillTrace AI'), findsNothing);
      expect(find.text('Matched Projects'), findsOneWidget);
    });
  });
}
