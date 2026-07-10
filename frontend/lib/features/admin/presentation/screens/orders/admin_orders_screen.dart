import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../shared/models/order_model.dart';
import '../../../../../shared/widgets/app_button.dart';
import '../../../../../shared/widgets/common_widgets.dart';
import '../../../../../shared/widgets/empty_state_widget.dart';
import '../../../../../shared/widgets/status_badge.dart';
import '../../providers/admin_providers.dart';

class AdminOrdersScreen extends ConsumerStatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  ConsumerState<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends ConsumerState<AdminOrdersScreen> {
  Future<void> _advance(OrderModel order) async {
    const next = {
      'pending': 'confirmed',
      'confirmed': 'preparing',
      'preparing': 'out_for_delivery',
      'out_for_delivery': 'delivered',
    };
    final nextStatus = next[order.status];
    if (nextStatus == null) return;
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateOrderStatus(order.id, nextStatus);
      ref.invalidate(adminOrdersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              'Order ${order.orderNumber} advanced to ${nextStatus.replaceAll('_', ' ')}'),
          backgroundColor: AppColors.oliveGreen,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not advance: $e'),
          backgroundColor: AppColors.errorRed,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(adminOrdersProvider);
    const statuses = [
      'pending',
      'confirmed',
      'preparing',
      'out_for_delivery',
      'delivered'
    ];

    return Scaffold(
      backgroundColor: AppColors.charcoal,
      body: SafeArea(
        child: ordersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyStateWidget(
            icon: Icons.cloud_off_rounded,
            title: 'Could not load orders',
            message: '$e',
            actionLabel: 'Retry',
            onAction: () => ref.invalidate(adminOrdersProvider),
          ),
          data: (orders) => ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding,
              AppSpacing.xl,
              AppSpacing.pagePadding,
              AppSpacing.huge,
            ),
            children: [
              Text(
                'Order tracker',
                style: AppTypography.displayMedium.copyWith(
                  fontSize: 34,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Kitchen and delivery status board for operations teams.',
                style: AppTypography.bodyMd.copyWith(
                  color: AppColors.white.withAlpha(150),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: DashboardStatCard(
                      icon: Icons.receipt_long_rounded,
                      value: '${orders.length}',
                      title: 'Total orders',
                      color: AppColors.oliveGreen,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: DashboardStatCard(
                      icon: Icons.local_shipping_outlined,
                      value:
                          '${orders.where((o) => o.status == 'out_for_delivery').length}',
                      title: 'On route',
                      color: AppColors.terracotta,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sectionSpacing),
              ...statuses.map((status) {
                final laneOrders =
                    orders.where((order) => order.status == status).toList();
                if (laneOrders.isEmpty) return const SizedBox.shrink();
                return _StatusLane(
                  status: status,
                  orders: laneOrders,
                  onAdvanceOrder: (order) => _advance(order),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusLane extends StatelessWidget {
  final String status;
  final List<OrderModel> orders;
  final ValueChanged<OrderModel> onAdvanceOrder;

  const _StatusLane({
    required this.status,
    required this.orders,
    required this.onAdvanceOrder,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sectionSpacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: _label(status),
            subtitle: '${orders.length} order${orders.length == 1 ? '' : 's'}',
            trailing: StatusBadge.fromStatus(status, size: BadgeSize.small),
          ),
          const SizedBox(height: AppSpacing.md),
          ...orders.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: _AdminOrderCard(
                    order: entry.value,
                    index: entry.key,
                    onAdvance: () => onAdvanceOrder(entry.value),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  String _label(String value) {
    switch (value) {
      case 'out_for_delivery':
        return 'Out for delivery';
      default:
        return value.replaceAll('_', ' ').split(' ').map((word) {
          if (word.isEmpty) return word;
          return word[0].toUpperCase() + word.substring(1);
        }).join(' ');
    }
  }
}

class _AdminOrderCard extends StatelessWidget {
  final OrderModel order;
  final int index;
  final VoidCallback onAdvance;

  const _AdminOrderCard({
    required this.order,
    required this.index,
    required this.onAdvance,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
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
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.oliveGreen.withAlpha(35),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.oliveGreen.withAlpha(70)),
                ),
                child: const Icon(Icons.receipt_long_outlined,
                    color: AppColors.oliveGreen),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.orderNumber,
                      style: AppTypography.titleMd
                          .copyWith(color: AppColors.white),
                    ),
                    Text(
                      order.companyName ?? order.userId,
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.white.withAlpha(145),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Text('\$${order.total.toStringAsFixed(2)}',
                  style: AppTypography.titleMd
                      .copyWith(color: AppColors.warmGold)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoPill(
                  icon: Icons.inventory_2_outlined,
                  label: '${order.totalItems} items'),
              InfoPill(
                  icon: Icons.schedule_outlined,
                  label: _timeAgo(order.createdAt),
                  color: AppColors.warmGold),
              InfoPill(
                  icon: Icons.location_on_outlined,
                  label: order.deliveryTime ?? 'Today',
                  color: AppColors.terracotta),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: order.isDelivered ? 'Delivered' : 'Advance status',
            icon: order.isDelivered
                ? Icons.check_circle_outline_rounded
                : Icons.arrow_forward_rounded,
            size: AppButtonSize.small,
            onPressed: order.isDelivered ? null : onAdvance,
          ),
        ],
      ),
    )
        .animate()
        .fade(delay: Duration(milliseconds: index * 60), duration: 240.ms);
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    return '${diff.inMinutes}m ago';
  }
}
