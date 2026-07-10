import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../../shared/models/catering_request_model.dart';
import '../../../../../shared/widgets/premium_components.dart';
import '../../../../../shared/widgets/status_badge.dart';
import '../../providers/client_providers.dart';

class ClientCateringScreen extends ConsumerStatefulWidget {
  const ClientCateringScreen({super.key});

  @override
  ConsumerState<ClientCateringScreen> createState() =>
      _ClientCateringScreenState();
}

class _ClientCateringScreenState extends ConsumerState<ClientCateringScreen> {
  int tab = 0;
  int guests = 30;
  RangeValues budget = const RangeValues(15, 25);
  bool submitting = false;

  @override
  Widget build(BuildContext context) {
    final requests =
        ref.watch(myCateringRequestsProvider).valueOrNull ?? const [];
    final estimate = guests * ((budget.start + budget.end) / 2);

    return PremiumScaffold(
      dark: true,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
              sliver: SliverList.list(
                children: [
                  Text(
                    'Book Catering',
                    textAlign: TextAlign.center,
                    style: AppTypography.headingMd.copyWith(
                      color: AppColors.white,
                      fontSize: 28,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Create a memorable experience',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.white.withAlpha(145),
                    ),
                  ),
                  const SizedBox(height: 22),
                  _Tabs(
                    selected: tab,
                    onChanged: (value) => setState(() => tab = value),
                  ),
                  const SizedBox(height: 18),
                  if (tab == 0)
                    ..._eventCards(requests)
                  else
                    const _CalendarPreview(),
                  const SizedBox(height: 10),
                  PremiumGlassCard(
                    dark: true,
                    child: Column(
                      children: [
                        _SelectorHeader(
                          icon: Icons.groups_2_outlined,
                          label: 'Guests',
                          value: '$guests',
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _StepButton(
                                icon: Icons.remove_rounded,
                                onTap: guests > 10
                                    ? () => setState(() => guests -= 5)
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _StepButton(
                                icon: Icons.add_rounded,
                                onTap: () => setState(() => guests += 5),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        _SelectorHeader(
                          icon: Icons.payments_outlined,
                          label: 'Budget range',
                          value:
                              '\$${budget.start.round()} – \$${budget.end.round()}',
                        ),
                        RangeSlider(
                          values: budget,
                          min: 10,
                          max: 75,
                          divisions: 13,
                          activeColor: AppColors.terracotta,
                          inactiveColor: AppColors.white.withAlpha(25),
                          onChanged: (value) => setState(() => budget = value),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            'per person',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.white.withAlpha(125),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ).animate().fade(delay: 120.ms),
                  const SizedBox(height: 14),
                  _QuoteSummary(estimate: estimate),
                  const SizedBox(height: 18),
                  PremiumButton(
                    label: submitting ? 'Preparing request…' : 'Book Catering',
                    icon: submitting ? null : Icons.arrow_forward_rounded,
                    onPressed: submitting ? null : _submit,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _eventCards(List<CateringRequest> requests) {
    if (requests.isNotEmpty) {
      return requests
          .take(2)
          .map(
            (request) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _EventCard(
                title: request.eventType,
                date: _date(request.eventDate),
                location: request.eventLocation,
                guests: request.numberOfGuests,
                status: request.status,
              ),
            ),
          )
          .toList();
    }
    return const [
      Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: _EventCard(
          title: 'Board Meeting Lunch',
          date: 'Jul 8, 2026 · 12:00 PM',
          location: 'Main Office, Floor 8',
          guests: 20,
          status: 'confirmed',
        ),
      ),
      Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: _EventCard(
          title: 'Client Appreciation Dinner',
          date: 'Jul 18, 2026 · 7:00 PM',
          location: 'The Grand Ballroom',
          guests: 45,
          status: 'pending',
        ),
      ),
    ];
  }

  String _date(DateTime value) => '${const [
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
      ][value.month - 1]} ${value.day}, ${value.year}';

  Future<void> _submit() async {
    final user = ref.read(authProvider).user;
    if (user == null) return;
    setState(() => submitting = true);
    try {
      await ref.read(cateringRepositoryProvider).create(
            contactPerson: user.fullName,
            workEmail: user.email,
            phone: user.phone,
            eventType: 'Corporate lunch',
            eventDate: DateTime.now().add(const Duration(days: 14)),
            eventTime: '12:00 PM',
            eventLocation: 'Main office',
            numberOfGuests: guests,
            dietaryRestrictions: user.dietaryPreferences,
            serviceType: 'Buffet',
            budgetRange:
                '\$${budget.start.round()}-\$${budget.end.round()} per person',
          );
      ref.invalidate(myCateringRequestsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catering request submitted')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }
}

class _Tabs extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;

  const _Tabs({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.white.withAlpha(14),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: ['Events', 'Calendar'].indexed.map((entry) {
            final active = selected == entry.$1;
            return Expanded(
              child: GestureDetector(
                onTap: () => onChanged(entry.$1),
                child: AnimatedContainer(
                  duration: 180.ms,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? AppColors.softBeige : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    entry.$2,
                    style: AppTypography.labelMd.copyWith(
                      color: active
                          ? AppColors.charcoal
                          : AppColors.white.withAlpha(150),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
}

class _EventCard extends StatelessWidget {
  final String title;
  final String date;
  final String location;
  final int guests;
  final String status;

  const _EventCard({
    required this.title,
    required this.date,
    required this.location,
    required this.guests,
    required this.status,
  });

  @override
  Widget build(BuildContext context) => PremiumGlassCard(
        dark: true,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.asset(
                'assets/images/platter_hero.png',
                width: 68,
                height: 82,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        AppTypography.titleMd.copyWith(color: AppColors.white),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    date,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.white.withAlpha(155),
                    ),
                  ),
                  Text(
                    location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.white.withAlpha(125),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Text(
                        '$guests Guests',
                        style: AppTypography.labelSm.copyWith(
                          color: AppColors.white.withAlpha(170),
                        ),
                      ),
                      const Spacer(),
                      StatusBadge.fromStatus(status, size: BadgeSize.small),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _SelectorHeader extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SelectorHeader({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 20, color: AppColors.sageGreen),
          const SizedBox(width: 9),
          Text(
            label,
            style: AppTypography.labelLg.copyWith(color: AppColors.white),
          ),
          const Spacer(),
          Text(
            value,
            style: AppTypography.titleMd.copyWith(color: AppColors.warmGold),
          ),
        ],
      );
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _StepButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) => IconButton.filled(
        onPressed: onTap,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.white.withAlpha(16),
          foregroundColor: AppColors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        icon: Icon(icon),
      );
}

class _QuoteSummary extends StatelessWidget {
  final double estimate;

  const _QuoteSummary({required this.estimate});

  @override
  Widget build(BuildContext context) {
    final tax = estimate * .1;
    return PremiumGlassCard(
      dark: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quote Summary',
            style: AppTypography.titleMd.copyWith(color: AppColors.white),
          ),
          const SizedBox(height: 14),
          _QuoteLine(
              label: 'Estimated total',
              value: '\$${estimate.toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          _QuoteLine(
              label: 'Tax & charges', value: '\$${tax.toStringAsFixed(2)}'),
          const Divider(height: 24, color: Color(0x24FFFFFF)),
          _QuoteLine(
            label: 'Invoice preview',
            value: '\$${(estimate + tax).toStringAsFixed(2)}',
            strong: true,
          ),
        ],
      ),
    );
  }
}

class _QuoteLine extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;

  const _QuoteLine({
    required this.label,
    required this.value,
    this.strong = false,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.white.withAlpha(strong ? 220 : 140),
              ),
            ),
          ),
          Text(
            value,
            style: (strong ? AppTypography.titleMd : AppTypography.labelMd)
                .copyWith(color: AppColors.white),
          ),
        ],
      );
}

class _CalendarPreview extends StatelessWidget {
  const _CalendarPreview();

  @override
  Widget build(BuildContext context) => PremiumGlassCard(
        dark: true,
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  'July 2026',
                  style: AppTypography.titleLg.copyWith(color: AppColors.white),
                ),
                const Spacer(),
                const Icon(Icons.chevron_left, color: AppColors.white),
                const Icon(Icons.chevron_right, color: AppColors.white),
              ],
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: List.generate(
                14,
                (index) => Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: index == 7
                        ? AppColors.terracotta
                        : AppColors.white.withAlpha(12),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${index + 1}',
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
