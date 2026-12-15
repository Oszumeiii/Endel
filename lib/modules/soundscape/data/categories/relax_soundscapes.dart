import '../../domain/entities/soundscape_item.dart';
import '../../domain/enums/soundscape_category.dart';

/// ─── RELAX ──────────────────────────────────────────────────────────────────
/// 📁 assets/audio/relax/ | Visual: organic waves | 60 BPM
const List<SoundscapeItem> relaxSoundscapes = [
  SoundscapeItem(
    id: 'relax_calm_ambient_synthwave',
    artworkAsset:
        'assets/images/audio_covers/relax_calm_ambient_synthwave.webp',
    title: 'Calm Ambient',
    subtitle: 'Warm synthwave pads drifting into tranquil stillness',
    category: SoundscapeCategory.relax,
    audioFile: 'cynicmusic - Calm Ambient 1 (Synthwave 4k).mp3',
    tags: ['ambient', 'synthwave', 'calm'],
  ),
  SoundscapeItem(
    id: 'relax_a_shade',
    artworkAsset: 'assets/images/audio_covers/relax_a_shade.webp',
    title: 'A Shade',
    subtitle: 'Soft shaded harmonies easing tension and fatigue',
    category: SoundscapeCategory.relax,
    audioFile: 'HoliznaCC020A20Shade.mp3',
    tags: ['shade', 'harmony', 'rest'],
  ),
  SoundscapeItem(
    id: 'relax_city_lights',
    artworkAsset: 'assets/images/audio_covers/relax_city_lights.webp',
    title: 'City Lights',
    subtitle: 'Distant evening glow soothing a busy mind',
    category: SoundscapeCategory.relax,
    audioFile: 'HoliznaCC020City%20Lights.mp3',
    tags: ['city', 'evening', 'chill'],
  ),
  SoundscapeItem(
    id: 'relax_find_peace',
    artworkAsset: 'assets/images/audio_covers/relax_find_peace.webp',
    title: 'Find Peace',
    subtitle: 'Gentle restorative tones for quiet reflection',
    category: SoundscapeCategory.relax,
    audioFile: 'HoliznaCC020Find20Peace.mp3',
    tags: ['peace', 'quiet', 'soothing'],
  ),
  SoundscapeItem(
    id: 'relax_ambient_hope',
    artworkAsset: 'assets/images/audio_covers/relax_ambient_hope.webp',
    title: 'Ambient Hope',
    subtitle: 'Luminous melodic warmth uplifting your mood',
    category: SoundscapeCategory.relax,
    audioFile: 'Komiku20Ambiant%20Hope.mp3',
    tags: ['hope', 'melody', 'warmth'],
  ),
  SoundscapeItem(
    id: 'relax_monoliths',
    artworkAsset: 'assets/images/audio_covers/relax_monoliths.webp',
    title: 'Monoliths',
    subtitle: 'Spacious resonant chords grounding body and mind',
    category: SoundscapeCategory.relax,
    audioFile: 'SpringySpringo - monoliths.mp3',
    tags: ['monoliths', 'space', 'zen'],
  ),
];
