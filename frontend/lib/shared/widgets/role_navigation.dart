import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_typography.dart';

/// A concise, role-agnostic description of a top-level workspace destination.
///
/// Keep [label] short for the mobile bar. [railLabel] may be more descriptive
/// when the wider navigation rail has room to show it.
class RoleNavigationItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String? railLabel;
  final String? tooltip;
  final int badgeCount;

  const RoleNavigationItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.railLabel,
    this.tooltip,
    this.badgeCount = 0,
  });

  String get semanticLabel => tooltip ?? railLabel ?? label;
  String get desktopLabel => railLabel ?? label;
}

/// A responsive navigation shell shared by every authenticated role.
///
/// Mobile uses a restrained floating navigation bar. Wider layouts move the
/// same destinations into a Material 3 navigation rail. The body is kept in a
/// lazily-built [PageView], so a tab's scroll position and local state survive
/// tab changes without eagerly fetching data for every portal screen.
class RoleBasedAppScaffold extends StatelessWidget {
  final int currentIndex;
  final List<RoleNavigationItem> destinations;
  final ValueChanged<int> onDestinationSelected;
  final List<Widget> screens;
  final String roleLabel;
  final Color activeColor;
  final Color activeBackground;
  final Color backgroundColor;
  final Widget? overlay;

  const RoleBasedAppScaffold({
    super.key,
    required this.currentIndex,
    required this.destinations,
    required this.onDestinationSelected,
    required this.screens,
    required this.roleLabel,
    this.activeColor = AppColors.warmGold,
    this.activeBackground = AppColors.white,
    this.backgroundColor = AppColors.charcoal,
    this.overlay,
  })  : assert(destinations.length == screens.length),
        assert(destinations.length >= 2 && destinations.length <= 5),
        assert(currentIndex >= 0 && currentIndex < destinations.length);

  static const double _railBreakpoint = 840;
  static const double _extendedRailBreakpoint = 1160;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= _railBreakpoint;
        final tabContent = _PersistentTabView(
          currentIndex: currentIndex,
          screens: screens,
        );
        final content = overlay == null
            ? tabContent
            : Stack(children: [tabContent, overlay!]);

        return Scaffold(
          backgroundColor: backgroundColor,
          body: useRail
              ? Row(
                  children: [
                    _RoleNavigationRail(
                      currentIndex: currentIndex,
                      destinations: destinations,
                      onDestinationSelected: onDestinationSelected,
                      activeColor: activeColor,
                      activeBackground: activeBackground,
                      roleLabel: roleLabel,
                      extended: constraints.maxWidth >= _extendedRailBreakpoint,
                    ),
                    VerticalDivider(
                      width: 1,
                      color: AppColors.white.withAlpha(18),
                    ),
                    Expanded(child: content),
                  ],
                )
              : content,
          bottomNavigationBar: useRail
              ? null
              : FloatingRoleNavigationBar(
                  currentIndex: currentIndex,
                  destinations: destinations,
                  onDestinationSelected: onDestinationSelected,
                  activeColor: activeColor,
                  activeBackground: activeBackground,
                ),
        );
      },
    );
  }
}

class FloatingRoleNavigationBar extends StatelessWidget {
  final int currentIndex;
  final List<RoleNavigationItem> destinations;
  final ValueChanged<int> onDestinationSelected;
  final Color activeColor;
  final Color activeBackground;

  const FloatingRoleNavigationBar({
    super.key,
    required this.currentIndex,
    required this.destinations,
    required this.onDestinationSelected,
    required this.activeColor,
    required this.activeBackground,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          0,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.charcoal.withAlpha(250),
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.white.withAlpha(24)),
            boxShadow: const [
              BoxShadow(
                color: AppColors.deepShadow,
                blurRadius: 26,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: SizedBox(
            height: 76,
            child: Row(
              children: List.generate(destinations.length, (index) {
                final item = destinations[index];
                final isSelected = index == currentIndex;
                return Expanded(
                  child: _MobileNavigationItem(
                    key: ValueKey('role-nav-destination-$index'),
                    item: item,
                    selected: isSelected,
                    activeColor: activeColor,
                    activeBackground: activeBackground,
                    onTap: () => onDestinationSelected(index),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileNavigationItem extends StatelessWidget {
  final RoleNavigationItem item;
  final bool selected;
  final Color activeColor;
  final Color activeBackground;
  final VoidCallback onTap;

  const _MobileNavigationItem({
    super.key,
    required this.item,
    required this.selected,
    required this.activeColor,
    required this.activeBackground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor =
        selected ? AppColors.charcoal : AppColors.white.withAlpha(140);
    final labelColor =
        selected ? AppColors.warmGold : AppColors.white.withAlpha(130);
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return Semantics(
      button: true,
      selected: selected,
      label: item.semanticLabel,
      child: Tooltip(
        message: item.semanticLabel,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  AnimatedPositioned(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    top: selected ? -18 : 6,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: AnimatedContainer(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        width: selected ? 54 : 40,
                        height: selected ? 54 : 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.warmGold
                              : Colors.transparent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? AppColors.charcoal
                                : Colors.transparent,
                            width: selected ? 3 : 0,
                          ),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: AppColors.warmGold.withAlpha(55),
                                    blurRadius: 12,
                                    offset: const Offset(0, 5),
                                  ),
                                ]
                              : null,
                        ),
                        child: AnimatedSwitcher(
                          duration: duration,
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                            opacity: animation,
                            child: ScaleTransition(
                              scale: Tween<double>(begin: 0.9, end: 1)
                                  .animate(animation),
                              child: child,
                            ),
                          ),
                          child: _NavigationIcon(
                            key: ValueKey(selected),
                            icon: selected ? item.activeIcon : item.icon,
                            color: iconColor,
                            badgeCount: item.badgeCount,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: AppSpacing.xs,
                    right: AppSpacing.xs,
                    bottom: AppSpacing.xs,
                    child: AnimatedOpacity(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      opacity: selected ? 1 : 0.72,
                      child: AnimatedDefaultTextStyle(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        style: AppTypography.navLabel.copyWith(
                          color: labelColor,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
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
    );
  }
}

class _RoleNavigationRail extends StatelessWidget {
  final int currentIndex;
  final List<RoleNavigationItem> destinations;
  final ValueChanged<int> onDestinationSelected;
  final Color activeColor;
  final Color activeBackground;
  final String roleLabel;
  final bool extended;

  const _RoleNavigationRail({
    required this.currentIndex,
    required this.destinations,
    required this.onDestinationSelected,
    required this.activeColor,
    required this.activeBackground,
    required this.roleLabel,
    required this.extended,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      right: false,
      child: NavigationRail(
        backgroundColor: AppColors.charcoal,
        selectedIndex: currentIndex,
        extended: extended,
        minWidth: 80,
        minExtendedWidth: 224,
        groupAlignment: -0.72,
        labelType: extended
            ? NavigationRailLabelType.none
            : NavigationRailLabelType.all,
        indicatorColor: AppColors.white.withAlpha(18),
        selectedIconTheme: IconThemeData(color: activeColor, size: 22),
        unselectedIconTheme:
            IconThemeData(color: AppColors.white.withAlpha(120), size: 22),
        selectedLabelTextStyle: AppTypography.labelMd.copyWith(
          color: activeColor,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: AppTypography.labelMd.copyWith(
          color: AppColors.white.withAlpha(120),
        ),
        leading: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          child: _RailBrand(roleLabel: roleLabel, extended: extended),
        ),
        destinations: List.generate(destinations.length, (index) {
          final item = destinations[index];
          final selected = index == currentIndex;
          return NavigationRailDestination(
            icon: Tooltip(
              message: item.semanticLabel,
              child: Semantics(
                label: item.semanticLabel,
                selected: selected,
                child: _NavigationIcon(
                  icon: item.icon,
                  color: AppColors.white.withAlpha(120),
                  badgeCount: item.badgeCount,
                ),
              ),
            ),
            selectedIcon: Tooltip(
              message: item.semanticLabel,
              child: Semantics(
                label: item.semanticLabel,
                selected: selected,
                child: _NavigationIcon(
                  icon: item.activeIcon,
                  color: activeColor,
                  badgeCount: item.badgeCount,
                ),
              ),
            ),
            label: Text(
              extended ? item.desktopLabel : item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
        }),
        onDestinationSelected: onDestinationSelected,
      ),
    );
  }
}

class _RailBrand extends StatelessWidget {
  final String roleLabel;
  final bool extended;

  const _RailBrand({required this.roleLabel, required this.extended});

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(18),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.white.withAlpha(28)),
      ),
      child: const Icon(
        Icons.restaurant_rounded,
        color: AppColors.warmGold,
        size: 21,
      ),
    );

    if (!extended) {
      return Tooltip(message: 'Platter Catering', child: mark);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: AppSpacing.md),
        SizedBox(
          width: 128,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Platter',
                style: AppTypography.titleMd.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                roleLabel,
                style: AppTypography.caption.copyWith(
                  color: AppColors.white.withAlpha(130),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NavigationIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final int badgeCount;

  const _NavigationIcon({
    super.key,
    required this.icon,
    required this.color,
    required this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(icon, color: color, size: 22);
    if (badgeCount <= 0) return iconWidget;

    final badgeText = badgeCount > 99 ? '99+' : '$badgeCount';
    return SizedBox(
      width: 30,
      height: 28,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(left: 2, bottom: 1, child: iconWidget),
          Positioned(
            top: 0,
            right: 0,
            child: Semantics(
              label: '$badgeText new items',
              child: Container(
                constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                padding: const EdgeInsets.symmetric(horizontal: 3),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.terracotta,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  badgeText,
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PersistentTabView extends StatefulWidget {
  final int currentIndex;
  final List<Widget> screens;

  const _PersistentTabView({
    required this.currentIndex,
    required this.screens,
  });

  @override
  State<_PersistentTabView> createState() => _PersistentTabViewState();
}

class _PersistentTabViewState extends State<_PersistentTabView> {
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: widget.currentIndex);
  }

  @override
  void didUpdateWidget(covariant _PersistentTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex &&
        _controller.hasClients) {
      if (MediaQuery.of(context).disableAnimations) {
        _controller.jumpToPage(widget.currentIndex);
        return;
      }
      _controller.animateToPage(
        widget.currentIndex,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeInOutCubicEmphasized,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageView(
      controller: _controller,
      physics: const NeverScrollableScrollPhysics(),
      children: List.generate(
        widget.screens.length,
        (index) => _KeepAliveTab(
          key: PageStorageKey('role-tab-$index'),
          child: widget.screens[index],
        ),
      ),
    );
  }
}

class _KeepAliveTab extends StatefulWidget {
  final Widget child;

  const _KeepAliveTab({super.key, required this.child});

  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
