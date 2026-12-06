import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../theme.dart';

class RoleTabItem {
  final String label;
  final IconData icon;
  final String route;

  const RoleTabItem({
    required this.label,
    required this.icon,
    required this.route,
  });
}

class RoleBottomBar extends StatelessWidget {
  final String currentRoute;
  final String role; // 'student', 'company', 'recruiter', 'admin'

  const RoleBottomBar({
    super.key,
    required this.currentRoute,
    required this.role,
  });

  static const studentTabs = [
    RoleTabItem(label: 'Home', icon: Icons.home_outlined, route: '/student/home'),
    RoleTabItem(label: 'Projects', icon: Icons.work_outline, route: '/student/projects'),
    RoleTabItem(label: 'Sprint', icon: Icons.timer_outlined, route: '/student/sprint'),
    RoleTabItem(label: 'Wallet', icon: Icons.account_balance_wallet_outlined, route: '/student/wallet'),
    RoleTabItem(label: 'Passport', icon: Icons.badge_outlined, route: '/student/passport'),
  ];

  static const companyTabs = [
    RoleTabItem(label: 'Home', icon: Icons.home_outlined, route: '/company/home'),
    RoleTabItem(label: 'Post', icon: Icons.add_circle_outline, route: '/company/post'),
    RoleTabItem(label: 'Applicants', icon: Icons.people_outline, route: '/company/applicants'),
    RoleTabItem(label: 'Review', icon: Icons.rate_review_outlined, route: '/company/review'),
    RoleTabItem(label: 'Payments', icon: Icons.payments_outlined, route: '/company/payments'),
  ];

  static const recruiterTabs = [
    RoleTabItem(label: 'Search', icon: Icons.search, route: '/recruiter/search'),
    RoleTabItem(label: 'Verify', icon: Icons.verified_outlined, route: '/recruiter/verify'),
    RoleTabItem(label: 'Pipeline', icon: Icons.view_kanban_outlined, route: '/recruiter/pipeline'),
  ];

  List<RoleTabItem> get _tabs {
    switch (role) {
      case 'student':
        return studentTabs;
      case 'company':
        return companyTabs;
      case 'recruiter':
        return recruiterTabs;
      default:
        return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _tabs;
    if (tabs.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        left: true,
        right: true,
        child: SizedBox(
          height: 58,
          child: Row(
            children: tabs.map((tab) {
              final isSelected = currentRoute.startsWith(tab.route);
              return Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => context.go(tab.route),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Active indicator bar at top of item
                          Container(
                            height: 3,
                            width: 36,
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.teal : Colors.transparent,
                              borderRadius: const BorderRadius.only(
                                bottomLeft: Radius.circular(2),
                                bottomRight: Radius.circular(2),
                              ),
                            ),
                          ),
                          Icon(
                            tab.icon,
                            size: 22,
                            color: isSelected ? AppColors.teal : const Color(0xFF4A5670),
                          ),
                          Text(
                            tab.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? AppColors.teal : const Color(0xFF4A5670),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
