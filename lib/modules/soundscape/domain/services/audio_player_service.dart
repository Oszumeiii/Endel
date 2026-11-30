import '../entities/soundscape_item.dart';
import '../entities/tune_sound_config.dart';

/// Trạng thái phát âm thanh
enum AudioEngineStatus {
  idle,
  loading,
  playing,
  paused,
  error,
}

/// Abstract Contract cho Audio Player Engine.
/// Giúp tách biệt hoàn toàn thư viện phát âm thanh (just_audio, audioplayers, etc.)
/// khỏi Presentation Layer và BLoC.
abstract class AudioPlayerService {
  /// Stream phát ra trạng thái audio player
  Stream<AudioEngineStatus> get statusStream;

  /// Stream phát ra vị trí hiện tại của bài hát
  Stream<Duration> get positionStream;

  /// Stream phát ra âm lượng thực tế của player (hỗ trợ fade-in / fade-out)
  Stream<double> get volumeStream => const Stream<double>.empty();

  /// Trạng thái hiện tại
  AudioEngineStatus get currentStatus;

  /// Bắt đầu phát soundscape với loop vô tận và hiệu ứng fade-in mượt mà
  Future<void> playSoundscape(
    SoundscapeItem soundscape, {
    Duration fadeInDuration = const Duration(milliseconds: 1500),
  });

  /// Tạm dừng phát
  Future<void> pause();

  /// Tiếp tục phát
  Future<void> resume();

  /// Giảm âm lượng mà không dừng player, dùng cho đoạn cuối của timer.
  Future<void> fadeOut({required Duration duration});

  /// Dừng phát hoàn toàn (có hỗ trợ fade-out mượt mà)
  Future<void> stop({
    Duration fadeOutDuration = const Duration(milliseconds: 1000),
  });

  /// Điều chỉnh âm lượng từ 0.0 đến 1.0
  Future<void> setVolume(double volume);

  /// Cấu hình danh sách stem/track bổ trợ cho real-time mixer theo category.
  Future<void> configureStems(List<SoundscapeItem> stemCandidates);

  /// Áp dụng tham số mixer từ Tune Sound theo thời gian thực.
  Future<void> applyTuneParams(TuneAudioParams params);

  /// Giải phóng tài nguyên
  Future<void> dispose();
}
