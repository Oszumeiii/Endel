// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

part of 'app_router.dart';

/// generated route for
/// [MainScreen]
class MainRoute extends PageRouteInfo<void> {
  const MainRoute({List<PageRouteInfo>? children})
    : super(MainRoute.name, initialChildren: children);

  static const String name = 'MainRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const MainScreen();
    },
  );
}

/// generated route for
/// [OnboardingScreen]
class OnboardingRoute extends PageRouteInfo<OnboardingRouteArgs> {
  OnboardingRoute({
    Key? key,
    Future<void> Function()? onCompleteOverride,
    List<PageRouteInfo>? children,
  }) : super(
         OnboardingRoute.name,
         args: OnboardingRouteArgs(
           key: key,
           onCompleteOverride: onCompleteOverride,
         ),
         initialChildren: children,
       );

  static const String name = 'OnboardingRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<OnboardingRouteArgs>(
        orElse: () => const OnboardingRouteArgs(),
      );
      return OnboardingScreen(
        key: args.key,
        onCompleteOverride: args.onCompleteOverride,
      );
    },
  );
}

class OnboardingRouteArgs {
  const OnboardingRouteArgs({this.key, this.onCompleteOverride});

  final Key? key;

  final Future<void> Function()? onCompleteOverride;

  @override
  String toString() {
    return 'OnboardingRouteArgs{key: $key, onCompleteOverride: $onCompleteOverride}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! OnboardingRouteArgs) return false;
    return key == other.key && onCompleteOverride == other.onCompleteOverride;
  }

  @override
  int get hashCode => key.hashCode ^ onCompleteOverride.hashCode;
}

/// generated route for
/// [SplashScreen]
class SplashRoute extends PageRouteInfo<SplashRouteArgs> {
  SplashRoute({
    Key? key,
    Duration splashDuration = const Duration(milliseconds: 1400),
    bool Function()? hasSeenOnboardingReader,
    List<PageRouteInfo>? children,
  }) : super(
         SplashRoute.name,
         args: SplashRouteArgs(
           key: key,
           splashDuration: splashDuration,
           hasSeenOnboardingReader: hasSeenOnboardingReader,
         ),
         initialChildren: children,
       );

  static const String name = 'SplashRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<SplashRouteArgs>(
        orElse: () => const SplashRouteArgs(),
      );
      return SplashScreen(
        key: args.key,
        splashDuration: args.splashDuration,
        hasSeenOnboardingReader: args.hasSeenOnboardingReader,
      );
    },
  );
}

class SplashRouteArgs {
  const SplashRouteArgs({
    this.key,
    this.splashDuration = const Duration(milliseconds: 1400),
    this.hasSeenOnboardingReader,
  });

  final Key? key;

  final Duration splashDuration;

  final bool Function()? hasSeenOnboardingReader;

  @override
  String toString() {
    return 'SplashRouteArgs{key: $key, splashDuration: $splashDuration, hasSeenOnboardingReader: $hasSeenOnboardingReader}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SplashRouteArgs) return false;
    return key == other.key &&
        splashDuration == other.splashDuration &&
        hasSeenOnboardingReader == other.hasSeenOnboardingReader;
  }

  @override
  int get hashCode =>
      key.hashCode ^
      splashDuration.hashCode ^
      hasSeenOnboardingReader.hashCode;
}
