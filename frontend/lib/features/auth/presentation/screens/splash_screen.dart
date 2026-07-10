import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(milliseconds: 2200));
    if (!mounted) return;

    final auth = ref.read(authProvider);
    if (auth.status == AuthStatus.initial ||
        auth.status == AuthStatus.loading) {
      await Future.delayed(const Duration(milliseconds: 800));
    }

    if (!mounted) return;
    final current = ref.read(authProvider);

    if (current.isAuthenticated && current.user != null) {
      switch (current.user!.role) {
        case 'client':
          context.go('/client');
          break;
        case 'company':
          context.go('/company');
          break;
        case 'admin':
          context.go('/admin');
          break;
        default:
          context.go('/onboarding');
      }
    } else {
      context.go('/onboarding');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.charcoal,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(.2, -.2),
            radius: 1.1,
            colors: [Color(0xFF39473B), AppColors.charcoal],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.spa_outlined,
                      color: AppColors.warmGold, size: 58)
                  .animate()
                  .scale(
                    begin: const Offset(0.8, 0.8),
                    duration: 800.ms,
                    curve: Curves.easeOutCubic,
                  )
                  .fade(duration: 600.ms),
              const SizedBox(height: 18),
              Text(
                'Platter',
                style: AppTypography.displayMedium.copyWith(
                  color: AppColors.white,
                  fontSize: 46,
                ),
              ).animate().fade(delay: 200.ms),
              Text(
                'C A T E R I N G',
                style: AppTypography.overline.copyWith(
                  color: AppColors.warmGold,
                  letterSpacing: 4,
                ),
              ).animate().fade(delay: 320.ms),
              const SizedBox(height: 18),
              Text(
                'Fresh meals for remarkable teams',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.white.withAlpha(170),
                  letterSpacing: 0,
                ),
              ).animate().fade(delay: 700.ms, duration: 400.ms),
              const SizedBox(height: 80),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.warmGold.withAlpha(180),
                ),
              ).animate().fade(delay: 1000.ms, duration: 400.ms),
            ],
          ),
        ),
      ),
    );
  }
}
