import '../../domain/entities/soundscape_item.dart';
import '../../domain/enums/soundscape_category.dart';

/// ─── ADHD ───────────────────────────────────────────────────────────────────
/// 📁 assets/audio/adhd/ | Visual: constellation | 110 BPM
const List<SoundscapeItem> adhdSoundscapes = [
  SoundscapeItem(
    id: 'adhd_glacier_breath',
    title: 'Glacier Breath',
    subtitle: 'Cool steady ambience anchoring wandering thoughts',
    category: SoundscapeCategory.adhd,
    audioFile: 'glacier-breath.m4a',
    tags: ['adhd', 'anchor', 'steady'],
  ),
  SoundscapeItem(
    id: 'adhd_balance',
    title: 'Balance',
    subtitle: 'Even-keeled harmonic flow easing restless attention',
    category: SoundscapeCategory.adhd,
    audioFile: 'Komiku20Balance.mp3',
    tags: ['balance', 'flow', 'clarity'],
  ),
  SoundscapeItem(
    id: 'adhd_library_hush',
    title: 'Library Hush',
    subtitle: 'Soft acoustic cocoon masking external distractions',
    category: SoundscapeCategory.adhd,
    audioFile: 'library-hush.m4a',
    tags: ['library', 'hush', 'masking'],
  ),
  SoundscapeItem(
    id: 'adhd_chill_cold',
    title: 'Chill Cold',
    subtitle: 'Crisp rhythmic pulse supporting sustained focus',
    category: SoundscapeCategory.adhd,
    audioFile: 'Loyalty20Music20Chill20Cold.mp3',
    tags: ['chill', 'pulse', 'focus'],
  ),
  SoundscapeItem(
    id: 'adhd_rain_window_notes',
    title: 'Rain Window Notes',
    subtitle: 'Gentle rain and soft notes for sensory regulation',
    category: SoundscapeCategory.adhd,
    audioFile: 'rain-window-notes.m4a',
    tags: ['rain', 'notes', 'sensory'],
  ),
  SoundscapeItem(
    id: 'adhd_still_desk',
    title: 'Still Desk',
    subtitle: 'Grounded minimal cadence keeping tasks on track',
    category: SoundscapeCategory.adhd,
    audioFile: 'still-desk.m4a',
    tags: ['desk', 'minimal', 'grounding'],
  ),
];
