import 'dart:async';
import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../../../common/constants/constants.dart';
import '../../../core/app/app_router.dart';
import '../../../core/language/generated/l10n.dart';
import '../../../data/local/shared_prefs/storage.dart';
import '../../../shared/themes/app_theme.dart';

/// Màn hình Splash khởi động của RESONA:
/// - Dùng chung nền và màu nhấn với giao diện chính
/// - Hiển thị logo và slogan ngắn gọn với hiệu ứng mờ dần mượt mà
/// - Tự động điều hướng sang Onboarding (lần đầu) hoặc MainRoute (đã xem)
@RoutePage()
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.splashDuration = const Duration(seconds: 3),
    this.hasSeenOnboardingReader,
  });

  final Duration splashDuration;
  final bool Function()? hasSeenOnboardingReader;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _taglineScaleAnimation;
  late final Animation<double> _taglineGlowAnimation;
  late final AnimationController _ambientController;
  late final AnimationController _messageController;
  static const _messages = [
    'Focus deeper.',
    'Rest better.',
    'Sleep peacefully.',
  ];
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

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
    _messageController = AnimationController(
      vsync: this,
      duration: widget.splashDuration > Duration.zero
          ? widget.splashDuration
          : const Duration(milliseconds: 1),
    )..forward();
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
    _ambientController.dispose();
    _messageController.dispose();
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
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _ambientController,
                builder: (context, child) => CustomPaint(
                  painter: _SplashBackgroundPainter(
                    MediaQuery.disableAnimationsOf(context)
                        ? 0
                        : _ambientController.value,
                  ),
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
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedBuilder(
                          animation: _ambientController,
                          child: Image.asset(
                            'assets/images/Headphones with Sand-Timed Hourglass.png',
                            width: 180,
                            height: 180,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                          builder: (context, child) {
                            final breath = Curves.easeInOut.transform(
                              _ambientController.value,
                            );
                            final reducedMotion =
                                MediaQuery.disableAnimationsOf(context);
                            return Transform.translate(
                              offset: Offset(
                                0,
                                reducedMotion ? 0 : -8 * breath,
                              ),
                              child: Transform.scale(
                                scale: reducedMotion ? 1 : 1 + .035 * breath,
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.gradientStart
                                            .withValues(
                                              alpha: .10 + .08 * breath,
                                            ),
                                        blurRadius: 60,
                                        spreadRadius: 4 + 8 * breath,
                                      ),
                                    ],
                                  ),
                                  child: child,
                                ),
                              ),
                            );
                          },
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
                                          color: AppTheme.gradientEnd
                                              .withValues(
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
                        const SizedBox(height: 32),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: AnimatedBuilder(
                            animation: _messageController,
                            builder: (context, child) {
                              final progress = _messageController.value * 3;
                              final index = progress.floor().clamp(0, 2);
                              final phase = (progress - index).clamp(0.0, 1.0);
                              final reducedMotion =
                                  MediaQuery.disableAnimationsOf(context);
                              final opacity = reducedMotion
                                  ? 1.0
                                  : math.min(phase / .18, 1.0) *
                                        (index == 2
                                            ? 1.0
                                            : ((1 - phase) / .18).clamp(
                                                0.0,
                                                1.0,
                                              ));
                              final accent = const [
                                Color(0xFFBBAAFF),
                                Color(0xFFF2BFFF),
                                Color(0xFFAEE9EF),
                              ][index];
                              return Opacity(
                                opacity: opacity,
                                child: Transform.translate(
                                  offset: Offset(
                                    0,
                                    reducedMotion ? 0 : 8 * (1 - opacity),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _messages[index],
                                        key: ValueKey(_messages[index]),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: accent,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: -.5,
                                          height: 1.25,
                                          shadows: [
                                            Shadow(
                                              color: accent.withValues(
                                                alpha: .45,
                                              ),
                                              blurRadius: 24,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: List.generate(3, (dot) {
                                          return Container(
                                            width: dot == index ? 26 : 5,
                                            height: 4,
                                            margin: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: dot == index
                                                  ? accent
                                                  : Colors.white.withValues(
                                                      alpha: .18,
                                                    ),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                          );
                                        }),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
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

/// Soft aurora, distant stars and sound waves drawn without bitmap assets.
class _SplashBackgroundPainter extends CustomPainter {
  const _SplashBackgroundPainter(this.phase);

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF13172F), AppTheme.background, Color(0xFF070C1D)],
        ).createShader(bounds),
    );

    void glow(Offset center, double radius, Color color) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    final drift = math.sin(phase * math.pi);
    glow(
      Offset(size.width * (.12 + phase * .08), size.height * .24),
      size.width * .9,
      const Color(0xFF8061D9).withValues(alpha: .24),
    );
    glow(
      Offset(size.width * .95, size.height * (.52 + .04 * drift)),
      size.width * .8,
      const Color(0xFFAE5EAE).withValues(alpha: .16),
    );
    glow(
      Offset(size.width * .25, size.height * .93),
      size.width * .8,
      const Color(0xFF478C9F).withValues(alpha: .14),
    );

    final starPaint = Paint();
    for (var i = 0; i < 38; i++) {
      final x = ((i * 73 + 19) % 997) / 997 * size.width;
      final y = ((i * 137 + 53) % 991) / 991 * size.height;
      final shimmer = .10 + .12 * (1 + math.sin(i + phase * math.pi)) / 2;
      starPaint.color = const Color(0xFFE2DDFF).withValues(alpha: shimmer);
      canvas.drawCircle(Offset(x, y), i % 5 == 0 ? 1.3 : .7, starPaint);
    }

    _paintConstellations(canvas, size);

    // Low-contrast wave contours frame the brand without crossing the text.
    for (var line = 0; line < 5; line++) {
      final path = Path();
      for (var step = 0; step <= 60; step++) {
        final x = size.width * step / 60;
        final y =
            size.height * .81 +
            line * 14 +
            math.sin(step / 60 * math.pi * 2 + phase * .7 + line * .25) * 24;
        if (step == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = LinearGradient(
            colors: [
              const Color(0xFF9581FF).withValues(alpha: 0),
              const Color(0xFFBBAAFF).withValues(alpha: .13 - line * .018),
              const Color(0xFFAEE9EF).withValues(alpha: 0),
            ],
          ).createShader(bounds),
      );
    }
  }

  void _paintConstellations(Canvas canvas, Size size) {
    // Keep connected stars along the edges, away from the brand and messages.
    const clusters = [
      [
        Offset(.07, .12),
        Offset(.23, .08),
        Offset(.34, .17),
        Offset(.22, .25),
        Offset(.08, .29),
      ],
      [Offset(.69, .12), Offset(.88, .18), Offset(.79, .28), Offset(.94, .37)],
      [
        Offset(.06, .62),
        Offset(.18, .72),
        Offset(.08, .82),
        Offset(.28, .88),
        Offset(.41, .82),
      ],
      [Offset(.73, .76), Offset(.92, .69), Offset(.86, .86), Offset(.68, .92)],
    ];
    final linePaint = Paint()
      ..strokeWidth = .8
      ..strokeCap = StrokeCap.round;
    final starPaint = Paint();
    for (var cluster = 0; cluster < clusters.length; cluster++) {
      final color = cluster.isEven
          ? const Color(0xFFBBAAFF)
          : const Color(0xFFAEE9EF);
      final points = <Offset>[];
      for (var i = 0; i < clusters[cluster].length; i++) {
        final point = clusters[cluster][i];
        final angle = phase * math.pi + cluster * 1.7 + i * .9;
        points.add(
          Offset(
            point.dx * size.width + math.sin(angle) * 5,
            point.dy * size.height + math.cos(angle * .8) * 7,
          ),
        );
      }
      for (var i = 0; i < points.length - 1; i++) {
        final pulse = (math.sin(phase * math.pi * 2 + cluster + i) + 1) / 2;
        linePaint.color = color.withValues(alpha: .10 + pulse * .12);
        canvas.drawLine(points[i], points[i + 1], linePaint);

        // A small light travels between stars along each connection.
        final travel = (phase * .75 + i * .23 + cluster * .17) % 1;
        final spark = Offset.lerp(points[i], points[i + 1], travel)!;
        starPaint.color = color.withValues(alpha: .45);
        canvas.drawCircle(spark, 1, starPaint);
      }
      for (var i = 0; i < points.length; i++) {
        final pulse = (math.sin(phase * math.pi * 2 + i + cluster) + 1) / 2;
        final radius = 1.4 + pulse * .7;
        final haloRadius = 9 + pulse * 4;
        canvas.drawCircle(
          points[i],
          haloRadius,
          Paint()
            ..shader =
                RadialGradient(
                  colors: [
                    color.withValues(alpha: .20 + pulse * .12),
                    color.withValues(alpha: 0),
                  ],
                ).createShader(
                  Rect.fromCircle(center: points[i], radius: haloRadius),
                ),
        );
        starPaint.color = Color.lerp(
          color,
          Colors.white,
          .6,
        )!.withValues(alpha: .55 + pulse * .35);
        canvas.drawCircle(points[i], radius, starPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SplashBackgroundPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
