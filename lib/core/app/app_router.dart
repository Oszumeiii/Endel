import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../modules/main/screen/main_screen.dart';
import '../../modules/onboarding/screen/onboarding_screen.dart';
import '../../modules/splash/screen/splash_screen.dart';

import 'route_path.dart';

part 'app_router.gr.dart';

@singleton
@AutoRouterConfig(
  replaceInRouteName: 'Screen|Page,Route',
) //HomePage -> HomeRoute
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      page: SplashRoute.page,
      path: Routers.splashScreen,
      initial: true,
    ),
    AutoRoute(
      page: OnboardingRoute.page,
      path: Routers.onboardingScreen,
    ),
    AutoRoute(
      page: MainRoute.page,
      path: Routers.mainScreen,
    ),
  ];
}
