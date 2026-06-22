import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/role_navigation.dart';
import '../providers/company_providers.dart';
import '../screens/billing/company_billing_screen.dart';
import '../screens/catering/company_catering_screen.dart';
import '../screens/dashboard/company_dashboard_screen.dart';
import '../screens/group_orders/company_group_orders_screen.dart';
import '../screens/members/members_screen.dart';

final companyNavIndexProvider = StateProvider<int>((ref) => 0);

class CompanyNavigation extends ConsumerWidget {
  const CompanyNavigation({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(companyNavIndexProvider);
    final openGroupOrderCount =
        (ref.watch(companyGroupOrdersProvider).valueOrNull ?? const [])
            .where((order) => order.isOpen)
            .length;
    final outstandingInvoiceCount =
        (ref.watch(companyInvoicesProvider).valueOrNull ?? const [])
            .where((invoice) => invoice.isPending || invoice.isOverdue)
            .length;

    const screens = [
      CompanyDashboardScreen(),
      MembersScreen(),
      CompanyGroupOrdersScreen(),
      CompanyCateringScreen(),
      CompanyBillingScreen(),
    ];

    return RoleBasedAppScaffold(
      currentIndex: index,
      roleLabel: 'Company workspace',
      screens: screens,
      activeColor: AppColors.oliveGreen,
      activeBackground: AppColors.oliveLight,
      destinations: [
        const RoleNavigationItem(
          icon: Icons.dashboard_outlined,
          activeIcon: Icons.dashboard_rounded,
          label: 'Overview',
          tooltip: 'Overview',
        ),
        const RoleNavigationItem(
          icon: Icons.people_outline_rounded,
          activeIcon: Icons.people_rounded,
          label: 'Team',
          tooltip: 'Team members',
        ),
        RoleNavigationItem(
          icon: Icons.group_outlined,
          activeIcon: Icons.group_rounded,
          label: 'Groups',
          railLabel: 'Group orders',
          tooltip: 'Group orders',
          badgeCount: openGroupOrderCount,
        ),
        const RoleNavigationItem(
          icon: Icons.event_outlined,
          activeIcon: Icons.event_rounded,
          label: 'Catering',
          tooltip: 'Catering requests',
        ),
        RoleNavigationItem(
          icon: Icons.receipt_outlined,
          activeIcon: Icons.receipt_rounded,
          label: 'Invoices',
          tooltip: 'Invoices',
          badgeCount: outstandingInvoiceCount,
        ),
      ],
      onDestinationSelected: (selectedIndex) =>
          ref.read(companyNavIndexProvider.notifier).state = selectedIndex,
    );
  }
}
