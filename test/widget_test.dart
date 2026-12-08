import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quantnexus/main.dart';
import 'package:quantnexus/core/services/auth_service.dart';
import 'package:quantnexus/core/services/user_service.dart';
import 'package:quantnexus/features/login/presentation/login_screen.dart';
import 'package:quantnexus/features/onboarding/presentation/student_onboarding_screen.dart';

void main() {
  testWidgets('App starts on Sign in to TaskPulse when unauthenticated', (WidgetTester tester) async {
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

    expect(find.text('Sign in to TaskPulse'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('Login screen displays Google Sign-In and role highlights', (WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const LoginScreen(initialRole: 'student'),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in to TaskPulse'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Students'), findsOneWidget);
    expect(find.text('Companies'), findsOneWidget);
  });

  testWidgets('Student onboarding displays required profile fields', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: StudentOnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Student Profile Setup'), findsOneWidget);
    expect(find.text('Tell us about yourself'), findsOneWidget);
    expect(find.textContaining('Date of Birth'), findsOneWidget);
  });
}
