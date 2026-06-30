import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../shared/widgets/role_navigation.dart';
import '../../../../shared/models/order_model.dart';
import '../providers/client_providers.dart';
import '../screens/group_orders/client_group_orders_screen.dart';
import '../screens/home/client_home_screen.dart';
import '../screens/meals/cart_sheet.dart';
import '../screens/meals/meals_list_screen.dart';
import '../screens/orders/my_orders_screen.dart';
import '../screens/profile/client_profile_screen.dart';

class ClientNavigation extends ConsumerWidget {
  const ClientNavigation({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(clientNavIndexProvider);
    final activeOrderCount =
        (ref.watch(myOrdersProvider).valueOrNull ?? const [])
            .where((order) => order.isActive)
            .length;
    final openGroupOrderCount =
        (ref.watch(myGroupOrdersProvider).valueOrNull ?? const [])
            .where((order) => order.isOpen)
            .length;

    const screens = [
      ClientHomeScreen(),
      MealsListScreen(),
      ClientGroupOrdersScreen(),
      MyOrdersScreen(),
      ClientProfileScreen(),
    ];

    return RoleBasedAppScaffold(
      currentIndex: index,
      roleLabel: 'Employee workspace',
      screens: screens,
      activeColor: AppColors.oliveGreen,
      activeBackground: AppColors.oliveLight,
      destinations: [
        const RoleNavigationItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home_rounded,
          label: 'Home',
          tooltip: 'Home',
        ),
        const RoleNavigationItem(
          icon: Icons.restaurant_menu_outlined,
          activeIcon: Icons.restaurant_menu_rounded,
          label: 'Menu',
          tooltip: 'Menu',
        ),
        RoleNavigationItem(
          icon: Icons.group_outlined,
          activeIcon: Icons.group_rounded,
          label: 'Groups',
          railLabel: 'Group orders',
          tooltip: 'Group orders',
          badgeCount: openGroupOrderCount,
        ),
        RoleNavigationItem(
          icon: Icons.receipt_long_outlined,
          activeIcon: Icons.receipt_long_rounded,
          label: 'Orders',
          tooltip: 'Orders',
          badgeCount: activeOrderCount,
        ),
        const RoleNavigationItem(
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
          label: 'Profile',
          tooltip: 'Profile',
        ),
      ],
      onDestinationSelected: (selectedIndex) =>
          ref.read(clientNavIndexProvider.notifier).state = selectedIndex,
      overlay: const Positioned(
        bottom: 16,
        right: 16,
        child: _GlobalCartFab(),
      ),
    );
  }
}

class CartFabVisibilityNotifier extends StateNotifier<bool> {
  CartFabVisibilityNotifier() : super(false);
  Timer? _timer;

  void trigger() {
    state = true;
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 1), () {
      state = false;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final _showCartFabProvider = StateNotifierProvider.autoDispose<CartFabVisibilityNotifier, bool>((ref) {
  return CartFabVisibilityNotifier();
});

class _GlobalCartFab extends ConsumerWidget {
  const _GlobalCartFab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<List<CartItem>>(cartProvider, (previous, next) {
      final prevCount = previous?.fold(0, (sum, item) => sum + item.quantity) ?? 0;
      final nextCount = next.fold(0, (sum, item) => sum + item.quantity);
      if (nextCount > prevCount) {
        ref.read(_showCartFabProvider.notifier).trigger();
      }
    });

    final showFab = ref.watch(_showCartFabProvider);
    final cart = ref.watch(cartProvider);
    final totalItems = cart.fold(0, (sum, item) => sum + item.quantity);

    if (!showFab || totalItems == 0) return const SizedBox.shrink();

    return Semantics(
      button: true,
      label: 'View cart, $totalItems item${totalItems == 1 ? '' : 's'}',
      child: Tooltip(
        message: 'View cart',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => showCartSheet(context, ref),
            borderRadius: BorderRadius.circular(30),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.oliveGreen,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.oliveGreen.withAlpha(58),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.shopping_cart_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$totalItems item${totalItems == 1 ? '' : 's'}  ·  View cart',
                    style: AppTypography.labelMd.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ).animate().scale(
          begin: const Offset(0.8, 0.8),
          duration: 220.ms,
          curve: Curves.easeOutBack,
        );
  }
}
