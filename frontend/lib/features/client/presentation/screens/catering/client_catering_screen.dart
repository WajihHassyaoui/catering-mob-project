import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../../shared/models/catering_request_model.dart';
import '../../../../../shared/models/meal_model.dart';
import '../../../../../shared/widgets/app_button.dart' show AppButton, AppButtonVariant;
import '../../../../../shared/widgets/app_text_field.dart';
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

  @override
  Widget build(BuildContext context) {
    final requests =
        ref.watch(myCateringRequestsProvider).valueOrNull ?? const [];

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
                    'Events & Catering',
                    textAlign: TextAlign.center,
                    style: AppTypography.headingMd.copyWith(
                      color: AppColors.white,
                      fontSize: 28,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Create a memorable experience or join a team event.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.white.withAlpha(145),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _ActionPanelCard(
                          title: 'Join Event',
                          subtitle: 'Enter event code',
                          icon: Icons.vpn_key_outlined,
                          color: AppColors.oliveGreen,
                          onTap: () => _showJoinDialog(context),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ActionPanelCard(
                          title: 'Create Event',
                          subtitle: 'Book catering request',
                          icon: Icons.add_rounded,
                          color: AppColors.terracotta,
                          onTap: () => _showCreateSheet(context),
                        ),
                      ),
                    ],
                  ).animate().fade(duration: 300.ms),
                  const SizedBox(height: 24),
                  _Tabs(
                    selected: tab,
                    onChanged: (value) => setState(() => tab = value),
                  ),
                  const SizedBox(height: 18),
                  if (tab == 0)
                    ..._eventCards(requests)
                  else
                    const _CalendarPreview(),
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
          .map(
            (request) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _EventCard(
                title: request.eventType,
                date: _date(request.eventDate),
                location: request.eventLocation,
                guests: request.numberOfGuests,
                status: request.status,
                joinCode: request.joinCode,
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
          joinCode: 'EVT-BOARD8',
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
          joinCode: 'EVT-CLNT99',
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

  void _showCreateSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => AnimatedPadding(
        padding: MediaQuery.of(sheetCtx).viewInsets,
        duration: const Duration(milliseconds: 100),
        child: const _CreateEventRequestSheet(),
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
          'Join Event Request',
          style: AppTypography.headingMd.copyWith(color: AppColors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter the event invite code shared by the host.',
              style: AppTypography.bodyMd.copyWith(
                color: AppColors.white.withAlpha(145),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Event code',
              hint: 'EVT-XXXXXX',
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
                            content: Text('Please enter an event code')),
                      );
                      return;
                    }
                    Navigator.pop(dialogContext);
                    try {
                      final req = await ref
                          .read(cateringRepositoryProvider)
                          .join(code);
                      ref.invalidate(myCateringRequestsProvider);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Joined "${req.eventType}"!')),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Could not join event: $e'),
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
}

class _ActionPanelCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionPanelCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: PremiumGlassCard(
        dark: true,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withAlpha(26),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color.withAlpha(70)),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: AppTypography.titleMd.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: AppTypography.caption.copyWith(
                color: AppColors.white.withAlpha(140),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateEventRequestSheet extends ConsumerStatefulWidget {
  const _CreateEventRequestSheet({super.key});

  @override
  ConsumerState<_CreateEventRequestSheet> createState() =>
      _CreateEventRequestSheetState();
}

class _CreateEventRequestSheetState extends ConsumerState<_CreateEventRequestSheet> {
  int currentStep = 0;

  // Step 1 variables
  String selectedEventType = 'Specify Event Type';
  final customEventTypeCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  DateTime selectedDate = DateTime.now().add(const Duration(days: 14));
  String selectedTime = '12:00 PM';
  int guests = 30;
  RangeValues budget = const RangeValues(15, 25);

  // Step 2 variables
  final Map<String, int> selectedPlatters = {};
  String? selectedCategoryId; // null means 'All'

  // Step 3 variables
  final dietaryCtrl = TextEditingController();
  final allergiesCtrl = TextEditingController();
  bool includeDisposables = true;
  final specialInstructionsCtrl = TextEditingController();

  bool submitting = false;

  @override
  void dispose() {
    customEventTypeCtrl.dispose();
    addressCtrl.dispose();
    dietaryCtrl.dispose();
    allergiesCtrl.dispose();
    specialInstructionsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.terracotta,
              onPrimary: Colors.white,
              surface: AppColors.charcoal,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => selectedDate = picked);
    }
  }

  Future<void> _submit() async {
    final user = ref.read(authProvider).user;
    if (user == null) return;

    final type = selectedEventType == 'Other'
        ? customEventTypeCtrl.text.trim()
        : selectedEventType;
    final loc = addressCtrl.text.trim();

    final meals = ref.read(allMealsProvider).valueOrNull ?? [];
    final buffer = StringBuffer();
    buffer.writeln('[Chosen Platters]');
    selectedPlatters.forEach((mealId, qty) {
      final mealList = meals.where((m) => m.id == mealId).toList();
      final meal = mealList.isNotEmpty ? mealList.first : null;
      if (meal != null) {
        buffer.writeln('- ${meal.name} (Qty: $qty) - \$${(qty * meal.price).toStringAsFixed(2)}');
      }
    });
    buffer.writeln();
    buffer.writeln('[Preferences]');
    buffer.writeln('- Dietary Restrictions: ${dietaryCtrl.text.isNotEmpty ? dietaryCtrl.text : "None"}');
    buffer.writeln('- Allergies: ${allergiesCtrl.text.isNotEmpty ? allergiesCtrl.text : "None"}');
    buffer.writeln('- Include Disposable Cutlery: ${includeDisposables ? "Yes" : "No"}');
    if (specialInstructionsCtrl.text.trim().isNotEmpty) {
      buffer.writeln();
      buffer.writeln('[Special Instructions]');
      buffer.writeln(specialInstructionsCtrl.text.trim());
    }
    final specialRequestsText = buffer.toString();

    final plattersTotal = selectedPlatters.entries.fold<double>(0.0, (sum, entry) {
      final mealList = meals.where((m) => m.id == entry.key).toList();
      final meal = mealList.isNotEmpty ? mealList.first : null;
      return sum + (meal != null ? entry.value * meal.price : 0.0);
    });

    setState(() => submitting = true);
    try {
      await ref.read(cateringRepositoryProvider).create(
            contactPerson: user.fullName,
            workEmail: user.email,
            phone: user.phone ?? '',
            eventType: type,
            eventDate: selectedDate,
            eventTime: selectedTime,
            eventLocation: loc,
            numberOfGuests: guests,
            dietaryRestrictions: dietaryCtrl.text.trim().isNotEmpty ? [dietaryCtrl.text.trim()] : [],
            serviceType: 'Platter Ordering',
            budgetRange: '\$${(plattersTotal / guests).toStringAsFixed(2)} per person',
            specialRequests: specialRequestsText,
          );
      ref.invalidate(myCateringRequestsProvider);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Event request submitted successfully!')),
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

  void _nextStep() {
    if (currentStep == 0) {
      if (selectedEventType == 'Specify Event Type') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select an event type')),
        );
        return;
      }
      if (selectedEventType == 'Other' && customEventTypeCtrl.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please specify the custom event type')),
        );
        return;
      }
      if (addressCtrl.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a delivery address')),
        );
        return;
      }
    } else if (currentStep == 1) {
      if (selectedPlatters.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select at least one platter')),
        );
        return;
      }
    }

    if (currentStep < 3) {
      setState(() => currentStep++);
    } else {
      _submit();
    }
  }

  void _prevStep() {
    if (currentStep > 0) {
      setState(() => currentStep--);
    }
  }

  Widget _buildStepIndicator() {
    final stepIcons = [
      Icons.info_outline,
      Icons.restaurant_menu_rounded,
      Icons.settings_suggest_outlined,
      Icons.receipt_long_rounded,
    ];
    final stepLabels = ['Details', 'Choose Platters', 'Preferences', 'Review'];

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (index) {
        final isActive = index == currentStep;
        final isCompleted = index < currentStep;
        final color = isActive
            ? AppColors.terracotta
            : (isCompleted ? AppColors.sageGreen : AppColors.white.withAlpha(50));

        return Row(
          children: [
            Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.terracotta.withAlpha(30)
                        : (isCompleted
                            ? AppColors.sageGreen.withAlpha(30)
                            : Colors.transparent),
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 2),
                  ),
                  child: Icon(
                    isCompleted ? Icons.check_rounded : stepIcons[index],
                    color: color,
                    size: 18,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  stepLabels[index],
                  style: AppTypography.labelSm.copyWith(
                    color: isActive ? AppColors.white : AppColors.white.withAlpha(120),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
            if (index < 3)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 34,
                height: 2,
                margin: const EdgeInsets.only(bottom: 16, left: 4, right: 4),
                color: isCompleted ? AppColors.sageGreen : AppColors.white.withAlpha(25),
              ),
          ],
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meals = ref.watch(allMealsProvider).valueOrNull ?? [];
    final plattersTotal = selectedPlatters.entries.fold<double>(0.0, (sum, entry) {
      final mealList = meals.where((m) => m.id == entry.key).toList();
      final meal = mealList.isNotEmpty ? mealList.first : null;
      return sum + (meal != null ? entry.value * meal.price : 0.0);
    });

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Book New Event',
              style: AppTypography.headingMd.copyWith(color: AppColors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            _buildStepIndicator(),
            const SizedBox(height: 24),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: _buildCurrentStepContent(plattersTotal, meals),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                if (currentStep > 0)
                  Expanded(
                    child: AppButton(
                      label: 'Back',
                      variant: AppButtonVariant.ghost,
                      onPressed: submitting ? null : _prevStep,
                    ),
                  ),
                if (currentStep > 0) const SizedBox(width: 12),
                Expanded(
                  child: PremiumButton(
                    label: submitting
                        ? 'Preparing request…'
                        : (currentStep == 3 ? 'Place Order' : 'Next'),
                    icon: submitting ? null : Icons.arrow_forward_rounded,
                    onPressed: submitting ? null : _nextStep,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentStepContent(double plattersTotal, List<MealModel> meals) {
    switch (currentStep) {
      case 0:
        return Column(
          key: const ValueKey(0),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.white.withAlpha(10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.white.withAlpha(20)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  dropdownColor: AppColors.charcoal,
                  value: selectedEventType,
                  icon: const Icon(Icons.arrow_drop_down,
                      color: AppColors.sageGreen),
                  isExpanded: true,
                  style: AppTypography.bodyMd.copyWith(color: AppColors.white),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() => selectedEventType = newValue);
                    }
                  },
                  items: <String>[
                    'Specify Event Type',
                    'Private Dinner',
                    'Holiday Party',
                    'Wedding',
                    'Birthday',
                    'Graduation',
                    'Other'
                  ].map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                ),
              ),
            ),
            if (selectedEventType == 'Other') ...[
              const SizedBox(height: 16),
              AppTextField(
                label: 'Custom Event Type',
                hint: 'e.g. Corporate Gala, Sweet 16',
                controller: customEventTypeCtrl,
                prefixIcon: Icons.local_play_outlined,
              ),
            ],
            const SizedBox(height: 16),
            PremiumGlassCard(
              dark: true,
              child: Column(
                children: [
                  _SelectorHeader(
                    icon: Icons.groups_2_outlined,
                    label: 'Number of Guests',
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
                    label: 'Budget per Person',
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
                      'per person range',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.white.withAlpha(125),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Delivery Address',
              hint: 'e.g. 100 Main St, Suite 400',
              controller: addressCtrl,
              prefixIcon: Icons.location_on_outlined,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.white.withAlpha(10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.white.withAlpha(20)),
                    ),
                    child: GestureDetector(
                      onTap: _pickDate,
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded,
                              color: AppColors.sageGreen, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                              style: AppTypography.bodyMd
                                  .copyWith(color: AppColors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.white.withAlpha(10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.white.withAlpha(20)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        dropdownColor: AppColors.charcoal,
                        value: selectedTime,
                        icon: const Icon(Icons.arrow_drop_down,
                            color: AppColors.sageGreen),
                        style: AppTypography.bodyMd
                            .copyWith(color: AppColors.white),
                        onChanged: (String? newValue) {
                          if (newValue != null) {
                            setState(() => selectedTime = newValue);
                          }
                        },
                        items: <String>[
                          '8:00 AM',
                          '9:00 AM',
                          '10:00 AM',
                          '11:00 AM',
                          '12:00 PM',
                          '1:00 PM',
                          '2:00 PM',
                          '3:00 PM',
                          '4:00 PM',
                          '5:00 PM',
                          '6:00 PM',
                          '7:00 PM',
                          '8:00 PM'
                        ].map<DropdownMenuItem<String>>((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      case 1:
        final categories = ref.watch(mealCategoriesProvider).valueOrNull ?? [];
        final filteredMeals = selectedCategoryId == null
            ? meals
            : meals.where((m) => m.categoryId == selectedCategoryId).toList();

        return Column(
          key: const ValueKey(1),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Browse Platter Categories',
              style: AppTypography.titleMd.copyWith(color: AppColors.white, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _buildCategoryChip(null, 'All'),
                  ...categories.map((c) => _buildCategoryChip(c.id, c.name)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (filteredMeals.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'No platters found in this category.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySm.copyWith(color: AppColors.white.withAlpha(120)),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filteredMeals.length,
                itemBuilder: (context, index) {
                  final meal = filteredMeals[index];
                  final qty = selectedPlatters[meal.id] ?? 0;
                  return _buildPlatterItemCard(meal, qty);
                },
              ),
          ],
        );
      case 2:
        return Column(
          key: const ValueKey(2),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'Dietary Restrictions',
              hint: 'e.g. Vegetarian options, Vegan, Gluten-Free',
              controller: dietaryCtrl,
              prefixIcon: Icons.restaurant_rounded,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Allergies',
              hint: 'e.g. Peanuts, Dairy, Shellfish',
              controller: allergiesCtrl,
              prefixIcon: Icons.warning_amber_rounded,
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.white.withAlpha(10),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.white.withAlpha(16)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.flatware_rounded, color: AppColors.sageGreen, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Include Disposable Plates & Cutlery',
                          style: AppTypography.bodyMd.copyWith(color: AppColors.white),
                        ),
                        Text(
                          'Help us reduce plastic waste if not needed.',
                          style: AppTypography.caption.copyWith(color: AppColors.white.withAlpha(120)),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: includeDisposables,
                    activeColor: AppColors.terracotta,
                    activeTrackColor: AppColors.terracotta.withAlpha(80),
                    inactiveThumbColor: AppColors.white.withAlpha(140),
                    inactiveTrackColor: AppColors.white.withAlpha(20),
                    onChanged: (val) => setState(() => includeDisposables = val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Special Instructions',
              hint: 'e.g. gate code, setup requests...',
              controller: specialInstructionsCtrl,
              prefixIcon: Icons.edit_note_rounded,
            ),
          ],
        );
      case 3:
        final List<Widget> chosenPlatterRows = [];
        selectedPlatters.forEach((mealId, qty) {
          final mealList = meals.where((m) => m.id == mealId).toList();
          final meal = mealList.isNotEmpty ? mealList.first : null;
          if (meal != null) {
            final subtotal = qty * meal.price;
            chosenPlatterRows.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${meal.name} (x$qty)',
                        style: AppTypography.bodySm.copyWith(color: AppColors.white.withAlpha(220)),
                      ),
                    ),
                    Text(
                      '\$${subtotal.toStringAsFixed(2)}',
                      style: AppTypography.labelMd.copyWith(color: AppColors.white),
                    ),
                  ],
                ),
              ),
            );
          }
        });

        return Column(
          key: const ValueKey(3),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PremiumGlassCard(
              dark: true,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Review Details',
                    style: AppTypography.titleMd.copyWith(color: AppColors.white, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 14),
                  _ReviewDetailRow(
                    label: 'Event Type',
                    value: selectedEventType == 'Other' ? customEventTypeCtrl.text : selectedEventType,
                  ),
                  _ReviewDetailRow(label: 'Delivery Address', value: addressCtrl.text),
                  _ReviewDetailRow(
                    label: 'Delivery Date',
                    value: '${selectedDate.day}/${selectedDate.month}/${selectedDate.year} · $selectedTime',
                  ),
                  _ReviewDetailRow(label: 'Guest Count', value: '$guests Guests'),
                  _ReviewDetailRow(
                    label: 'Disposable Plates',
                    value: includeDisposables ? 'Included' : 'Not Included',
                  ),
                  if (dietaryCtrl.text.trim().isNotEmpty)
                    _ReviewDetailRow(label: 'Dietary', value: dietaryCtrl.text),
                  if (allergiesCtrl.text.trim().isNotEmpty)
                    _ReviewDetailRow(label: 'Allergies', value: allergiesCtrl.text),
                  if (specialInstructionsCtrl.text.trim().isNotEmpty)
                    _ReviewDetailRow(label: 'Special Instructions', value: specialInstructionsCtrl.text),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PremiumGlassCard(
              dark: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selected Platters',
                    style: AppTypography.titleMd.copyWith(color: AppColors.white, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (chosenPlatterRows.isEmpty)
                    Text(
                      'No platters selected.',
                      style: AppTypography.bodySm.copyWith(color: AppColors.white.withAlpha(140)),
                    )
                  else
                    ...chosenPlatterRows,
                ],
              ),
            ),
            const SizedBox(height: 16),
            _QuoteSummary(estimate: plattersTotal),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildCategoryChip(String? id, String name) {
    final isSelected = selectedCategoryId == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: ChoiceChip(
        label: Text(
          name,
          style: AppTypography.labelSm.copyWith(
            color: isSelected ? AppColors.charcoal : AppColors.white,
          ),
        ),
        selected: isSelected,
        selectedColor: AppColors.softBeige,
        backgroundColor: AppColors.white.withAlpha(14),
        onSelected: (val) {
          setState(() {
            selectedCategoryId = id;
          });
        },
      ),
    );
  }

  Widget _buildPlatterItemCard(MealModel meal, int quantity) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.white.withAlpha(16)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: meal.imageUrl != null && meal.imageUrl!.startsWith('http')
                ? Image.network(
                    meal.imageUrl!,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _buildPlatterFallbackImage(),
                  )
                : _buildPlatterFallbackImage(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meal.name,
                  style: AppTypography.labelLg.copyWith(color: AppColors.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${meal.price.toStringAsFixed(2)}',
                  style: AppTypography.bodySm.copyWith(color: AppColors.warmGold, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, color: AppColors.white, size: 22),
                onPressed: quantity > 0
                    ? () {
                        setState(() {
                          if (quantity == 1) {
                            selectedPlatters.remove(meal.id);
                          } else {
                            selectedPlatters[meal.id] = quantity - 1;
                          }
                        });
                      }
                    : null,
              ),
              Text(
                '$quantity',
                style: AppTypography.labelMd.copyWith(color: AppColors.white, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, color: AppColors.terracotta, size: 22),
                onPressed: () {
                  setState(() {
                    selectedPlatters[meal.id] = quantity + 1;
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlatterFallbackImage() {
    return Container(
      width: 60,
      height: 60,
      color: AppColors.white.withAlpha(20),
      child: const Icon(Icons.restaurant_menu_rounded, color: AppColors.white, size: 28),
    );
  }
}

class _ReviewDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReviewDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppTypography.caption.copyWith(color: AppColors.white.withAlpha(120)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodySm.copyWith(color: AppColors.white, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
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
  final String? joinCode;

  const _EventCard({
    required this.title,
    required this.date,
    required this.location,
    required this.guests,
    required this.status,
    this.joinCode,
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
                  if (joinCode != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.white.withAlpha(12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.vpn_key_rounded,
                            size: 14,
                            color: AppColors.warmGold,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            joinCode!,
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              Clipboard.setData(
                                  ClipboardData(text: joinCode!));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Code copied to clipboard')),
                              );
                            },
                            child: Icon(
                              Icons.copy_rounded,
                              size: 14,
                              color: AppColors.white.withAlpha(140),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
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
