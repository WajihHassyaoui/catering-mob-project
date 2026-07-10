import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../models/meal_model.dart';

class PremiumScaffold extends StatelessWidget {
  final Widget body;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool dark;
  final EdgeInsets padding;

  const PremiumScaffold({
    super.key,
    required this.body,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.dark = false,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: dark ? AppColors.charcoal : AppColors.creamBackground,
        extendBody: bottomNavigationBar != null,
        body: DecoratedBox(
          decoration: BoxDecoration(
            color: dark ? AppColors.charcoal : AppColors.creamBackground,
            gradient: dark
                ? const LinearGradient(
                    colors: [Color(0xFF202922), AppColors.charcoal],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  )
                : const RadialGradient(
                    center: Alignment(-.9, -1),
                    radius: 1.2,
                    colors: [Color(0xFFFFFDF8), AppColors.creamBackground],
                  ),
          ),
          child: Padding(padding: padding, child: body),
        ),
        bottomNavigationBar: bottomNavigationBar,
        floatingActionButton: floatingActionButton,
      );
}

class PremiumGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final double radius;
  final VoidCallback? onTap;
  final bool dark;

  const PremiumGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.radius = 24,
    this.onTap,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    final surface = color ??
        (dark
            ? AppColors.white.withAlpha(18)
            : AppColors.warmIvory.withAlpha(224));
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: AnimatedContainer(
          duration: 180.ms,
          padding: padding,
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: dark
                  ? AppColors.white.withAlpha(28)
                  : AppColors.white.withAlpha(190),
            ),
            boxShadow: const [
              BoxShadow(
                color: AppColors.ambientShadow,
                blurRadius: 28,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
    if (onTap == null) return card;
    return _Pressable(onTap: onTap!, child: card);
  }
}

class PremiumButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool secondary;
  final bool expand;

  const PremiumButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.secondary = false,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: Size(expand ? double.infinity : 0, 56),
        backgroundColor:
            secondary ? AppColors.oliveGreen : AppColors.terracotta,
        foregroundColor: AppColors.white,
        disabledBackgroundColor: AppColors.softBeige,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: AppTypography.buttonText),
          if (icon != null) ...[
            const SizedBox(width: 10),
            Icon(icon, size: 19),
          ],
        ],
      ),
    );
    return _Pressable(onTap: onPressed, child: button);
  }
}

class PremiumCategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const PremiumCategoryChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap?.call(),
        showCheckmark: false,
        side: BorderSide(
          color: selected ? AppColors.oliveGreen : AppColors.softBorder,
        ),
        backgroundColor: AppColors.warmIvory,
        selectedColor: AppColors.oliveGreen,
        labelStyle: AppTypography.labelMd.copyWith(
          color: selected ? AppColors.white : AppColors.mutedText,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
      );
}

class PremiumFoodCard extends StatelessWidget {
  final MealModel meal;
  final VoidCallback? onTap;
  final VoidCallback? onAdd;
  final double width;

  const PremiumFoodCard({
    super.key,
    required this.meal,
    this.onTap,
    this.onAdd,
    this.width = 220,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: PremiumGlassCard(
          onTap: onTap,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                child: Stack(
                  children: [
                    _FoodImage(url: meal.imageUrl, height: 138),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: _CircleIcon(
                        icon: Icons.add_rounded,
                        onTap: onAdd,
                        color: AppColors.terracotta,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.star_rounded,
                          color: AppColors.warmGold, size: 16),
                      const SizedBox(width: 4),
                      Text(meal.rating.toStringAsFixed(1),
                          style: AppTypography.labelSm),
                      const Spacer(),
                      Text(meal.formattedPrice,
                          style: AppTypography.titleSm
                              .copyWith(color: AppColors.terracotta)),
                    ]),
                    const SizedBox(height: 8),
                    Text(meal.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleMd),
                    const SizedBox(height: 4),
                    Text('${meal.calories} kcal  •  ${meal.prepTime}',
                        style: AppTypography.caption),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class NutritionChip extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const NutritionChip({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.white.withAlpha(16),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.sageGreen.withAlpha(70)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: AppColors.oliveGreen),
          const SizedBox(width: 7),
          Text(
            value,
            style: AppTypography.labelMd.copyWith(color: AppColors.white),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.white.withAlpha(130),
            ),
          ),
        ]),
      );
}

class PremiumPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onBack;
  final Widget? trailing;

  const PremiumPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          if (onBack != null) ...[
            IconButton.filled(
              onPressed: onBack,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.white.withAlpha(16),
                foregroundColor: AppColors.white,
              ),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.headingMd.copyWith(
                    color: AppColors.white,
                    fontSize: 30,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.white.withAlpha(165),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          trailing ??
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.white.withAlpha(18),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white.withAlpha(28)),
                ),
                child: Icon(icon, color: AppColors.warmGold),
              ),
        ],
      );
}

class PremiumSectionLabel extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const PremiumSectionLabel({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 8,
            height: subtitle == null ? 24 : 34,
            decoration: BoxDecoration(
              color: AppColors.terracotta,
              borderRadius: BorderRadius.circular(100),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.headingSm.copyWith(
                    color: AppColors.white,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.white.withAlpha(130),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style:
                    AppTypography.labelMd.copyWith(color: AppColors.warmGold),
              ),
            ),
        ],
      );
}

class PremiumInfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color accent;

  const PremiumInfoTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.accent = AppColors.sageGreen,
  });

  @override
  Widget build(BuildContext context) => PremiumGlassCard(
        dark: true,
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: accent.withAlpha(35),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: accent.withAlpha(70)),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleMd.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.white.withAlpha(145),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            trailing ??
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.white.withAlpha(110),
                ),
          ],
        ),
      );
}

class PremiumMetricTile extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const PremiumMetricTile({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.white.withAlpha(14),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.white.withAlpha(22)),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.sageGreen, size: 18),
            const SizedBox(height: 6),
            FittedBox(
              child: Text(
                value,
                style: AppTypography.labelLg.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: AppColors.white.withAlpha(125),
                fontSize: 10,
              ),
            ),
          ],
        ),
      );
}

class PremiumEmptyPanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const PremiumEmptyPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: PremiumGlassCard(
            dark: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: AppColors.terracotta.withAlpha(38),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: AppColors.warmGold, size: 30),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style:
                      AppTypography.headingSm.copyWith(color: AppColors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.white.withAlpha(155),
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 18),
                  PremiumButton(
                    label: actionLabel!,
                    icon: Icons.refresh_rounded,
                    onPressed: onAction,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
}

class PremiumLoadingPanel extends StatelessWidget {
  final String? message;

  const PremiumLoadingPanel({super.key, this.message});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.warmGold),
            if (message != null) ...[
              const SizedBox(height: 14),
              Text(
                message!,
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.white.withAlpha(150),
                ),
              ),
            ],
          ],
        ),
      );
}

class PremiumBottomNav extends StatelessWidget {
  final int currentIndex;
  final List<NavigationDestination> destinations;
  final ValueChanged<int> onDestinationSelected;

  const PremiumBottomNav({
    super.key,
    required this.currentIndex,
    required this.destinations,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) => SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: NavigationBar(
              selectedIndex: currentIndex,
              onDestinationSelected: onDestinationSelected,
              destinations: destinations,
              height: 70,
              backgroundColor: AppColors.charcoal.withAlpha(246),
              indicatorColor: AppColors.sageGreen.withAlpha(45),
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
            ),
          ),
        ),
      );
}

class _FoodImage extends StatelessWidget {
  final String? url;
  final double height;
  const _FoodImage({this.url, required this.height});

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return Image.asset('assets/images/platter_hero.png',
          height: height, width: double.infinity, fit: BoxFit.cover);
    }
    return Image.network(
      url!,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Image.asset(
        'assets/images/platter_hero.png',
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
      ),
    );
  }
}

class _CircleIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color color;
  const _CircleIcon({required this.icon, this.onTap, required this.color});

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, color: AppColors.white, size: 18),
          ),
        ),
      );
}

class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _Pressable({required this.child, this.onTap});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool pressed = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: widget.onTap,
        onTapDown:
            widget.onTap == null ? null : (_) => setState(() => pressed = true),
        onTapUp: widget.onTap == null
            ? null
            : (_) => setState(() => pressed = false),
        onTapCancel:
            widget.onTap == null ? null : () => setState(() => pressed = false),
        child: AnimatedScale(
          scale: pressed ? .975 : 1,
          duration: 120.ms,
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}
