import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/role_navigation.dart';
import '../providers/admin_providers.dart';
import '../screens/catering/admin_catering_screen.dart';
import '../screens/companies/companies_screen.dart';
import '../screens/dashboard/admin_dashboard_screen.dart';
import '../screens/meals/admin_meals_screen.dart';
import '../screens/orders/admin_orders_screen.dart';

final adminNavIndexProvider = StateProvider<int>((ref) => 0);

class AdminNavigation extends ConsumerWidget {
  const AdminNavigation({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(adminNavIndexProvider);
    final activeOrderCount =
        (ref.watch(adminOrdersProvider).valueOrNull ?? const [])
            .where((order) => order.isActive)
            .length;
    final pendingCompanyCount =
        (ref.watch(adminCompaniesProvider).valueOrNull ?? const [])
            .where((company) => company.isPending)
            .length;
    final openQuoteCount =
        (ref.watch(adminCateringProvider).valueOrNull ?? const [])
            .where((request) => request.isPending || request.isQuoted)
            .length;

    const screens = [
      AdminDashboardScreen(),
      AdminOrdersScreen(),
      AdminMealsScreen(),
      CompaniesScreen(),
      AdminCateringScreen(),
    ];

    return RoleBasedAppScaffold(
      currentIndex: index,
      roleLabel: 'Operations workspace',
      screens: screens,
      activeColor: AppColors.oliveGreen,
      activeBackground: AppColors.oliveLight,
      destinations: [
        const RoleNavigationItem(
          icon: Icons.dashboard_outlined,
          activeIcon: Icons.dashboard_rounded,
          label: 'Overview',
          tooltip: 'Operations overview',
        ),
        RoleNavigationItem(
          icon: Icons.local_shipping_outlined,
          activeIcon: Icons.local_shipping_rounded,
          label: 'Logistics',
          railLabel: 'Orders & logistics',
          tooltip: 'Orders and logistics',
          badgeCount: activeOrderCount,
        ),
        const RoleNavigationItem(
          icon: Icons.restaurant_menu_outlined,
          activeIcon: Icons.restaurant_menu_rounded,
          label: 'Menu',
          tooltip: 'Menu management',
        ),
        RoleNavigationItem(
          icon: Icons.business_outlined,
          activeIcon: Icons.business_rounded,
          label: 'Companies',
          tooltip: 'Companies',
          badgeCount: pendingCompanyCount,
        ),
        RoleNavigationItem(
          icon: Icons.request_quote_outlined,
          activeIcon: Icons.request_quote_rounded,
          label: 'Quotes',
          tooltip: 'Catering quotes',
          badgeCount: openQuoteCount,
        ),
      ],
      onDestinationSelected: (selectedIndex) =>
          ref.read(adminNavIndexProvider.notifier).state = selectedIndex,
    );
  }
}
