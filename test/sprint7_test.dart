import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantnexus/core/models/gig_model.dart';
import 'package:quantnexus/core/services/company_service.dart';
import 'package:quantnexus/features/company/presentation/company_review_screen.dart';

void main() {
  testWidgets('CompanyReviewWorkspaceScreen renders quality report, auto-approve pill, and action buttons', (tester) async {
    final sampleGig = GigModel(
      id: 'gig_rev_1',
      clientOrgId: 'org_1',
      clientOrgName: 'Guduvanchery Tech Labs',
      clientType: 'FinTech',
      title: 'UPI Intent Deep-Linking Flow',
      brief: 'Implement UPI intent',
      checklist: ['Intent launcher', 'Unit tests'],
      bountyPaise: 350000,
      feePaise: 70000,
      gstPaise: 12600,
      track: 'Coding',
      effortHours: 10,
      duration: '4 days',
      state: 'SUBMITTED',
      studentUid: 'stu_1',
    );

    final reviewItem = ReviewItem(
      gig: sampleGig,
      studentName: 'Aarav',
      autoApproveAt: DateTime.now().add(const Duration(hours: 36)),
      submission: {
        'id': 'sub_1',
        'gateScore': 88,
        'prUrl': 'https://github.com/org/repo/pull/42',
        'evidence': [
          {'label': 'Intent launcher', 'url': 'https://github.com/org/repo/pull/42'},
        ],
        'gateReport': {
          'checks': [
            {'label': 'Lint & static analysis', 'passed': true},
            {'label': 'Secrets scan (gitleaks)', 'passed': true},
          ],
        },
      },
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          companyReviewSubmissionsProvider.overrideWith((ref) => Stream.value([reviewItem])),
        ],
        child: const MaterialApp(
          home: CompanyReviewWorkspaceScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('UPI Intent Deep-Linking Flow'), findsOneWidget);
    expect(find.textContaining('Auto-approves in'), findsOneWidget);
    expect(find.text('Score: 88/100'), findsOneWidget);
    expect(find.text('Approve and release ₹3500'), findsOneWidget);
    expect(find.text('Request revision'), findsOneWidget);
    expect(find.text('Raise a dispute'), findsOneWidget);
  });
}
