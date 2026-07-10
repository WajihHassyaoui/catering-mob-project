import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../shared/models/group_order_model.dart';
import '../../../../../shared/models/meal_model.dart';
import '../../../../../shared/models/order_model.dart';
import '../../../../../shared/widgets/premium_components.dart';
import '../../providers/client_providers.dart';
import 'cart_sheet.dart';

enum MenuType { normal, prep }

final _menuTypeProvider =
    StateProvider.autoDispose<MenuType>((ref) => MenuType.normal);

final _selectedCategoryProvider =
    StateProvider.autoDispose<String?>((ref) => null);
final _searchQueryProvider = StateProvider.autoDispose<String>((ref) => '');
final _selectedTagsProvider =
    StateProvider.autoDispose<List<String>>((ref) => []);

/// Meals fetched from the backend for the current search + category filter.
final _mealsListProvider = FutureProvider.autoDispose<List<MealModel>>((ref) {
  final search = ref.watch(_searchQueryProvider);
  final categoryId = ref.watch(_selectedCategoryProvider);
  return ref.watch(mealsRepositoryProvider).list(
        search: search,
        categoryId: categoryId,
      );
});

class MealsListScreen extends ConsumerWidget {
  const MealsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuType = ref.watch(_menuTypeProvider);
    final selectedCat = ref.watch(_selectedCategoryProvider);
    final selectedTags = ref.watch(_selectedTagsProvider);
    final activeGroupOrder = ref.watch(activeGroupOrderProvider);
    final mealsAsync = ref.watch(_mealsListProvider);
    final packagesAsync = ref.watch(mealPrepPackagesProvider);
    final categories =
        ref.watch(mealCategoriesProvider).valueOrNull ?? const [];

    List<MealModel> applyTags(List<MealModel> meals) {
      if (selectedTags.isEmpty) return meals;
      final selected = selectedTags.map(_normalizeTag).toSet();
      return meals.where((meal) {
        final mealTags = meal.dietaryTags.map(_normalizeTag);
        return mealTags.any(selected.contains);
      }).toList();
    }

    String subtitleFor(String? catId) {
      if (menuType == MenuType.prep) return 'Healthy subscriptions';
      if (catId == null) return 'All categories';
      for (final category in categories) {
        if (category.id == catId) return category.name;
      }
      return 'Selected category';
    }

    final loadedMeals = mealsAsync.valueOrNull;
    final previewMeals =
        loadedMeals == null ? const [] : applyTags(loadedMeals);
    final previewMeal = previewMeals.isEmpty ? null : previewMeals.first;
    final sectionCount = loadedMeals == null ? null : previewMeals.length;

    return PremiumScaffold(
      dark: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (activeGroupOrder != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: _GroupOrderSelectionBanner(
                  groupOrder: activeGroupOrder,
                  onCancel: () {
                    ref.read(activeGroupOrderProvider.notifier).state = null;
                  },
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.terracotta,
                onRefresh: () async {
                  ref.invalidate(_mealsListProvider);
                  ref.invalidate(mealPrepPackagesProvider);
                  ref.invalidate(mealCategoriesProvider);
                },
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _MenuHeader(),
                            const SizedBox(height: 20),
                            _MenuHero(meal: previewMeal)
                                .animate()
                                .fade(duration: 320.ms)
                                .slideY(begin: .04),
                            const SizedBox(height: 18),
                            const _MenuTypeSelector(),
                            if (menuType == MenuType.normal) ...[
                              const SizedBox(height: 18),
                              _SearchBar(ref: ref),
                              const SizedBox(height: 16),
                              _CategoryChips(ref: ref),
                              const SizedBox(height: 12),
                              _DietaryFilters(ref: ref),
                            ],
                            const SizedBox(height: 22),
                            _PremiumSectionTitle(
                              title: menuType == MenuType.prep
                                  ? 'Meal Prep Packages'
                                  : sectionCount == null
                                      ? 'Curating menu'
                                      : '$sectionCount meals available',
                              subtitle: subtitleFor(selectedCat),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (menuType == MenuType.prep)
                      ...packagesAsync.when(
                        loading: () => const [_PremiumLoadingSliver()],
                        error: (error, _) => [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _PremiumEmptyState(
                              icon: Icons.cloud_off_rounded,
                              title: 'Could not load packages',
                              message: '$error',
                              actionLabel: 'Retry',
                              onAction: () =>
                                  ref.invalidate(mealPrepPackagesProvider),
                            ),
                          ),
                        ],
                        data: (packages) {
                          if (packages.isEmpty) {
                            return const [
                              SliverFillRemaining(
                                hasScrollBody: false,
                                child: _PremiumEmptyState(
                                  icon: Icons.restaurant_rounded,
                                  title: 'No packages available',
                                  message:
                                      'Check back later for chef-built meal prep plans.',
                                ),
                              ),
                            ];
                          }
                          return [
                            _PackagesGrid(
                              packages: packages,
                              onSelect: (package) {
                                ref.read(cartProvider.notifier).addItem(
                                      CartItem(
                                        mealId: package.id,
                                        mealName: '${package.name} (Meal Prep)',
                                        mealImageUrl: package.imageUrl,
                                        unitPrice: package.price,
                                      ),
                                    );
                                ScaffoldMessenger.of(context).clearSnackBars();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${package.name} added to cart',
                                    ),
                                    backgroundColor: AppColors.oliveGreen,
                                    duration: const Duration(seconds: 1),
                                  ),
                                );
                              },
                            ),
                          ];
                        },
                      )
                    else
                      ...mealsAsync.when(
                        loading: () => const [_PremiumLoadingSliver()],
                        error: (error, _) => [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _PremiumEmptyState(
                              icon: Icons.cloud_off_rounded,
                              title: 'Could not load menu',
                              message: '$error',
                              actionLabel: 'Retry',
                              onAction: () =>
                                  ref.invalidate(_mealsListProvider),
                            ),
                          ),
                        ],
                        data: (allMeals) {
                          final meals = applyTags(allMeals);
                          if (meals.isEmpty) {
                            return [
                              SliverFillRemaining(
                                hasScrollBody: false,
                                child: _PremiumEmptyState(
                                  icon: Icons.no_food_outlined,
                                  title: 'No meals found',
                                  message:
                                      'Try another category or remove a dietary filter.',
                                  actionLabel: 'Clear filters',
                                  onAction: () {
                                    ref
                                        .read(
                                          _selectedCategoryProvider.notifier,
                                        )
                                        .state = null;
                                    ref
                                        .read(_searchQueryProvider.notifier)
                                        .state = '';
                                    ref
                                        .read(_selectedTagsProvider.notifier)
                                        .state = [];
                                  },
                                ),
                              ),
                            ];
                          }
                          return [
                            _MealsGrid(
                              meals: meals,
                              activeGroupOrder: activeGroupOrder,
                              onTap: (meal) =>
                                  context.push('/client/meals/${meal.id}'),
                              onAdd: (meal) => _onAdd(
                                context,
                                ref,
                                meal,
                                activeGroupOrder,
                              ),
                            ),
                          ];
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onAdd(
    BuildContext context,
    WidgetRef ref,
    MealModel meal,
    GroupOrder? activeGroupOrder,
  ) async {
    if (activeGroupOrder != null) {
      try {
        await ref.read(groupOrdersRepositoryProvider).submitItems(
          activeGroupOrder.id,
          [
            GroupOrderMealSelection(
              mealId: meal.id,
              mealName: meal.name,
              quantity: 1,
              unitPrice: meal.price,
            ),
          ],
        );
        ref.invalidate(myGroupOrdersProvider);
        ref.read(activeGroupOrderProvider.notifier).state = null;
        ref.read(clientNavIndexProvider.notifier).state = 1;
        if (context.mounted) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Meal "${meal.name}" submitted to group order.'),
              backgroundColor: AppColors.oliveGreen,
              duration: const Duration(seconds: 1),
            ),
          );
        }
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not submit: $error'),
              backgroundColor: AppColors.errorRed,
              duration: const Duration(seconds: 1),
            ),
          );
        }
      }
    } else {
      ref.read(cartProvider.notifier).addItem(
            CartItem(
              mealId: meal.id,
              mealName: meal.name,
              mealImageUrl: meal.imageUrl,
              unitPrice: meal.price,
            ),
          );
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${meal.name} added to your order'),
          backgroundColor: AppColors.oliveGreen,
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }
}

class _MenuHeader extends StatelessWidget {
  const _MenuHeader();

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Curated menu',
                  style: AppTypography.headingMd.copyWith(
                    color: AppColors.white,
                    fontSize: 28,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Office-ready meals, prep plans, and team lunches',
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
          const CartIconButton(
            backgroundColor: Color(0x2EFFFFFF),
            iconColor: AppColors.white,
            flat: true,
          ),
        ],
      );
}

class _MenuHero extends StatelessWidget {
  final MealModel? meal;

  const _MenuHero({this.meal});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
          height: 210,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _MealImage(
                imageUrl: meal?.imageUrl,
                alignment: Alignment.center,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x22182019),
                      Color(0x66182019),
                      Color(0xE6182019),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                top: 16,
                child: Row(
                  children: [
                    _HeroMetric(
                      icon: Icons.local_fire_department_rounded,
                      label: '${meal?.calories ?? 520} kcal',
                    ),
                    const SizedBox(width: 8),
                    _HeroMetric(
                      icon: Icons.schedule_rounded,
                      label: meal?.prepTime ?? '30-40 min',
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today from the kitchen',
                      style: AppTypography.labelMd.copyWith(
                        color: AppColors.warmGold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      meal?.name ?? 'Chef-curated corporate lunch',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.headingSm.copyWith(
                        color: AppColors.white,
                        fontSize: 25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      meal?.description ??
                          'Balanced bowls, premium mains, and catering-ready favorites.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.white.withAlpha(195),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _HeroMetric extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroMetric({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.charcoal.withAlpha(175),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: AppColors.white.withAlpha(38)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.warmGold),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.labelSm.copyWith(color: AppColors.white),
            ),
          ],
        ),
      );
}

class _SearchBar extends StatelessWidget {
  final WidgetRef ref;

  const _SearchBar({required this.ref});

  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).copyWith(
          textSelectionTheme: TextSelectionThemeData(
            cursorColor: AppColors.charcoal,
            selectionColor: AppColors.warmGold.withAlpha(75),
            selectionHandleColor: AppColors.charcoal,
          ),
        ),
        child: PremiumGlassCard(
          color: AppColors.creamBackground,
          padding: EdgeInsets.zero,
          radius: 20,
          child: TextField(
            onChanged: (value) =>
                ref.read(_searchQueryProvider.notifier).state = value,
            style: AppTypography.bodyMd.copyWith(
              color: AppColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
            cursorColor: AppColors.charcoal,
            decoration: InputDecoration(
              hintText: 'Search bowls, salmon, vegan, coffee...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.oliveGreen,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 17,
              ),
              hintStyle: AppTypography.bodyMd.copyWith(
                color: AppColors.mutedText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      );
}

class _CategoryChips extends StatelessWidget {
  final WidgetRef ref;

  const _CategoryChips({required this.ref});

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(_selectedCategoryProvider);
    final loaded = ref.watch(mealCategoriesProvider).valueOrNull ?? const [];
    final categories = <MealCategory?>[null, ...loaded];

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final category = categories[index];
          final isSelected =
              category == null ? selected == null : selected == category.id;
          return PremiumCategoryChip(
            label: category == null ? 'All' : category.name,
            selected: isSelected,
            onTap: () => ref.read(_selectedCategoryProvider.notifier).state =
                category?.id,
          );
        },
      ),
    );
  }
}

class _DietaryFilters extends StatelessWidget {
  final WidgetRef ref;

  const _DietaryFilters({required this.ref});

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(_selectedTagsProvider);
    const tags = [
      'Vegetarian',
      'Vegan',
      'Gluten-Free',
      'High Protein',
      'Halal',
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tags.map((tag) {
        final isSelected = selected.contains(tag);
        return GestureDetector(
          onTap: () {
            final next = List<String>.from(selected);
            isSelected ? next.remove(tag) : next.add(tag);
            ref.read(_selectedTagsProvider.notifier).state = next;
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.terracotta.withAlpha(42)
                  : AppColors.white.withAlpha(16),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color: isSelected
                    ? AppColors.terracotta.withAlpha(130)
                    : AppColors.white.withAlpha(24),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSelected) ...[
                  const Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: AppColors.warmGold,
                  ),
                  const SizedBox(width: 5),
                ],
                Text(
                  tag,
                  style: AppTypography.labelSm.copyWith(
                    color: isSelected
                        ? AppColors.white
                        : AppColors.white.withAlpha(150),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _GroupOrderSelectionBanner extends StatelessWidget {
  final GroupOrder groupOrder;
  final VoidCallback onCancel;

  const _GroupOrderSelectionBanner({
    required this.groupOrder,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) => PremiumGlassCard(
        dark: true,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.oliveGreen.withAlpha(70),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.groups_rounded,
                color: AppColors.sageGreen,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Selecting meal for group order',
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.white.withAlpha(145),
                    ),
                  ),
                  Text(
                    groupOrder.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleSm.copyWith(
                      color: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onCancel,
              child: Text(
                'Cancel',
                style: AppTypography.labelSm.copyWith(
                  color: AppColors.warmGold,
                ),
              ),
            ),
          ],
        ),
      );
}

class _MenuTypeSelector extends ConsumerWidget {
  const _MenuTypeSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = ref.watch(_menuTypeProvider);
    return Container(
      height: 50,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(16),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppColors.white.withAlpha(24)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SelectorButton(
              label: 'Single Meals',
              isSelected: type == MenuType.normal,
              onTap: () =>
                  ref.read(_menuTypeProvider.notifier).state = MenuType.normal,
            ),
          ),
          Expanded(
            child: _SelectorButton(
              label: 'Meal Prep Plans',
              isSelected: type == MenuType.prep,
              onTap: () =>
                  ref.read(_menuTypeProvider.notifier).state = MenuType.prep,
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectorButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SelectorButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.softBeige : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.warmGold.withAlpha(42),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: AppTypography.labelMd.copyWith(
              color: isSelected
                  ? AppColors.charcoal
                  : AppColors.white.withAlpha(150),
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      );
}

class _PremiumSectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _PremiumSectionTitle({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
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
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.white.withAlpha(140),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.sageGreen.withAlpha(35),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: AppColors.sageGreen.withAlpha(60)),
            ),
            child: Text(
              'Premium',
              style: AppTypography.labelSm.copyWith(
                color: AppColors.sageGreen,
              ),
            ),
          ),
        ],
      );
}

class _MealsGrid extends StatelessWidget {
  final List<MealModel> meals;
  final GroupOrder? activeGroupOrder;
  final ValueChanged<MealModel> onTap;
  final ValueChanged<MealModel> onAdd;

  const _MealsGrid({
    required this.meals,
    required this.activeGroupOrder,
    required this.onTap,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final sections = _groupMealsByCategory(meals);
    final picks = _chefPicks(meals);

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 132),
      sliver: SliverList.list(
        children: [
          _MenuBoardStats(
            meals: meals,
            sectionCount: sections.length,
            groupMode: activeGroupOrder != null,
          ).animate().fade(duration: 260.ms).slideY(begin: .03),
          if (picks.length > 1) ...[
            const SizedBox(height: 20),
            _ChefPicksCarousel(
              meals: picks,
              ctaLabel: activeGroupOrder == null ? 'Add' : 'Submit',
              onTap: onTap,
              onAdd: onAdd,
            ).animate().fade(delay: 70.ms).slideY(begin: .03),
          ],
          const SizedBox(height: 22),
          ...sections.entries.expand((entry) {
            final sectionIndex = sections.keys.toList().indexOf(entry.key);
            return [
              _CategoryMealSection(
                title: entry.key,
                meals: entry.value,
                ctaLabel: activeGroupOrder == null ? 'Add meal' : 'Submit meal',
                onTap: onTap,
                onAdd: onAdd,
              )
                  .animate()
                  .fade(delay: Duration(milliseconds: 90 + sectionIndex * 50))
                  .slideY(begin: .025),
              const SizedBox(height: 22),
            ];
          }),
        ],
      ),
    );
  }
}

class _MenuBoardStats extends StatelessWidget {
  final List<MealModel> meals;
  final int sectionCount;
  final bool groupMode;

  const _MenuBoardStats({
    required this.meals,
    required this.sectionCount,
    required this.groupMode,
  });

  @override
  Widget build(BuildContext context) {
    final avgPrep =
        (meals.fold<int>(0, (sum, meal) => sum + meal.preparationTimeMinutes) /
                meals.length)
            .round();
    final avgPrice =
        meals.fold<double>(0, (sum, meal) => sum + meal.price) / meals.length;
    final bestRating = meals
        .map((meal) => meal.rating)
        .fold<double>(0, (best, rating) => rating > best ? rating : best);

    return PremiumGlassCard(
      dark: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.terracotta.withAlpha(38),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: AppColors.terracotta.withAlpha(70)),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.warmGold,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      groupMode ? 'Build the group tray' : 'Menu board',
                      style: AppTypography.titleMd.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      groupMode
                          ? 'Pick one polished dish for the active group lunch.'
                          : 'Scan chef picks first, then browse by section.',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.white.withAlpha(145),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _BoardMetric(
                  value: '$sectionCount',
                  label: 'sections',
                  icon: Icons.segment_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BoardMetric(
                  value: '${avgPrep}m',
                  label: 'avg prep',
                  icon: Icons.schedule_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BoardMetric(
                  value: '\$${avgPrice.toStringAsFixed(0)}',
                  label: 'avg price',
                  icon: Icons.payments_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BoardMetric(
                  value:
                      bestRating == 0 ? 'New' : bestRating.toStringAsFixed(1),
                  label: 'top rate',
                  icon: Icons.star_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BoardMetric extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const _BoardMetric({
    required this.value,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.white.withAlpha(14),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.white.withAlpha(22)),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.sageGreen, size: 16),
            const SizedBox(height: 5),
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

class _ChefPicksCarousel extends StatelessWidget {
  final List<MealModel> meals;
  final String ctaLabel;
  final ValueChanged<MealModel> onTap;
  final ValueChanged<MealModel> onAdd;

  const _ChefPicksCarousel({
    required this.meals,
    required this.ctaLabel,
    required this.onTap,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _MenuShelfTitle(
            title: 'Chef picks',
            subtitle: 'Best candidates for office lunch today',
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 178,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: meals.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) => _ChefPickCard(
                meal: meals[index],
                ctaLabel: ctaLabel,
                onTap: () => onTap(meals[index]),
                onAdd: () => onAdd(meals[index]),
              ),
            ),
          ),
        ],
      );
}

class _ChefPickCard extends StatelessWidget {
  final MealModel meal;
  final String ctaLabel;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  const _ChefPickCard({
    required this.meal,
    required this.ctaLabel,
    required this.onTap,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            width: 252,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _MealImage(imageUrl: meal.imageUrl),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x22182019),
                        Color(0x66182019),
                        Color(0xE8182019),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: _ImagePill(
                    icon: Icons.star_rounded,
                    label: meal.rating == 0
                        ? 'Chef pick'
                        : meal.rating.toStringAsFixed(1),
                  ),
                ),
                Positioned(
                  right: 12,
                  top: 12,
                  child: _ImagePill(
                    icon: Icons.payments_outlined,
                    label: meal.formattedPrice,
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 12,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              meal.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.titleMd.copyWith(
                                color: AppColors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${meal.calories} kcal • ${meal.prepTime}',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.white.withAlpha(165),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: onAdd,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.terracotta,
                          foregroundColor: AppColors.white,
                          minimumSize: const Size(64, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(ctaLabel, style: AppTypography.labelSm),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _CategoryMealSection extends StatelessWidget {
  final String title;
  final List<MealModel> meals;
  final String ctaLabel;
  final ValueChanged<MealModel> onTap;
  final ValueChanged<MealModel> onAdd;

  const _CategoryMealSection({
    required this.title,
    required this.meals,
    required this.ctaLabel,
    required this.onTap,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MenuShelfTitle(
            title: title,
            subtitle:
                '${meals.length} ${meals.length == 1 ? 'dish' : 'dishes'} • ${_sectionTone(meals)}',
          ),
          const SizedBox(height: 12),
          ...meals.asMap().entries.map(
                (entry) => Padding(
                  padding: EdgeInsets.only(
                    bottom: entry.key == meals.length - 1 ? 0 : 12,
                  ),
                  child: _CompactMenuMealCard(
                    meal: entry.value,
                    ctaLabel: ctaLabel,
                    onTap: () => onTap(entry.value),
                    onAdd: () => onAdd(entry.value),
                  ),
                ),
              ),
        ],
      );
}

class _MenuShelfTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _MenuShelfTitle({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 8,
            height: 34,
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
                    fontSize: 21,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.white.withAlpha(130),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
}

class _PackagesGrid extends StatelessWidget {
  final List<MealPrepPackage> packages;
  final ValueChanged<MealPrepPackage> onSelect;

  const _PackagesGrid({
    required this.packages,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.crossAxisExtent >= 720 ? 2 : 1;
          return SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 132),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                mainAxisExtent: 374,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => _PremiumMealPrepPackageCard(
                  package: packages[index],
                  onSelect: () => onSelect(packages[index]),
                )
                    .animate()
                    .fade(delay: Duration(milliseconds: index * 55))
                    .slideY(begin: .035),
                childCount: packages.length,
              ),
            ),
          );
        },
      );
}

class _CompactMenuMealCard extends StatelessWidget {
  final MealModel meal;
  final String ctaLabel;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  const _CompactMenuMealCard({
    required this.meal,
    required this.ctaLabel,
    required this.onTap,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 152,
        child: PremiumGlassCard(
          dark: true,
          padding: EdgeInsets.zero,
          onTap: onTap,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(24),
                ),
                child: SizedBox(
                  width: 112,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _MealImage(
                        imageUrl: meal.imageUrl,
                        alignment: Alignment.center,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xB0182019)],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: _ImagePill(
                          icon: Icons.payments_outlined,
                          label: meal.formattedPrice,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AppColors.warmGold,
                            size: 17,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            meal.rating == 0
                                ? 'New'
                                : meal.rating.toStringAsFixed(1),
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                          const Spacer(),
                          _MiniInfoPill(
                            icon: Icons.schedule_rounded,
                            label: meal.prepTime,
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(
                        meal.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleMd.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        meal.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.white.withAlpha(150),
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _SmallFoodTag('${meal.calories} kcal'),
                                ...(meal.dietaryTags.isEmpty
                                        ? ['Balanced']
                                        : meal.dietaryTags.take(1))
                                    .map(_SmallFoodTag.new),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 42,
                            height: 42,
                            child: IconButton.filled(
                              onPressed: onAdd,
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.terracotta,
                                foregroundColor: AppColors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              tooltip: ctaLabel,
                              icon: const Icon(Icons.add_rounded, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _MiniInfoPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MiniInfoPill({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.white.withAlpha(16),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: AppColors.white.withAlpha(24)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.sageGreen, size: 13),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                color: AppColors.white.withAlpha(150),
                fontSize: 10,
              ),
            ),
          ],
        ),
      );
}

class _PremiumMealPrepPackageCard extends StatelessWidget {
  final MealPrepPackage package;
  final VoidCallback onSelect;

  const _PremiumMealPrepPackageCard({
    required this.package,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) => PremiumGlassCard(
        dark: true,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              child: SizedBox(
                height: 150,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _MealImage(imageUrl: package.imageUrl),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xB0182019)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: _ImagePill(
                        icon: Icons.repeat_rounded,
                        label: package.duration,
                      ),
                    ),
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Text(
                        '\$${package.price.toStringAsFixed(2)}',
                        style: AppTypography.headingSm.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      package.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMd.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      package.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.white.withAlpha(150),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _SmallFoodTag('${package.mealsPerDay} meals/day'),
                        if (package.dietaryOptions.isNotEmpty)
                          ...package.dietaryOptions.take(2).map(
                                _SmallFoodTag.new,
                              ),
                      ],
                    ),
                    const Spacer(),
                    PremiumButton(
                      label: 'Subscribe',
                      icon: Icons.shopping_basket_rounded,
                      onPressed: onSelect,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

class _ImagePill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ImagePill({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.charcoal.withAlpha(180),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: AppColors.white.withAlpha(38)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.warmGold, size: 14),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.labelSm.copyWith(color: AppColors.white),
            ),
          ],
        ),
      );
}

class _SmallFoodTag extends StatelessWidget {
  final String label;

  const _SmallFoodTag(this.label);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.sageGreen.withAlpha(35),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: AppColors.sageGreen.withAlpha(55)),
        ),
        child: Text(
          label,
          style: AppTypography.labelSm.copyWith(
            color: AppColors.sageGreen,
            fontSize: 11,
          ),
        ),
      );
}

class _MealImage extends StatelessWidget {
  final String? imageUrl;
  final Alignment alignment;

  const _MealImage({
    this.imageUrl,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return Image.asset(
        'assets/images/platter_hero.png',
        fit: BoxFit.cover,
        alignment: alignment,
      );
    }

    return Image.network(
      imageUrl!,
      fit: BoxFit.cover,
      alignment: alignment,
      errorBuilder: (_, __, ___) => Image.asset(
        'assets/images/platter_hero.png',
        fit: BoxFit.cover,
        alignment: alignment,
      ),
    );
  }
}

class _PremiumLoadingSliver extends StatelessWidget {
  const _PremiumLoadingSliver();

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 132),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: PremiumGlassCard(
                dark: true,
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: AppColors.white.withAlpha(18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 14,
                            width: 160,
                            decoration: BoxDecoration(
                              color: AppColors.white.withAlpha(26),
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            height: 10,
                            width: 220,
                            decoration: BoxDecoration(
                              color: AppColors.white.withAlpha(18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ).animate(onPlay: (controller) => controller.repeat()).shimmer(
                  duration: 1200.ms, color: AppColors.white.withAlpha(25)),
            ),
            childCount: 3,
          ),
        ),
      );
}

class _PremiumEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _PremiumEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 132),
        child: Center(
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
                  style: AppTypography.headingSm.copyWith(
                    color: AppColors.white,
                  ),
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
                    onPressed: onAction,
                    icon: Icons.refresh_rounded,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
}

String _normalizeTag(String tag) =>
    tag.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

Map<String, List<MealModel>> _groupMealsByCategory(List<MealModel> meals) {
  final grouped = <String, List<MealModel>>{};
  for (final meal in meals) {
    final label = _categoryLabel(meal);
    grouped.putIfAbsent(label, () => []).add(meal);
  }

  final entries = grouped.entries.toList()
    ..sort((a, b) {
      final featuredCompare = b.value
          .where((meal) => meal.isFeatured)
          .length
          .compareTo(a.value.where((meal) => meal.isFeatured).length);
      if (featuredCompare != 0) return featuredCompare;
      return a.key.compareTo(b.key);
    });

  return Map.fromEntries(entries);
}

List<MealModel> _chefPicks(List<MealModel> meals) {
  final picks = [...meals]..sort((a, b) {
      if (a.isFeatured != b.isFeatured) return a.isFeatured ? -1 : 1;
      final ratingCompare = b.rating.compareTo(a.rating);
      if (ratingCompare != 0) return ratingCompare;
      return a.preparationTimeMinutes.compareTo(b.preparationTimeMinutes);
    });
  return picks.take(5).toList();
}

String _categoryLabel(MealModel meal) {
  final name = meal.categoryName?.trim();
  if (name != null && name.isNotEmpty) return name;

  final raw = meal.categoryId.trim();
  if (raw.isEmpty) return 'Chef Specials';
  return raw
      .replaceAll(RegExp(r'[-_]'), ' ')
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

String _sectionTone(List<MealModel> meals) {
  final hasHealthy = meals.any(
    (meal) =>
        meal.calories <= 550 ||
        meal.dietaryTags.any((tag) => _normalizeTag(tag).contains('healthy')),
  );
  final hasFast = meals.any((meal) => meal.preparationTimeMinutes <= 25);
  final hasPremium = meals.any((meal) => meal.rating >= 4.7 || meal.isFeatured);

  if (hasPremium) return 'chef recommended';
  if (hasFast) return 'quick service';
  if (hasHealthy) return 'balanced picks';
  return 'team friendly';
}
