import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../../shared/themes/app_theme.dart';
import '../../domain/entities/visual_theme_config.dart';
import '../../domain/enums/wave_style.dart';
import '../painters/visual_painter_factory.dart';
import '../painters/visual_painter_strategy.dart';

/// Bộ máy vẽ hoạt ảnh hình học & sóng âm biến dạng chuẩn phong cách Endel (60/120 FPS).
/// Thiết kế Clean Architecture: Sử dụng Strategy Pattern qua [VisualPainterFactory],
/// tách rời hoàn toàn thuật toán vẽ khỏi widget vòng đời UI.
///
/// Các cải tiến đồ họa Endel:
/// - Chuyển động tích lũy vi sai liên tục (Continuous Differential Time Accumulation)
/// - Nội suy mượt mà giữa trạng thái Chơi (Playing 1.0) và Tạm dừng (Idle Breathing 0.25)
/// - Không bao giờ đóng băng đột ngột khi dừng nhạc (Không bị Abrupt Freezing)
/// - Phản hồi âm thanh thực tế (Audio Reactivity): đồng bộ với vị trí phát nhạc, BPM và âm lượng
/// - Tự động dừng ticker khi vào nền để tiết kiệm pin tối đa.
class EndelVisualizer extends StatefulWidget {
  const EndelVisualizer({
    super.key,
    required this.isPlaying,
    required this.themeConfig,
    required this.activeWaveStyle,
    this.audioPositionStream,
    this.audioVolumeStream,
    this.bpm = 60,
  });

  final bool isPlaying;
  final VisualThemeConfig themeConfig;
  final WaveStyle activeWaveStyle;

  /// Luồng thời gian phát của bài nhạc (phục vụ đồng bộ pha nhịp âm)
  final Stream<Duration>? audioPositionStream;

  /// Luồng âm lượng thực tế (phục vụ phản hồi fade-in / fade-out)
  final Stream<double>? audioVolumeStream;

  /// Tần số BPM của soundscape
  final int bpm;

  @override
  State<EndelVisualizer> createState() => _EndelVisualizerState();
}

class _EndelVisualizerState extends State<EndelVisualizer>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  late final AnimationController _activityController;
  late final AnimationController _styleController;
  late final Listenable _repaint;
  WaveStyle? _previousStyle;
  VisualThemeConfig? _previousConfig;
  final ValueNotifier<double> _timeNotifier = ValueNotifier<double>(0.0);

  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<double>? _volumeSubscription;
  Duration? _latestAudioPosition;
  DateTime? _audioSyncInstant;
  double _currentVolume = 1.0;
  double _audioReactiveFactor = 1.0;

  double _continuousTime = 0.0;
  Duration? _lastElapsed;

  bool _tickerModeEnabled = true;
  bool _animationsDisabled = false;
  bool _appIsResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _activityController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
      value: widget.isPlaying ? 1.0 : 0.25,
    );

    _styleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
      value: 1,
    );
    _repaint = Listenable.merge([
      _timeNotifier,
      _activityController,
      _styleController,
    ]);
    _initAudioSubscriptions();
    _ticker = createTicker(_onTick);
  }

  void _initAudioSubscriptions() {
    _positionSubscription?.cancel();
    _volumeSubscription?.cancel();

    _latestAudioPosition = null;
    _audioSyncInstant = null;
    _currentVolume = 1;
    _positionSubscription = widget.audioPositionStream?.listen((pos) {
      _latestAudioPosition = pos;
      _audioSyncInstant = DateTime.now();
    });

    _volumeSubscription = widget.audioVolumeStream?.listen((vol) {
      _currentVolume = vol.clamp(0.0, 1.0);
    });
  }

  void _onTick(Duration elapsed) {
    if (_lastElapsed != null) {
      final dt = (elapsed - _lastElapsed!).inMicroseconds / 1000000.0;
      // Giới hạn dt tối đa 50ms để ngăn nhảy vọt khung hình khi thiết bị lag
      final clampedDt = dt.clamp(0.0, 0.05);

      final speed = widget.themeConfig.waveSpeed > 0
          ? widget.themeConfig.waveSpeed
          : 1.0;
      final currentActivity = _activityController.value;

      // Khi chơi nhạc: tốc độ 100%. Khi tạm dừng: tốc độ giảm mượt về ~25% duy trì nhịp thở êm
      final speedFactor = currentActivity;
      _continuousTime += clampedDt * speed * speedFactor;

      // 4. AUDIO REACTIVITY: Đồng bộ pha nhịp đập thực tế từ âm thanh
      if (widget.isPlaying &&
          _latestAudioPosition != null &&
          _audioSyncInstant != null) {
        final elapsedSinceSync =
            DateTime.now().difference(_audioSyncInstant!).inMicroseconds /
            1000000.0;
        final currentAudioSeconds =
            (_latestAudioPosition!.inMicroseconds / 1000000.0) +
            elapsedSinceSync;
        final beatProgress = (currentAudioSeconds * (widget.bpm / 60.0)) % 1.0;
        // Đường cong xung nhịp âm học: đập mạnh tại đầu nhịp và tan nhanh
        final beatPulse = math.exp(-3.5 * beatProgress);
        final targetReactive = 1.0 + (0.22 * beatPulse * _currentVolume);
        // Bộ lọc thông thấp làm mịn xung (Spring Damper Filter)
        _audioReactiveFactor +=
            (targetReactive - _audioReactiveFactor) *
            (1 - math.exp(-clampedDt * 20));
      } else {
        _audioReactiveFactor +=
            (1.0 - _audioReactiveFactor) * (1 - math.exp(-clampedDt * 6));
      }

      _timeNotifier.value = _continuousTime;
    }
    _lastElapsed = elapsed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerModeEnabled = TickerMode.valuesOf(context).enabled;
    _animationsDisabled = MediaQuery.disableAnimationsOf(context);
    if (_animationsDisabled) {
      _activityController.value = widget.isPlaying ? 1 : .25;
      _styleController.value = 1;
    }
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant EndelVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isPlaying != oldWidget.isPlaying) {
      if (_animationsDisabled) {
        _activityController.value = widget.isPlaying ? 1 : .25;
      } else if (widget.isPlaying) {
        _activityController.animateTo(
          1.0,
          duration: const Duration(milliseconds: 1400),
          curve: Curves.easeInOutCubic,
        );
      } else {
        _activityController.animateTo(
          0.25,
          duration: const Duration(milliseconds: 1800),
          curve: Curves.easeOutCubic,
        );
      }
    }

    if (widget.audioPositionStream != oldWidget.audioPositionStream ||
        widget.audioVolumeStream != oldWidget.audioVolumeStream) {
      _initAudioSubscriptions();
    }

    if (widget.activeWaveStyle != oldWidget.activeWaveStyle ||
        widget.themeConfig.primaryColor != oldWidget.themeConfig.primaryColor ||
        widget.themeConfig.accentColor != oldWidget.themeConfig.accentColor) {
      _previousStyle = oldWidget.activeWaveStyle;
      _previousConfig = oldWidget.themeConfig;
      if (_animationsDisabled) {
        _styleController.value = 1;
      } else {
        _styleController.forward(from: 0);
      }
    }
    _syncTicker();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appIsResumed = state == AppLifecycleState.resumed;
    _syncTicker();
  }

  void _syncTicker() {
    if (!mounted) return;
    final shouldRun =
        _tickerModeEnabled && !_animationsDisabled && _appIsResumed;

    if (shouldRun && !_ticker.isActive) {
      _lastElapsed = null;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
      _lastElapsed = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionSubscription?.cancel();
    _volumeSubscription?.cancel();
    _ticker.dispose();
    _activityController.dispose();
    _styleController.dispose();
    _timeNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ClipRect(
      child: CustomPaint(
        painter: _EndelMasterPainter(
          time: _timeNotifier,
          activity: _activityController,
          transition: _styleController,
          audioReactive: () => _audioReactiveFactor,
          config: widget.themeConfig,
          strategy: VisualPainterFactory.getPainter(widget.activeWaveStyle),
          previous: _previousStyle == null
              ? null
              : VisualPainterFactory.getPainter(_previousStyle!),
          previousConfig: _previousConfig,
          repaint: _repaint,
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

/// Repaints the canvas directly: no widget builds or layout work on every frame.
class _EndelMasterPainter extends CustomPainter {
  _EndelMasterPainter({
    required this.time,
    required this.activity,
    required this.transition,
    required this.audioReactive,
    required this.config,
    required this.strategy,
    this.previous,
    this.previousConfig,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final ValueNotifier<double> time;
  final Animation<double> activity;
  final Animation<double> transition;
  final double Function() audioReactive;
  final VisualThemeConfig config;
  final VisualPainterStrategy strategy;
  final VisualPainterStrategy? previous;
  final VisualThemeConfig? previousConfig;

  void _draw(
    Canvas canvas,
    Size size,
    VisualPainterStrategy painter,
    VisualThemeConfig theme,
  ) {
    painter.paint(
      canvas: canvas,
      size: size,
      center: Offset(size.width / 2, size.height / 2),
      baseRadius: size.shortestSide * theme.baseRadiusFactor,
      time: time.value,
      isPlaying: activity.value > .5,
      config: theme,
      activityFactor: activity.value,
      audioReactiveFactor: audioReactive(),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final progress = Curves.easeInOutCubic.transform(transition.value);
    if (progress < 1 && previous != null && previousConfig != null) {
      final rect = Offset.zero & size;
      canvas.saveLayer(
        rect,
        Paint()..color = Colors.white.withValues(alpha: 1 - progress),
      );
      _draw(canvas, size, previous!, previousConfig!);
      canvas.restore();
      canvas.saveLayer(
        rect,
        Paint()..color = Colors.white.withValues(alpha: progress),
      );
      _draw(canvas, size, strategy, config);
      canvas.restore();
    } else {
      _draw(canvas, size, strategy, config);
    }
  }

  @override
  bool shouldRepaint(_EndelMasterPainter oldDelegate) =>
      oldDelegate.config != config ||
      oldDelegate.strategy != strategy ||
      oldDelegate.previous != previous ||
      oldDelegate.time != time;
}

/// Maps the luminous canvas to ink on a pale surface in light mode.
/// Applied only to the artwork so controls keep their semantic theme colors.
class SoundscapeVisualSurface extends StatelessWidget {
  const SoundscapeVisualSurface({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.dark) return child;
    final surface = Theme.of(context).colorScheme.surface;
    // Map source luminance to blue ink instead of inverting each RGB channel.
    // Every style keeps its motion and glow intensity with a consistent blue hue.
    const ink = AppTheme.lightVisualInk;
    const baseLuminance = .2126 * 12 + .7152 * 18 + .0722 * 43;
    List<double> channel(double paper, double blue) {
      final slope = (blue - paper) * 255 / (255 - baseLuminance);
      return [
        slope * .2126,
        slope * .7152,
        slope * .0722,
        0,
        paper * 255 - slope * baseLuminance,
      ];
    }

    return ColorFiltered(
      colorFilter: ColorFilter.matrix([
        ...channel(surface.r, ink.r),
        ...channel(surface.g, ink.g),
        ...channel(surface.b, ink.b),
        0,
        0,
        0,
        1,
        0,
      ]),
      // An opaque base also covers styles which only draw translucent shapes.
      child: ColoredBox(color: Color(0xFF0C122B), child: child),
    );
  }
}
