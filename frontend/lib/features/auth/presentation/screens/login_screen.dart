import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/premium_auth_components.dart';
import '../../../../shared/widgets/premium_components.dart';
import '../providers/auth_provider.dart';

const _loginRoles = [
  _LoginRole(
    id: 'client',
    label: 'Client',
    subtitle: 'Order meals',
    email: 'client@platter.com',
    password: 'Password123!',
    icon: Icons.person_outline_rounded,
    color: AppColors.sageGreen,
  ),
  _LoginRole(
    id: 'company',
    label: 'Company',
    subtitle: 'Manage teams',
    email: 'company@platter.com',
    password: 'Password123!',
    icon: Icons.business_center_outlined,
    color: AppColors.warmGold,
  ),
  _LoginRole(
    id: 'admin',
    label: 'Admin',
    subtitle: 'Run ops',
    email: 'admin@platter.com',
    password: 'Admin123!',
    icon: Icons.admin_panel_settings_outlined,
    color: AppColors.terracotta,
  ),
];

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  String _activeRole = 'client';
  bool _rememberMe = false;

  _LoginRole get _selectedRole =>
      _loginRoles.firstWhere((role) => role.id == _activeRole);

  @override
  void initState() {
    super.initState();
    _applyRoleCredentials(_selectedRole);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _applyRoleCredentials(_LoginRole role) {
    _emailCtrl.text = role.email;
    _passCtrl.text = role.password;
  }

  void _onRoleChanged(String roleId) {
    final role = _loginRoles.firstWhere((role) => role.id == roleId);
    setState(() {
      _activeRole = roleId;
      _applyRoleCredentials(role);
    });
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    await ref.read(authProvider.notifier).login(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text,
        );

    if (!mounted) return;
    final auth = ref.read(authProvider);
    if (auth.isAuthenticated && auth.user != null) {
      switch (auth.user!.role) {
        case 'client':
          context.go('/client');
        case 'company':
          context.go('/company');
        case 'admin':
          context.go('/admin');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return PremiumAuthScaffold(
      dark: true,
      body: Stack(
        children: [
          Positioned(
            top: AppSpacing.sm,
            left: AppSpacing.sm,
            child: _GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back to onboarding',
              onPressed: () => context.go('/onboarding'),
            ).animate().fade(duration: 260.ms),
          ),
          Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 860;
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.pagePadding,
                    AppSpacing.xxl,
                    AppSpacing.pagePadding,
                    AppSpacing.huge + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isWide ? 1080 : 470,
                    ),
                    child: isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                flex: 11,
                                child: _LoginHeroPanel(role: _selectedRole),
                              ),
                              const SizedBox(width: 28),
                              Expanded(
                                flex: 9,
                                child: _LoginFormCard(
                                  formKey: _formKey,
                                  auth: auth,
                                  activeRole: _activeRole,
                                  selectedRole: _selectedRole,
                                  emailCtrl: _emailCtrl,
                                  passCtrl: _passCtrl,
                                  rememberMe: _rememberMe,
                                  onRememberChanged: (value) {
                                    setState(() => _rememberMe = value);
                                  },
                                  onRoleChanged: _onRoleChanged,
                                  onLogin: _login,
                                ),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              _CompactBrandHeader(role: _selectedRole),
                              const SizedBox(height: AppSpacing.xl),
                              _LoginFormCard(
                                formKey: _formKey,
                                auth: auth,
                                activeRole: _activeRole,
                                selectedRole: _selectedRole,
                                emailCtrl: _emailCtrl,
                                passCtrl: _passCtrl,
                                rememberMe: _rememberMe,
                                onRememberChanged: (value) {
                                  setState(() => _rememberMe = value);
                                },
                                onRoleChanged: _onRoleChanged,
                                onLogin: _login,
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              const _TrustBadges(),
                            ],
                          ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginFormCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final AuthState auth;
  final String activeRole;
  final _LoginRole selectedRole;
  final TextEditingController emailCtrl;
  final TextEditingController passCtrl;
  final bool rememberMe;
  final ValueChanged<bool> onRememberChanged;
  final ValueChanged<String> onRoleChanged;
  final Future<void> Function() onLogin;

  const _LoginFormCard({
    required this.formKey,
    required this.auth,
    required this.activeRole,
    required this.selectedRole,
    required this.emailCtrl,
    required this.passCtrl,
    required this.rememberMe,
    required this.onRememberChanged,
    required this.onRoleChanged,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      dark: true,
      radius: 34,
      padding: const EdgeInsets.all(22),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _LoginCardHeader(role: selectedRole),
            const SizedBox(height: AppSpacing.xl),
            _PremiumRoleSwitcher(
              activeRole: activeRole,
              onRoleChanged: onRoleChanged,
            ).animate().fade(delay: 80.ms, duration: 260.ms),
            const SizedBox(height: AppSpacing.lg),
            _DemoCredentialStrip(role: selectedRole)
                .animate()
                .fade(delay: 130.ms, duration: 260.ms)
                .slideY(begin: .04, end: 0),
            const SizedBox(height: AppSpacing.lg),
            PremiumTextField(
              label: 'Work email',
              hint: 'you@company.com',
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              prefixIcon: Icons.alternate_email_rounded,
              validator: AppValidators.email,
              dark: true,
            ).animate().fade(delay: 170.ms, duration: 260.ms),
            const SizedBox(height: AppSpacing.md),
            PremiumPasswordField(
              label: 'Password',
              controller: passCtrl,
              textInputAction: TextInputAction.done,
              validator: (value) => value == null || value.isEmpty
                  ? 'Password is required.'
                  : null,
              onSubmitted: (_) => onLogin(),
              dark: true,
            ).animate().fade(delay: 210.ms, duration: 260.ms),
            const SizedBox(height: AppSpacing.md),
            _LoginOptionsRow(
              rememberMe: rememberMe,
              onRememberChanged: onRememberChanged,
            ).animate().fade(delay: 250.ms, duration: 260.ms),
            if (auth.error != null) ...[
              const SizedBox(height: AppSpacing.md),
              _ErrorBanner(error: auth.error!),
            ],
            const SizedBox(height: AppSpacing.xl),
            PremiumAuthButton(
              label: 'Access workspace',
              icon: Icons.arrow_forward_rounded,
              onPressed: auth.isLoading ? null : onLogin,
              isLoading: auth.isLoading,
            ).animate().fade(delay: 300.ms, duration: 260.ms),
            const SizedBox(height: AppSpacing.lg),
            _CreateAccountPrompt()
                .animate()
                .fade(delay: 350.ms, duration: 260.ms),
          ],
        ),
      ),
    ).animate().fade(duration: 350.ms).slideY(begin: .035, end: 0);
  }
}

class _LoginCardHeader extends StatelessWidget {
  final _LoginRole role;

  const _LoginCardHeader({required this.role});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back',
                style: AppTypography.headingMd.copyWith(
                  color: AppColors.white,
                  fontSize: 30,
                  height: 1.08,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sign in to coordinate meals, catering, budgets, and operations from one polished workspace.',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.white.withAlpha(155),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: role.color.withAlpha(35),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: role.color.withAlpha(75)),
          ),
          child: Icon(role.icon, color: role.color, size: 24),
        ),
      ],
    );
  }
}

class _PremiumRoleSwitcher extends StatelessWidget {
  final String activeRole;
  final ValueChanged<String> onRoleChanged;

  const _PremiumRoleSwitcher({
    required this.activeRole,
    required this.onRoleChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(12),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.white.withAlpha(22)),
      ),
      child: Row(
        children: _loginRoles.map((role) {
          final selected = activeRole == role.id;
          return Expanded(
            child: GestureDetector(
              onTap: () => onRoleChanged(role.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color:
                      selected ? AppColors.creamBackground : Colors.transparent,
                  borderRadius: BorderRadius.circular(19),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: role.color.withAlpha(36),
                            blurRadius: 18,
                            offset: const Offset(0, 10),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      role.icon,
                      size: 18,
                      color: selected ? AppColors.charcoal : role.color,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      role.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(
                        color: selected
                            ? AppColors.charcoal
                            : AppColors.white.withAlpha(210),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      role.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: selected
                            ? AppColors.mutedText
                            : AppColors.white.withAlpha(110),
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DemoCredentialStrip extends StatelessWidget {
  final _LoginRole role;

  const _DemoCredentialStrip({required this.role});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.charcoal.withAlpha(170),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.white.withAlpha(22)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: role.color.withAlpha(34),
              borderRadius: BorderRadius.circular(14),
            ),
            child:
                Icon(Icons.verified_user_outlined, color: role.color, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${role.label} demo workspace',
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  role.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.white.withAlpha(130),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.white.withAlpha(12),
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              'Ready',
              style: AppTypography.labelSm.copyWith(
                color: AppColors.warmGold,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginOptionsRow extends StatelessWidget {
  final bool rememberMe;
  final ValueChanged<bool> onRememberChanged;

  const _LoginOptionsRow({
    required this.rememberMe,
    required this.onRememberChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => onRememberChanged(!rememberMe),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 21,
                height: 21,
                decoration: BoxDecoration(
                  color: rememberMe ? AppColors.warmGold : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: rememberMe
                        ? AppColors.warmGold
                        : AppColors.white.withAlpha(55),
                  ),
                ),
                child: rememberMe
                    ? const Icon(
                        Icons.check_rounded,
                        color: AppColors.charcoal,
                        size: 15,
                      )
                    : null,
              ),
              const SizedBox(width: 9),
              Text(
                'Remember me',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.white.withAlpha(185),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        TextButton(
          onPressed: () => context.push('/forgot-password'),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            'Forgot password?',
            style: AppTypography.labelMd.copyWith(
              color: AppColors.warmGold,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _CreateAccountPrompt extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            "New to Platter?",
            style: AppTypography.bodySm.copyWith(
              color: AppColors.white.withAlpha(145),
            ),
          ),
          TextButton(
            onPressed: () => context.go('/choose-role'),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Create a premium account',
              style: AppTypography.labelMd.copyWith(
                color: AppColors.warmGold,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginHeroPanel extends StatelessWidget {
  final _LoginRole role;

  const _LoginHeroPanel({required this.role});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 620,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(38),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/platter_hero.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.charcoal.withAlpha(250),
                          AppColors.charcoal.withAlpha(160),
                          AppColors.charcoal.withAlpha(235),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(38),
                border: Border.all(color: AppColors.white.withAlpha(30)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _BrandLockup(),
                const Spacer(),
                _HeroStatusPill(role: role),
                const SizedBox(height: 18),
                Text(
                  'Corporate catering,\ncrafted like hospitality.',
                  style: AppTypography.displayMedium.copyWith(
                    color: AppColors.creamBackground,
                    fontSize: 45,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Premium meals, group lunches, budget controls, and catering operations in one calm, cinematic workspace.',
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.white.withAlpha(170),
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 24),
                const Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _HeroMetric(
                      value: '18m',
                      label: 'avg setup',
                      icon: Icons.timer_outlined,
                    ),
                    _HeroMetric(
                      value: '4.9',
                      label: 'team rating',
                      icon: Icons.star_rounded,
                    ),
                    _HeroMetric(
                      value: '99%',
                      label: 'on-time',
                      icon: Icons.local_shipping_outlined,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fade(duration: 420.ms).slideX(begin: -.025, end: 0);
  }
}

class _CompactBrandHeader extends StatelessWidget {
  final _LoginRole role;

  const _CompactBrandHeader({required this.role});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _BrandLockup(centered: true),
        const SizedBox(height: AppSpacing.lg),
        _HeroStatusPill(role: role),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Fresh meals for teams',
          textAlign: TextAlign.center,
          style: AppTypography.displayMedium.copyWith(
            color: AppColors.creamBackground,
            fontSize: 38,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Sign in to your Platter workspace.',
          textAlign: TextAlign.center,
          style: AppTypography.bodySm.copyWith(
            color: AppColors.white.withAlpha(150),
          ),
        ),
      ],
    ).animate().fade(duration: 350.ms).slideY(begin: -.04, end: 0);
  }
}

class _BrandLockup extends StatelessWidget {
  final bool centered;

  const _BrandLockup({this.centered = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment:
          centered ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.warmGold.withAlpha(55),
                AppColors.terracotta.withAlpha(28),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.warmGold.withAlpha(100)),
          ),
          child: const Icon(Icons.spa_outlined, color: AppColors.warmGold),
        ),
        const SizedBox(width: 13),
        Column(
          crossAxisAlignment:
              centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            Text(
              'Platter',
              style: AppTypography.headingMd.copyWith(
                color: AppColors.white,
                height: 1,
              ),
            ),
            Text(
              'C A T E R I N G',
              style: AppTypography.overline.copyWith(
                color: AppColors.warmGold,
                fontSize: 9,
                letterSpacing: 2.6,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroStatusPill extends StatelessWidget {
  final _LoginRole role;

  const _HeroStatusPill({required this.role});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(16),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColors.white.withAlpha(28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(role.icon, size: 16, color: role.color),
          const SizedBox(width: 8),
          Text(
            '${role.label} workspace selected',
            style: AppTypography.labelSm.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const _HeroMetric({
    required this.value,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 126,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(16),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.white.withAlpha(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.warmGold, size: 18),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTypography.headingSm.copyWith(color: AppColors.white),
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
}

class _TrustBadges extends StatelessWidget {
  const _TrustBadges();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        _BadgeItem(icon: Icons.verified_outlined, label: 'Secure workspace'),
        _BadgeItem(icon: Icons.eco_outlined, label: 'Quality ingredients'),
        _BadgeItem(icon: Icons.business_outlined, label: 'Corporate ready'),
      ],
    );
  }
}

class _BadgeItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _BadgeItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(12),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColors.white.withAlpha(22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.warmGold),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.white.withAlpha(175),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _GlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.white.withAlpha(16),
        foregroundColor: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.white.withAlpha(24)),
        ),
      ),
      icon: Icon(icon),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String error;

  const _ErrorBanner({required this.error});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.errorRed.withAlpha(24),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.errorRed.withAlpha(82)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppColors.errorRed,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              error,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginRole {
  final String id;
  final String label;
  final String subtitle;
  final String email;
  final String password;
  final IconData icon;
  final Color color;

  const _LoginRole({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.email,
    required this.password,
    required this.icon,
    required this.color,
  });
}
