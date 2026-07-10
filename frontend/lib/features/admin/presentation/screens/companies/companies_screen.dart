import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../shared/models/company_model.dart';
import '../../../../../shared/widgets/app_button.dart';
import '../../../../../shared/widgets/common_widgets.dart';
import '../../../../../shared/widgets/empty_state_widget.dart';
import '../../../../../shared/widgets/status_badge.dart';
import '../../providers/admin_providers.dart';

class CompaniesScreen extends ConsumerWidget {
  const CompaniesScreen({super.key});

  Future<void> _transition(
    WidgetRef ref,
    BuildContext context,
    Future<void> Function() action,
    String successMsg,
  ) async {
    try {
      await action();
      ref.invalidate(adminCompaniesProvider);
      ref.invalidate(adminDashboardProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(successMsg), backgroundColor: AppColors.oliveGreen));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Action failed: $e'),
            backgroundColor: AppColors.errorRed));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companiesAsync = ref.watch(adminCompaniesProvider);
    final repo = ref.read(adminRepositoryProvider);

    return Scaffold(
      backgroundColor: AppColors.charcoal,
      body: SafeArea(
        child: companiesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyStateWidget(
            icon: Icons.cloud_off_rounded,
            title: 'Could not load companies',
            message: '$e',
            actionLabel: 'Retry',
            onAction: () => ref.invalidate(adminCompaniesProvider),
          ),
          data: (companies) {
            final pending = companies.where((c) => c.isPending).length;
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pagePadding,
                AppSpacing.xl,
                AppSpacing.pagePadding,
                AppSpacing.huge,
              ),
              children: [
                Text(
                  'Companies',
                  style: AppTypography.displayMedium.copyWith(
                    fontSize: 34,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '$pending pending approvals across ${companies.length} company accounts.',
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.white.withAlpha(150),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                _SearchPanel(),
                const SizedBox(height: AppSpacing.sectionSpacing),
                ...companies.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                        child: _CompanyCard(
                          company: entry.value,
                          index: entry.key,
                          onApprove: () => _transition(
                              ref,
                              context,
                              () => repo.approveCompany(entry.value.id),
                              'Company approved.'),
                          onReject: () => _transition(
                              ref,
                              context,
                              () => repo.rejectCompany(entry.value.id,
                                  reason: 'Application rejected'),
                              'Company rejected.'),
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SearchPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(18),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.white.withAlpha(28)),
        boxShadow: const [
          BoxShadow(
            color: AppColors.ambientShadow,
            blurRadius: 20,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.oliveGreen.withAlpha(35),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.oliveGreen.withAlpha(70)),
            ),
            child:
                const Icon(Icons.search_rounded, color: AppColors.oliveGreen),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text('Search company name, industry, or status',
                style: AppTypography.bodyMd.copyWith(
                  color: AppColors.white.withAlpha(145),
                )),
          ),
        ],
      ),
    );
  }
}

class _CompanyCard extends StatelessWidget {
  final CompanyModel company;
  final int index;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _CompanyCard({
    required this.company,
    required this.index,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(18),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
            color: company.isPending
                ? AppColors.warmGold.withAlpha(70)
                : AppColors.white.withAlpha(28)),
        boxShadow: const [
          BoxShadow(
            color: AppColors.ambientShadow,
            blurRadius: 22,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: company.isPending
                      ? AppColors.warmGradient
                      : AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                    child: Text(company.initials,
                        style: AppTypography.titleMd
                            .copyWith(color: AppColors.white))),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      company.name,
                      style: AppTypography.titleMd
                          .copyWith(color: AppColors.white),
                    ),
                    Text('${company.industry} - ${company.size}',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.white.withAlpha(145),
                        )),
                  ],
                ),
              ),
              StatusBadge.fromStatus(company.status, size: BadgeSize.small),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              InfoPill(
                  icon: Icons.people_outline_rounded,
                  label: '${company.memberCount} members'),
              const SizedBox(width: AppSpacing.sm),
              InfoPill(
                icon: Icons.payments_outlined,
                label:
                    '\$${(company.monthlySpend / 1000).toStringAsFixed(1)}k/mo',
                color: AppColors.terracotta,
              ),
            ],
          ),
          if (company.isPending) ...[
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Reject',
                    variant: AppButtonVariant.ghost,
                    size: AppButtonSize.small,
                    onPressed: onReject,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppButton(
                    label: 'Approve',
                    size: AppButtonSize.small,
                    onPressed: onApprove,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    )
        .animate()
        .fade(delay: Duration(milliseconds: index * 80), duration: 260.ms);
  }
}
