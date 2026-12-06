import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quantnexus/main.dart';
import 'package:quantnexus/core/services/auth_service.dart';
import 'package:quantnexus/core/services/user_service.dart';
import 'package:quantnexus/features/login/presentation/login_screen.dart';
import 'package:quantnexus/features/onboarding/presentation/student_onboarding_screen.dart';

void main() {
  testWidgets('App renders Marketing Home with Top Bar and Header', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          userProfileProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const QuantnexsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('+91 89256 61217'), findsOneWidget);
    expect(find.text('SIGN IN'), findsOneWidget);
  });

  testWidgets('Login screen displays role grid and mobile input', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: LoginScreen(initialRole: 'student'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in to TaskPulse'), findsOneWidget);
    expect(find.text('I am a'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Company'), findsOneWidget);
    expect(find.text('Recruiter'), findsOneWidget);
    expect(find.text('QuantNexs staff'), findsOneWidget);
    expect(find.text('Send OTP'), findsOneWidget);
  });

  testWidgets('Student onboarding displays required fields', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: StudentOnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tell us about yourself'), findsOneWidget);
    expect(find.text('Complete Onboarding'), findsOneWidget);
    expect(find.textContaining('Date of Birth'), findsOneWidget);
  });
}
