import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import 'visual_theme_config.dart';

/// Fixed 4-edge labels shared identically across all 5 Endel soundscape modes.
abstract final class TuneLabels {
  static const String top = 'Intense';
  static const String bottom = 'Soft';
  static const String left = 'Dense';
  static const String right = 'Sparse';

  static const List<String> all = [top, bottom, left, right];
}

/// Normalized 2D puck coordinates on the Tune Sound pad.
///
/// - [x]: `0.0` (left / Dense) .. `1.0` (right / Sparse)
/// - [y]: `0.0` (bottom / Soft) .. `1.0` (top / Intense)
class TunePosition extends Equatable {
  const TunePosition({
    required double x,
    required double y,
  })  : x = x < 0.0 ? 0.0 : (x > 1.0 ? 1.0 : x),
        y = y < 0.0 ? 0.0 : (y > 1.0 ? 1.0 : y);

  factory TunePosition.clamped(double x, double y) {
    return TunePosition(
      x: x.isNaN ? 0.5 : x.clamp(0.0, 1.0).toDouble(),
      y: y.isNaN ? 0.5 : y.clamp(0.0, 1.0).toDouble(),
    );
  }

  static const TunePosition center = TunePosition(x: 0.5, y: 0.5);

  /// Horizontal axis: 0.0 = Dense (left), 1.0 = Sparse (right).
  final double x;

  /// Vertical axis: 0.0 = Soft (bottom), 1.0 = Intense (top).
  final double y;

  /// 0.0 = Soft, 1.0 = Intense.
  double get intensity => y;

  /// 0.0 = Intense, 1.0 = Soft.
  double get softness => 1.0 - y;

  /// 0.0 = Sparse, 1.0 = Dense.
  double get density => 1.0 - x;

  /// 0.0 = Dense, 1.0 = Sparse.
  double get sparseness => x;

  TunePosition copyWith({double? x, double? y}) {
    return TunePosition.clamped(x ?? this.x, y ?? this.y);
  }

  /// Distance in normalized pad space [0..sqrt(2)].
  double distanceTo(TunePosition other) {
    final dx = x - other.x;
    final dy = y - other.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  @override
  List<Object?> get props => [x, y];
}

/// Real-time audio mixer, EQ, and tempo parameters derived from [TunePosition] and mode.
class TuneAudioParams extends Equatable {
  const TuneAudioParams({
    required this.masterGain,
    required this.coreGain,
    required this.textureGain,
    required this.energyGain,
    required this.loudnessBoostDb,
    this.eqLowDb = 0.0,
    this.eqMidDb = 0.0,
    this.eqHighDb = 0.0,
    this.playbackSpeed = 1.0,
    this.pitch = 1.0,
  });

  static const TuneAudioParams neutral = TuneAudioParams(
    masterGain: 0.85,
    coreGain: 0.90,
    textureGain: 0.35,
    energyGain: 0.25,
    loudnessBoostDb: 2.5,
    eqLowDb: 0.0,
    eqMidDb: 0.0,
    eqHighDb: 0.0,
    playbackSpeed: 1.0,
    pitch: 1.0,
  );

  /// Overall output volume multiplier (0.0 .. 1.0).
  final double masterGain;

  /// Primary soundscape stem gain (0.0 .. 1.0).
  final double coreGain;

  /// Dense / texture stem gain (0.0 .. 1.0).
  final double textureGain;

  /// Intense / energy stem gain (0.0 .. 1.0).
  final double energyGain;

  /// Android loudness enhancer / presence boost in dB (0.0 .. 6.0).
  final double loudnessBoostDb;

  /// Low-frequency / bass & warmth EQ shelf in dB (-12.0 .. +12.0).
  /// Driven primarily by Dense (warmth/anchor) vs Sparse (thin/airy).
  final double eqLowDb;

  /// Mid-frequency / presence & structure EQ in dB (-12.0 .. +12.0).
  final double eqMidDb;

  /// High-frequency / treble & brightness EQ in dB (-12.0 .. +12.0).
  /// Driven primarily by Intense (bright/crisp) vs Soft (warm/muted).
  final double eqHighDb;

  /// Real-time playback speed / tempo multiplier (0.80 .. 1.15).
  final double playbackSpeed;

  /// Subtle harmonic pitch shift (0.96 .. 1.04).
  final double pitch;

  @override
  List<Object?> get props => [
        masterGain,
        coreGain,
        textureGain,
        energyGain,
        loudnessBoostDb,
        eqLowDb,
        eqMidDb,
        eqHighDb,
        playbackSpeed,
        pitch,
      ];
}

/// Real-time visual modulation parameters derived from [TunePosition] and mode.
class TuneVisualParams extends Equatable {
  const TuneVisualParams({
    required this.speedMultiplier,
    required this.layerDelta,
    required this.deformationMultiplier,
    required this.brightness,
    required this.strokeScale,
  });

  static const TuneVisualParams neutral = TuneVisualParams(
    speedMultiplier: 1.0,
    layerDelta: 0,
    deformationMultiplier: 1.0,
    brightness: 1.0,
    strokeScale: 1.0,
  );

  final double speedMultiplier;
  final int layerDelta;
  final double deformationMultiplier;
  final double brightness;
  final double strokeScale;

  /// Applies these modulation parameters to a base [VisualThemeConfig].
  VisualThemeConfig applyToTheme(VisualThemeConfig base) {
    final modulatedLayers = (base.layerCount + layerDelta).clamp(1, 7);
    final modulatedSpeed =
        (base.waveSpeed * speedMultiplier).clamp(0.25, 2.6).toDouble();
    final modulatedDeformation =
        (base.deformationIntensity * deformationMultiplier)
            .clamp(0.35, 2.2)
            .toDouble();
    final modulatedRadius =
        (base.baseRadiusFactor * (0.94 + 0.12 * brightness))
            .clamp(0.22, 0.42)
            .toDouble();

    return VisualThemeConfig(
      waveStyle: base.waveStyle,
      drawBackdrop: base.drawBackdrop,
      primaryColor: _scaleColorBrightness(base.primaryColor, brightness),
      accentColor: _scaleColorBrightness(
        base.accentColor,
        0.75 + 0.25 * brightness,
      ),
      waveSpeed: modulatedSpeed,
      layerCount: modulatedLayers,
      baseRadiusFactor: modulatedRadius,
      deformationIntensity: modulatedDeformation,
    );
  }

  static Color _scaleColorBrightness(Color color, double factor) {
    final hsl = HSLColor.fromColor(color);
    final adjustedLightness = (hsl.lightness * factor).clamp(0.12, 0.98);
    final alphaFactor = factor.clamp(0.45, 1.0);
    return hsl
        .withLightness(adjustedLightness)
        .toColor()
        .withValues(alpha: (color.a * alphaFactor).clamp(0.25, 1.0));
  }

  @override
  List<Object?> get props => [
        speedMultiplier,
        layerDelta,
        deformationMultiplier,
        brightness,
        strokeScale,
      ];
}
