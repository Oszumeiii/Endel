import 'dart:math' as math;

import '../entities/tune_sound_config.dart';
import '../enums/soundscape_category.dart';

/// Maps a normalized 2D [TunePosition] to mode-specific audio & visual parameters
/// while keeping the 4 edge labels (Intense / Soft / Dense / Sparse) identical
/// across Focus, Relax, Sleep, Activity, and ADHD.
abstract final class TuneSoundMapper {
  /// Default puck coordinates tailored to the psychological goal of each mode.
  static TunePosition defaultPositionFor(SoundscapeCategory category) {
    switch (category) {
      case SoundscapeCategory.pomodoro:
      case SoundscapeCategory.focus:
        return const TunePosition(x: 0.38, y: 0.65);
      case SoundscapeCategory.relax:
        return const TunePosition(x: 0.65, y: 0.25);
      case SoundscapeCategory.sleep:
        return const TunePosition(x: 0.78, y: 0.16);
      case SoundscapeCategory.activity:
        return const TunePosition(x: 0.35, y: 0.72);
      case SoundscapeCategory.adhd:
        return const TunePosition(x: 0.25, y: 0.35);
    }
  }

  /// Maps [position] to real-time [TuneAudioParams] according to [category].
  ///
  /// Uses perceptual (logarithmic-feeling) curves for amplitude, 3-band EQ
  /// (warmth/anchor on Dense↔Sparse, brightness/presence on Soft↔Intense),
  /// and subtle tempo/pitch modulation so every movement is clearly felt.
  static TuneAudioParams mapToAudioParams(
    SoundscapeCategory category,
    TunePosition position,
  ) {
    final intensity = position.intensity; // 0 = Soft, 1 = Intense
    final density = position.density; // 0 = Sparse, 1 = Dense

    // Perceptual curves: steeper contrast at extremes so Soft/Sparse truly
    // opens up & quiets down, while Intense/Dense builds rich energy.
    final pIntensity = _perceptual(intensity, exponent: 1.45);
    final pDensity = _perceptual(density, exponent: 1.35);

    final profile =
        _audioProfiles[category == SoundscapeCategory.pomodoro
            ? SoundscapeCategory.focus
            : category]!;
    final drive =
        (profile.intensityWeight * pIntensity) +
        ((1.0 - profile.intensityWeight) * pDensity);

    // Core ducks slightly as Dense texture rises so the 2nd stem is clearly heard.
    final coreBase = _lerp(profile.coreMin, profile.coreMax, pIntensity);
    final coreGain = (coreBase - 0.12 * pDensity).clamp(0.45, 1.0).toDouble();

    return TuneAudioParams(
      masterGain: _lerp(profile.masterMin, profile.masterMax, drive),
      coreGain: coreGain,
      textureGain: _lerp(0.0, profile.textureMax, pDensity),
      energyGain: _lerp(0.0, profile.energyMax, pIntensity),
      loudnessBoostDb: _lerp(profile.boostMin, profile.boostMax, pIntensity),
      eqLowDb: _lerp(profile.eqLowSparse, profile.eqLowDense, density),
      eqMidDb: _lerp(profile.eqMidSoft, profile.eqMidIntense, intensity),
      eqHighDb: _lerp(profile.eqHighSoft, profile.eqHighIntense, intensity),
      playbackSpeed: _lerp(profile.speedMin, profile.speedMax, intensity),
      pitch: _lerp(profile.pitchMin, profile.pitchMax, intensity),
    );
  }

  static const Map<SoundscapeCategory, _ModeAudioProfile> _audioProfiles = {
    SoundscapeCategory.focus: _ModeAudioProfile(
      intensityWeight: 0.72,
      masterMin: 0.45,
      masterMax: 1.00,
      coreMin: 0.78,
      coreMax: 0.98,
      textureMax: 0.88,
      energyMax: 0.90,
      boostMin: 0.5,
      boostMax: 5.5,
      eqLowSparse: -2.5,
      eqLowDense: 4.0,
      eqMidSoft: -2.5,
      eqMidIntense: 3.5,
      eqHighSoft: -6.5,
      eqHighIntense: 4.5,
      speedMin: 0.93,
      speedMax: 1.06,
      pitchMin: 0.99,
      pitchMax: 1.02,
    ),
    SoundscapeCategory.relax: _ModeAudioProfile(
      intensityWeight: 0.65,
      masterMin: 0.38,
      masterMax: 0.86,
      coreMin: 0.72,
      coreMax: 0.92,
      textureMax: 0.80,
      energyMax: 0.52,
      boostMin: 0.0,
      boostMax: 3.8,
      eqLowSparse: -2.0,
      eqLowDense: 5.0,
      eqMidSoft: -4.0,
      eqMidIntense: 1.5,
      eqHighSoft: -9.0,
      eqHighIntense: 2.0,
      speedMin: 0.88,
      speedMax: 1.02,
      pitchMin: 0.98,
      pitchMax: 1.00,
    ),
    SoundscapeCategory.sleep: _ModeAudioProfile(
      intensityWeight: 0.60,
      masterMin: 0.28,
      masterMax: 0.72,
      coreMin: 0.64,
      coreMax: 0.84,
      textureMax: 0.68,
      energyMax: 0.28,
      boostMin: 0.0,
      boostMax: 2.0,
      eqLowSparse: -1.5,
      eqLowDense: 4.5,
      eqMidSoft: -5.5,
      eqMidIntense: -0.5,
      eqHighSoft: -11.5,
      eqHighIntense: -2.0,
      speedMin: 0.84,
      speedMax: 0.96,
      pitchMin: 1.00,
      pitchMax: 1.00,
    ),
    SoundscapeCategory.activity: _ModeAudioProfile(
      intensityWeight: 0.78,
      masterMin: 0.48,
      masterMax: 1.00,
      coreMin: 0.80,
      coreMax: 1.00,
      textureMax: 0.92,
      energyMax: 0.96,
      boostMin: 1.0,
      boostMax: 6.0,
      eqLowSparse: -2.0,
      eqLowDense: 5.5,
      eqMidSoft: -2.0,
      eqMidIntense: 4.0,
      eqHighSoft: -5.5,
      eqHighIntense: 5.5,
      speedMin: 0.88,
      speedMax: 1.12,
      pitchMin: 0.98,
      pitchMax: 1.02,
    ),
    SoundscapeCategory.adhd: _ModeAudioProfile(
      intensityWeight: 0.58,
      masterMin: 0.36,
      masterMax: 0.96,
      coreMin: 0.74,
      coreMax: 0.95,
      textureMax: 0.92,
      energyMax: 0.75,
      boostMin: 0.5,
      boostMax: 4.8,
      eqLowSparse: -3.0,
      eqLowDense: 4.5,
      eqMidSoft: -2.5,
      eqMidIntense: 3.5,
      eqHighSoft: -8.5,
      eqHighIntense: 3.0,
      speedMin: 0.92,
      speedMax: 1.05,
      pitchMin: 1.00,
      pitchMax: 1.00,
    ),
  };

  static double _perceptual(double t, {double exponent = 1.4}) {
    return math.pow(t.clamp(0.0, 1.0), exponent).toDouble();
  }

  /// Maps [position] to real-time [TuneVisualParams] according to [category].
  ///
  /// Guarantees:
  /// - Moving up (Intense) increases brightness, speed, and deformation.
  /// - Moving left (Dense) increases layer count and stroke thickness.
  static TuneVisualParams mapToVisualParams(
    SoundscapeCategory category,
    TunePosition position,
  ) {
    final intensity = position.intensity;
    final density = position.density;

    // Layer delta: -1 at Sparse (x=1), +2 at Dense (x=0).
    final layerDelta = ((density * 3.0) - 1.0).round().clamp(-1, 2);
    final strokeScale = _lerp(0.75, 1.48, density);

    switch (category) {
      case SoundscapeCategory.sleep:
        return TuneVisualParams(
          speedMultiplier: _lerp(0.55, 1.15, intensity),
          layerDelta: layerDelta,
          deformationMultiplier: _lerp(0.55, 1.20, intensity),
          brightness: _lerp(0.55, 0.95, intensity),
          strokeScale: strokeScale,
        );
      case SoundscapeCategory.relax:
        return TuneVisualParams(
          speedMultiplier: _lerp(0.65, 1.30, intensity),
          layerDelta: layerDelta,
          deformationMultiplier: _lerp(0.65, 1.35, intensity),
          brightness: _lerp(0.65, 1.05, intensity),
          strokeScale: strokeScale,
        );
      case SoundscapeCategory.activity:
        return TuneVisualParams(
          speedMultiplier: _lerp(0.80, 1.65, intensity),
          layerDelta: layerDelta,
          deformationMultiplier: _lerp(0.80, 1.65, intensity),
          brightness: _lerp(0.75, 1.20, intensity),
          strokeScale: strokeScale,
        );
      case SoundscapeCategory.pomodoro:
      case SoundscapeCategory.focus:
        return TuneVisualParams(
          speedMultiplier: _lerp(0.75, 1.55, intensity),
          layerDelta: layerDelta,
          deformationMultiplier: _lerp(0.75, 1.55, intensity),
          brightness: _lerp(0.72, 1.18, intensity),
          strokeScale: strokeScale,
        );
      case SoundscapeCategory.adhd:
        return TuneVisualParams(
          speedMultiplier: _lerp(0.70, 1.45, intensity),
          layerDelta: layerDelta,
          deformationMultiplier: _lerp(0.70, 1.45, intensity),
          brightness: _lerp(0.68, 1.12, intensity),
          strokeScale: strokeScale,
        );
    }
  }

  /// Concise psychological state description for the current quadrant & mode.
  static String describeZone(
    SoundscapeCategory category,
    TunePosition position,
  ) {
    final isIntense = position.intensity >= 0.5;
    final isDense = position.density >= 0.5;

    switch (category) {
      case SoundscapeCategory.pomodoro:
      case SoundscapeCategory.focus:
        if (isIntense && isDense) return 'Deep work & deadline drive';
        if (isIntense && !isDense) return 'Sharp focus, light weight';
        if (!isIntense && isDense) return 'Steady focus, low fatigue';
        return 'Gentle, creative flow';

      case SoundscapeCategory.relax:
        if (!isIntense && !isDense) return 'Deep release & open space';
        if (!isIntense && isDense) return 'Warm, cocooned calm';
        if (isIntense && !isDense) return 'Lightly uplifting unwind';
        return 'Transition from tension';

      case SoundscapeCategory.sleep:
        if (!isIntense && !isDense) return 'Optimal sleep drift';
        if (!isIntense && isDense) return 'Safe, grounding embrace';
        return 'Gentle wind-down';

      case SoundscapeCategory.activity:
        if (isIntense && isDense) return 'High-energy run & HIIT';
        if (isIntense && !isDense) return 'Light tempo & fast cadence';
        if (!isIntense && isDense) return 'Brisk walk & rhythmic hike';
        return 'Mindful walk & yoga flow';

      case SoundscapeCategory.adhd:
        if (!isIntense && isDense) return 'Steady anchor, low stimulation';
        if (isIntense && isDense) return 'Dopamine boost & clear structure';
        if (!isIntense && !isDense) return 'Open space to rest mind';
        return 'Light stimulation, airy feel';
    }
  }

  static double _lerp(double a, double b, double t) {
    final clamped = t.clamp(0.0, 1.0);
    return a + (b - a) * clamped;
  }
}

class _ModeAudioProfile {
  const _ModeAudioProfile({
    required this.intensityWeight,
    required this.masterMin,
    required this.masterMax,
    required this.coreMin,
    required this.coreMax,
    required this.textureMax,
    required this.energyMax,
    required this.boostMin,
    required this.boostMax,
    required this.eqLowSparse,
    required this.eqLowDense,
    required this.eqMidSoft,
    required this.eqMidIntense,
    required this.eqHighSoft,
    required this.eqHighIntense,
    required this.speedMin,
    required this.speedMax,
    required this.pitchMin,
    required this.pitchMax,
  });

  final double intensityWeight;
  final double masterMin;
  final double masterMax;
  final double coreMin;
  final double coreMax;
  final double textureMax;
  final double energyMax;
  final double boostMin;
  final double boostMax;
  final double eqLowSparse;
  final double eqLowDense;
  final double eqMidSoft;
  final double eqMidIntense;
  final double eqHighSoft;
  final double eqHighIntense;
  final double speedMin;
  final double speedMax;
  final double pitchMin;
  final double pitchMax;
}
