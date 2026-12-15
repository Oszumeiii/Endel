import '../../domain/entities/soundscape_item.dart';
import '../../domain/enums/soundscape_category.dart';

/// ─── SLEEP ──────────────────────────────────────────────────────────────────
/// 📁 assets/audio/sleep/ | Visual: breathing aura | 48 BPM
const List<SoundscapeItem> sleepSoundscapes = [
  SoundscapeItem(
    id: 'sleep_rain_meditation',
    artworkAsset: 'assets/images/audio_covers/sleep_rain_meditation.webp',
    title: 'Rain & Meditation',
    subtitle: 'Gentle night rainfall guiding mind into deep rest',
    category: SoundscapeCategory.sleep,
    audioFile: 'HoliznaCC0 - Rain _ Sleep _ Meditation.mp3',
    tags: ['rain', 'meditation', 'rest'],
  ),
  SoundscapeItem(
    id: 'sleep_first_snow',
    artworkAsset: 'assets/images/audio_covers/sleep_first_snow.webp',
    title: 'First Snow',
    subtitle: 'Hushed winter stillness softening into slumber',
    category: SoundscapeCategory.sleep,
    audioFile: 'HoliznaCC020First%20Snow.mp3.mp3',
    tags: ['snow', 'winter', 'calm'],
  ),
  SoundscapeItem(
    id: 'sleep_into_the_caves',
    artworkAsset: 'assets/images/audio_covers/sleep_into_the_caves.webp',
    title: 'Into the Caves',
    subtitle: 'Deep reverberant shelter for restorative sleep',
    category: SoundscapeCategory.sleep,
    audioFile: 'into_the_caves.mp3',
    tags: ['caves', 'reverberant', 'rest'],
  ),
  SoundscapeItem(
    id: 'sleep_night_garden_nocturne',
    artworkAsset: 'assets/images/audio_covers/sleep_night_garden_nocturne.webp',
    title: 'Night Garden Nocturne',
    subtitle: 'Velvet nocturnal melody easing into unconscious rest',
    category: SoundscapeCategory.sleep,
    audioFile: 'night-garden-nocturne.m4a',
    tags: ['nocturne', 'night', 'lullaby'],
  ),
  SoundscapeItem(
    id: 'sleep_slow_tide',
    artworkAsset: 'assets/images/audio_covers/sleep_slow_tide.webp',
    title: 'Slow Tide',
    subtitle: 'Weightless oceanic drift through delta sleep',
    category: SoundscapeCategory.sleep,
    audioFile: 'slow-tide.m4a',
    tags: ['tide', 'ocean', 'delta'],
  ),
  SoundscapeItem(
    id: 'sleep_deep_sea',
    artworkAsset: 'assets/images/audio_covers/sleep_deep_sea.webp',
    title: 'Deep Sea',
    subtitle: 'Submerged low-frequency calm for uninterrupted sleep',
    category: SoundscapeCategory.sleep,
    audioFile: 'Umplix - Deep Sea.mp3',
    tags: ['deep-sea', 'underwater', 'sleep'],
  ),
];
