import 'package:flutter/material.dart';
import '../../../../core/language/generated/l10n.dart';
import 'player_glass_surface.dart';

/// The original centered clock and circular play control with the current palette.
class EndelCountdownClock extends StatelessWidget {
  const EndelCountdownClock({
    super.key,
    required this.displayTime,
    required this.isPlaying,
    required this.isLoading,
    required this.progress,
    required this.onTogglePlayPause,
    this.showTime = true,
    this.horizontal = false,
    this.onStop,
    this.timeReplacement,
  });
  final String displayTime;
  final bool showTime;
  final bool horizontal;
  final VoidCallback? onStop;
  final Widget? timeReplacement;
  final bool isPlaying;
  final bool isLoading;
  final double progress;
  final VoidCallback onTogglePlayPause;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accentGradient = dark
        ? playerAccentGradient
        : playerLightAccentGradient;
    final playInk = dark || !horizontal
        ? Colors.white
        : const Color(0xFF6536A2);
    final s = S.maybeOf(context);
    final time = FittedBox(
      fit: BoxFit.scaleDown,
      child: Semantics(
        key: const Key('session_clock'),
        label: displayTime,
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _AnimatedHourglass(isPlaying: isPlaying && !isLoading),
              SizedBox(width: horizontal ? 5 : 9),
              for (var i = 0; i < displayTime.length; i++)
                _FlipDigit(
                  key: ValueKey('time_digit_$i'),
                  value: displayTime[i],
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFamily: 'Roboto',
                    fontSize: horizontal ? 24 : 36,
                    fontWeight: horizontal ? FontWeight.w600 : FontWeight.w400,
                    color: theme.brightness == Brightness.dark
                        ? (horizontal ? Colors.white : const Color(0xFFB99AF6))
                        : theme.colorScheme.primary,
                    letterSpacing: 1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final stopHint = Localizations.localeOf(context).languageCode == 'vi'
        ? 'Nhấn giữ để dừng phiên'
        : 'Hold to stop session';
    final play = Tooltip(
      message: onStop == null ? '' : stopHint,
      triggerMode: onStop == null ? null : TooltipTriggerMode.manual,
      child: Semantics(
        label: onStop == null
            ? null
            : (isPlaying ? s?.playerPause ?? 'Pause' : s?.playerPlay ?? 'Play'),
        onLongPress: isLoading ? null : onStop,
        child: GestureDetector(
          onLongPress: isLoading ? null : onStop,
          child: SizedBox(
            width: horizontal ? 44 : 76,
            height: horizontal ? 44 : 76,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const SizedBox.expand(),
                Positioned.fill(
                  child: CustomPaint(
                    painter: PlayerAccentStroke(
                      circle: true,
                      width: 2.2,
                      progress: progress,
                      gradient: accentGradient,
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: horizontal ? null : accentGradient,
                    color: horizontal
                        ? (dark
                              ? const Color(0xFF302443)
                              : const Color(0xFFF0E8FA))
                        : null,
                    border: Border.all(
                      color: dark
                          ? const Color(0xFFCAA8FF).withValues(alpha: .6)
                          : const Color(0xFF8060BC).withValues(alpha: .55),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(
                          alpha: dark ? .2 : .12,
                        ),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: IconButton(
                    key: const Key('play_pause_button'),
                    tooltip: onStop != null
                        ? null
                        : isLoading
                        ? s?.playerLoading ?? 'Loading audio'
                        : isPlaying
                        ? s?.playerPause ?? 'Pause'
                        : s?.playerPlay ?? 'Play',
                    style: IconButton.styleFrom(
                      minimumSize: Size.square(horizontal ? 34 : 60),
                      foregroundColor: playInk,
                    ),
                    onPressed: isLoading ? null : onTogglePlayPause,
                    icon: isLoading
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: playInk,
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: horizontal ? 23 : 31,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (horizontal) {
      return Row(
        children: [
          if (showTime)
            Expanded(
              child: CustomPaint(
                foregroundPainter: const PlayerAccentStroke(
                  radius: 28,
                  width: 1.2,
                ),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: Theme.of(context).brightness == Brightness.dark
                        ? const LinearGradient(
                            colors: [Color(0xFF333557), Color(0xFF32213F)],
                          )
                        : LinearGradient(
                            colors: [
                              theme.colorScheme.primaryContainer,
                              theme.colorScheme.surface,
                            ],
                          ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(alpha: .22),
                        blurRadius: 12,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: timeReplacement ?? time,
                ),
              ),
            )
          else
            const Spacer(),
          const SizedBox(width: 8),
          play,
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showTime) time,
        if (showTime) const SizedBox(height: 10),
        play,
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
