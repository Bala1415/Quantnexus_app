import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantnexus/core/models/user_model.dart';
import 'package:quantnexus/core/models/gig_model.dart';
import 'package:quantnexus/core/services/user_service.dart';
import 'package:quantnexus/core/services/gig_service.dart';
import 'package:quantnexus/features/guide/presentation/student_guide_screen.dart';
import 'package:quantnexus/features/student/presentation/student_screens.dart';

void main() {
  testWidgets('StudentGuideScreen renders title, green banner, 5 steps and house rules', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          studentProfileStreamProvider.overrideWith((ref) => Stream.value({
            'skillScore': 88,
            'track': 'Coding and APIs',
            'hasPassedSkillTrace': true,
          })),
        ],
        child: const MaterialApp(
          home: StudentGuideScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Title
    expect(find.text("You're eligible. Here's how TaskPulse works for you"), findsOneWidget);

    // Green banner
    expect(find.textContaining('SkillTrace AI cleared'), findsOneWidget);
    expect(find.textContaining('score 88'), findsOneWidget);
    expect(find.textContaining('Coding and APIs'), findsOneWidget);

    // 5 numbered steps
    expect(find.text('Pick a paid project'), findsOneWidget);
    expect(find.text('Work in your sprint workspace'), findsOneWidget);
    expect(find.text('Run the AI pre-check, then submit'), findsOneWidget);
    expect(find.text('Get paid by UPI'), findsOneWidget);
    expect(find.text('Build your certificate'), findsOneWidget);

    // House rules
    expect(find.text('House rules'), findsOneWidget);
    expect(find.text('Do your own work'), findsOneWidget);
    expect(find.text('Tell the company early if late'), findsOneWidget);
    expect(find.text('Keep payments and contact inside TaskPulse'), findsOneWidget);

    // Buttons
    expect(find.text('Browse projects'), findsOneWidget);
    expect(find.text('Go to my dashboard'), findsOneWidget);
  });

  testWidgets('StudentHomeScreen renders greeting, 2x2 KPIs, active sprint, certificate, and guide card', (tester) async {
    const mockUser = AppUser(
      uid: 'student_123',
      name: 'Aditya Raman',
      role: 'student',
      hasPassedSkillTrace: true,
      seenStudentGuide: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userProfileProvider.overrideWith((ref) => Stream.value(mockUser)),
          studentProfileStreamProvider.overrideWith((ref) => Stream.value({
            'skillScore': 90,
            'track': 'Coding and APIs',
            'ratingAvg': 4.9,
            'ratingCount': 3,
            'verifiedHours': 12,
            'approvedProjects': 1,
            'earnedPaise': 350000,
          })),
          activeSprintGigProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const MaterialApp(
          home: StudentHomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Greeting
    expect(find.text('Hi Aditya Raman'), findsOneWidget);

    // 2x2 KPI tiles
    expect(find.text('Earned this semester'), findsOneWidget);
    expect(find.text('₹3500'), findsOneWidget);
    expect(find.text('In escrow for you'), findsOneWidget);
    expect(find.text('SkillTrace AI score'), findsOneWidget);
    expect(find.text('90 / 100'), findsOneWidget);
    expect(find.text('Average rating'), findsOneWidget);
    expect(find.text('4.9 ★'), findsOneWidget);

    // Empty active sprint card
    expect(find.text('No active sprint right now'), findsOneWidget);
    expect(find.text('Browse funded gigs'), findsOneWidget);

    // Certificate card
    expect(find.text('Micro-Internship Certificate'), findsOneWidget);
    expect(find.textContaining('Verified: 12 / 40 hours'), findsOneWidget);
    expect(find.textContaining('Projects: 1 / 4'), findsOneWidget);

    // Reopen guide card
    expect(find.text('How TaskPulse works for you'), findsOneWidget);
  });

  testWidgets('StudentProjectsScreen shows locked view when student has not passed SkillTrace', (tester) async {
    const unpassedUser = AppUser(
      uid: 'student_locked',
      name: 'Unpassed Student',
      role: 'student',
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
  });

  testWidgets('StudentProjectsScreen shows funded gigs, lime pill, match score, and opens Apply sheet', (tester) async {
    const passedUser = AppUser(
      uid: 'student_passed_uid',
      name: 'Bala Vignesh',
      role: 'student',
      hasPassedSkillTrace: true,
      seenStudentGuide: true,
    );

    final mockGigs = [
      const GigModel(
        id: 'gig_1',
        clientOrgId: 'org_guduvanchery',
        clientOrgName: 'Guduvanchery Tech Labs',
        clientType: 'FinTech Startup · Guduvanchery, Chennai',
        title: 'UPI Intent Deep-Linking & Payment Fallback Flow',
        brief: 'Implement native Android UPI intent handling with seamless automatic fallback to Razorpay.',
        checklist: ['UPI intent launcher', 'Fallback modal'],
        bountyPaise: 350000,
        feePaise: 70000,
        gstPaise: 12600,
        track: 'Coding and APIs',
        effortHours: 12,
        duration: '5 days',
        state: 'FUNDED',
        matchScore: 0.94,
        countsTowardCertificate: true,
        certificateHours: 12,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userProfileProvider.overrideWith((ref) => Stream.value(passedUser)),
          studentFundedGigsProvider.overrideWith((ref) => Stream.value(mockGigs)),
          appliedGigIdsProvider.overrideWith((ref) => Stream.value(<String>{})),
        ],
        child: const MaterialApp(
          home: StudentProjectsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Check project card content
    expect(find.text('UPI Intent Deep-Linking & Payment Fallback Flow'), findsOneWidget);
    expect(find.text('94% match'), findsOneWidget);
    expect(find.text('Counts toward certificate · 12 h'), findsOneWidget);
    expect(find.text('₹3500'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);

    // Tap Apply
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    // Verify modal bottom sheet
    expect(find.text('Apply for Project'), findsOneWidget);
    expect(find.text('Your Pitch (Max 300 characters)'), findsOneWidget);
    expect(find.text('Submit Application'), findsOneWidget);
  });
}
