import 'package:flutter/material.dart';
import '../../../../core/language/generated/l10n.dart';
import '../../../../shared/themes/app_theme.dart';

/// The original centered clock and circular play control with the current palette.
class EndelCountdownClock extends StatelessWidget {
  const EndelCountdownClock({
    super.key,
    required this.displayTime,
    required this.isPlaying,
    required this.isLoading,
    required this.progress,
    required this.onTogglePlayPause,
  });
  final String displayTime;
  final bool isPlaying;
  final bool isLoading;
  final double progress;
  final VoidCallback onTogglePlayPause;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = S.maybeOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Semantics(
            key: const Key('session_clock'),
            label: displayTime,
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _AnimatedHourglass(isPlaying: isPlaying && !isLoading),
                  const SizedBox(width: 9),
                  for (var i = 0; i < displayTime.length; i++)
                    _FlipDigit(
                      key: ValueKey('time_digit_$i'),
                      value: displayTime[i],
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontFamily: 'monospace',
                        fontSize: 28,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: 64,
          height: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const SizedBox.expand(),
              Positioned.fill(
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 2,
                  color: theme.colorScheme.primary,
                  backgroundColor: theme.colorScheme.primary.withValues(
                    alpha: .16,
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors:
                        theme.extension<LumaPalette>()?.gradient ??
                        [
                          theme.colorScheme.primary,
                          theme.colorScheme.secondary,
                        ],
                  ),
                ),
                child: IconButton(
                  key: const Key('play_pause_button'),
                  tooltip: isLoading
                      ? s?.playerLoading ?? 'Loading audio'
                      : isPlaying
                      ? s?.playerPause ?? 'Pause'
                      : s?.playerPlay ?? 'Play',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(50, 50),
                    foregroundColor: AppTheme.background,
                  ),
                  onPressed: isLoading ? null : onTogglePlayPause,
                  icon: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: AppTheme.background,
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 28,
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Only changed digits turn; punctuation stays still and reduced motion is honored.
class _FlipDigit extends StatelessWidget {
  const _FlipDigit({super.key, required this.value, required this.style});
  final String value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (value == ':' || reduced) return Text(value, style: style);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final incoming = (child!.key as ValueKey<String>).value == value;
          final angle =
              (1 - animation.value) * 1.5707963267948966 * (incoming ? -1 : 1);
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .003)
              ..rotateX(angle),
            child: Opacity(opacity: animation.value, child: child),
          );
        },
      ),
      child: Text(value, key: ValueKey(value), style: style),
    );
  }
}

class _AnimatedHourglass extends StatefulWidget {
  const _AnimatedHourglass({required this.isPlaying});
  final bool isPlaying;
  @override
  State<_AnimatedHourglass> createState() => _AnimatedHourglassState();
}

class _AnimatedHourglassState extends State<_AnimatedHourglass>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  bool _enabled = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    _sync();
  }

  @override
  void didUpdateWidget(covariant _AnimatedHourglass oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  void _sync() {
    if (widget.isPlaying && _enabled && _foreground) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final turn = Curves.easeInOutCubic.transform(
          const Interval(.55, .95).transform(_controller.value),
        );
        return Transform.rotate(
          angle: turn * 3.141592653589793,
          child: Icon(
            Icons.hourglass_bottom_rounded,
            size: 20,
            color: Color.lerp(
              Theme.of(context).colorScheme.primary,
              Theme.of(context).colorScheme.secondary,
              turn,
            ),
          ),
        );
      },
    ),
  );
}
