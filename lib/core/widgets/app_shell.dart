import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import 'package:go_router/go_router.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import 'role_bottom_bar.dart';

// Provider to control menu visibility
final menuOpenProvider = StateProvider<bool>((ref) => false);

class AppShell extends ConsumerWidget {
  final Widget child;
  const AppShell({required this.child, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuOpen = ref.watch(menuOpenProvider);
    final userProfile = ref.watch(userProfileProvider).value;
    final currentRoute = GoRouterState.of(context).matchedLocation;

    String? roleLabel;
    if (userProfile != null && userProfile.role != 'unknown') {
      if (userProfile.role == 'admin') {
        roleLabel = 'QuantNexs staff';
      } else if (userProfile.role.isNotEmpty) {
        roleLabel =
            userProfile.role[0].toUpperCase() + userProfile.role.substring(1);
      }
    }

    final isHomeTab = currentRoute == '/home' ||
        currentRoute == '/student/home' ||
        currentRoute == '/company/home' ||
        currentRoute == '/recruiter/search' ||
        currentRoute == '/admin';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: AppColors.border,
      ),
      child: PopScope(
        canPop: !menuOpen && isHomeTab,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          // 1. If menu drawer is open, back gesture closes it first
          if (menuOpen) {
            ref.read(menuOpenProvider.notifier).state = false;
            return;
          }
          // 2. If navigator can pop (sub-page), pop it
          if (context.canPop()) {
            context.pop();
            return;
          }
          // 3. Gesture navigation for tab hierarchy: if on secondary tab, return to role home
          if (currentRoute.startsWith('/student/') &&
              currentRoute != '/student/home') {
            context.go('/student/home');
            return;
          }
          if (currentRoute.startsWith('/company/') &&
              currentRoute != '/company/home') {
            context.go('/company/home');
            return;
          }
          if (currentRoute.startsWith('/recruiter/') &&
              currentRoute != '/recruiter/search') {
            context.go('/recruiter/search');
            return;
          }
        },
        child: Stack(
          children: [
            Column(
              children: [
                // Unified Modern Top Header (no raw phone number bar)
                Container(
                  color: Colors.white,
                  child: SafeArea(
                    bottom: false,
                    left: true,
                    right: true,
                    child: Container(
                      height: 62,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          bottom: BorderSide(color: AppColors.teal, width: 3),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => context.go('/home'),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.asset(
                                    'assets/brand/taskpulse-logo.png',
                                    height: 34,
                                    width: 34,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.bolt,
                                      color: AppColors.teal,
                                      size: 28,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                RichText(
                                  text: const TextSpan(
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: 'Task',
                                        style: TextStyle(color: Color(0xFF0E2F5A)),
                                      ),
                                      TextSpan(
                                        text: 'Pulse',
                                        style: TextStyle(color: AppColors.teal),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (roleLabel != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  margin: const EdgeInsets.only(right: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.lightBlue,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: AppColors.teal.withValues(alpha: 0.4)),
                                  ),
                                  child: Text(
                                    roleLabel,
                                    style: const TextStyle(
                                      color: AppColors.teal,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              IconButton(
                                tooltip: userProfile != null ? 'Sign out' : 'Sign in',
                                icon: Icon(
                                  userProfile != null ? Icons.logout : Icons.login,
                                  color: const Color(0xFF0E2F5A),
                                  size: 22,
                                ),
                                onPressed: () async {
                                  if (userProfile != null) {
                                    await ref.read(authServiceProvider).signOut();
                                    if (context.mounted) {
                                      context.go('/login');
                                    }
                                  } else {
                                    context.go('/login');
                                  }
                                },
                              ),
                              IconButton(
                                tooltip: 'Menu',
                                icon: Icon(menuOpen ? Icons.close : Icons.menu,
                                    color: AppColors.teal, size: 28),
                                onPressed: () => ref
                                    .read(menuOpenProvider.notifier)
                                    .state = !menuOpen,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Body
                Expanded(child: child),
                // Role Bottom Bar
                if (userProfile != null && userProfile.role != 'unknown')
                  RoleBottomBar(
                    currentRoute: currentRoute,
                    role: userProfile.role,
                  ),
              ],
            ),
            // Overlay menu
            if (menuOpen)
              _MenuOverlay(
                  close: () =>
                      ref.read(menuOpenProvider.notifier).state = false),
          ],
        ),
      ),
    );
  }
}

class _MenuOverlay extends StatefulWidget {
  final VoidCallback close;
  const _MenuOverlay({required this.close});

  @override
  State<_MenuOverlay> createState() => _MenuOverlayState();
}

class _MenuOverlayState extends State<_MenuOverlay> {
  String? _openSection; // only one open at a time
  bool _showSearch = false;
  final TextEditingController _searchCtrl = TextEditingController();

  // Sample data for menu rows
  final List<_MenuSection> sections = [
    const _MenuSection(
      title: 'PRODUCTS',
      items: [
        _MenuItem('TaskPulse Micro-Internships', '/home'),
        _MenuItem('SkillTrace AI', '/login?role=student'),
        _MenuItem('More verticals (coming soon)', '/about'),
      ],
    ),
    const _MenuSection(
      title: 'PROJECTS',
      items: [
        _MenuItem('Browse projects', '/home'),
        _MenuItem('Post a project', '/login?role=company'),
        _MenuItem('Take SkillTrace AI', '/login?role=student'),
      ],
    ),
    const _MenuSection(
      title: 'RESOURCES',
      items: [
        _MenuItem('How it works', '/home'),
        _MenuItem('Verify a certificate', '/verify'),
      ],
    ),
    const _MenuSection(
      title: 'FAQ',
      items: [
        _MenuItem('FAQ', '/faq'),
      ],
    ),
    const _MenuSection(
      title: 'ABOUT',
      items: [
        _MenuItem('About QuantNexs', '/about'),
        _MenuItem('Partner with us', '/contact'),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: GestureDetector(
        onTap: widget.close,
        child: Container(
          color: const Color.fromRGBO(14, 47, 90, 0.55), // dimmed navy overlay
          alignment: Alignment.topCenter,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: FractionallySizedBox(
                widthFactor: 0.94,
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 4,
                          color: AppColors.teal,
                        ),
                        if (_showSearch) _buildSearchField(),
                        ...sections.map(_buildSection),
                        // CONTACT row (no accordion)
                        ListTile(
                          title: const Text('CONTACT',
                              style: TextStyle(
                                  letterSpacing: 0.08,
                                  fontWeight: FontWeight.bold)),
                          onTap: () {
                            widget.close();
                            context.go('/contact');
                          },
                        ),
                        // SEARCH row (with icon)
                        ListTile(
                          leading: const Icon(Icons.search),
                          title: const Text('SEARCH',
                              style: TextStyle(
                                  letterSpacing: 0.08,
                                  fontWeight: FontWeight.bold)),
                          onTap: () {
                            setState(() => _showSearch = !_showSearch);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: TextField(
        controller: _searchCtrl,
        decoration: const InputDecoration(
          hintText: 'Search...',
          prefixIcon: Icon(Icons.search),
          border: OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _buildSection(_MenuSection section) {
    final isOpen = _openSection == section.title;
    return ExpansionPanelList.radio(
      expandedHeaderPadding: EdgeInsets.zero,
      animationDuration: const Duration(milliseconds: 200),
      children: [
        ExpansionPanelRadio(
          value: section.title,
          canTapOnHeader: true,
          headerBuilder: (_, isExpanded) {
            return ListTile(
              title: Text(section.title,
                  style: const TextStyle(
                    letterSpacing: 0.08,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  )),
            );
          },
          body: Column(
            children: section.items
                .map((item) => ListTile(
                      title: Text(item.title),
                      onTap: () {
                        widget.close();
                        context.go(item.route);
                      },
                    ))
                .toList(),
          ),
        ),
      ],
      expansionCallback: (_, __) {
        setState(() {
          _openSection = isOpen ? null : section.title;
        });
      },
    );
  }
}

class _MenuSection {
  final String title;
  final List<_MenuItem> items;
  const _MenuSection({required this.title, required this.items});
}

class _MenuItem {
  final String title;
  final String route;
  const _MenuItem(this.title, this.route);
}
