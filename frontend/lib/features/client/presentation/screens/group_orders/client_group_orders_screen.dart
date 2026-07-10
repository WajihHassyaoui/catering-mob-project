import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../shared/models/group_order_model.dart';
import '../../../../../shared/widgets/app_button.dart';
import '../../../../../shared/widgets/app_text_field.dart';
import '../../../../../shared/widgets/common_widgets.dart';
import '../../../../../shared/widgets/empty_state_widget.dart';
import '../../../../../shared/widgets/status_badge.dart';
import '../../providers/client_providers.dart';

class ClientGroupOrdersScreen extends ConsumerStatefulWidget {
  const ClientGroupOrdersScreen({super.key});

  @override
  ConsumerState<ClientGroupOrdersScreen> createState() =>
      _ClientGroupOrdersScreenState();
}

class _ClientGroupOrdersScreenState
    extends ConsumerState<ClientGroupOrdersScreen> {
  @override
  Widget build(BuildContext context) {
    final goAsync = ref.watch(myGroupOrdersProvider);

    return Scaffold(
      backgroundColor: AppColors.charcoal,
      body: SafeArea(
        child: goAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyStateWidget(
            icon: Icons.cloud_off_rounded,
            title: 'Could not load group orders',
            message: '$e',
            actionLabel: 'Retry',
            onAction: () => ref.invalidate(myGroupOrdersProvider),
          ),
          data: (groupOrders) => groupOrders.isEmpty
              ? EmptyStateWidget(
                  icon: Icons.group_outlined,
                  title: 'No group orders',
                  message:
                      'Join one with a company invite code when your team starts lunch.',
                  actionLabel: 'Join with code',
                  onAction: () => _showJoinDialog(context),
                )
              : RefreshIndicator(
                  onRefresh: () async => ref.invalidate(myGroupOrdersProvider),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pagePadding,
                      AppSpacing.xl,
                      AppSpacing.pagePadding,
                      AppSpacing.huge,
                    ),
                    children: [
                      Text('Group orders',
                          style: AppTypography.displayMedium.copyWith(
                            fontSize: 34,
                            color: AppColors.white,
                          )),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Coordinate team meals without the spreadsheet energy.',
                        style: AppTypography.bodyMd.copyWith(
                          color: AppColors.white.withAlpha(150),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _JoinCodePanel(onTap: () => _showJoinDialog(context)),
                      const SizedBox(height: AppSpacing.md),
                      _CreateGroupPanel(onTap: () => _showCreateSheet(context)),
                      const SizedBox(height: AppSpacing.sectionSpacing),
                      const SectionHeader(
                        title: 'Open invitations',
                        subtitle:
                            'Select your meal before the deadline closes.',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ...groupOrders.asMap().entries.map(
                            (entry) => Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.lg),
                              child: _GroupOrderCard(
                                groupOrder: entry.value,
                                index: entry.key,
                                onTap: () =>
                                    _showGroupSheet(context, entry.value),
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showActionSheet(context),
        icon: const Icon(Icons.groups_rounded),
        label: const Text('Manage Groups'),
      ),
    );
  }

  void _showActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.charcoal,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pagePadding,
          AppSpacing.lg,
          AppSpacing.pagePadding,
          MediaQuery.of(sheetCtx).padding.bottom + AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Group order actions',
              style: AppTypography.titleLg.copyWith(color: AppColors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Join with Invite Code',
              icon: Icons.vpn_key_rounded,
              variant: AppButtonVariant.primary,
              onPressed: () {
                Navigator.pop(sheetCtx);
                _showJoinDialog(context);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Create New Group Order',
              icon: Icons.add_rounded,
              variant: AppButtonVariant.outline,
              onPressed: () {
                Navigator.pop(sheetCtx);
                _showCreateSheet(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => AnimatedPadding(
        padding: MediaQuery.of(sheetCtx).viewInsets,
        duration: const Duration(milliseconds: 100),
        child: _CreateGroupOrderSheet(ref: ref),
      ),
    );
  }

  void _showJoinDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.charcoal,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: AppColors.white.withAlpha(28)),
        ),
        title: Text(
          'Join group order',
          style: AppTypography.headingMd.copyWith(color: AppColors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter the invite code shared by your office manager.',
              style: AppTypography.bodyMd.copyWith(
                color: AppColors.white.withAlpha(145),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Invite code',
              hint: 'LUNCH-DEMO1',
              controller: ctrl,
              prefixIcon: Icons.vpn_key_outlined,
              textInputAction: TextInputAction.done,
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Cancel',
                  variant: AppButtonVariant.ghost,
                  onPressed: () => Navigator.pop(dialogContext),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppButton(
                  label: 'Join',
                  onPressed: () async {
                    final code = ctrl.text.trim();
                    if (code.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Please enter an invite code')),
                      );
                      return;
                    }
                    Navigator.pop(dialogContext);
                    try {
                      final go = await ref
                          .read(groupOrdersRepositoryProvider)
                          .join(code);
                      ref.invalidate(myGroupOrdersProvider);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Joined "${go.name}"!')),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Could not join: $e'),
                            backgroundColor: AppColors.errorRed,
                          ),
                        );
                      }
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showGroupSheet(BuildContext context, GroupOrder groupOrder) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.charcoal,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pagePadding,
          AppSpacing.lg,
          AppSpacing.pagePadding,
          MediaQuery.of(sheetCtx).padding.bottom + AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            // Title row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    groupOrder.name,
                    style: AppTypography.titleLg.copyWith(
                      color: AppColors.white,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(sheetCtx).pop(),
                  icon: const Icon(Icons.close_rounded, color: AppColors.white),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${groupOrder.participantCount} people joined · Deadline ${groupOrder.deadlineCountdown}',
              style: AppTypography.bodyMd.copyWith(
                color: AppColors.white.withAlpha(145),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            StepProgressIndicator(
              totalSteps: 3,
              currentStep:
                  groupOrder.participants.any((p) => p.hasSubmitted) ? 3 : 1,
              labels: const ['Joined', 'Meal', 'Confirm'],
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Select meal',
              icon: Icons.restaurant_menu_rounded,
              onPressed: () {
                ref.read(activeGroupOrderProvider.notifier).state = groupOrder;
                ref.read(clientNavIndexProvider.notifier).state = 1;
                Navigator.of(sheetCtx).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _JoinCodePanel extends StatelessWidget {
  final VoidCallback onTap;

  const _JoinCodePanel({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        decoration: BoxDecoration(
          color: AppColors.white.withAlpha(18),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.white.withAlpha(28)),
          boxShadow: const [
            BoxShadow(
              color: AppColors.ambientShadow,
              blurRadius: 24,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: AppColors.oliveGreen.withAlpha(35),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.oliveGreen.withAlpha(70)),
              ),
              child: const Icon(Icons.vpn_key_rounded,
                  color: AppColors.oliveGreen),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Have an invite code?',
                    style:
                        AppTypography.titleMd.copyWith(color: AppColors.white),
                  ),
                  Text(
                    'Join a company lunch in seconds.',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.white.withAlpha(145),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded,
                color: AppColors.oliveGreen),
          ],
        ),
      ),
    );
  }
}

class _GroupOrderCard extends StatelessWidget {
  final GroupOrder groupOrder;
  final int index;
  final VoidCallback onTap;

  const _GroupOrderCard({
    required this.groupOrder,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final submitted =
        groupOrder.participants.where((p) => p.hasSubmitted).length;
    final budgetProgress = (groupOrder.estimatedTotal ?? 0) / 1000;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        decoration: BoxDecoration(
          color: AppColors.white.withAlpha(18),
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.white.withAlpha(28)),
          boxShadow: const [
            BoxShadow(
              color: AppColors.ambientShadow,
              blurRadius: 22,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child:
                      const Icon(Icons.groups_rounded, color: AppColors.white),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        groupOrder.name,
                        style: AppTypography.titleMd.copyWith(
                          color: AppColors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        groupOrder.companyName ?? 'Company lunch',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.white.withAlpha(145),
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge.fromStatus(groupOrder.status,
                    size: BadgeSize.small),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                InfoPill(
                    icon: Icons.calendar_today_outlined,
                    label: _formatDate(groupOrder.deliveryDate)),
                InfoPill(
                    icon: Icons.schedule_outlined,
                    label: groupOrder.deliveryTime,
                    color: AppColors.terracotta),
                InfoPill(
                    icon: Icons.timer_outlined,
                    label: groupOrder.deadlineCountdown,
                    color: AppColors.warmGold),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _ProgressRow(
              label: 'Meal selections',
              valueLabel: '$submitted/${groupOrder.participantCount}',
              value: groupOrder.participantCount == 0
                  ? 0
                  : submitted / groupOrder.participantCount,
              color: AppColors.oliveGreen,
            ),
            const SizedBox(height: AppSpacing.md),
            _ProgressRow(
              label: 'Spending limit',
              valueLabel:
                  '\$${(groupOrder.estimatedTotal ?? 0).toStringAsFixed(0)} est.',
              value: budgetProgress.clamp(0, 1).toDouble(),
              color: AppColors.terracotta,
            ),
            if (groupOrder.joinCode != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.oliveLight,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  'Code ${groupOrder.joinCode}',
                  style: AppTypography.labelSm
                      .copyWith(color: AppColors.oliveGreen),
                ),
              ),
            ],
          ],
        ),
      ),
    )
        .animate()
        .fade(delay: Duration(milliseconds: index * 80), duration: 260.ms);
  }

  String _formatDate(DateTime d) {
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
      'Dec'
    ];
    return '${months[d.month - 1]} ${d.day}';
  }
}

class _ProgressRow extends StatelessWidget {
  final String label;
  final String valueLabel;
  final double value;
  final Color color;

  const _ProgressRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: AppTypography.caption.copyWith(
                color: AppColors.white.withAlpha(135),
              ),
            ),
            Text(valueLabel,
                style: AppTypography.caption
                    .copyWith(color: color, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(100),
          child: LinearProgressIndicator(
            minHeight: 6,
            value: value,
            color: color,
            backgroundColor: color.withAlpha(22),
          ),
        ),
      ],
    );
  }
}

class _CreateGroupPanel extends StatelessWidget {
  final VoidCallback onTap;

  const _CreateGroupPanel({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        decoration: BoxDecoration(
          color: AppColors.white.withAlpha(18),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.white.withAlpha(28)),
          boxShadow: const [
            BoxShadow(
              color: AppColors.ambientShadow,
              blurRadius: 24,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: AppColors.terracotta.withAlpha(26),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.add_rounded, color: AppColors.terracotta),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Start a new group order',
                    style:
                        AppTypography.titleMd.copyWith(color: AppColors.white),
                  ),
                  Text(
                    'Coordinate catering or lunch for your team.',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.white.withAlpha(145),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded,
                color: AppColors.terracotta),
          ],
        ),
      ),
    );
  }
}

class _CreateGroupOrderSheet extends StatefulWidget {
  final WidgetRef ref;
  const _CreateGroupOrderSheet({required this.ref});

  @override
  State<_CreateGroupOrderSheet> createState() => _CreateGroupOrderSheetState();
}

class _CreateGroupOrderSheetState extends State<_CreateGroupOrderSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  double? _budget;
  int? _maxParticipants;

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  DateTime? _selectedDeadlineDate;
  TimeOfDay? _selectedDeadlineTime;

  bool _isLoading = false;
  bool _includeMe = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  String? get _validationError {
    if (_selectedDate == null || _selectedTime == null) return null;
    if (_selectedDeadlineDate == null || _selectedDeadlineTime == null) {
      return null;
    }

    final deliveryDateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    final deadlineDateTime = DateTime(
      _selectedDeadlineDate!.year,
      _selectedDeadlineDate!.month,
      _selectedDeadlineDate!.day,
      _selectedDeadlineTime!.hour,
      _selectedDeadlineTime!.minute,
    );

    if (deadlineDateTime.isAfter(deliveryDateTime)) {
      return 'Order deadline must be before the delivery time';
    }
    if (deadlineDateTime.isBefore(DateTime.now())) {
      return 'Order deadline cannot be in the past';
    }
    return null;
  }

  Future<void> _pickDeliveryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickDeliveryTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? const TimeOfDay(hour: 12, minute: 0),
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _pickDeadlineDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDeadlineDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: _selectedDate ?? DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _selectedDeadlineDate = picked);
    }
  }

  Future<void> _pickDeadlineTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          _selectedDeadlineTime ?? const TimeOfDay(hour: 10, minute: 0),
    );
    if (picked != null) {
      setState(() => _selectedDeadlineTime = picked);
    }
  }

  void _showSuccessDialog(BuildContext context, String code) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => Dialog(
        backgroundColor: AppColors.charcoal,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.oliveLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded,
                    color: AppColors.oliveGreen, size: 36),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Group Order Created!',
                style: AppTypography.headingMd.copyWith(
                  color: AppColors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Share this code with your friends/colleagues to let them join and choose their meals.',
                style: AppTypography.bodyMd.copyWith(
                  color: AppColors.white.withAlpha(145),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.white.withAlpha(18),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.white.withAlpha(28)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      code,
                      style: AppTypography.displayMedium.copyWith(
                        color: AppColors.oliveGreen,
                        fontSize: 24,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded,
                          color: AppColors.oliveGreen),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: code));
                        ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(
                          content: Text('Code copied to clipboard!'),
                          backgroundColor: AppColors.oliveGreen,
                          duration: Duration(seconds: 1),
                        ));
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: 'Done',
                  onPressed: () => Navigator.pop(dialogCtx),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null || _selectedTime == null) {
      _showError('Please choose a delivery date and time');
      return;
    }
    if (_selectedDeadlineDate == null || _selectedDeadlineTime == null) {
      _showError('Please choose an order deadline');
      return;
    }

    final validationErr = _validationError;
    if (validationErr != null) {
      _showError(validationErr);
      return;
    }

    final deliveryDateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    final deadlineDateTime = DateTime(
      _selectedDeadlineDate!.year,
      _selectedDeadlineDate!.month,
      _selectedDeadlineDate!.day,
      _selectedDeadlineTime!.hour,
      _selectedDeadlineTime!.minute,
    );

    setState(() => _isLoading = true);

    try {
      final formattedTime =
          '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}';
      final double? budget = _budget;
      final int? maxParticipants = _maxParticipants;
      final groupOrder =
          await widget.ref.read(groupOrdersRepositoryProvider).create(
                name: _nameCtrl.text.trim(),
                deliveryAddress: _addressCtrl.text.trim(),
                deliveryDate: deliveryDateTime,
                deliveryTime: formattedTime,
                orderDeadline: deadlineDateTime,
                budgetPerPerson: budget,
                maxParticipants: maxParticipants,
                includeCreator: _includeMe,
              );
      widget.ref.invalidate(myGroupOrdersProvider);
      if (mounted) {
        Navigator.pop(context);
        _showSuccessDialog(context, groupOrder.joinCode ?? '');
      }
    } catch (e) {
      _showError('Could not create group order: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: AppColors.errorRed,
      duration: const Duration(seconds: 1),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final months = [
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
      'Dec'
    ];
    final validationErr = _validationError;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pagePadding,
        AppSpacing.lg,
        AppSpacing.pagePadding,
        MediaQuery.of(context).padding.bottom + AppSpacing.xl,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Create Group Order',
                    style: AppTypography.titleLg.copyWith(
                      color: AppColors.white,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon:
                        const Icon(Icons.close_rounded, color: AppColors.white),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                key: const ValueKey('group_order_name'),
                label: 'Order Name',
                hint: 'Friday Team Lunch',
                controller: _nameCtrl,
                prefixIcon: Icons.group_outlined,
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Please enter a name'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                key: const ValueKey('group_order_address'),
                label: 'Delivery Address',
                hint: 'Office Lobby (1st floor)',
                controller: _addressCtrl,
                prefixIcon: Icons.location_on_outlined,
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Please enter an address'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              _FormNumberStepper(
                label: 'Budget per Person (Optional)',
                subtitle:
                    _budget == null ? 'No limit set' : 'Limit per participant',
                prefixIcon: Icons.attach_money_rounded,
                initialValue: _budget,
                min: 0,
                step: 1.0,
                isDecimal: true,
                onChanged: (val) => setState(() => _budget = val?.toDouble()),
              ),
              const SizedBox(height: AppSpacing.md),
              _FormNumberStepper(
                label: 'Number of Persons / Max Participants',
                subtitle: _maxParticipants == null
                    ? 'Unlimited participants'
                    : 'Size limit of group',
                prefixIcon: Icons.people_outline_rounded,
                initialValue: _maxParticipants,
                min: 0,
                step: 1,
                isDecimal: false,
                onChanged: (val) =>
                    setState(() => _maxParticipants = val?.toInt()),
              ),
              const SizedBox(height: AppSpacing.sm),
              SwitchListTile.adaptive(
                title: Text('Include myself in this group order',
                    style:
                        AppTypography.bodyMd.copyWith(color: AppColors.white)),
                value: _includeMe,
                onChanged: (val) => setState(() => _includeMe = val),
                activeTrackColor: AppColors.oliveGreen,
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: AppSpacing.lg),

              // Delivery selection row
              Text('Delivery Schedule',
                  style:
                      AppTypography.labelMd.copyWith(color: AppColors.white)),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today_rounded, size: 16),
                      label: Text(_selectedDate == null
                          ? 'Select Date'
                          : '${_selectedDate!.day} ${months[_selectedDate!.month - 1]}'),
                      onPressed: _pickDeliveryDate,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(
                            color: validationErr != null
                                ? AppColors.errorRed
                                : AppColors.white.withAlpha(28)),
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.access_time_rounded, size: 16),
                      label: Text(_selectedTime == null
                          ? 'Select Time'
                          : _selectedTime!.format(context)),
                      onPressed: _pickDeliveryTime,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(
                            color: validationErr != null
                                ? AppColors.errorRed
                                : AppColors.white.withAlpha(28)),
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.lg),

              // Deadline selection row
              Text('Order Deadline (Lock submissions)',
                  style:
                      AppTypography.labelMd.copyWith(color: AppColors.white)),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today_rounded, size: 16),
                      label: Text(_selectedDeadlineDate == null
                          ? 'Select Date'
                          : '${_selectedDeadlineDate!.day} ${months[_selectedDeadlineDate!.month - 1]}'),
                      onPressed: _pickDeadlineDate,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(
                            color: validationErr != null
                                ? AppColors.errorRed
                                : AppColors.white.withAlpha(28)),
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.access_time_rounded, size: 16),
                      label: Text(_selectedDeadlineTime == null
                          ? 'Select Time'
                          : _selectedDeadlineTime!.format(context)),
                      onPressed: _pickDeadlineTime,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(
                            color: validationErr != null
                                ? AppColors.errorRed
                                : AppColors.white.withAlpha(28)),
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),

              if (validationErr != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.errorRed.withAlpha(26),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.errorRed.withAlpha(76)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: AppColors.errorRed),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          validationErr,
                          style: AppTypography.bodySm.copyWith(
                              color: AppColors.errorRed,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Create Order',
                icon: Icons.check_circle_outline_rounded,
                onPressed: validationErr != null ? null : _submit,
                isLoading: _isLoading,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormNumberStepper extends StatefulWidget {
  final String label;
  final String? subtitle;
  final IconData prefixIcon;
  final num? initialValue;
  final num? min;
  final num step;
  final bool isDecimal;
  final ValueChanged<num?> onChanged;

  const _FormNumberStepper({
    required this.label,
    this.subtitle,
    required this.prefixIcon,
    this.initialValue,
    this.min,
    this.step = 1,
    this.isDecimal = false,
    required this.onChanged,
  });

  @override
  State<_FormNumberStepper> createState() => _FormNumberStepperState();
}

class _FormNumberStepperState extends State<_FormNumberStepper> {
  late final TextEditingController _controller;
  num? _currentValue;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.initialValue;
    _controller = TextEditingController(
      text: _currentValue == null || _currentValue == 0
          ? ''
          : _currentValue!.toString(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updateValue(num? newValue) {
    if (newValue != null && widget.min != null && newValue < widget.min!) {
      newValue = widget.min!;
    }
    setState(() {
      _currentValue = newValue;
      if (newValue == null || newValue == 0) {
        _controller.text = '';
      } else {
        _controller.text = newValue.toString();
      }
    });
    widget.onChanged(newValue == 0 ? null : newValue);
  }

  void _onTextChange(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      setState(() => _currentValue = null);
      widget.onChanged(null);
      return;
    }
    final parsed =
        widget.isDecimal ? double.tryParse(trimmed) : int.tryParse(trimmed);
    if (parsed != null) {
      setState(() => _currentValue = parsed);
      widget.onChanged(parsed == 0 ? null : parsed);
    }
  }

  void _increment() {
    final base = _currentValue ?? 0;
    _updateValue(base + widget.step);
  }

  void _decrement() {
    final base = _currentValue ?? 0;
    if (base > 0) {
      final nextVal = base - widget.step;
      _updateValue(nextVal <= 0 ? null : nextVal);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canDecrement =
        _currentValue != null && _currentValue! > (widget.min ?? 0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(18),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.white.withAlpha(28)),
      ),
      child: Row(
        children: [
          Icon(widget.prefixIcon, color: AppColors.oliveGreen, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(widget.label,
                    style:
                        AppTypography.labelMd.copyWith(color: AppColors.white)),
                if (widget.subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(widget.subtitle!,
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.white.withAlpha(135),
                      )),
                ],
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.white.withAlpha(12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.white.withAlpha(22)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_rounded, size: 18),
                  color: canDecrement
                      ? AppColors.oliveGreen
                      : AppColors.mutedText.withAlpha(128),
                  onPressed: canDecrement ? _decrement : null,
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                ),
                SizedBox(
                  width: 70,
                  child: TextField(
                    controller: _controller,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: widget.isDecimal,
                      signed: false,
                    ),
                    textAlign: TextAlign.center,
                    style: AppTypography.titleMd.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      hintText: 'No limit',
                      hintStyle: AppTypography.bodySm.copyWith(
                        color: AppColors.white.withAlpha(110),
                        fontWeight: FontWeight.normal,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    ),
                    onChanged: _onTextChange,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_rounded, size: 18),
                  color: AppColors.oliveGreen,
                  onPressed: _increment,
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
