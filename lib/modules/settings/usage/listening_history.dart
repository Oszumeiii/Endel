import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../data/local/shared_prefs/storage.dart';

/// Local daily totals in milliseconds, independent of the session timer.
class ListeningHistory extends ChangeNotifier {
  static final shared = ListeningHistory();
  static String dayKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  Duration durationFor(DateTime date) =>
      Duration(milliseconds: Storage.listeningHistory[dayKey(date)] ?? 0);

  Future<void> record(DateTime end, Duration elapsed) async {
    if (elapsed <= Duration.zero) return;
    // SharedPreferences updates its local cache synchronously before writing.
    // Merge before the first await so consecutive checkpoints cannot overwrite one another.
    final history = Storage.listeningHistory;
    var cursor = end.subtract(elapsed);
    while (cursor.isBefore(end)) {
      final midnight = DateTime(cursor.year, cursor.month, cursor.day + 1);
      final until = midnight.isBefore(end) ? midnight : end;
      final key = dayKey(cursor);
      history[key] =
          (history[key] ?? 0) + until.difference(cursor).inMilliseconds;
      cursor = until;
    }
    await Storage.setListeningHistory(history);
    notifyListeners();
  }
}

/// Monotonic elapsed time avoids counting wall-clock adjustments as listening.
/// Periodic checkpoints also retain background playback when timers are delayed.
class ListeningTracker {
  ListeningTracker({
    ListeningHistory? history,
    DateTime Function()? now,
    Duration Function()? elapsed,
  }) : history = history ?? ListeningHistory.shared,
       _now = now ?? DateTime.now,
       _elapsed = elapsed {
    _watch.start();
  }
  final ListeningHistory history;
  final DateTime Function() _now;
  final Duration Function()? _elapsed;
  final Stopwatch _watch = Stopwatch();
  Timer? _timer;
  Duration? _checkpoint;
  Future<void> _pending = Future<void>.value();
  Duration get _time => _elapsed?.call() ?? _watch.elapsed;

  void setPlaying(bool playing) {
    if (playing) {
      if (_checkpoint != null) return;
      _checkpoint = _time;
      _timer = Timer.periodic(const Duration(seconds: 10), (_) => flush());
    } else {
      flush();
      _checkpoint = null;
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> flush() {
    final previous = _checkpoint;
    if (previous == null) return _pending;
    final current = _time;
    _checkpoint = current;
    final delta = current - previous;
    if (delta <= Duration.zero) return _pending;
    _pending = history.record(_now(), delta).catchError((Object error) {
      debugPrint('Unable to save listening history: $error');
    });
    return _pending;
  }

  Future<void> close() async {
    _timer?.cancel();
    await flush();
    _checkpoint = null;
    _watch.stop();
  }
}
