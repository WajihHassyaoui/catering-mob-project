import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../shared/models/meal_model.dart';
import '../../../../../shared/utils/file_picker_helper.dart';
import '../../../../../shared/widgets/app_button.dart';
import '../../../../../shared/widgets/app_text_field.dart';
import '../../../../../shared/widgets/common_widgets.dart';
import '../../../../../shared/widgets/empty_state_widget.dart';
import '../../../../../shared/widgets/status_badge.dart';
import '../../../../client/presentation/providers/client_providers.dart';
import '../../providers/admin_providers.dart';

class AdminMealsScreen extends ConsumerStatefulWidget {
  const AdminMealsScreen({super.key});

  @override
  ConsumerState<AdminMealsScreen> createState() => _AdminMealsScreenState();
}

class _AdminMealsScreenState extends ConsumerState<AdminMealsScreen> {
  Future<void> _toggleFeatured(MealModel meal, bool val) async {
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateMeal(meal.id, isFeatured: val);
      ref.invalidate(adminMealsProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Could not update: $e'),
            backgroundColor: AppColors.errorRed));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mealsAsync = ref.watch(adminMealsProvider);
    final categories =
        ref.watch(mealCategoriesProvider).valueOrNull ?? const [];

    return Scaffold(
      backgroundColor: AppColors.charcoal,
      body: SafeArea(
        child: mealsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyStateWidget(
            icon: Icons.cloud_off_rounded,
            title: 'Could not load menu',
            message: '$e',
            actionLabel: 'Retry',
            onAction: () => ref.invalidate(adminMealsProvider),
          ),
          data: (meals) {
            final featured = meals.where((m) => m.isFeatured).length;
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pagePadding,
                AppSpacing.xl,
                AppSpacing.pagePadding,
                AppSpacing.huge,
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Menu curator',
                              style: AppTypography.displayMedium.copyWith(
                                fontSize: 34,
                                color: AppColors.white,
                              )),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            '$featured featured meals across ${categories.length} categories.',
                            style: AppTypography.bodyMd.copyWith(
                              color: AppColors.white.withAlpha(150),
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppButton(
                      label: 'Add',
                      icon: Icons.add_rounded,
                      fullWidth: false,
                      size: AppButtonSize.small,
                      onPressed: () => _showEditSheet(context, categories),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                _MenuHealth(meals: meals),
                const SizedBox(height: AppSpacing.sectionSpacing),
                const SectionHeader(
                  title: 'Editable menu',
                  subtitle:
                      'Prices, nutrition, categories, and featured status.',
                ),
                const SizedBox(height: AppSpacing.md),
                ...meals.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _MealAdminTile(
                          meal: entry.value,
                          index: entry.key,
                          onEdit: () =>
                              _showEditSheet(context, categories, entry.value),
                          onToggleFeatured: (val) =>
                              _toggleFeatured(entry.value, val),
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

  void _showEditSheet(BuildContext context, List<MealCategory> categories,
      [MealModel? meal]) {
    final presetImages = [
      {
        'url':
            'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=600',
        'label': 'Salad'
      },
      {
        'url':
            'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=600',
        'label': 'Pizza'
      },
      {
        'url':
            'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600',
        'label': 'Burger'
      },
      {
        'url':
            'https://images.unsplash.com/photo-1551183053-bf91a1d81141?w=600',
        'label': 'Cake'
      },
      {
        'url':
            'https://images.unsplash.com/photo-1544025162-d76694265947?w=600',
        'label': 'Steak'
      },
      {
        'url':
            'https://images.unsplash.com/photo-1467003909585-2f8a72700288?w=600',
        'label': 'Salmon'
      },
      {
        'url':
            'https://images.unsplash.com/photo-1547592180-85f173990554?w=600',
        'label': 'Soup'
      },
      {
        'url':
            'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=600',
        'label': 'Bowl'
      },
    ];

    final nameCtrl = TextEditingController(text: meal?.name ?? '');
    final descCtrl = TextEditingController(text: meal?.description ?? '');
    final priceCtrl = TextEditingController(
        text: meal != null ? meal.price.toStringAsFixed(2) : '');
    final calCtrl = TextEditingController(
        text: meal != null ? meal.calories.toString() : '');
    final prepCtrl = TextEditingController(
        text: meal != null ? meal.preparationTimeMinutes.toString() : '');
    final defaultImageUrl = meal?.imageUrl ?? presetImages.first['url']!;
    final imageCtrl = TextEditingController(text: defaultImageUrl);
    String currentImageUrl = defaultImageUrl;
    String selectedCategoryId =
        meal?.categoryId ?? (categories.isNotEmpty ? categories.first.id : '');
    bool isAvailable = meal?.isAvailable ?? true;
    bool isFeatured = meal?.isFeatured ?? false;
    // Dietary preferences for the meal. Offer the standard set plus any custom
    // tags this meal already carries, and pre-select the meal's current tags.
    final dietaryOptions = <String>{
      ...AppConstants.dietaryTags,
      if (meal != null) ...meal.dietaryTags,
    }.toList();
    final selectedTags = <String>{...?meal?.dietaryTags};

    AppBottomSheet.show(
      context,
      title: meal == null ? 'New meal' : 'Edit meal',
      child: StatefulBuilder(
        builder: (context, setStateSheet) => SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding,
              0,
              AppSpacing.pagePadding,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Meal Image',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.white.withAlpha(150),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: AppColors.white.withAlpha(14),
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: AppColors.white.withAlpha(24)),
                      ),
                      child: PremiumImage(
                        imageUrl: currentImageUrl,
                        width: 84,
                        height: 84,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Choose from presets:',
                              style: AppTypography.bodySm.copyWith(
                                  color: AppColors.white.withAlpha(145),
                                  fontSize: 11)),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 56,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: presetImages.length + 1,
                              itemBuilder: (context, i) {
                                if (i == 0) {
                                  return GestureDetector(
                                    onTap: () async {
                                      try {
                                        final result =
                                            await FilePickerHelper.pickImage();
                                        if (result != null) {
                                          final bytes =
                                              result['bytes'] as Uint8List;
                                          final name = result['name'] as String;
                                          final base64String =
                                              base64Encode(bytes);
                                          final extension = name
                                              .split('.')
                                              .last
                                              .toLowerCase();
                                          final mimeType = extension == 'png'
                                              ? 'image/png'
                                              : 'image/jpeg';
                                          final dataUrl =
                                              'data:$mimeType;base64,$base64String';

                                          setStateSheet(() {
                                            currentImageUrl = dataUrl;
                                            imageCtrl.text =
                                                'Uploaded image file (${(bytes.lengthInBytes / 1024).toStringAsFixed(1)} KB)';
                                          });
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text(
                                                    'Failed to pick image: $e')),
                                          );
                                        }
                                      }
                                    },
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 8),
                                      width: 56,
                                      decoration: BoxDecoration(
                                        color: AppColors.oliveLight,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: AppColors.oliveGreen
                                              .withAlpha(80),
                                          width: 1,
                                        ),
                                      ),
                                      child: const Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.add_a_photo_outlined,
                                              size: 20,
                                              color: AppColors.oliveGreen),
                                          SizedBox(height: 2),
                                          Text('Upload',
                                              style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.oliveGreen,
                                              )),
                                        ],
                                      ),
                                    ),
                                  );
                                }

                                final preset = presetImages[i - 1];
                                final isSelected =
                                    currentImageUrl == preset['url'];
                                return GestureDetector(
                                  onTap: () {
                                    setStateSheet(() {
                                      currentImageUrl = preset['url']!;
                                      imageCtrl.text = currentImageUrl;
                                    });
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    width: 56,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isSelected
                                            ? AppColors.oliveGreen
                                            : Colors.transparent,
                                        width: 2,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.network(
                                        preset['url']!,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                const Icon(Icons.broken_image,
                                                    size: 16),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Or paste custom image URL',
                  hint: 'https://images.unsplash.com/...',
                  controller: imageCtrl,
                  prefixIcon: Icons.link_rounded,
                  onChanged: (val) {
                    setStateSheet(() {
                      currentImageUrl = val.trim();
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Meal Name',
                  hint: 'Mediterranean Grain Bowl',
                  controller: nameCtrl,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Description',
                  hint: 'Fresh ingredients, dressing...',
                  controller: descCtrl,
                  maxLines: 2,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Price (\$)',
                        hint: '15.50',
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppTextField(
                        label: 'Calories',
                        hint: '500',
                        controller: calCtrl,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Prep Time (min)',
                        hint: '12',
                        controller: prepCtrl,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Category',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.white.withAlpha(150),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.white.withAlpha(14),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(
                                color: AppColors.white.withAlpha(24),
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: selectedCategoryId.isEmpty
                                    ? null
                                    : selectedCategoryId,
                                isExpanded: true,
                                items: categories.map((cat) {
                                  return DropdownMenuItem<String>(
                                    value: cat.id,
                                    child: Text(
                                      cat.name,
                                      style: AppTypography.bodySm.copyWith(
                                        color: AppColors.white,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setStateSheet(() {
                                      selectedCategoryId = val;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Dietary preferences',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.white.withAlpha(150),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                    'Tag this meal so diners with food preferences can find it.',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.white.withAlpha(145),
                      fontSize: 11,
                    )),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tag in dietaryOptions)
                      FilterChip(
                        label: Text(tag),
                        selected: selectedTags.contains(tag),
                        onSelected: (sel) => setStateSheet(() {
                          if (sel) {
                            selectedTags.add(tag);
                          } else {
                            selectedTags.remove(tag);
                          }
                        }),
                        backgroundColor: AppColors.charcoal,
                        selectedColor: AppColors.oliveLight,
                        checkmarkColor: AppColors.oliveGreen,
                        side: BorderSide(
                          color: selectedTags.contains(tag)
                              ? AppColors.oliveGreen
                              : AppColors.softBorder,
                        ),
                        labelStyle: AppTypography.bodySm.copyWith(
                          color: selectedTags.contains(tag)
                              ? AppColors.oliveGreen
                              : AppColors.mutedText,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.circle,
                            size: 12, color: AppColors.oliveGreen),
                        const SizedBox(width: 8),
                        Text(
                          'Available',
                          style: AppTypography.bodySm
                              .copyWith(color: AppColors.white),
                        ),
                      ],
                    ),
                    Switch(
                      value: isAvailable,
                      onChanged: (val) {
                        setStateSheet(() {
                          isAvailable = val;
                        });
                      },
                      activeThumbColor: AppColors.oliveGreen,
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            size: 16, color: AppColors.warmGold),
                        const SizedBox(width: 8),
                        Text(
                          'Featured',
                          style: AppTypography.bodySm
                              .copyWith(color: AppColors.white),
                        ),
                      ],
                    ),
                    Switch(
                      value: isFeatured,
                      onChanged: (val) {
                        setStateSheet(() {
                          isFeatured = val;
                        });
                      },
                      activeThumbColor: AppColors.warmGold,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: meal == null ? 'Create Meal' : 'Save Changes',
                  icon: Icons.save_outlined,
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Please enter a meal name')),
                      );
                      return;
                    }
                    if (selectedCategoryId.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Please choose a category')),
                      );
                      return;
                    }
                    final parsedPrice =
                        double.tryParse(priceCtrl.text) ?? 15.00;
                    final parsedCals = int.tryParse(calCtrl.text) ?? 450;
                    final parsedPrep = int.tryParse(prepCtrl.text) ?? 15;
                    final name = nameCtrl.text.trim();
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.pop(context);
                    try {
                      final repo = ref.read(adminRepositoryProvider);
                      if (meal != null) {
                        await repo.updateMeal(
                          meal.id,
                          name: name,
                          description: descCtrl.text.trim(),
                          price: parsedPrice,
                          categoryId: selectedCategoryId,
                          calories: parsedCals,
                          preparationTimeMinutes: parsedPrep,
                          isAvailable: isAvailable,
                          isFeatured: isFeatured,
                          imageUrl: currentImageUrl.trim(),
                          dietaryTags: selectedTags.toList(),
                        );
                      } else {
                        await repo.createMeal(
                          name: name,
                          description: descCtrl.text.trim(),
                          price: parsedPrice,
                          categoryId: selectedCategoryId,
                          calories: parsedCals,
                          preparationTimeMinutes: parsedPrep,
                          isAvailable: isAvailable,
                          isFeatured: isFeatured,
                          imageUrl: currentImageUrl.trim(),
                          dietaryTags: selectedTags.toList(),
                        );
                      }
                      ref.invalidate(adminMealsProvider);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(meal == null
                              ? 'Meal "$name" created.'
                              : 'Changes saved for "$name".'),
                          backgroundColor: AppColors.oliveGreen,
                        ),
                      );
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Could not save meal: $e'),
                          backgroundColor: AppColors.errorRed,
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }
}

class _MenuHealth extends StatelessWidget {
  final List<MealModel> meals;

  const _MenuHealth({required this.meals});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: DashboardStatCard(
            icon: Icons.restaurant_menu_rounded,
            value: '${meals.length}',
            title: 'Menu items',
            color: AppColors.oliveGreen,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: DashboardStatCard(
            icon: Icons.auto_awesome_rounded,
            value: '${meals.where((m) => m.isFeatured).length}',
            title: 'Featured',
            color: AppColors.warmGold,
          ),
        ),
      ],
    );
  }
}

class _MealAdminTile extends StatelessWidget {
  final MealModel meal;
  final int index;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggleFeatured;

  const _MealAdminTile({
    required this.meal,
    required this.index,
    required this.onEdit,
    required this.onToggleFeatured,
  });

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
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              PremiumImage(
                imageUrl: meal.imageUrl,
                width: 72,
                height: 72,
                borderRadius: BorderRadius.circular(18),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(meal.name,
                        style: AppTypography.titleMd
                            .copyWith(color: AppColors.white),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    Text(
                      meal.categoryName ?? meal.categoryId,
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.white.withAlpha(145),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        InfoPill(
                            icon: Icons.payments_outlined,
                            label: meal.formattedPrice,
                            color: AppColors.terracotta),
                        InfoPill(
                            icon: Icons.local_fire_department_rounded,
                            label: '${meal.calories} cal',
                            color: AppColors.warmGold),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                icon: Icon(Icons.edit_outlined,
                    color: AppColors.white.withAlpha(145)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              StatusBadge.fromStatus(meal.isAvailable ? 'active' : 'inactive',
                  size: BadgeSize.small),
              const Spacer(),
              Text('Featured',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.white.withAlpha(145),
                  )),
              Switch(
                value: meal.isFeatured,
                onChanged: onToggleFeatured,
                activeThumbColor: AppColors.warmGold,
                activeTrackColor: AppColors.goldLight,
              ),
            ],
          ),
        ],
      ),
    )
        .animate()
        .fade(delay: Duration(milliseconds: index * 45), duration: 240.ms);
  }
}
