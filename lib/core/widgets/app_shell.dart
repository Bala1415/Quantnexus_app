import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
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
                // Top Bar with solid teal extending into status bar and SafeArea pushing content below notification icons
                Container(
                  color: AppColors.teal,
                  child: SafeArea(
                    bottom: false,
                    left: true,
                    right: true,
                    child: SizedBox(
                      height: 48,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () =>
                                  launchUrl(Uri.parse('tel:+918925661217')),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  children: [
                                    Icon(Icons.phone,
                                        color: Colors.white, size: 18),
                                    SizedBox(width: 6),
                                    Text(
                                      '+91 89256 61217',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () async {
                                if (userProfile != null) {
                                  await ref.read(authServiceProvider).signOut();
                                  if (context.mounted) {
                                    context.go('/home');
                                  }
                                } else {
                                  context.go('/login');
                                }
                              },
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  userProfile != null ? 'SIGN OUT' : 'SIGN IN',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Header (70 px)
                Container(
                  height: 70,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                        bottom: BorderSide(color: AppColors.teal, width: 4)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => context.go('/home'),
                        child: Image.asset(
                          'assets/brand/quantnexs-logo.png',
                          height: 42,
                          errorBuilder: (context, error, stackTrace) =>
                              const Text(
                            'QuantNexs',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.teal,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          if (roleLabel != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                color: AppColors.lightBlue,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color:
                                        AppColors.teal.withValues(alpha: 0.5)),
                              ),
                              child: Text(
                                roleLabel,
                                style: const TextStyle(
                                  color: AppColors.teal,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          IconButton(
                            icon: Icon(menuOpen ? Icons.close : Icons.menu,
                                color: AppColors.teal, size: 32),
                            onPressed: () => ref
                                .read(menuOpenProvider.notifier)
                                .state = !menuOpen,
                          ),
                        ],
                      ),
                    ],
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
