import '../../domain/entities/soundscape_item.dart';
import '../../domain/enums/soundscape_category.dart';

/// ─── ACTIVITY ───────────────────────────────────────────────────────────────
/// 📁 assets/audio/activity/ | Visual: kinetic flux | 135 BPM
const List<SoundscapeItem> activitySoundscapes = [
  SoundscapeItem(
    id: 'activity_back_pocket',
    artworkAsset: 'assets/images/audio_covers/activity_back_pocket.webp',
    title: 'Back Pocket',
    subtitle: 'Crisp upbeat groove keeping your stride light',
    category: SoundscapeCategory.activity,
    audioFile: 'back-pocket.m4a',
    tags: ['groove', 'walk', 'upbeat'],
  ),
  SoundscapeItem(
    id: 'activity_bright_weather_club',
    artworkAsset:
        'assets/images/audio_covers/activity_bright_weather_club.webp',
    title: 'Bright Weather Club',
    subtitle: 'Sunny kinetic rhythm for daily vitality and motion',
    category: SoundscapeCategory.activity,
    audioFile: 'bright-weather-club.m4a',
    tags: ['bright', 'vitality', 'motion'],
  ),
  SoundscapeItem(
    id: 'activity_back_to_the_80s',
    artworkAsset: 'assets/images/audio_covers/activity_back_to_the_80s.webp',
    title: 'Back to the 80s',
    subtitle: 'Retro synth drive powering workouts and runs',
    category: SoundscapeCategory.activity,
    audioFile: 'HoliznaCC020Back20The%2080s.mp3',
    tags: ['retro', 'synth', 'workout'],
  ),
  SoundscapeItem(
    id: 'activity_final_level',
    artworkAsset: 'assets/images/audio_covers/activity_final_level.webp',
    title: 'Final Level',
    subtitle: 'High-energy arcade pulse for peak endurance',
    category: SoundscapeCategory.activity,
    audioFile: 'HoliznaCC020Final%20Level.mp3',
    tags: ['energy', 'endurance', 'run'],
  ),
  SoundscapeItem(
    id: 'activity_dance_activate',
    artworkAsset: 'assets/images/audio_covers/activity_dance_activate.webp',
    title: 'Dance Activate',
    subtitle: 'Driving dance tempo energizing full-body movement',
    category: SoundscapeCategory.activity,
    audioFile: 'Loyalty20Music20Dance20ACTIVATE.mp3',
    tags: ['dance', 'activate', 'cardio'],
  ),
  SoundscapeItem(
    id: 'activity_morning_lap',
    artworkAsset: 'assets/images/audio_covers/activity_morning_lap.webp',
    title: 'Morning Lap',
    subtitle: 'Fresh morning cadence built for brisk outdoor laps',
    category: SoundscapeCategory.activity,
    audioFile: 'morning-lap.m4a',
    tags: ['morning', 'lap', 'pace'],
  ),
];
