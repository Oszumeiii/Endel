import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../../../common/constants/constants.dart';
import '../../../common/generated/assets.gen.dart';
import '../../../core/app/app_router.dart';
import '../../../core/language/generated/l10n.dart';
import '../../../data/local/shared_prefs/storage.dart';
import '../../../shared/themes/app_theme.dart';

/// Màn hình Splash khởi động của Endel Soundscape:
/// - Dùng chung nền và màu nhấn với giao diện chính
/// - Hiển thị logo và slogan ngắn gọn với hiệu ứng mờ dần mượt mà
/// - Tự động điều hướng sang Onboarding (lần đầu) hoặc MainRoute (đã xem)
@RoutePage()
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.splashDuration = const Duration(seconds: 2),
    this.hasSeenOnboardingReader,
  });

  final Duration splashDuration;
  final bool Function()? hasSeenOnboardingReader;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _taglineScaleAnimation;
  late final Animation<double> _taglineGlowAnimation;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _scaleAnimation = Tween<double>(
      begin: 0.92,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _taglineScaleAnimation = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.12, 0.88, curve: Curves.easeOutBack),
      ),
    );
    _taglineGlowAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.14, 0.9, curve: Curves.easeOutCubic),
    );

    _controller.forward();
    _navigationTimer = Timer(widget.splashDuration, _navigateNext);
  }

  void _navigateNext() {
    if (!mounted) return;
    final hasSeen =
        widget.hasSeenOnboardingReader?.call() ?? Storage.hasSeenOnboarding;
    if (hasSeen) {
      context.router.replace(const MainRoute());
    } else {
      context.router.replace(OnboardingRoute());
    }
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.maybeOf(context);
    final tagline =
        l10n?.splashTagline ?? 'Soundscapes for focus, rest & sleep';

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.1),
                  radius: 0.85,
                  colors: [
                    AppTheme.gradientStart.withValues(alpha: 0.2),
                    AppTheme.gradientEnd.withValues(alpha: 0.07),
                    AppTheme.background,
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 104,
                        height: 104,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF151B36),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.gradientStart.withValues(
                                alpha: 0.28,
                              ),
                              blurRadius: 36,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Assets.images.logoApp.image(
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        AppConstants.nameApp.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 7,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: ScaleTransition(
                          key: const Key('splash_tagline_zoom'),
                          scale: _taglineScaleAnimation,
                          child: AnimatedBuilder(
                            animation: _taglineGlowAnimation,
                            builder: (context, child) {
                              final glow = _taglineGlowAnimation.value;
                              return ShaderMask(
                                blendMode: BlendMode.srcIn,
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                      colors: [
                                        AppTheme.gradientStart,
                                        AppTheme.gradientEnd,
                                      ],
                                    ).createShader(bounds),
                                child: Text(
                                  tagline,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white.withValues(
                                      alpha: 0.96,
                                    ),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                    height: 1.4,
                                    shadows: [
                                      Shadow(
                                        color: AppTheme.gradientStart
                                            .withValues(
                                              alpha: 0.16 + glow * 0.34,
                                            ),
                                        blurRadius: 14 + glow * 14,
                                      ),
                                      Shadow(
                                        color: AppTheme.gradientEnd.withValues(
                                          alpha: 0.1 + glow * 0.25,
                                        ),
                                        blurRadius: 24 + glow * 14,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
