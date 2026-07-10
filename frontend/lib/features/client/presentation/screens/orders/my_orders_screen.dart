import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../shared/models/group_order_model.dart';
import '../../../../../shared/models/order_model.dart';
import '../../../../../shared/widgets/premium_components.dart';
import '../../providers/client_providers.dart';

class MyOrdersScreen extends ConsumerStatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  ConsumerState<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends ConsumerState<MyOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(myOrdersProvider);
    final groupOrdersAsync = ref.watch(myGroupOrdersProvider);
    final allOrders = ordersAsync.valueOrNull ?? const <OrderModel>[];
    final groupOrders = groupOrdersAsync.valueOrNull ?? const <GroupOrder>[];
    final activeOrders = allOrders.where((order) => order.isActive).toList();
    final pastOrders = allOrders.where((order) => !order.isActive).toList();
    final openGroups = groupOrders.where((order) => order.isOpen).toList();
    final monthlySpend = allOrders.fold<double>(
      0,
      (sum, order) => sum + order.total,
    );

    return PremiumScaffold(
      dark: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _OrdersHeader(),
                  const SizedBox(height: 18),
                  _OrdersSummary(
                    activeCount: activeOrders.length,
                    groupCount: openGroups.length,
                    spend: monthlySpend,
                  ).animate().fade(duration: 320.ms).slideY(begin: .04),
                  const SizedBox(height: 16),
                  _PremiumOrdersTabs(controller: _tabs),
                ],
              ),
            ),
            Expanded(
              child: ordersAsync.when(
                loading: () => const _PremiumOrdersLoading(),
                error: (error, _) => _PremiumEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load orders',
                  message: '$error',
                  actionLabel: 'Retry',
                  onAction: () {
                    ref.invalidate(myOrdersProvider);
                    ref.invalidate(myGroupOrdersProvider);
                  },
                ),
                data: (_) => RefreshIndicator(
                  color: AppColors.terracotta,
                  onRefresh: () async {
                    ref.invalidate(myOrdersProvider);
                    ref.invalidate(myGroupOrdersProvider);
                  },
                  child: TabBarView(
                    controller: _tabs,
                    children: [
                      _OrdersList(
                        orders: activeOrders,
                        groupOrders: openGroups,
                        emptyTitle: 'No active orders',
                        emptyMessage:
                            'Browse the menu when lunch calls — your kitchen updates will appear here.',
                        onGroupTap: _chooseForGroupOrder,
                      ),
                      _OrdersList(
                        orders: pastOrders,
                        groupOrders: const [],
                        emptyTitle: 'No past orders',
                        emptyMessage:
                            'Delivered lunches and invoices will settle here.',
                        onGroupTap: _chooseForGroupOrder,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _chooseForGroupOrder(GroupOrder groupOrder) {
    ref.read(activeGroupOrderProvider.notifier).state = groupOrder;
    ref.read(clientNavIndexProvider.notifier).state = 2;
  }
}

class _OrdersHeader extends StatelessWidget {
  const _OrdersHeader();

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Orders',
                  style: AppTypography.headingMd.copyWith(
                    color: AppColors.white,
                    fontSize: 30,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Track kitchen progress, delivery, and group lunches',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.white.withAlpha(165),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.white.withAlpha(18),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.white.withAlpha(28)),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: AppColors.warmGold,
            ),
          ),
        ],
      );
}

class _OrdersSummary extends StatelessWidget {
  final int activeCount;
  final int groupCount;
  final double spend;

  const _OrdersSummary({
    required this.activeCount,
    required this.groupCount,
    required this.spend,
  });

  @override
  Widget build(BuildContext context) => PremiumGlassCard(
        dark: true,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _SummaryMetric(
                value: '$activeCount',
                label: 'Active',
                icon: Icons.local_shipping_outlined,
              ),
            ),
            _DividerLine(),
            Expanded(
              child: _SummaryMetric(
                value: '$groupCount',
                label: 'Group lunch',
                icon: Icons.groups_rounded,
              ),
            ),
            _DividerLine(),
            Expanded(
              child: _SummaryMetric(
                value: '\$${spend.toStringAsFixed(0)}',
                label: 'Total spend',
                icon: Icons.account_balance_wallet_outlined,
              ),
            ),
          ],
        ),
      );
}

class _SummaryMetric extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const _SummaryMetric({
    required this.value,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Icon(icon, color: AppColors.sageGreen, size: 20),
          const SizedBox(height: 7),
          FittedBox(
            child: Text(
              value,
              style: AppTypography.headingSm.copyWith(
                color: AppColors.white,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              color: AppColors.white.withAlpha(145),
            ),
          ),
        ],
      );
}

class _DividerLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 52,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        color: AppColors.white.withAlpha(22),
      );
}

class _PremiumOrdersTabs extends StatelessWidget {
  final TabController controller;

  const _PremiumOrdersTabs({required this.controller});

  @override
  Widget build(BuildContext context) => Container(
        height: 50,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: AppColors.white.withAlpha(16),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: AppColors.white.withAlpha(24)),
        ),
        child: TabBar(
          controller: controller,
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: AppColors.softBeige,
            borderRadius: BorderRadius.circular(22),
          ),
          labelColor: AppColors.charcoal,
          unselectedLabelColor: AppColors.white.withAlpha(145),
          labelStyle: AppTypography.labelLg.copyWith(
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: AppTypography.labelLg,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Past'),
          ],
        ),
      );
}

class _OrdersList extends StatelessWidget {
  final List<OrderModel> orders;
  final List<GroupOrder> groupOrders;
  final String emptyTitle;
  final String emptyMessage;
  final ValueChanged<GroupOrder> onGroupTap;

  const _OrdersList({
    required this.orders,
    required this.groupOrders,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.onGroupTap,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty && groupOrders.isEmpty) {
      return _PremiumEmptyState(
        icon: Icons.receipt_long_outlined,
        title: emptyTitle,
        message: emptyMessage,
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 132),
      children: [
        ...groupOrders.asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _GroupOrderCard(
                  groupOrder: entry.value,
                  onTap: () => onGroupTap(entry.value),
                )
                    .animate()
                    .fade(delay: Duration(milliseconds: entry.key * 65))
                    .slideY(begin: .035),
              ),
            ),
        ...orders.asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _OrderCard(order: entry.value)
                    .animate()
                    .fade(
                      delay: Duration(
                        milliseconds: (entry.key + groupOrders.length) * 65,
                      ),
                    )
                    .slideY(begin: .035),
              ),
            ),
      ],
    );
  }
}

class _GroupOrderCard extends StatelessWidget {
  final GroupOrder groupOrder;
  final VoidCallback onTap;

  const _GroupOrderCard({
    required this.groupOrder,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => PremiumGlassCard(
        dark: true,
        onTap: onTap,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _IconTile(
                  icon: Icons.groups_rounded,
                  color: AppColors.warmGold,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        groupOrder.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleMd.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${groupOrder.participantCount} guests • ${groupOrder.deadlineCountdown}',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.white.withAlpha(145),
                        ),
                      ),
                    ],
                  ),
                ),
                const _PremiumStatusPill(
                  label: 'Group',
                  color: AppColors.sageGreen,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: LinearProgressIndicator(
                minHeight: 7,
                value: groupOrder.participantProgress.clamp(0, 1),
                color: AppColors.warmGold,
                backgroundColor: AppColors.white.withAlpha(26),
              ),
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: Text(
                    groupOrder.joinCode ?? 'PLAT1234',
                    style: AppTypography.headingSm.copyWith(
                      color: AppColors.white,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.terracotta,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.restaurant_menu_rounded, size: 17),
                  label: Text('Choose', style: AppTypography.labelSm),
                ),
              ],
            ),
          ],
        ),
      );
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;

  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) => PremiumGlassCard(
        dark: true,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _IconTile(
                  icon: _statusIcon(order.status),
                  color: _statusColor(order.status),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.orderNumber,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleMd.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${_formatDate(order.createdAt)} • ${order.totalItems} items',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.white.withAlpha(145),
                        ),
                      ),
                    ],
                  ),
                ),
                _PremiumStatusPill(
                  label: _statusLabel(order.status),
                  color: _statusColor(order.status),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _MiniTimeline(status: order.status),
            const SizedBox(height: 18),
            ...order.items.take(3).map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        _TinyFoodThumb(url: item.mealImageUrl),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${item.quantity} × ${item.mealName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.white.withAlpha(180),
                            ),
                          ),
                        ),
                        Text(
                          '\$${item.subtotal.toStringAsFixed(2)}',
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.warmGold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            if (order.items.length > 3)
              Text(
                '+${order.items.length - 3} more items',
                style: AppTypography.caption.copyWith(
                  color: AppColors.white.withAlpha(130),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                _PaymentPill(paymentMethod: order.paymentMethod),
                const Spacer(),
                Text(
                  '\$${order.total.toStringAsFixed(2)}',
                  style: AppTypography.headingSm.copyWith(
                    color: AppColors.white,
                  ),
                ),
              ],
            ),
            if (order.isActive) ...[
              const SizedBox(height: 16),
              PremiumButton(
                label: 'Track order',
                icon: Icons.local_shipping_outlined,
                onPressed: () =>
                    context.push('/client/orders/${order.id}/track'),
              ),
            ],
          ],
        ),
      );

  IconData _statusIcon(String status) {
    switch (status) {
      case 'pending':
        return Icons.schedule_rounded;
      case 'confirmed':
        return Icons.check_circle_outline_rounded;
      case 'preparing':
        return Icons.soup_kitchen_outlined;
      case 'out_for_delivery':
        return Icons.local_shipping_outlined;
      case 'delivered':
        return Icons.check_circle_rounded;
      case 'cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pending':
        return AppColors.warmGold;
      case 'confirmed':
      case 'preparing':
        return AppColors.sageGreen;
      case 'out_for_delivery':
        return AppColors.terracotta;
      case 'delivered':
        return AppColors.successGreen;
      case 'cancelled':
        return AppColors.errorRed;
      default:
        return AppColors.sageGreen;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'out_for_delivery':
        return 'On the way';
      default:
        return status
            .split('_')
            .map((part) => part.isEmpty
                ? part
                : '${part[0].toUpperCase()}${part.substring(1)}')
            .join(' ');
    }
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class _IconTile extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _IconTile({
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: color.withAlpha(35),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withAlpha(70)),
        ),
        child: Icon(icon, color: color),
      );
}

class _PremiumStatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _PremiumStatusPill({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: color.withAlpha(35),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: color.withAlpha(72)),
        ),
        child: Text(
          label,
          style: AppTypography.labelSm.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

class _PaymentPill extends StatelessWidget {
  final String paymentMethod;

  const _PaymentPill({required this.paymentMethod});

  @override
  Widget build(BuildContext context) {
    final invoice = paymentMethod == 'invoice';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(16),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColors.white.withAlpha(24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            invoice ? Icons.description_outlined : Icons.credit_card_rounded,
            color: AppColors.warmGold,
            size: 15,
          ),
          const SizedBox(width: 6),
          Text(
            invoice ? 'Company invoice' : 'Card',
            style: AppTypography.labelSm.copyWith(
              color: AppColors.white.withAlpha(165),
            ),
          ),
        ],
      ),
    );
  }
}

class _TinyFoodThumb extends StatelessWidget {
  final String? url;

  const _TinyFoodThumb({this.url});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 34,
          height: 34,
          child: url == null || url!.isEmpty
              ? Image.asset('assets/images/platter_hero.png', fit: BoxFit.cover)
              : Image.network(
                  url!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/images/platter_hero.png',
                    fit: BoxFit.cover,
                  ),
                ),
        ),
      );
}

class _MiniTimeline extends StatelessWidget {
  final String status;

  const _MiniTimeline({required this.status});

  static const _steps = [
    'pending',
    'confirmed',
    'preparing',
    'out_for_delivery',
    'delivered',
  ];

  @override
  Widget build(BuildContext context) {
    final currentIndex =
        _steps.indexOf(status).clamp(0, _steps.length - 1).toInt();
    return Row(
      children: List.generate(_steps.length, (index) {
        final completed = index <= currentIndex;
        final isLast = index == _steps.length - 1;
        return Expanded(
          child: Row(
            children: [
              AnimatedContainer(
                duration: Duration(milliseconds: 240 + index * 55),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: completed
                      ? AppColors.sageGreen.withAlpha(70)
                      : AppColors.white.withAlpha(12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: completed
                        ? AppColors.sageGreen
                        : AppColors.white.withAlpha(24),
                  ),
                ),
                child: Icon(
                  completed ? Icons.check_rounded : Icons.circle_outlined,
                  size: 13,
                  color: completed
                      ? AppColors.white
                      : AppColors.white.withAlpha(95),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 240 + index * 55),
                    height: 3,
                    color: index < currentIndex
                        ? AppColors.sageGreen
                        : AppColors.white.withAlpha(24),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _PremiumOrdersLoading extends StatelessWidget {
  const _PremiumOrdersLoading();

  @override
  Widget build(BuildContext context) => ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 132),
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (_, __) => PremiumGlassCard(
          dark: true,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.white.withAlpha(18),
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 14,
                      width: 170,
                      decoration: BoxDecoration(
                        color: AppColors.white.withAlpha(26),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 10,
                      width: 230,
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
        )
            .animate(onPlay: (controller) => controller.repeat())
            .shimmer(duration: 1200.ms, color: AppColors.white.withAlpha(25)),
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
  Widget build(BuildContext context) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 132),
        children: [
          PremiumGlassCard(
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
                    icon: Icons.refresh_rounded,
                    onPressed: onAction,
                  ),
                ],
              ],
            ),
          ),
        ],
      );
}
