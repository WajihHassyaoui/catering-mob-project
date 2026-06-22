import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platter_catering/app/theme.dart';
import 'package:platter_catering/core/constants/app_colors.dart';
import 'package:platter_catering/shared/widgets/role_navigation.dart';

void main() {
  const clientItems = [
    RoleNavigationItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    RoleNavigationItem(
      icon: Icons.restaurant_menu_outlined,
      activeIcon: Icons.restaurant_menu_rounded,
      label: 'Menu',
    ),
    RoleNavigationItem(
      icon: Icons.group_outlined,
      activeIcon: Icons.group_rounded,
      label: 'Groups',
    ),
    RoleNavigationItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: 'Orders',
    ),
    RoleNavigationItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  testWidgets('mobile navigation keeps the selected client tab in view',
      (tester) async {
    await tester.pumpWidget(
      const _NavigationHarness(
        roleLabel: 'Employee workspace',
        items: clientItems,
      ),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Menu'), findsOneWidget);
    expect(find.text('Groups'), findsOneWidget);
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Home page'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('role-nav-destination-1')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Menu page'), findsOneWidget);
    expect(find.text('Home page'), findsNothing);
  });

  testWidgets('wide layouts use a navigation rail with company destinations',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const _NavigationHarness(
        roleLabel: 'Company workspace',
        items: [
          RoleNavigationItem(
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            label: 'Overview',
          ),
          RoleNavigationItem(
            icon: Icons.people_outline_rounded,
            activeIcon: Icons.people_rounded,
            label: 'Team',
          ),
          RoleNavigationItem(
            icon: Icons.group_outlined,
            activeIcon: Icons.group_rounded,
            label: 'Groups',
            railLabel: 'Group orders',
          ),
          RoleNavigationItem(
            icon: Icons.event_outlined,
            activeIcon: Icons.event_rounded,
            label: 'Catering',
          ),
          RoleNavigationItem(
            icon: Icons.receipt_outlined,
            activeIcon: Icons.receipt_rounded,
            label: 'Invoices',
          ),
        ],
      ),
    );

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(FloatingRoleNavigationBar), findsNothing);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Group orders'), findsOneWidget);
    expect(find.text('Invoices'), findsOneWidget);
  });
}

class _NavigationHarness extends StatefulWidget {
  final String roleLabel;
  final List<RoleNavigationItem> items;

  const _NavigationHarness({
    required this.roleLabel,
    required this.items,
  });

  @override
  State<_NavigationHarness> createState() => _NavigationHarnessState();
}

class _NavigationHarnessState extends State<_NavigationHarness> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light,
      home: RoleBasedAppScaffold(
        currentIndex: _selectedIndex,
        roleLabel: widget.roleLabel,
        screens: List.generate(
          widget.items.length,
          (index) => Scaffold(
            body: Center(child: Text('${widget.items[index].label} page')),
          ),
        ),
        destinations: widget.items,
        activeColor: AppColors.oliveGreen,
        activeBackground: AppColors.oliveLight,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
      ),
    );
  }
}
