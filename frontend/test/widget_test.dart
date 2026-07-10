import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platter_catering/app/app.dart';
import 'package:platter_catering/app/theme.dart';
import 'package:platter_catering/features/auth/presentation/screens/onboarding_screen.dart';
import 'package:platter_catering/features/client/presentation/providers/client_providers.dart';
import 'package:platter_catering/features/client/presentation/screens/home/client_home_screen.dart';

void main() {
  testWidgets('Platter app starts on the splash screen', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: PlatterCateringApp(),
      ),
    );
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(
      find.text('Fresh meals for remarkable teams'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text('Fresh meals\nfor teams'), findsOneWidget);
    expect(find.text('Start Order'), findsOneWidget);
  });

  testWidgets('premium onboarding fits a compact phone viewport',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const OnboardingScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fresh meals\nfor teams'), findsOneWidget);
    expect(find.text('Start Order'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('client home paints fallback information on a compact phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          featuredMealsProvider.overrideWith((ref) async => const []),
          myGroupOrdersProvider.overrideWith((ref) async => const []),
          notificationsProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ClientHomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fuel your team'), findsOneWidget);
    expect(find.text('PLAT1234'), findsOneWidget);
    expect(find.text('Today Special'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
