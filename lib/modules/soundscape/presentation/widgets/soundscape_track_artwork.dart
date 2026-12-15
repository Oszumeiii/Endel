import 'package:flutter/material.dart';
import '../../domain/entities/soundscape_item.dart';

/// Bundled audio covers stay the same when the visual effect changes.
class SoundscapeTrackArtwork extends StatelessWidget {
  const SoundscapeTrackArtwork({
    super.key,
    required this.track,
    this.selected = false,
    this.size = 46,
  });

  final SoundscapeItem track;
  final bool selected;
  final double size;

  static const _icons = <String, IconData>{
    'relax_calm_ambient_synthwave': Icons.surround_sound_outlined,
    'relax_a_shade': Icons.umbrella_outlined,
    'relax_city_lights': Icons.location_city_rounded,
    'relax_find_peace': Icons.spa_outlined,
    'relax_ambient_hope': Icons.wb_twilight_rounded,
    'relax_monoliths': Icons.landscape_outlined,
    'focus_candle_smoke_slow_jam': Icons.local_fire_department_outlined,
    'focus_beach': Icons.beach_access_outlined,
    'focus_quiet_keys': Icons.piano_outlined,
    'focus_rain_on_the_sill': Icons.water_drop_outlined,
    'focus_velour_midnight': Icons.dark_mode_outlined,
    'focus_window_seat_study': Icons.menu_book_rounded,
    'pomodoro_candle_smoke_slow_jam': Icons.timer_outlined,
    'pomodoro_beach': Icons.sailing_outlined,
    'pomodoro_quiet_keys': Icons.keyboard_outlined,
    'pomodoro_rain_on_the_sill': Icons.grain_rounded,
    'pomodoro_velour_midnight': Icons.nights_stay_outlined,
    'pomodoro_window_seat_study': Icons.auto_stories_outlined,
    'sleep_rain_meditation': Icons.umbrella_rounded,
    'sleep_first_snow': Icons.ac_unit_rounded,
    'sleep_into_the_caves': Icons.terrain_rounded,
    'sleep_night_garden_nocturne': Icons.local_florist_outlined,
    'sleep_slow_tide': Icons.waves_rounded,
    'sleep_deep_sea': Icons.scuba_diving_rounded,
    'activity_back_pocket': Icons.headphones_rounded,
    'activity_bright_weather_club': Icons.wb_sunny_outlined,
    'activity_back_to_the_80s': Icons.radio_rounded,
    'activity_final_level': Icons.sports_esports_outlined,
    'activity_dance_activate': Icons.music_note_rounded,
    'activity_morning_lap': Icons.directions_run_rounded,
    'adhd_glacier_breath': Icons.severe_cold_rounded,
    'adhd_balance': Icons.balance_rounded,
    'adhd_library_hush': Icons.local_library_outlined,
    'adhd_chill_cold': Icons.air_rounded,
    'adhd_rain_window_notes': Icons.window_rounded,
    'adhd_still_desk': Icons.desk_outlined,
  };

  static IconData iconFor(SoundscapeItem track) =>
      _icons[track.id] ?? Icons.audiotrack_rounded;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: selected
                ? [colors.primary, colors.tertiary]
                : [colors.primaryContainer, colors.tertiaryContainer],
          ),
          border: Border.all(
            color: colors.primary.withValues(alpha: selected ? .5 : .16),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: track.artworkAsset == null
            ? _fallback(context)
            : Image.asset(
                track.artworkAsset!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                    .ceil()
                    .clamp(1, 512)
                    .toInt(),
                errorBuilder: (context, error, stackTrace) =>
                    _fallback(context),
              ),
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Icon(
      iconFor(track),
      size: size * .52,
      color: selected ? colors.onPrimary : colors.onPrimaryContainer,
    );
  }
}
