import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../../shared/models/catering_request_model.dart';
import '../../../../../shared/models/company_model.dart';
import '../../../../../shared/models/group_order_model.dart';
import '../../../../../shared/widgets/premium_components.dart';
import '../../../../../shared/widgets/status_badge.dart';
import '../../navigation/company_navigation.dart';
import '../../providers/company_providers.dart';

class CompanyDashboardScreen extends ConsumerWidget {
  const CompanyDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstName = ref.watch(authProvider).user?.firstName ?? 'there';
    final members = ref.watch(companyMembersProvider).valueOrNull ?? const [];
    final groups =
        ref.watch(companyGroupOrdersProvider).valueOrNull ?? const [];
    final catering = ref.watch(companyCateringProvider).valueOrNull ?? const [];
    final invoices = ref.watch(companyInvoicesProvider).valueOrNull ?? const [];

    return ref.watch(companyProfileProvider).when(
          loading: () => const Scaffold(
            backgroundColor: AppColors.charcoal,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.warmGold),
            ),
          ),
          error: (error, _) => Scaffold(
            backgroundColor: AppColors.charcoal,
            body: Center(
              child: Text(
                'Could not load company: $error',
                style: AppTypography.bodyMd.copyWith(color: AppColors.white),
              ),
            ),
          ),
          data: (company) => PremiumScaffold(
            dark: true,
            body: RefreshIndicator(
              color: AppColors.terracotta,
              onRefresh: () async {
                ref.invalidate(companyProfileProvider);
                ref.invalidate(companyMembersProvider);
                ref.invalidate(companyGroupOrdersProvider);
                ref.invalidate(companyCateringProvider);
                ref.invalidate(companyInvoicesProvider);
              },
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _DashboardHeader(
                      company: company,
                      firstName: firstName,
                      onProfile: () => context.push('/company/profile'),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 120),
                    sliver: SliverList.list(
                      children: [
                        _MetricGrid(
                          monthlySpend: company.monthlySpend,
                          members: members
                              .where((member) => member.status == 'active')
                              .length,
                          mealPlans:
                              groups.where((group) => group.isOpen).length,
                          invoices: invoices
                              .where((invoice) => !invoice.isPaid)
                              .length,
                        ),
                        const SizedBox(height: 18),
                        _SpendCard(
                          spend: company.monthlySpend,
                          limit: company.monthlySpend > 0
                              ? company.monthlySpend * 1.28
                              : 12000,
                        ),
                        const SizedBox(height: 26),
                        _SectionHeader(
                          title: 'Recent group orders',
                          onTap: () => ref
                              .read(companyNavIndexProvider.notifier)
                              .state = 2,
                        ),
                        const SizedBox(height: 12),
                        _RecentGroups(groups: groups),
                        const SizedBox(height: 26),
                        _SectionHeader(
                          title: 'Catering requests',
                          onTap: () => ref
                              .read(companyNavIndexProvider.notifier)
                              .state = 3,
                        ),
                        const SizedBox(height: 12),
                        _RecentCatering(requests: catering),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
  }
}

class _DashboardHeader extends StatelessWidget {
  final CompanyModel company;
  final String firstName;
  final VoidCallback onProfile;

  const _DashboardHeader({
    required this.company,
    required this.firstName,
    required this.onProfile,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.paddingOf(context).top + 18,
          20,
          30,
        ),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF202922), AppColors.charcoal],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.white.withAlpha(16),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.white.withAlpha(26)),
                  ),
                  child: Text(
                    company.initials,
                    style: AppTypography.titleLg.copyWith(
                      color: AppColors.warmGold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        company.name,
                        style: AppTypography.titleLg.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                      Text(
                        'Company workspace',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.white.withAlpha(145),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  onPressed: onProfile,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.white.withAlpha(14),
                    foregroundColor: AppColors.white,
                  ),
                  icon: const Icon(Icons.person_outline_rounded),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              'Good morning, $firstName',
              style: AppTypography.bodySm.copyWith(
                color: AppColors.sageGreen,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Everything your team\nneeds, beautifully managed.',
              style: AppTypography.headingMd.copyWith(
                color: AppColors.white,
                fontSize: 30,
                height: 1.12,
              ),
            ),
          ],
        ),
      ).animate().fade(duration: 350.ms);
}

class _MetricGrid extends StatelessWidget {
  final double monthlySpend;
  final int members;
  final int mealPlans;
  final int invoices;

  const _MetricGrid({
    required this.monthlySpend,
    required this.members,
    required this.mealPlans,
    required this.invoices,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final width = (constraints.maxWidth - 12) / 2;
          final values = [
            (
              Icons.payments_outlined,
              '\$${monthlySpend >= 1000 ? '${(monthlySpend / 1000).toStringAsFixed(1)}k' : monthlySpend.toStringAsFixed(0)}',
              'Monthly spend',
              AppColors.terracotta
            ),
            (
              Icons.groups_2_outlined,
              '$members',
              'Active employees',
              AppColors.oliveGreen
            ),
            (
              Icons.calendar_month_outlined,
              '$mealPlans',
              'Active meal plans',
              AppColors.warmGold
            ),
            (
              Icons.receipt_long_outlined,
              '$invoices',
              'Open invoices',
              AppColors.sageGreen
            ),
          ];
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: values.indexed
                .map(
                  (entry) => SizedBox(
                    width: width,
                    child: _MetricCard(
                      icon: entry.$2.$1,
                      value: entry.$2.$2,
                      label: entry.$2.$3,
                      color: entry.$2.$4,
                    )
                        .animate()
                        .fade(delay: Duration(milliseconds: entry.$1 * 70))
                        .slideY(begin: .05),
                  ),
                )
                .toList(),
          );
        },
      );
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => PremiumGlassCard(
        dark: true,
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: AppTypography.headingMd.copyWith(
                fontSize: 25,
                color: AppColors.white,
              ),
            ),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                color: AppColors.white.withAlpha(135),
              ),
            ),
          ],
        ),
      );
}

class _SpendCard extends StatelessWidget {
  final double spend;
  final double limit;

  const _SpendCard({required this.spend, required this.limit});

  @override
  Widget build(BuildContext context) {
    final progress = limit <= 0 ? 0.0 : (spend / limit).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: AppColors.deepShadow,
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Monthly spend',
                  style: AppTypography.titleLg.copyWith(color: AppColors.white),
                ),
              ),
              Text(
                '${(progress * 100).round()}% of budget',
                style: AppTypography.labelSm.copyWith(
                  color: AppColors.sageGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 78,
            child: CustomPaint(
              painter: _SpendChartPainter(),
              size: Size.infinite,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '\$${spend.toStringAsFixed(0)}',
                style: AppTypography.headingMd.copyWith(
                  color: AppColors.white,
                ),
              ),
              Text(
                ' spent',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.white.withAlpha(135),
                ),
              ),
              const Spacer(),
              Text(
                '\$${limit.toStringAsFixed(0)} limit',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.white.withAlpha(135),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpendChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x88C96B3C), Color(0x004F6F52)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size)
      ..style = PaintingStyle.fill;
    final line = Paint()
      ..color = AppColors.terracotta
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(0, size.height * .78)
      ..cubicTo(
        size.width * .16,
        size.height * .72,
        size.width * .21,
        size.height * .42,
        size.width * .36,
        size.height * .48,
      )
      ..cubicTo(
        size.width * .51,
        size.height * .54,
        size.width * .58,
        size.height * .13,
        size.width * .72,
        size.height * .28,
      )
      ..cubicTo(
        size.width * .84,
        size.height * .38,
        size.width * .9,
        size.height * .08,
        size.width,
        size.height * .14,
      );
    final area = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..drawPath(area, fill)
      ..drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const _SectionHeader({required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTypography.headingSm.copyWith(color: AppColors.white),
            ),
          ),
          TextButton(onPressed: onTap, child: const Text('View all')),
        ],
      );
}

class _RecentGroups extends StatelessWidget {
  final List<GroupOrder> groups;

  const _RecentGroups({required this.groups});

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return const _EmptyActivity(label: 'No recent group orders');
    }
    return Column(
      children: groups
          .take(2)
          .map(
            (group) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PremiumGlassCard(
                dark: true,
                padding: const EdgeInsets.all(15),
                child: Row(
                  children: [
                    const _ActivityIcon(
                      icon: Icons.groups_2_outlined,
                      color: AppColors.oliveGreen,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.name,
                            style: AppTypography.titleMd.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                          Text(
                            '${group.participantCount} participants · ${group.deliveryTime}',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.white.withAlpha(135),
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge.fromStatus(group.status, size: BadgeSize.small),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _RecentCatering extends StatelessWidget {
  final List<CateringRequest> requests;

  const _RecentCatering({required this.requests});

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return const _EmptyActivity(label: 'No recent catering requests');
    }
    return Column(
      children: requests
          .take(2)
          .map(
            (request) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PremiumGlassCard(
                dark: true,
                padding: const EdgeInsets.all(15),
                child: Row(
                  children: [
                    const _ActivityIcon(
                      icon: Icons.room_service_outlined,
                      color: AppColors.terracotta,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            request.eventType,
                            style: AppTypography.titleMd.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                          Text(
                            '${request.numberOfGuests} guests · ${request.budgetRange}',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.white.withAlpha(135),
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge.fromStatus(
                      request.status,
                      size: BadgeSize.small,
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _ActivityIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _ActivityIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color.withAlpha(22),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: color, size: 21),
      );
}

class _EmptyActivity extends StatelessWidget {
  final String label;

  const _EmptyActivity({required this.label});

  @override
  Widget build(BuildContext context) => PremiumGlassCard(
        dark: true,
        child: Row(
          children: [
            const Icon(Icons.inbox_outlined, color: AppColors.sageGreen),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppTypography.bodyMd.copyWith(
                color: AppColors.white.withAlpha(145),
              ),
            ),
          ],
        ),
      );
}
