import '../domain/entities/soundscape_item.dart';
import '../domain/enums/soundscape_category.dart';
import 'categories/activity_soundscapes.dart';
import 'categories/adhd_soundscapes.dart';
import 'categories/focus_soundscapes.dart';
import 'categories/relax_soundscapes.dart';
import 'categories/sleep_soundscapes.dart';

/// ============================================================================
/// 🎵 SOUNDSCAPE REGISTRY – Quản lý danh mục âm thanh tập trung
///
/// Registry tổng hợp các bài hát từ từng file thể loại riêng biệt nằm trong
/// thư mục `categories/` để tránh bùng nổ số dòng và dễ dàng bảo trì.
///
/// ─── 1. THÊM BÀI HÁT MỚI:
///   Mở file thể loại tương ứng trong `lib/modules/soundscape/data/categories/`
///   (ví dụ: `relax_soundscapes.dart`) và thêm `SoundscapeItem(...)` vào danh sách.
///
/// ─── 2. THÊM THỂ LOẠI MỚI:
///   Bước 1: Tạo file mới trong `categories/` (ví dụ: `meditation_soundscapes.dart`)
///   Bước 2: Import file đó và thêm `...meditationSoundscapes` vào `_registry` bên dưới.
/// ============================================================================
class SoundscapeRegistry {
  SoundscapeRegistry._();

  static const List<SoundscapeItem> _registry = [
    ...relaxSoundscapes,
    ...focusSoundscapes,
    ...sleepSoundscapes,
    ...activitySoundscapes,
    ...adhdSoundscapes,
  ];

  // Reuse bundled focus audio while keeping Pomodoro track preferences separate.
  static final List<SoundscapeItem> _pomodoroTracks = focusSoundscapes
      .map(
        (track) => track.copyWith(
          id: track.id.replaceFirst('focus_', 'pomodoro_'),
          category: SoundscapeCategory.pomodoro,
          audioPath: track.audioPath,
        ),
      )
      .toList(growable: false);

  static List<SoundscapeItem> get allSoundscapes =>
      List.unmodifiable([..._registry, ..._pomodoroTracks]);

  static List<SoundscapeItem> getByCategory(SoundscapeCategory category) =>
      allSoundscapes.where((item) => item.category == category).toList();

  static SoundscapeItem? getById(String id) {
    try {
      return allSoundscapes.firstWhere((item) => item.id == id);
    } catch (_) {
      return null;
    }
  }

  static SoundscapeItem get defaultSoundscape => _registry.first;

  static List<SoundscapeCategory> get availableCategories =>
      SoundscapeCategory.values;
}
