import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rvc_mobile_application/core/app/app_router.dart';
import 'package:rvc_mobile_application/core/language/generated/l10n.dart';
import 'package:rvc_mobile_application/data/local/shared_prefs/storage.dart';
import 'package:rvc_mobile_application/modules/onboarding/screen/onboarding_screen.dart';
import 'package:rvc_mobile_application/modules/splash/screen/splash_screen.dart';
import 'package:rvc_mobile_application/shared/themes/app_theme.dart';

class _TestAppRouter extends RootStackRouter {
  _TestAppRouter({
    required this.initialRoute,
    this.splashDuration = const Duration(milliseconds: 50),
    this.hasSeenOnboarding = false,
    this.onComplete,
  });
  final PageRouteInfo initialRoute;
  final Duration splashDuration;
  final bool hasSeenOnboarding;
  final Future<void> Function()? onComplete;

  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      path: '/',
      page: PageInfo(
        SplashRoute.name,
        builder: (_) => SplashScreen(
          splashDuration: splashDuration,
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

Widget _buildRouterApp(
  RootStackRouter router, {
  Locale locale = const Locale('vi'),
  double textScale = 1,
  ThemeMode themeMode = ThemeMode.light,
}) => MaterialApp.router(
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  themeMode: themeMode,
  locale: locale,
  supportedLocales: S.delegate.supportedLocales,
  localizationsDelegates: const [
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  routerConfig: router.config(),
);

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Storage.setup();
  });

  setUp(() async {
    await (await SharedPreferences.getInstance()).clear();
  });

  testWidgets('Onboarding follows theme changes and keeps selected answers', (
    tester,
  ) async {
    final router = _TestAppRouter(initialRoute: OnboardingRoute());
    await tester.pumpWidget(_buildRouterApp(router));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      AppTheme.light.colorScheme.surface,
    );
    final title = find.text('Tìm nhịp riêng.\nChạm sự an yên.');
    expect(
      tester.widget<Text>(title).style!.color,
      AppTheme.light.colorScheme.onSurface,
    );
    await _tap(tester, 'onboarding_skip_button');
    await _tap(tester, 'onboarding_choice_sleep');
    await tester.pumpWidget(_buildRouterApp(router, themeMode: ThemeMode.dark));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      AppTheme.dark.colorScheme.surface,
    );
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('onboarding_next_button')))
          .onPressed,
      isNotNull,
    );
    await tester.pumpWidget(_buildRouterApp(router));
    await tester.pumpAndSettle();
    await _tap(tester, 'onboarding_next_button');
    await _tap(tester, 'onboarding_skip_button');
    expect(find.text('Dễ vào giấc ngủ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('splash and route allow the three-second intro animation', () {
    const expectedDuration = Duration(seconds: 3);

    expect(const SplashScreen().splashDuration, expectedDuration);
    expect(
      (SplashRoute().args as SplashRouteArgs).splashDuration,
      expectedDuration,
    );
  });

  testWidgets('splash matches the app palette and highlights its tagline', (
    tester,
  ) async {
    final router = _TestAppRouter(
      initialRoute: SplashRoute(),
      splashDuration: const Duration(seconds: 5),
    );
    await tester.pumpWidget(_buildRouterApp(router));
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      AppTheme.background,
    );
    expect(find.byKey(const Key('splash_tagline_zoom')), findsOneWidget);
    expect(find.byType(ShaderMask), findsOneWidget);
    expect(find.text('Soundscapes for focus, rest & sleep'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('First launch opens localized onboarding', (tester) async {
    final router = _TestAppRouter(initialRoute: SplashRoute());
    await tester.pumpWidget(_buildRouterApp(router));
    await tester.pump();
    expect(find.text('RESONA'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Tìm nhịp riêng.\nChạm sự an yên.'), findsOneWidget);
  });

  testWidgets('Returning users go straight to the player', (tester) async {
    final router = _TestAppRouter(
      initialRoute: SplashRoute(),
      hasSeenOnboarding: true,
    );
    await tester.pumpWidget(_buildRouterApp(router));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('MAIN_SCREEN_PLACEHOLDER'), findsOneWidget);
  });

  testWidgets('Seven steps save preferences and open the player', (
    tester,
  ) async {
    final router = _TestAppRouter(initialRoute: OnboardingRoute());
    await tester.pumpWidget(_buildRouterApp(router));
    await tester.pumpAndSettle();
    await _tap(tester, 'onboarding_next_button');
    expect(find.text('Âm thanh theo\ncách của bạn.'), findsOneWidget);
    await _tap(tester, 'onboarding_next_button');
    expect(
      find.text('Một chút thời gian.\nMột khoảng bình yên.'),
      findsOneWidget,
    );
    await _tap(tester, 'onboarding_next_button');
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('onboarding_next_button')))
          .onPressed,
      isNull,
    );
    await _tap(tester, 'onboarding_choice_sleep');
    await _tap(tester, 'onboarding_next_button');
    await _tap(tester, 'onboarding_choice_morning');
    await _tap(tester, 'onboarding_choice_bedtime');
    await _tap(
      tester,
      'onboarding_choice_morning',
    ); // Deselect a multi-choice answer.
    await _tap(tester, 'onboarding_next_button');
    await _tap(tester, 'onboarding_choice_25');
    await _tap(tester, 'onboarding_back_button');
    expect(find.text('Khi nào bạn muốn\ndành chút thời gian?'), findsOneWidget);
    await _tap(tester, 'onboarding_next_button');
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('onboarding_next_button')))
          .onPressed,
      isNotNull,
    );
    await _tap(tester, 'onboarding_next_button');
    expect(find.text('Dễ vào giấc ngủ'), findsOneWidget);
    expect(find.text('Trước khi đi ngủ'), findsOneWidget);
    expect(find.text('25 phút'), findsOneWidget);
    expect(Storage.hasSeenOnboarding, isFalse);
    await _tap(tester, 'onboarding_get_started_button');
    expect(Storage.hasSeenOnboarding, isTrue);
    expect(Storage.soundscapeCategoryId, 'sleep');
    expect(Storage.onboardingSessionMinutes, 25);
    expect(Storage.onboardingPreferences['listeningTimes'], ['bedtime']);
    expect(find.text('MAIN_SCREEN_PLACEHOLDER'), findsOneWidget);
    expect(Storage.onboardingPreferences['goal'], 'sleep');
  });

  testWidgets('Skipping intro still offers optional questions and defaults', (
    tester,
  ) async {
    final router = _TestAppRouter(initialRoute: OnboardingRoute());
    await tester.pumpWidget(
      _buildRouterApp(router, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'onboarding_skip_button');
    expect(find.text('What brings\nyou here?'), findsOneWidget);
    expect(Storage.hasSeenOnboarding, isFalse);
    await _tap(tester, 'onboarding_skip_button');
    expect(find.text('Relax · default'), findsOneWidget);
    await _tap(tester, 'onboarding_get_started_button');
    expect(Storage.onboardingPreferences['goal'], isNull);
    expect(Storage.onboardingPreferences['listeningTimes'], isEmpty);
    expect(find.text('MAIN_SCREEN_PLACEHOLDER'), findsOneWidget);
  });

  testWidgets('Saving errors allow retry without losing choices', (
    tester,
  ) async {
    var attempts = 0;
    final router = _TestAppRouter(
      initialRoute: OnboardingRoute(),
      onComplete: () async {
        attempts++;
        if (attempts == 1) throw Exception('save failed');
      },
    );
    await tester.pumpWidget(_buildRouterApp(router));
    await tester.pumpAndSettle();
    await _tap(tester, 'onboarding_skip_button');
    await _tap(tester, 'onboarding_skip_button');
    await _tap(tester, 'onboarding_get_started_button');
    expect(
      find.text('Chưa lưu được lựa chọn. Vui lòng thử lại.'),
      findsOneWidget,
    );
    await _tap(tester, 'onboarding_get_started_button');
    expect(attempts, 2);
    expect(find.text('MAIN_SCREEN_PLACEHOLDER'), findsOneWidget);
  });

  testWidgets('All steps fit a small screen with large text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = _TestAppRouter(initialRoute: OnboardingRoute());
    await tester.pumpWidget(_buildRouterApp(router, textScale: 1.6));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      expect(tester.takeException(), isNull);
      await _tap(tester, 'onboarding_next_button');
    }
    await _tap(tester, 'onboarding_choice_focus');
    await _tap(tester, 'onboarding_next_button');
    await _tap(tester, 'onboarding_choice_work');
    await _tap(tester, 'onboarding_next_button');
    await _tap(tester, 'onboarding_choice_60');
    await _tap(tester, 'onboarding_next_button');
    expect(tester.takeException(), isNull);
    await _tap(tester, 'onboarding_get_started_button');
    expect(find.text('MAIN_SCREEN_PLACEHOLDER'), findsOneWidget);
  });
}
