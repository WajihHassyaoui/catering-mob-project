import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_typography.dart';
import '../../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../../shared/models/user_model.dart';
import '../../../../../shared/widgets/premium_components.dart';
import '../../providers/profile_providers.dart';

ImageProvider? _getAvatarImage(String? url) {
  if (url == null || url.isEmpty) return null;
  if (url.startsWith('http')) {
    return NetworkImage(url);
  }
  if (url.startsWith('data:image/')) {
    try {
      final base64Content = url.split(',').last;
      return MemoryImage(base64Decode(base64Content));
    } catch (_) {
      return null;
    }
  }
  return null;
}

class ClientProfileScreen extends ConsumerWidget {
  const ClientProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    if (user == null) {
      return const PremiumScaffold(
        dark: true,
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.warmGold,
          ),
        ),
      );
    }
    final canPop = Navigator.canPop(context);

    return PremiumScaffold(
      dark: true,
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 132),
          children: [
            _ProfileTopBar(
              canPop: canPop,
              onBack: () => Navigator.pop(context),
            ),
            const SizedBox(height: 18),
            _ProfileHero(user: user)
                .animate()
                .fade(duration: 320.ms)
                .slideY(begin: .04),
            const SizedBox(height: 18),
            _StatsRow(user: user)
                .animate()
                .fade(delay: 70.ms)
                .slideY(begin: .035),
            if (user.role == 'client') ...[
              const SizedBox(height: 24),
              const _SectionTitle(
                title: 'Meal preferences',
                subtitle: 'Keep recommendations aligned with your routine.',
              ),
              const SizedBox(height: 12),
              const _PreferenceCard(),
            ],
            if (user.role != 'admin') ...[
              const SizedBox(height: 24),
              _SectionTitle(
                title: user.role == 'company'
                    ? 'Company administration'
                    : 'Company workspace',
                subtitle: user.role == 'company'
                    ? 'Manage your Platter corporate account.'
                    : 'Benefits, invites, and team lunch access.',
              ),
              const SizedBox(height: 12),
              _CompanyCard(user: user),
            ],
            const SizedBox(height: 24),
            const _SectionTitle(
              title: 'Account',
              subtitle: 'Your saved places, favorites, support, and policies.',
            ),
            const SizedBox(height: 12),
            _SettingsPanel(role: user.role),
            const SizedBox(height: 22),
            PremiumButton(
              label: 'Log out',
              secondary: true,
              icon: Icons.logout_rounded,
              onPressed: () => _confirmLogout(context, ref),
            ),
            const SizedBox(height: 20),
            Text(
              'Platter Catering v1.0.0',
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                color: AppColors.white.withAlpha(115),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.charcoal,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: AppColors.white.withAlpha(26)),
        ),
        title: Text(
          'Log out',
          style: AppTypography.headingSm.copyWith(color: AppColors.white),
        ),
        content: Text(
          'Are you sure you want to leave this session?',
          style: AppTypography.bodyMd.copyWith(
            color: AppColors.white.withAlpha(160),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: PremiumButton(
                  label: 'Cancel',
                  secondary: true,
                  onPressed: () => Navigator.pop(dialogContext),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PremiumButton(
                  label: 'Log out',
                  onPressed: () async {
                    Navigator.pop(dialogContext);
                    await ref.read(authProvider.notifier).logout();
                    if (context.mounted) context.go('/login');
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

class _ProfileTopBar extends StatelessWidget {
  final bool canPop;
  final VoidCallback onBack;

  const _ProfileTopBar({
    required this.canPop,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          if (canPop) ...[
            IconButton.filled(
              onPressed: onBack,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.white.withAlpha(16),
                foregroundColor: AppColors.white,
              ),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profile',
                  style: AppTypography.headingMd.copyWith(
                    color: AppColors.white,
                    fontSize: 30,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Preferences, workspace, and saved lunch settings',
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
            child: const Icon(Icons.person_rounded, color: AppColors.warmGold),
          ),
        ],
      );
}

class _ProfileHero extends StatelessWidget {
  final UserModel user;

  const _ProfileHero({required this.user});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: SizedBox(
          height: 214,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/platter_hero.png',
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x66182019),
                      Color(0xB81A211B),
                      Color(0xF0182019),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                top: 16,
                child: Row(
                  children: [
                    _ProfilePill(
                      icon: Icons.verified_rounded,
                      label: user.isEmailVerified ? 'Verified' : 'Pending',
                    ),
                    const SizedBox(width: 8),
                    _ProfilePill(
                      icon: user.companyId == null
                          ? Icons.person_outline_rounded
                          : Icons.business_rounded,
                      label: user.companyId == null
                          ? 'Personal'
                          : 'Company member',
                    ),
                    const Spacer(),
                    IconButton.filled(
                      onPressed: () =>
                          context.push('/${user.role}/profile/edit'),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.white.withAlpha(24),
                        foregroundColor: AppColors.white,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 19),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 18,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppColors.terracotta,
                      backgroundImage: _getAvatarImage(user.avatarUrl),
                      child: _getAvatarImage(user.avatarUrl) != null
                          ? null
                          : Text(
                              user.initials,
                              style: AppTypography.headingMd.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.headingSm.copyWith(
                              color: AppColors.white,
                              fontSize: 25,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            user.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.white.withAlpha(180),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _ProfilePill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ProfilePill({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.charcoal.withAlpha(175),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: AppColors.white.withAlpha(38)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.warmGold),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.labelSm.copyWith(color: AppColors.white),
            ),
          ],
        ),
      );
}

class _StatsRow extends StatelessWidget {
  final UserModel user;

  const _StatsRow({required this.user});

  @override
  Widget build(BuildContext context) {
    final List<(String, String, IconData)> stats;

    if (user.role == 'company') {
      stats = [
        ('Company', 'Role', Icons.business_rounded),
        ('Admin', 'Access', Icons.admin_panel_settings_rounded),
        (
          user.isEmailVerified ? 'Verified' : 'Pending',
          'Email',
          Icons.mark_email_read_outlined
        ),
      ];
    } else if (user.role == 'admin') {
      stats = [
        ('Platform', 'Console', Icons.dashboard_customize_rounded),
        ('Admin', 'Role', Icons.shield_outlined),
        ('Global', 'Scope', Icons.public_rounded),
      ];
    } else {
      stats = [
        (
          user.companyId != null ? 'Linked' : 'Personal',
          'Account',
          Icons.badge_outlined
        ),
        (
          '${user.dietaryPreferences.length}',
          'Preferences',
          Icons.restaurant_menu_rounded
        ),
        (
          user.isEmailVerified ? 'Verified' : 'Pending',
          'Email',
          Icons.mark_email_read_outlined
        ),
      ];
    }

    return PremiumGlassCard(
      dark: true,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: stats.asMap().entries.map((entry) {
          final stat = entry.value;
          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Icon(stat.$3, color: AppColors.sageGreen, size: 20),
                      const SizedBox(height: 7),
                      FittedBox(
                        child: Text(
                          stat.$1,
                          style: AppTypography.headingSm.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        stat.$2,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.white.withAlpha(145),
                        ),
                      ),
                    ],
                  ),
                ),
                if (entry.key < stats.length - 1)
                  Container(
                    width: 1,
                    height: 52,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    color: AppColors.white.withAlpha(22),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _SectionTitle({
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.headingSm.copyWith(color: AppColors.white),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle!,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.white.withAlpha(140),
              ),
            ),
          ],
        ],
      );
}

class _PreferenceCard extends ConsumerWidget {
  const _PreferenceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activePreferences =
        ref.watch(dietaryPreferencesProvider).valueOrNull ?? const [];

    return PremiumGlassCard(
      dark: true,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (activePreferences.isEmpty)
            Text(
              'No dietary preferences selected yet.',
              style: AppTypography.bodySm.copyWith(
                color: AppColors.white.withAlpha(155),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: activePreferences
                  .map((preference) => _PreferenceTag(preference))
                  .toList(),
            ),
          const SizedBox(height: 18),
          PremiumButton(
            label: 'Update preferences',
            icon: Icons.tune_rounded,
            onPressed: () => _showPreferencesBottomSheet(
              context,
              ref,
              activePreferences,
            ),
          ),
        ],
      ),
    );
  }

  void _showPreferencesBottomSheet(
    BuildContext context,
    WidgetRef ref,
    List<String> currentPrefs,
  ) {
    final availablePrefs = [
      'High Protein',
      'Gluten-Free',
      'Halal',
      'No Peanuts',
      'Vegan',
      'Vegetarian',
      'Keto',
      'Low Carb',
    ];
    final tempPrefs = List<String>.from(currentPrefs);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: PremiumGlassCard(
                  dark: true,
                  radius: 28,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Dietary Preferences',
                              style: AppTypography.headingSm.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            color: AppColors.white,
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Select preferences to customize your food experience.',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.white.withAlpha(150),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          children: availablePrefs.map((preference) {
                            final isSelected = tempPrefs.contains(preference);
                            return CheckboxListTile(
                              activeColor: AppColors.terracotta,
                              checkColor: AppColors.white,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                preference,
                                style: AppTypography.titleSm.copyWith(
                                  color: AppColors.white,
                                ),
                              ),
                              value: isSelected,
                              onChanged: (value) {
                                setModalState(() {
                                  if (value == true) {
                                    tempPrefs.add(preference);
                                  } else {
                                    tempPrefs.remove(preference);
                                  }
                                });
                                ref
                                    .read(dietaryPreferencesProvider.notifier)
                                    .updatePreferences(tempPrefs);
                              },
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      PremiumButton(
                        label: 'Save & Apply',
                        icon: Icons.check_rounded,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _PreferenceTag extends StatelessWidget {
  final String label;

  const _PreferenceTag(this.label);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.sageGreen.withAlpha(35),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: AppColors.sageGreen.withAlpha(60)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.eco_rounded, size: 14, color: AppColors.sageGreen),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.labelSm.copyWith(
                color: AppColors.sageGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
}

class _CompanyCard extends StatelessWidget {
  final UserModel user;

  const _CompanyCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final isCompany = user.role == 'company';
    final linked = user.companyId != null;
    return PremiumGlassCard(
      dark: true,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: (isCompany ? AppColors.sageGreen : AppColors.terracotta)
                  .withAlpha(35),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: (isCompany ? AppColors.sageGreen : AppColors.terracotta)
                    .withAlpha(70),
              ),
            ),
            child: Icon(
              isCompany
                  ? Icons.admin_panel_settings_rounded
                  : Icons.business_rounded,
              color: isCompany ? AppColors.sageGreen : AppColors.terracotta,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCompany
                      ? 'Company workspace'
                      : (linked ? 'Company member' : 'Join a company'),
                  style: AppTypography.titleMd.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isCompany
                      ? 'You administer this corporate workspace.'
                      : (linked
                          ? 'Linked to your company benefits.'
                          : 'Enter an invite code to connect benefits.'),
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.white.withAlpha(150),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_rounded,
            color: AppColors.white.withAlpha(120),
          ),
        ],
      ),
    );
  }
}

class _SettingsPanel extends StatelessWidget {
  final String role;

  const _SettingsPanel({required this.role});

  @override
  Widget build(BuildContext context) {
    final List<(IconData, String, String, VoidCallback)> tiles;

    if (role == 'company') {
      tiles = [
        (
          Icons.people_outline_rounded,
          'Manage members',
          'Invite and manage team members',
          () => context.push('/company/members/invite'),
        ),
        (
          Icons.receipt_long_outlined,
          'Billing & Invoices',
          'View and download invoices',
          () {},
        ),
        (Icons.help_outline_rounded, 'Support', 'Get help from Platter', () {}),
        (Icons.policy_outlined, 'Privacy', 'Terms and policies', () {}),
      ];
    } else if (role == 'admin') {
      tiles = [
        (
          Icons.business_outlined,
          'Companies administration',
          'Approve and review company workspaces',
          () {},
        ),
        (
          Icons.restaurant_menu_outlined,
          'Menu editor',
          'Add, edit or disable menu items',
          () {},
        ),
        (
          Icons.help_outline_rounded,
          'Support',
          'System support tickets',
          () {}
        ),
        (Icons.policy_outlined, 'Privacy & Rules', 'Global policies', () {}),
      ];
    } else {
      tiles = [
        (
          Icons.location_on_outlined,
          'Delivery addresses',
          'Office and saved locations',
          () => context.push('/client/profile/addresses'),
        ),
        (
          Icons.favorite_outline_rounded,
          'Favorite meals',
          'Fast reorder shortcuts',
          () => context.push('/client/profile/favorites'),
        ),
        (
          Icons.rate_review_outlined,
          'My reviews',
          'Meal ratings and comments',
          () => context.push('/client/profile/reviews'),
        ),
        (Icons.help_outline_rounded, 'Support', 'Get help from Platter', () {}),
        (Icons.policy_outlined, 'Privacy', 'Terms and policies', () {}),
      ];
    }

    return PremiumGlassCard(
      dark: true,
      padding: EdgeInsets.zero,
      child: Column(
        children: List.generate(tiles.length, (index) {
          final tile = tiles[index];
          return Column(
            children: [
              _SettingsTile(
                icon: tile.$1,
                title: tile.$2,
                subtitle: tile.$3,
                onTap: tile.$4,
              ),
              if (index < tiles.length - 1)
                Divider(
                  height: 1,
                  indent: 74,
                  color: AppColors.white.withAlpha(20),
                ),
            ],
          );
        }),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.white.withAlpha(16),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.white.withAlpha(24)),
          ),
          child: Icon(icon, size: 20, color: AppColors.sageGreen),
        ),
        title: Text(
          title,
          style: AppTypography.titleSm.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: AppTypography.bodySm.copyWith(
            color: AppColors.white.withAlpha(140),
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          size: 14,
          color: AppColors.white.withAlpha(105),
        ),
      );
}
