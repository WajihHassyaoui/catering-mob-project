import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../shared/widgets/premium_components.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  static const _features = [
    (Icons.eco_outlined, 'Quality Ingredients'),
    (Icons.local_shipping_outlined, 'On-time Delivery'),
    (Icons.favorite_border_rounded, 'Healthy & Balanced'),
  ];

  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      dark: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/platter_hero.png',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, .5, 1],
                colors: [
                  Color(0x00111712),
                  Color(0x33202722),
                  Color(0xE6182019),
                ],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 700;
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 46,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: AppColors.warmGold.withAlpha(35),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.warmGold.withAlpha(100),
                                ),
                              ),
                              child: const Icon(
                                Icons.spa_outlined,
                                color: AppColors.warmGold,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Platter',
                                    style: AppTypography.headingMd.copyWith(
                                      color: AppColors.white,
                                      height: 1,
                                    ),
                                  ),
                                  Text(
                                    'C A T E R I N G',
                                    style: AppTypography.overline.copyWith(
                                      color: AppColors.warmGold,
                                      fontSize: 9,
                                      letterSpacing: 2.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () => context.go('/login'),
                              child: Text(
                                'Sign in',
                                style: AppTypography.labelLg.copyWith(
                                  color: AppColors.white,
                                ),
                              ),
                            ),
                          ],
                        ).animate().fade(duration: 450.ms),
                        SizedBox(height: compact ? 190 : 285),
                        Text(
                          'Fresh meals\nfor teams',
                          style: AppTypography.displayBold.copyWith(
                            color: AppColors.white,
                            fontSize: compact ? 42 : 48,
                            height: .98,
                          ),
                        )
                            .animate()
                            .fade(delay: 180.ms, duration: 500.ms)
                            .slideY(begin: .08, end: 0),
                        const SizedBox(height: 14),
                        Text(
                          'Corporate catering that delivers thoughtful food, on time, every time.',
                          style: AppTypography.bodyLg.copyWith(
                            color: AppColors.white.withAlpha(205),
                            height: 1.45,
                          ),
                        ).animate().fade(delay: 280.ms),
                        const SizedBox(height: 22),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _features.indexed.map((entry) {
                              final (index, feature) = entry;
                              return Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: _FeatureChip(
                                  icon: feature.$1,
                                  label: feature.$2,
                                )
                                    .animate()
                                    .fade(
                                      delay: Duration(
                                          milliseconds: 320 + index * 80),
                                    )
                                    .slideX(begin: .08),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 28),
                        PremiumButton(
                          label: 'Start Order',
                          icon: Icons.arrow_forward_rounded,
                          onPressed: () => context.go('/login'),
                        )
                            .animate()
                            .fade(delay: 480.ms)
                            .slideY(begin: .08, end: 0),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.white.withAlpha(24),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: AppColors.white.withAlpha(45)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: AppColors.sageGreen),
            const SizedBox(width: 7),
            Text(
              label,
              style: AppTypography.labelSm.copyWith(color: AppColors.white),
            ),
          ],
        ),
      );
}
