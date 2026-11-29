import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartcar/features/splash/presentation/pages/splash_page.dart';
import 'package:smartcar/features/splash/presentation/providers/splash_provider.dart';

void main() {
  testWidgets('StaticSplashView renders centered horizontal SmartCar logo',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: StaticSplashView(),
      ),
    );

    expect(find.text('SmartCar'), findsOneWidget);
  });

  testWidgets('SplashPage reveals centered horizontal SmartCar logo',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          splashProvider.overrideWith(
            (ref) => SplashNotifier(
              minimumSplashDuration: const Duration(milliseconds: 1900),
              checkConnectivity: () async => true,
            ),
          ),
        ],
        child: const MaterialApp(
          home: SplashPage(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1800));

    expect(find.text('SmartCar'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });
}
