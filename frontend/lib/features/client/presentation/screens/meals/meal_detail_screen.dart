import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../shared/models/group_order_model.dart';
import '../../../../../shared/models/meal_model.dart';
import '../../../../../shared/models/order_model.dart';
import '../../../../../shared/widgets/empty_state_widget.dart';
import '../../../../../shared/widgets/premium_components.dart';
import '../../providers/client_providers.dart';
import '../../providers/profile_providers.dart';

class MealDetailScreen extends ConsumerWidget {
  final String mealId;

  const MealDetailScreen({super.key, required this.mealId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(mealByIdProvider(mealId)).when(
          loading: () => const Scaffold(
            backgroundColor: AppColors.charcoal,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.warmGold),
            ),
          ),
          error: (error, _) => Scaffold(
            backgroundColor: AppColors.charcoal,
            appBar: AppBar(),
            body: EmptyStateWidget(
              icon: Icons.cloud_off_rounded,
              title: 'Could not load meal',
              message: '$error',
              actionLabel: 'Retry',
              onAction: () => ref.invalidate(mealByIdProvider(mealId)),
            ),
          ),
          data: (meal) => _MealContent(meal: meal),
        );
  }
}

class _MealContent extends ConsumerStatefulWidget {
  final MealModel meal;

  const _MealContent({required this.meal});

  @override
  ConsumerState<_MealContent> createState() => _MealContentState();
}

class _MealContentState extends ConsumerState<_MealContent> {
  int quantity = 1;

  MealModel get meal => widget.meal;

  @override
  Widget build(BuildContext context) {
    final activeGroupOrder = ref.watch(activeGroupOrderProvider);
    final isFavorite =
        ref.watch(favoritesProvider).valueOrNull?.any((m) => m.id == meal.id) ??
            false;

    return PremiumScaffold(
      dark: true,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 390,
                pinned: true,
                stretch: true,
                backgroundColor: AppColors.charcoal,
                surfaceTintColor: Colors.transparent,
                leading: _RoundAction(
                  icon: Icons.arrow_back_rounded,
                  onTap: () => Navigator.pop(context),
                ),
                actions: [
                  _RoundAction(
                    icon: isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color:
                        isFavorite ? AppColors.terracotta : AppColors.charcoal,
                    onTap: () => _toggleFavorite(isFavorite),
                  ),
                  const SizedBox(width: 12),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  stretchModes: const [
                    StretchMode.zoomBackground,
                    StretchMode.blurBackground,
                  ],
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      meal.imageUrl == null
                          ? Image.asset(
                              'assets/images/platter_hero.png',
                              fit: BoxFit.cover,
                              alignment: Alignment.bottomCenter,
                            )
                          : Image.network(
                              meal.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Image.asset(
                                'assets/images/platter_hero.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x18151B16), Color(0xB5263128)],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Transform.translate(
                  offset: const Offset(0, -26),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 150),
                    decoration: BoxDecoration(
                      color: AppColors.charcoal,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(30),
                      ),
                      border: Border(
                        top: BorderSide(
                          color: AppColors.white.withAlpha(24),
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                meal.categoryName ?? 'Chef curated',
                                style: AppTypography.overline.copyWith(
                                  color: AppColors.oliveGreen,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.star_rounded,
                              color: AppColors.warmGold,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              meal.rating.toStringAsFixed(1),
                              style: AppTypography.labelMd.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        Text(
                          meal.name,
                          style: AppTypography.displayMedium.copyWith(
                            fontSize: 36,
                            height: 1.08,
                            color: AppColors.white,
                          ),
                        ).animate().fade().slideY(begin: .04),
                        const SizedBox(height: 12),
                        Text(
                          meal.description,
                          style: AppTypography.bodyMd.copyWith(
                            color: AppColors.white.withAlpha(150),
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: 24),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              NutritionChip(
                                value: '${meal.calories}',
                                label: 'kcal',
                                icon: Icons.local_fire_department_outlined,
                              ),
                              const SizedBox(width: 9),
                              NutritionChip(
                                value: '${(meal.calories * .055).round()}g',
                                label: 'protein',
                                icon: Icons.fitness_center_rounded,
                              ),
                              const SizedBox(width: 9),
                              NutritionChip(
                                value: '${(meal.calories * .012).round()}g',
                                label: 'fiber',
                                icon: Icons.grass_rounded,
                              ),
                              const SizedBox(width: 9),
                              NutritionChip(
                                value: '${(meal.calories * .018).round()}g',
                                label: 'sugar',
                                icon: Icons.water_drop_outlined,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        _Section(
                          title: 'Allergens',
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: (meal.allergens.isEmpty
                                    ? const ['Prepared in a shared kitchen']
                                    : meal.allergens)
                                .map(
                                  (allergen) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.terracotta.withAlpha(32),
                                      borderRadius: BorderRadius.circular(100),
                                      border: Border.all(
                                        color:
                                            AppColors.terracotta.withAlpha(70),
                                      ),
                                    ),
                                    child: Text(
                                      allergen,
                                      style: AppTypography.labelSm.copyWith(
                                        color: AppColors.warmGold,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                        const SizedBox(height: 26),
                        PremiumGlassCard(
                          dark: true,
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                color: AppColors.oliveGreen,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Delivery time',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.white.withAlpha(135),
                                      ),
                                    ),
                                    Text(
                                      'Today, 12:30 PM – 1:00 PM',
                                      style: AppTypography.labelLg.copyWith(
                                        color: AppColors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                meal.prepTime,
                                style: AppTypography.labelMd.copyWith(
                                  color: AppColors.oliveGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                20,
                15,
                20,
                MediaQuery.paddingOf(context).bottom + 14,
              ),
              decoration: BoxDecoration(
                color: AppColors.charcoal.withAlpha(250),
                border: Border(
                  top: BorderSide(color: AppColors.white.withAlpha(24)),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.cardShadow,
                    blurRadius: 26,
                    offset: Offset(0, -10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _QuantitySelector(
                    quantity: quantity,
                    onMinus:
                        quantity > 1 ? () => setState(() => quantity--) : null,
                    onPlus: () => setState(() => quantity++),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PremiumButton(
                      label: activeGroupOrder == null
                          ? 'Start Order · \$${(meal.price * quantity).toStringAsFixed(2)}'
                          : 'Submit · \$${(meal.price * quantity).toStringAsFixed(2)}',
                      onPressed: () => activeGroupOrder == null
                          ? _addToCart()
                          : _submitToGroup(activeGroupOrder),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleFavorite(bool isFavorite) async {
    try {
      await ref.read(favoritesProvider.notifier).toggleFavorite(meal);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isFavorite
                  ? '${meal.name} removed from favorites'
                  : '${meal.name} saved to favorites',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  void _addToCart() {
    ref.read(cartProvider.notifier).addItem(
          CartItem(
            mealId: meal.id,
            mealName: meal.name,
            mealImageUrl: meal.imageUrl,
            unitPrice: meal.price,
            quantity: quantity,
          ),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$quantity × ${meal.name} added to your order')),
    );
  }

  Future<void> _submitToGroup(GroupOrder groupOrder) async {
    if (groupOrder.budgetPerPerson != null &&
        meal.price * quantity > groupOrder.budgetPerPerson!) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('This selection exceeds the group budget')),
      );
      return;
    }
    try {
      await ref.read(groupOrdersRepositoryProvider).submitItems(
        groupOrder.id,
        [
          GroupOrderMealSelection(
            mealId: meal.id,
            mealName: meal.name,
            quantity: quantity,
            unitPrice: meal.price,
          ),
        ],
      );
      ref.invalidate(myGroupOrdersProvider);
      ref.read(activeGroupOrderProvider.notifier).state = null;
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const _RoundAction({
    required this.icon,
    required this.onTap,
    this.color = AppColors.white,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(8),
        child: IconButton.filled(
          onPressed: onTap,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.charcoal.withAlpha(210),
            foregroundColor: color,
          ),
          icon: Icon(icon, size: 20),
        ),
      );
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;

  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.headingSm.copyWith(color: AppColors.white),
          ),
          const SizedBox(height: 11),
          child,
        ],
      );
}

class _QuantitySelector extends StatelessWidget {
  final int quantity;
  final VoidCallback? onMinus;
  final VoidCallback onPlus;

  const _QuantitySelector({
    required this.quantity,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) => Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: AppColors.white.withAlpha(18),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.white.withAlpha(28)),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: onMinus,
              icon: const Icon(Icons.remove_rounded, size: 18),
            ),
            Text(
              '$quantity',
              style: AppTypography.labelLg.copyWith(color: AppColors.white),
            ),
            IconButton(
              onPressed: onPlus,
              icon: const Icon(Icons.add_rounded, size: 18),
            ),
          ],
        ),
      );
}
