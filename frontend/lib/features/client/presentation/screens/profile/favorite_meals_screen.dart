import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../shared/models/order_model.dart';
import '../../../../../shared/widgets/meal_card.dart';
import '../../../../../shared/widgets/premium_components.dart';
import '../../providers/client_providers.dart';
import '../../providers/profile_providers.dart';
import '../meals/cart_sheet.dart';

class FavoriteMealsScreen extends ConsumerWidget {
  const FavoriteMealsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesAsync = ref.watch(favoritesProvider);

    return PremiumScaffold(
      dark: true,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: PremiumPageHeader(
                title: 'Favorite Meals',
                subtitle: 'Fast reorder shortcuts for the dishes you love',
                icon: Icons.favorite_rounded,
                onBack: () => context.pop(),
              ),
            ),
            Expanded(
              child: favoritesAsync.when(
                loading: () =>
                    const PremiumLoadingPanel(message: 'Loading favorites...'),
                error: (e, _) => PremiumEmptyPanel(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load favorites',
                  message: '$e',
                  actionLabel: 'Retry',
                  onAction: () => ref.invalidate(favoritesProvider),
                ),
                data: (favoriteMeals) => favoriteMeals.isEmpty
                    ? const PremiumEmptyPanel(
                        icon: Icons.favorite_outline_rounded,
                        title: 'No favorite meals yet',
                        message: 'Tap the heart on a meal to keep it close.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pagePadding,
                            vertical: AppSpacing.xl),
                        itemCount: favoriteMeals.length,
                        itemBuilder: (context, i) {
                          final meal = favoriteMeals[i];
                          return Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.lg),
                            child: MealCard(
                              meal: meal,
                              isFavorite: true,
                              onTap: () =>
                                  context.push('/client/meals/${meal.id}'),
                              onToggleFavorite: () {
                                ref
                                    .read(favoritesProvider.notifier)
                                    .toggleFavorite(meal);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        '${meal.name} removed from favorites'),
                                    duration: const Duration(seconds: 1),
                                  ),
                                );
                              },
                              onAddToCart: () {
                                ref.read(cartProvider.notifier).addItem(
                                      CartItem(
                                        mealId: meal.id,
                                        mealName: meal.name,
                                        mealImageUrl: meal.imageUrl,
                                        unitPrice: meal.price,
                                      ),
                                    );
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(
                                  content: Text('${meal.name} added to cart!'),
                                  backgroundColor: AppColors.oliveGreen,
                                  duration: const Duration(seconds: 1),
                                  action: SnackBarAction(
                                    label: 'VIEW CART',
                                    textColor: Colors.white,
                                    onPressed: () =>
                                        showCartSheet(context, ref),
                                  ),
                                ));
                              },
                            ).animate().fade(
                                delay: Duration(milliseconds: i * 50),
                                duration: 250.ms),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
