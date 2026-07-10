import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/premium_auth_components.dart';
import '../providers/auth_provider.dart';

class PendingApprovalScreen extends ConsumerWidget {
  const PendingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PremiumAuthScaffold(
      dark: true,
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.warmGold.withAlpha(25),
                shape: BoxShape.circle,
                border: Border.all(
                    color: AppColors.warmGold.withAlpha(100), width: 3),
              ),
              child: const Icon(Icons.schedule_rounded,
                  size: 48, color: AppColors.warmGold),
            )
                .animate()
                .scale(duration: 600.ms, curve: Curves.elasticOut)
                .fade(duration: 400.ms),
            const SizedBox(height: AppSpacing.xxxl),
            Text(
              'Application Submitted!',
              style: AppTypography.headingLg.copyWith(
                color: AppColors.white,
              ),
              textAlign: TextAlign.center,
            ).animate().fade(delay: 300.ms, duration: 400.ms),
            const SizedBox(height: AppSpacing.md),
            Text(
              "Your company account is pending review by our team. We'll notify you by email once it's approved.",
              style: AppTypography.bodyLg.copyWith(
                color: AppColors.white.withAlpha(155),
              ),
              textAlign: TextAlign.center,
            ).animate().fade(delay: 450.ms, duration: 400.ms),
            const SizedBox(height: AppSpacing.xxxl),
            const _TimelineStep(
              icon: Icons.check_circle_rounded,
              label: 'Application Submitted',
              description: 'Your company details have been received.',
              isCompleted: true,
              index: 0,
            ),
            const SizedBox(height: AppSpacing.lg),
            const _TimelineStep(
              icon: Icons.manage_search_rounded,
              label: 'Under Review',
              description: 'Our team will verify your company information.',
              isCompleted: false,
              isActive: true,
              index: 1,
            ),
            const SizedBox(height: AppSpacing.lg),
            const _TimelineStep(
              icon: Icons.verified_rounded,
              label: 'Approved & Ready',
              description:
                  "You'll receive an email and can start using Platter.",
              isCompleted: false,
              index: 2,
            ),
            const SizedBox(height: AppSpacing.huge),
            AppButton(
              label: 'Back to Home',
              onPressed: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
              variant: AppButtonVariant.outline,
            ).animate().fade(delay: 900.ms, duration: 400.ms),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Approval typically takes 1–2 business days.',
              style: AppTypography.caption.copyWith(
                color: AppColors.white.withAlpha(120),
              ),
              textAlign: TextAlign.center,
            ).animate().fade(delay: 1000.ms, duration: 400.ms),
          ],
        ),
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final bool isCompleted;
  final bool isActive;
  final int index;

  const _TimelineStep({
    required this.icon,
    required this.label,
    required this.description,
    required this.isCompleted,
    this.isActive = false,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isCompleted
                ? AppColors.sageGreen
                : isActive
                    ? AppColors.warmGold.withAlpha(22)
                    : AppColors.white.withAlpha(12),
            shape: BoxShape.circle,
            border: Border.all(
              color: isCompleted
                  ? AppColors.sageGreen
                  : isActive
                      ? AppColors.warmGold
                      : AppColors.white.withAlpha(28),
              width: 2,
            ),
          ),
          child: Icon(
            icon,
            size: 22,
            color: isCompleted
                ? AppColors.white
                : isActive
                    ? AppColors.warmGold
                    : AppColors.white.withAlpha(120),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTypography.titleSm.copyWith(
                  color: isCompleted || isActive
                      ? AppColors.white
                      : AppColors.white.withAlpha(120),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.white.withAlpha(145),
                ),
              ),
            ],
          ),
        ),
      ],
    ).animate().fade(
        delay: Duration(milliseconds: 500 + index * 150), duration: 400.ms);
  }
}
