import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvc_mobile_application/core/app/app_router.dart';
import 'package:rvc_mobile_application/core/language/generated/l10n.dart';
import 'package:rvc_mobile_application/modules/onboarding/screen/onboarding_screen.dart';
import 'package:rvc_mobile_application/modules/splash/screen/splash_screen.dart';

class _TestAppRouter extends RootStackRouter {
  _TestAppRouter({required this.initialRoute, required this.hasSeenOnboarding, this.onComplete});

  final PageRouteInfo initialRoute;
  final bool hasSeenOnboarding;
  final Future<void> Function()? onComplete;

  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      path: '/',
      page: PageInfo(
        SplashRoute.name,
        builder: (_) => SplashScreen(
          splashDuration: const Duration(milliseconds: 50),
          hasSeenOnboardingReader: () => hasSeenOnboarding,
        ),
      ),
      initial: initialRoute.routeName == SplashRoute.name,
    ),
    AutoRoute(
      path: '/onboarding',
      page: PageInfo(
        OnboardingRoute.name,
        builder: (_) => OnboardingScreen(onCompleteOverride: onComplete),
      ),
      initial: initialRoute.routeName == OnboardingRoute.name,
    ),
    AutoRoute(
      path: '/main',
      page: PageInfo(
        MainRoute.name,
        builder: (_) => const Scaffold(
          body: Center(child: Text('MAIN_SCREEN_PLACEHOLDER')),
        ),
      ),
    ),
  ];
}

Widget _buildRouterApp(RootStackRouter router, {Locale locale = const Locale('vi')}) {
  return MaterialApp.router(
    locale: locale,
    supportedLocales: S.delegate.supportedLocales,
    localizationsDelegates: const [
      S.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    routerConfig: router.config(),
  );
}

void main() {
  testWidgets('SplashScreen navigates to Onboarding when not seen yet', (
    tester,
  ) async {
    final router = _TestAppRouter(
      initialRoute: SplashRoute(),
      hasSeenOnboarding: false,
    );

    await tester.pumpWidget(_buildRouterApp(router));
    await tester.pump();
    expect(find.text('RESONA'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Adaptive Soundscapes'), findsOneWidget);
  });

  testWidgets('SplashScreen navigates directly to MainRoute when already seen', (
    tester,
  ) async {
    final router = _TestAppRouter(
      initialRoute: SplashRoute(),
      hasSeenOnboarding: true,
    );

    await tester.pumpWidget(_buildRouterApp(router));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.text('MAIN_SCREEN_PLACEHOLDER'), findsOneWidget);
  });

  testWidgets('OnboardingScreen advances 3 pages and completes to MainRoute', (
    tester,
  ) async {
    var completed = false;
    final router = _TestAppRouter(
      initialRoute: OnboardingRoute(),
      hasSeenOnboarding: false,
      onComplete: () async {
        completed = true;
      },
    );

    await tester.pumpWidget(_buildRouterApp(router));
    await tester.pumpAndSettle();

    // Page 1
    expect(find.text('Adaptive Soundscapes'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_next_button')));
    await tester.pumpAndSettle();

    // Page 2
    expect(find.text('Tune Sound & Visuals'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_next_button')));
    await tester.pumpAndSettle();

    // Page 3
    expect(find.text('Timer & Zen Mode'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_get_started_button')));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
    expect(find.text('MAIN_SCREEN_PLACEHOLDER'), findsOneWidget);
  });

  testWidgets('OnboardingScreen Skip button completes onboarding and navigates to MainRoute', (
    tester,
  ) async {
    var completed = false;
    final router = _TestAppRouter(
      initialRoute: OnboardingRoute(),
      hasSeenOnboarding: false,
      onComplete: () async {
        completed = true;
      },
    );

    await tester.pumpWidget(_buildRouterApp(router, locale: const Locale('en')));
    await tester.pumpAndSettle();

    expect(find.text('Adaptive Soundscapes'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_skip_button')));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
    expect(find.text('MAIN_SCREEN_PLACEHOLDER'), findsOneWidget);
  });
}
