import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../../shared/models/meal_model.dart';
import '../../../../../shared/models/order_model.dart';
import '../../../../../shared/widgets/premium_components.dart';
import '../../providers/client_providers.dart';

class ClientHomeScreen extends ConsumerStatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  ConsumerState<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends ConsumerState<ClientHomeScreen> {
  String selectedCategory = 'All';

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final meals = ref.watch(featuredMealsProvider).valueOrNull ?? const [];
    final groupOrders =
        (ref.watch(myGroupOrdersProvider).valueOrNull ?? const [])
            .where((order) => order.isOpen)
            .toList();
    final unread = (ref.watch(notificationsProvider).valueOrNull ?? const [])
        .where((notification) => !notification.isRead)
        .length;
    final spotlight = meals.isEmpty ? null : meals.first;
    final group = groupOrders.isEmpty ? null : groupOrders.first;

    return PremiumScaffold(
      dark: true,
      body: RefreshIndicator(
        color: AppColors.terracotta,
        onRefresh: () async {
          ref.invalidate(featuredMealsProvider);
          ref.invalidate(myGroupOrdersProvider);
          ref.invalidate(notificationsProvider);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: _Header(
                    firstName: user?.firstName ?? 'Alex',
                    initials: user?.initials ?? 'A',
                    unread: unread,
                    onProfile: () =>
                        ref.read(clientNavIndexProvider.notifier).state = 4,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
              sliver: SliverList.list(
                children: [
                  _GroupBudgetRow(
                    code: group?.joinCode ?? 'PLAT1234',
                    budget: group?.budgetPerPerson ?? 18,
                    participantCount: group?.participantCount ?? 5,
                    onTap: () =>
                        ref.read(clientNavIndexProvider.notifier).state = 1,
                  ).animate().fade(duration: 350.ms).slideY(begin: .05),
                  const SizedBox(height: 26),
                  _SectionTitle(
                    title: 'Today Special',
                    action: 'See all',
                    onTap: () =>
                        ref.read(clientNavIndexProvider.notifier).state = 2,
                  ),
                  const SizedBox(height: 12),
                  _SpecialCard(
                    meal: spotlight,
                    onTap: spotlight == null
                        ? null
                        : () => context.push('/client/meals/${spotlight.id}'),
                  ).animate().fade(delay: 80.ms).slideY(begin: .04),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: const [
                        'All',
                        'Popular',
                        'Healthy',
                        'Veg',
                        'Vegan'
                      ].length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, index) {
                        final category = const [
                          'All',
                          'Popular',
                          'Healthy',
                          'Veg',
                          'Vegan'
                        ][index];
                        return PremiumCategoryChip(
                          label: category,
                          selected: category == selectedCategory,
                          onTap: () =>
                              setState(() => selectedCategory = category),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  _SectionTitle(
                    title: 'Made for your team',
                    action: 'Menu',
                    onTap: () =>
                        ref.read(clientNavIndexProvider.notifier).state = 2,
                  ),
                  const SizedBox(height: 12),
                  if (meals.isEmpty)
                    const _EmptyMenu()
                  else
                    SizedBox(
                      height: 276,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: meals.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 14),
                        itemBuilder: (_, index) => PremiumFoodCard(
                          meal: meals[index],
                          onTap: () =>
                              context.push('/client/meals/${meals[index].id}'),
                          onAdd: () => _addMeal(meals[index]),
                        )
                            .animate()
                            .fade(delay: Duration(milliseconds: index * 70))
                            .slideX(begin: .05),
                      ),
                    ),
                  const SizedBox(height: 20),
                  const _DeliveryStrip(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addMeal(MealModel meal) {
    ref.read(cartProvider.notifier).addItem(
          CartItem(
            mealId: meal.id,
            mealName: meal.name,
            mealImageUrl: meal.imageUrl,
            unitPrice: meal.price,
          ),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${meal.name} added to your order')),
    );
  }
}

class _Header extends StatelessWidget {
  final String firstName;
  final String initials;
  final int unread;
  final VoidCallback onProfile;

  const _Header({
    required this.firstName,
    required this.initials,
    required this.unread,
    required this.onProfile,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Good morning, $firstName',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.white.withAlpha(165),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Fuel your team',
                  style: AppTypography.headingMd.copyWith(
                    color: AppColors.white,
                    fontSize: 25,
                  ),
                ),
              ],
            ),
          ),
          _HeaderAction(
            icon: Icons.notifications_none_rounded,
            badge: unread,
            onTap: () {},
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onProfile,
            child: Container(
              width: 43,
              height: 43,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.terracotta,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.warmGold.withAlpha(100)),
              ),
              child: Text(
                initials,
                style: AppTypography.labelLg.copyWith(color: AppColors.white),
              ),
            ),
          ),
        ],
      );
}

class _HeaderAction extends StatelessWidget {
  final IconData icon;
  final int badge;
  final VoidCallback onTap;

  const _HeaderAction({
    required this.icon,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          IconButton.filled(
            onPressed: onTap,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.white.withAlpha(16),
              foregroundColor: AppColors.white,
            ),
            icon: Icon(icon),
          ),
          if (badge > 0)
            Positioned(
              right: 5,
              top: 5,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.terracotta,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      );
}

class _GroupBudgetRow extends StatelessWidget {
  final String code;
  final double budget;
  final int participantCount;
  final VoidCallback onTap;

  const _GroupBudgetRow({
    required this.code,
    required this.budget,
    required this.participantCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 148,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 7,
              child: PremiumGlassCard(
                dark: true,
                onTap: onTap,
                padding: const EdgeInsets.all(17),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'GROUP LUNCH',
                          style: AppTypography.overline.copyWith(
                            color: AppColors.sageGreen,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.arrow_outward_rounded,
                          color: AppColors.sageGreen,
                          size: 17,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      code,
                      style: AppTypography.headingMd.copyWith(
                        color: AppColors.white,
                        letterSpacing: 1,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        ...List.generate(
                          participantCount.clamp(1, 4),
                          (index) => Align(
                            widthFactor: .75,
                            child: CircleAvatar(
                              radius: 13,
                              backgroundColor: [
                                AppColors.terracotta,
                                AppColors.sageGreen,
                                AppColors.warmGold,
                                AppColors.softBeige
                              ][index],
                              child: Text(
                                '${index + 1}',
                                style: AppTypography.labelSm.copyWith(
                                  color: AppColors.charcoal,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Join your team',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.white.withAlpha(155),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: PremiumGlassCard(
                dark: true,
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: AppColors.warmGold,
                      size: 22,
                    ),
                    const SizedBox(height: 7),
                    FittedBox(
                      child: Text(
                        '\$${budget.toStringAsFixed(0)}',
                        style: AppTypography.headingMd.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                    ),
                    Text(
                      'per person',
                      textAlign: TextAlign.center,
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.white.withAlpha(150),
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

class _SectionTitle extends StatelessWidget {
  final String title;
  final String action;
  final VoidCallback onTap;

  const _SectionTitle({
    required this.title,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTypography.headingSm.copyWith(color: AppColors.white),
            ),
          ),
          TextButton(
            onPressed: onTap,
            child: Text(
              action,
              style: AppTypography.labelMd.copyWith(color: AppColors.warmGold),
            ),
          ),
        ],
      );
}

class _SpecialCard extends StatelessWidget {
  final MealModel? meal;
  final VoidCallback? onTap;

  const _SpecialCard({this.meal, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: SizedBox(
            height: 205,
            child: Stack(
              fit: StackFit.expand,
              children: [
                meal?.imageUrl == null
                    ? Image.asset(
                        'assets/images/platter_hero.png',
                        fit: BoxFit.cover,
                        alignment: Alignment.bottomCenter,
                      )
                    : Image.network(
                        meal!.imageUrl!,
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
                      colors: [Colors.transparent, Color(0xD61A211B)],
                    ),
                  ),
                ),
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.charcoal.withAlpha(175),
                          borderRadius: BorderRadius.circular(100),
                          border:
                              Border.all(color: AppColors.white.withAlpha(38)),
                        ),
                        child: Text(
                          '◷  ${meal?.prepTime ?? '30–40 min'}',
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        meal?.name ?? 'Herb Roasted Salmon',
                        style: AppTypography.headingSm.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                      Text(
                        meal?.description ??
                            'Pearl couscous · market vegetables',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.white.withAlpha(190),
                        ),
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

class _EmptyMenu extends StatelessWidget {
  const _EmptyMenu();

  @override
  Widget build(BuildContext context) => PremiumGlassCard(
        dark: true,
        child: Row(
          children: [
            const Icon(Icons.restaurant_menu_rounded,
                color: AppColors.sageGreen),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'The chef’s menu is being prepared.',
                style: AppTypography.bodyMd.copyWith(
                  color: AppColors.white.withAlpha(180),
                ),
              ),
            ),
          ],
        ),
      );
}

class _DeliveryStrip extends StatelessWidget {
  const _DeliveryStrip();

  @override
  Widget build(BuildContext context) => PremiumGlassCard(
        dark: true,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.oliveGreen.withAlpha(85),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.local_shipping_outlined,
                color: AppColors.sageGreen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Next delivery',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.white.withAlpha(140),
                    ),
                  ),
                  Text(
                    '12:30 PM – 1:00 PM',
                    style: AppTypography.labelLg.copyWith(
                      color: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'In progress',
              style: AppTypography.labelSm.copyWith(color: AppColors.sageGreen),
            ),
          ],
        ),
      );
}
