import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/theme.dart';
import 'core/widgets/app_shell.dart';
import 'core/services/auth_service.dart';
import 'core/services/user_service.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/about/presentation/about_screen.dart';
import 'features/contact/presentation/contact_screen.dart';
import 'features/faq/presentation/faq_screen.dart';
import 'features/verify/presentation/verify_screen.dart';
import 'features/login/presentation/login_screen.dart';
import 'features/onboarding/presentation/student_onboarding_screen.dart';
import 'features/onboarding/presentation/company_onboarding_screen.dart';
import 'features/onboarding/presentation/recruiter_onboarding_screen.dart';
import 'features/onboarding/presentation/staff_pending_screen.dart';
import 'features/onboarding/presentation/role_selection_screen.dart';
import 'features/guide/presentation/student_guide_screen.dart';
import 'features/guide/presentation/company_guide_screen.dart';
import 'features/skilltrace/presentation/skilltrace_screen.dart';
import 'features/student/presentation/student_screens.dart';
import 'features/company/presentation/company_screens.dart';
import 'features/recruiter/presentation/recruiter_screens.dart';
import 'features/admin/presentation/admin_screen.dart';

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen(authStateProvider, (_, __) => notifyListeners());
    _ref.listen(userProfileProvider, (_, __) => notifyListeners());
  }

  String? redirect(BuildContext context, GoRouterState state) {
    final authState = _ref.read(authStateProvider);
    final userProfileAsync = _ref.read(userProfileProvider);

    final isLoggedIn = authState.value != null;
    final location = state.matchedLocation;

    final isLogin = location == '/login';

    if (!isLoggedIn) {
      if (isLogin) return null;
      return '/login';
    }

    if (userProfileAsync.isLoading) return null;

    final profile = userProfileAsync.value;
    final role = profile?.role ?? 'unknown';

    if (role == 'unknown' || (profile != null && !profile.isOnboarded && role != 'admin')) {
      if (location == '/select-role' ||
          location.startsWith('/onboarding') ||
          location == '/staff/pending') {
        return null;
      }
      final roleParam = state.uri.queryParameters['role']?.toLowerCase();
      if (roleParam != null && roleParam.isNotEmpty) {
        return '/select-role?role=$roleParam';
      }
      return '/select-role';
    }

    if (role == 'student') {
      if (!profile!.hasPassedSkillTrace) {
        if (location != '/skilltrace') return '/skilltrace';
        return null;
      }
      if (!profile.seenStudentGuide) {
        if (location != '/student/how') return '/student/how';
        return null;
      }
      if (isLogin || location == '/select-role' || location == '/skilltrace') {
        return '/student/home';
      }
      return null;
    }

    if (role == 'company') {
      if (!profile!.seenCompanyGuide) {
        if (location != '/company/how') return '/company/how';
        return null;
      }
      if (isLogin || location == '/select-role') {
        return '/company/home';
      }
      return null;
    }

    if (role == 'recruiter') {
      if (isLogin || location == '/select-role') {
        return '/recruiter/search';
      }
      return null;
    }

    if (role == 'admin') {
      if (profile?.staffRole == null) {
        if (location != '/staff/pending') return '/staff/pending';
        return null;
      }
      if (isLogin || location == '/select-role' || location == '/staff/pending') {
        return '/admin';
      }
      return null;
    }

    return null;
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      // Public / Marketing routes
      GoRoute(
        path: '/home',
        builder: (context, state) => const AppShell(child: HomeScreen()),
      ),
      GoRoute(
        path: '/about',
        builder: (context, state) => const AppShell(child: AboutScreen()),
      ),
      GoRoute(
        path: '/contact',
        builder: (context, state) => const AppShell(child: ContactScreen()),
      ),
      GoRoute(
        path: '/faq',
        builder: (context, state) => const AppShell(child: FaqScreen()),
      ),
      GoRoute(
        path: '/verify',
        builder: (context, state) => const AppShell(child: VerifyScreen()),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginScreen(
          initialRole: state.uri.queryParameters['role'],
        ),
      ),
      GoRoute(
        path: '/select-role',
        builder: (context, state) => RoleSelectionScreen(
          initialRole: state.uri.queryParameters['role'],
        ),
      ),

      // Onboarding routes
      GoRoute(
        path: '/onboarding/student',
        builder: (context, state) => const StudentOnboardingScreen(),
      ),
      GoRoute(
        path: '/onboarding/company',
        builder: (context, state) => const CompanyOnboardingScreen(),
      ),
      GoRoute(
        path: '/onboarding/recruiter',
        builder: (context, state) => const RecruiterOnboardingScreen(),
      ),
      GoRoute(
        path: '/staff/pending',
        builder: (context, state) => const StaffPendingScreen(),
      ),

      // Gate & Guide routes
      GoRoute(
        path: '/skilltrace',
        builder: (context, state) => const SkillTraceScreen(),
      ),
      GoRoute(
        path: '/student/how',
        builder: (context, state) => const StudentGuideScreen(),
      ),
      GoRoute(
        path: '/company/how',
        builder: (context, state) => const CompanyGuideScreen(),
      ),

      // Student tab routes
      GoRoute(
        path: '/student/home',
        builder: (context, state) => const AppShell(child: StudentHomeScreen()),
      ),
      GoRoute(
        path: '/student/projects',
        builder: (context, state) => const AppShell(child: StudentProjectsScreen()),
      ),
      GoRoute(
        path: '/student/sprint',
        builder: (context, state) => const AppShell(child: StudentSprintScreen()),
      ),
      GoRoute(
        path: '/student/wallet',
        builder: (context, state) => const AppShell(child: StudentWalletScreen()),
      ),
      GoRoute(
        path: '/student/passport',
        builder: (context, state) => const AppShell(child: StudentPassportScreen()),
      ),

      // Company tab routes
      GoRoute(
        path: '/company/home',
        builder: (context, state) => const AppShell(child: CompanyHomeScreen()),
      ),
      GoRoute(
        path: '/company/post',
        builder: (context, state) => const AppShell(child: CompanyPostScreen()),
      ),
      GoRoute(
        path: '/company/applicants',
        builder: (context, state) => const AppShell(child: CompanyApplicantsScreen()),
      ),
      GoRoute(
        path: '/company/review',
        builder: (context, state) => const AppShell(child: CompanyReviewScreen()),
      ),
      GoRoute(
        path: '/company/payments',
        builder: (context, state) => const AppShell(child: CompanyPaymentsScreen()),
      ),

      // Recruiter tab routes
      GoRoute(
        path: '/recruiter/search',
        builder: (context, state) => const AppShell(child: RecruiterSearchScreen()),
      ),
      GoRoute(
        path: '/recruiter/verify',
        builder: (context, state) => const AppShell(child: RecruiterVerifyScreen()),
      ),
      GoRoute(
        path: '/recruiter/pipeline',
        builder: (context, state) => const AppShell(child: RecruiterPipelineScreen()),
      ),

      // Admin route
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminHomeScreen(),
      ),
    ],
  );
});

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase init error: $e');
  }

  runApp(const ProviderScope(child: QuantnexsApp()));
}

class QuantnexsApp extends ConsumerWidget {
  const QuantnexsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'QuantNexs TaskPulse',
      theme: quantnexsTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
