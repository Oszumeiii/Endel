import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../../../common/constants/constants.dart';
import '../../../common/generated/assets.gen.dart';
import '../../../core/app/app_router.dart';
import '../../../core/language/generated/l10n.dart';
import '../../../data/local/shared_prefs/storage.dart';

/// Màn hình Splash khởi động của Endel Soundscape:
/// - Giữ đồng bộ phong cách tối giản (Ambient Dark UI `#07090A`)
/// - Hiển thị logo và slogan ngắn gọn với hiệu ứng mờ dần mượt mà
/// - Tự động điều hướng sang Onboarding (lần đầu) hoặc MainRoute (đã xem)
@RoutePage()
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.splashDuration = const Duration(milliseconds: 1400),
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
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _scaleAnimation = Tween<double>(
      begin: 0.92,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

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
      backgroundColor: const Color(0xFF07090A),
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.1),
                  radius: 0.85,
                  colors: [
                    const Color(0xFF6488B4).withValues(alpha: 0.18),
                    const Color(0xFF14B8A6).withValues(alpha: 0.06),
                    const Color(0xFF07090A),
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
                          color: const Color(0xFF141618),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF6488B4,
                              ).withValues(alpha: 0.24),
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
                        child: Text(
                          tagline,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.62),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0.3,
                            height: 1.4,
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
