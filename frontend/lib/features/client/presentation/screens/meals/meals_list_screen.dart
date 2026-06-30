import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/client_providers.dart';
import '../../../../../shared/models/group_order_model.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../shared/models/meal_model.dart';
import '../../../../../shared/models/order_model.dart';
import '../../../../../shared/widgets/common_widgets.dart';
import '../../../../../shared/widgets/empty_state_widget.dart';
import '../../../../../shared/widgets/meal_card.dart';
import '../../../../../shared/widgets/app_button.dart';
import 'cart_sheet.dart';

enum MenuType { normal, prep }
final _menuTypeProvider = StateProvider.autoDispose<MenuType>((ref) => MenuType.normal);

final _selectedCategoryProvider = StateProvider.autoDispose<String?>((ref) => null);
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
    final categories = ref.watch(mealCategoriesProvider).valueOrNull ?? const [];

    String subtitleFor(String? catId) {
      if (catId == null) return 'All categories';
      for (final c in categories) {
        if (c.id == catId) return c.name;
      }
      return 'Category';
    }

    List<MealModel> applyTags(List<MealModel> meals) => selectedTags.isEmpty
        ? meals
        : meals
            .where((m) => selectedTags.any((t) => m.dietaryTags.contains(t)))
            .toList();

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Column(
          children: [
            if (activeGroupOrder != null)
              _GroupOrderSelectionBanner(
                groupOrder: activeGroupOrder,
                onCancel: () {
                  ref.read(activeGroupOrderProvider.notifier).state = null;
                },
              ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pagePadding,
                        AppSpacing.xl,
                        AppSpacing.pagePadding,
                        AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text('Curated menu',
                                    style: AppTypography.displayMedium
                                        .copyWith(fontSize: 34)),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              const Padding(
                                padding: EdgeInsets.only(top: 4),
                                child: CartIconButton(),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Office-friendly meals with clear nutrition, prep times, and dietary flags.',
                            style: AppTypography.bodyMd
                                .copyWith(color: AppColors.mutedText),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          const _MenuTypeSelector(),
                          const SizedBox(height: AppSpacing.xl),
                          if (menuType == MenuType.normal) ...[
                            _SearchBar(ref: ref),
                            const SizedBox(height: AppSpacing.lg),
                            _CategoryChips(ref: ref),
                            const SizedBox(height: AppSpacing.md),
                            _DietaryFilters(ref: ref),
                            const SizedBox(height: AppSpacing.sectionSpacing),
                          ],
                          SectionHeader(
                            title: menuType == MenuType.prep
                                ? 'Meal Prep Packages'
                                : mealsAsync.maybeWhen(
                                    data: (m) =>
                                        '${applyTags(m).length} meals available',
                                    orElse: () => 'Loading menu…',
                                  ),
                            subtitle: menuType == MenuType.prep
                                ? 'Healthy subscriptions'
                                : subtitleFor(selectedCat),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (menuType == MenuType.prep)
                    ...packagesAsync.when(
                      loading: () => [
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(top: AppSpacing.huge),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        ),
                      ],
                      error: (e, _) => [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: EmptyStateWidget(
                            icon: Icons.cloud_off_rounded,
                            title: 'Could not load packages',
                            message: '$e',
                            actionLabel: 'Retry',
                            onAction: () => ref.invalidate(mealPrepPackagesProvider),
                          ),
                        ),
                      ],
                      data: (packages) {
                        if (packages.isEmpty) {
                          return [
                            const SliverFillRemaining(
                              hasScrollBody: false,
                              child: EmptyStateWidget(
                                icon: Icons.restaurant_rounded,
                                title: 'No packages available',
                                message: 'Check back later for meal prep plans.',
                              ),
                            ),
                          ];
                        }
                        return [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.pagePadding,
                              0,
                              AppSpacing.pagePadding,
                              AppSpacing.huge,
                            ),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (_, i) => Padding(
                                  padding: EdgeInsets.only(
                                    bottom: i == packages.length - 1 ? 0 : AppSpacing.lg,
                                  ),
                                  child: _MealPrepPackageCard(
                                    package: packages[i],
                                    onSelect: () {
                                      ref.read(cartProvider.notifier).addItem(CartItem(
                                            mealId: packages[i].id,
                                            mealName: '${packages[i].name} (Meal Prep)',
                                            mealImageUrl: packages[i].imageUrl,
                                            unitPrice: packages[i].price,
                                          ));
                                      ScaffoldMessenger.of(context).clearSnackBars();
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                        content: Text('${packages[i].name} added to cart!'),
                                        backgroundColor: AppColors.oliveGreen,
                                        duration: const Duration(seconds: 1),
                                      ));
                                    },
                                  ),
                                ).animate().fade(
                                      delay: Duration(milliseconds: i * 55),
                                      duration: 250.ms,
                                    ),
                                childCount: packages.length,
                              ),
                            ),
                          ),
                        ];
                      },
                    )
                  else
                    ...mealsAsync.when(
                      loading: () => [
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(top: AppSpacing.huge),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        ),
                      ],
                      error: (e, _) => [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: EmptyStateWidget(
                            icon: Icons.cloud_off_rounded,
                            title: 'Could not load menu',
                            message: '$e',
                            actionLabel: 'Retry',
                            onAction: () => ref.invalidate(_mealsListProvider),
                          ),
                        ),
                      ],
                      data: (allMeals) {
                        final meals = applyTags(allMeals);
                        if (meals.isEmpty) {
                          return [
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: EmptyStateWidget(
                                icon: Icons.no_food_outlined,
                                title: 'No meals found',
                                message:
                                    'Try another category or remove a dietary filter.',
                                actionLabel: 'Clear filters',
                                onAction: () {
                                  ref
                                      .read(_selectedCategoryProvider.notifier)
                                      .state = null;
                                  ref.read(_searchQueryProvider.notifier).state =
                                      '';
                                  ref.read(_selectedTagsProvider.notifier).state =
                                      [];
                                },
                              ),
                            ),
                          ];
                        }
                        return [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.pagePadding,
                              0,
                              AppSpacing.pagePadding,
                              AppSpacing.huge,
                            ),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (_, i) => Padding(
                                  padding: EdgeInsets.only(
                                    bottom:
                                        i == meals.length - 1 ? 0 : AppSpacing.lg,
                                  ),
                                  child: MealCard(
                                    meal: meals[i],
                                    onTap: () => context
                                        .push('/client/meals/${meals[i].id}'),
                                    onAddToCart: () => _onAdd(
                                        context, ref, meals[i], activeGroupOrder),
                                  ),
                                ).animate().fade(
                                      delay: Duration(milliseconds: i * 55),
                                      duration: 250.ms,
                                    ),
                                childCount: meals.length,
                              ),
                            ),
                          ),
                        ];
                      },
                    ),
                ],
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
        ref.read(clientNavIndexProvider.notifier).state = 2;
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                'Meal "${meal.name}" submitted to "${activeGroupOrder.name}".'),
            backgroundColor: AppColors.oliveGreen,
            duration: const Duration(seconds: 1),
          ));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Could not submit: $e'),
            backgroundColor: AppColors.errorRed,
            duration: const Duration(seconds: 1),
          ));
        }
      }
    } else {
      ref.read(cartProvider.notifier).addItem(CartItem(
            mealId: meal.id,
            mealName: meal.name,
            mealImageUrl: meal.imageUrl,
            unitPrice: meal.price,
          ));
    }
  }
}

class _SearchBar extends StatelessWidget {
  final WidgetRef ref;

  const _SearchBar({required this.ref});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.warmIvory,
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(color: AppColors.white.withAlpha(180)),
        boxShadow: const [
          BoxShadow(
            color: AppColors.ambientShadow,
            blurRadius: 20,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: TextField(
        onChanged: (v) => ref.read(_searchQueryProvider.notifier).state = v,
        style: AppTypography.bodyMd,
        cursorColor: AppColors.oliveGreen,
        decoration: InputDecoration(
          hintText: 'Search bowls, salmon, vegan, coffee...',
          prefixIcon:
              const Icon(Icons.search_rounded, color: AppColors.oliveGreen),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: AppSpacing.lg),
          hintStyle: AppTypography.bodyMd.copyWith(color: AppColors.mutedText),
        ),
      ),
    );
  }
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
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, i) {
          final cat = categories[i];
          final isSelected =
              cat == null ? selected == null : selected == cat.id;
          return GestureDetector(
            onTap: () =>
                ref.read(_selectedCategoryProvider.notifier).state = cat?.id,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.oliveGreen : AppColors.warmIvory,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color:
                      isSelected ? AppColors.oliveGreen : AppColors.softBorder,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.oliveGreen.withAlpha(38),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                cat == null ? 'All' : cat.name,
                style: AppTypography.labelMd.copyWith(
                  color: isSelected ? AppColors.white : AppColors.charcoal,
                ),
              ),
            ),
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
      'Halal'
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tags.map((tag) {
        final isSelected = selected.contains(tag);
        return GestureDetector(
          onTap: () {
            final current = List<String>.from(selected);
            if (isSelected) {
              current.remove(tag);
            } else {
              current.add(tag);
            }
            ref.read(_selectedTagsProvider.notifier).state = current;
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color:
                  isSelected ? AppColors.terracottaLight : AppColors.warmIvory,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color: isSelected
                    ? AppColors.terracotta.withAlpha(80)
                    : AppColors.softBorder,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSelected) ...[
                  const Icon(Icons.check_rounded,
                      size: 14, color: AppColors.terracotta),
                  const SizedBox(width: 5),
                ],
                Text(
                  tag,
                  style: AppTypography.labelSm.copyWith(
                    color:
                        isSelected ? AppColors.terracotta : AppColors.mutedText,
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
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pagePadding, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.oliveLight,
        border: Border(
          bottom: BorderSide(color: AppColors.softBorder),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.oliveGreen.withAlpha(22),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.restaurant_menu_rounded,
              color: AppColors.oliveGreen,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Selecting meal for group order',
                  style: AppTypography.labelSm
                      .copyWith(color: AppColors.mutedText),
                ),
                Text(
                  groupOrder.name,
                  style: AppTypography.titleSm
                      .copyWith(color: AppColors.oliveGreen),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onCancel,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Cancel',
              style: AppTypography.labelSm.copyWith(color: AppColors.terracotta),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTypeSelector extends ConsumerWidget {
  const _MenuTypeSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = ref.watch(_menuTypeProvider);
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.softBorder.withAlpha(150),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SelectorButton(
              label: 'Single Meals',
              isSelected: type == MenuType.normal,
              onTap: () => ref.read(_menuTypeProvider.notifier).state = MenuType.normal,
            ),
          ),
          Expanded(
            child: _SelectorButton(
              label: 'Meal Prep Plans',
              isSelected: type == MenuType.prep,
              onTap: () => ref.read(_menuTypeProvider.notifier).state = MenuType.prep,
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
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.oliveGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.oliveGreen.withAlpha(60),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: AppTypography.labelMd.copyWith(
            color: isSelected ? AppColors.white : AppColors.charcoal,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _MealPrepPackageCard extends StatelessWidget {
  final MealPrepPackage package;
  final VoidCallback onSelect;

  const _MealPrepPackageCard({
    required this.package,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.white.withAlpha(180)),
        boxShadow: const [
          BoxShadow(
            color: AppColors.ambientShadow,
            blurRadius: 22,
            offset: Offset(0, 12),
          ),
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card - 6),
              child: SizedBox(
                height: 154,
                width: double.infinity,
                child: package.imageUrl != null
                    ? Image.network(
                        package.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholderImage(),
                      )
                    : _placeholderImage(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.cardPadding,
              0,
              AppSpacing.cardPadding,
              AppSpacing.cardPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        package.name,
                        style: AppTypography.displayMedium.copyWith(fontSize: 20),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '\$${package.price.toStringAsFixed(2)}',
                      style: AppTypography.labelLg.copyWith(color: AppColors.terracotta),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  package.description,
                  style: AppTypography.bodyMd.copyWith(color: AppColors.mutedText),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    _infoTag(Icons.repeat_rounded, package.duration),
                    const SizedBox(width: AppSpacing.sm),
                    _infoTag(Icons.restaurant_rounded, '${package.mealsPerDay} meals/day'),
                  ],
                ),
                if (package.dietaryOptions.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: package.dietaryOptions.map(_dietaryTag).toList(),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'Subscribe',
                  icon: Icons.shopping_basket_rounded,
                  onPressed: onSelect,
                  size: AppButtonSize.small,
                  fullWidth: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholderImage() {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.foodImageGradient,
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.restaurant_menu_rounded,
        size: 48,
        color: AppColors.white,
      ),
    );
  }

  Widget _infoTag(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.softBorder.withAlpha(100),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.mutedText),
          const SizedBox(width: 4),
          Text(
            text,
            style: AppTypography.labelSm.copyWith(color: AppColors.mutedText),
          ),
        ],
      ),
    );
  }

  Widget _dietaryTag(String tag) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.oliveGreen.withAlpha(20),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        tag,
        style: AppTypography.caption.copyWith(
          color: AppColors.oliveGreen,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
