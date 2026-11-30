import '../entities/tune_sound_config.dart';
import '../enums/soundscape_category.dart';

/// Maps a normalized 2D [TunePosition] to mode-specific audio & visual parameters
/// while keeping the 4 edge labels (Intense / Soft / Dense / Sparse) identical
/// across Focus, Relax, Sleep, Activity, and ADHD.
abstract final class TuneSoundMapper {
  /// Default puck coordinates tailored to the psychological goal of each mode.
  static TunePosition defaultPositionFor(SoundscapeCategory category) {
    switch (category) {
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
  static TuneAudioParams mapToAudioParams(
    SoundscapeCategory category,
    TunePosition position,
  ) {
    final intensity = position.intensity; // 0 = Soft, 1 = Intense
    final density = position.density; // 0 = Sparse, 1 = Dense

    switch (category) {
      case SoundscapeCategory.focus:
        // Intense+Dense = deep work drive; Soft+Sparse = light creative focus.
        return TuneAudioParams(
          masterGain: _lerp(0.68, 1.0, 0.65 * intensity + 0.35 * density),
          coreGain: _lerp(0.75, 1.0, 0.55 * intensity + 0.45 * density),
          textureGain: _lerp(0.08, 0.78, density),
          energyGain: _lerp(0.06, 0.80, intensity),
          loudnessBoostDb: _lerp(1.5, 5.5, intensity),
        );

      case SoundscapeCategory.relax:
        // Prioritizes Soft region; keeps energy layer gentle even near top.
        return TuneAudioParams(
          masterGain: _lerp(0.58, 0.90, 0.60 * intensity + 0.40 * density),
          coreGain: _lerp(0.68, 0.94, 0.50 * intensity + 0.50 * density),
          textureGain: _lerp(0.06, 0.72, density),
          energyGain: _lerp(0.0, 0.48, intensity),
          loudnessBoostDb: _lerp(0.8, 3.8, intensity),
        );

      case SoundscapeCategory.sleep:
        // Guides user toward Soft+Sparse; heavily attenuates Intense stimulation.
        return TuneAudioParams(
          masterGain: _lerp(0.48, 0.78, 0.55 * intensity + 0.45 * density),
          coreGain: _lerp(0.58, 0.85, 0.45 * intensity + 0.55 * density),
          textureGain: _lerp(0.04, 0.58, density),
          energyGain: _lerp(0.0, 0.28, intensity),
          loudnessBoostDb: _lerp(0.0, 2.2, intensity),
        );

      case SoundscapeCategory.activity:
        // High physical drive & rhythmic push.
        return TuneAudioParams(
          masterGain: _lerp(0.72, 1.0, 0.70 * intensity + 0.30 * density),
          coreGain: _lerp(0.78, 1.0, 0.60 * intensity + 0.40 * density),
          textureGain: _lerp(0.12, 0.80, density),
          energyGain: _lerp(0.14, 0.90, intensity),
          loudnessBoostDb: _lerp(2.2, 6.0, intensity),
        );

      case SoundscapeCategory.adhd:
        // Dense acts as steady anchor; Soft controls overstimulation.
        return TuneAudioParams(
          masterGain: _lerp(0.64, 0.96, 0.50 * intensity + 0.50 * density),
          coreGain: _lerp(0.72, 0.98, 0.35 * intensity + 0.65 * density),
          textureGain: _lerp(0.12, 0.84, density),
          energyGain: _lerp(0.04, 0.68, intensity),
          loudnessBoostDb: _lerp(1.2, 4.8, intensity),
        );
    }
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
