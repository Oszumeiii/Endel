import '../../domain/entities/soundscape_item.dart';
import '../../domain/enums/soundscape_category.dart';

/// ─── FOCUS ──────────────────────────────────────────────────────────────────
/// 📁 assets/audio/focus/ | Visual: geometric | 120 BPM
const List<SoundscapeItem> focusSoundscapes = [
  SoundscapeItem(
    id: 'focus_candle_smoke_slow_jam',
    title: 'Candle Smoke Slow Jam',
    subtitle: 'Warm unhurried groove for sustained deep work',
    category: SoundscapeCategory.focus,
    audioFile: 'candle-smoke-slow-jam.m4a',
    tags: ['slow-jam', 'warm', 'deep-work'],
  ),
  SoundscapeItem(
    id: 'focus_beach',
    title: 'Coastal Focus',
    subtitle: 'Crisp sunlit ambience keeping attention steady',
    category: SoundscapeCategory.focus,
    audioFile: 'Komiku20Beach.mp3',
    tags: ['beach', 'clarity', 'study'],
  ),
  SoundscapeItem(
    id: 'focus_quiet_keys',
    title: 'Quiet Keys',
    subtitle: 'Delicate keyboard pulse for effortless concentration',
    category: SoundscapeCategory.focus,
    audioFile: 'quiet-keys.m4a',
    tags: ['keys', 'piano', 'coding'],
  ),
  SoundscapeItem(
    id: 'focus_rain_on_the_sill',
    title: 'Rain on the Sill',
    subtitle: 'Soft window rainfall masking outside distractions',
    category: SoundscapeCategory.focus,
    audioFile: 'rain-on-the-sill.m4a',
    tags: ['rain', 'window', 'flow'],
  ),
  SoundscapeItem(
    id: 'focus_velour_midnight',
    title: 'Velour Midnight',
    subtitle: 'Smooth late-night textures for creative problem solving',
    category: SoundscapeCategory.focus,
    audioFile: 'velour-midnight.m4a',
    tags: ['midnight', 'smooth', 'creative'],
  ),
  SoundscapeItem(
    id: 'focus_window_seat_study',
    title: 'Window Seat Study',
    subtitle: 'Calm rhythmic backdrop built for long study sessions',
    category: SoundscapeCategory.focus,
    audioFile: 'window-seat-study.m4a',
    tags: ['study', 'reading', 'pomodoro'],
  ),
];
