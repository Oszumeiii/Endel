import 'package:equatable/equatable.dart';

enum PomodoroVariant {
  traditional(25, 5),
  deepWork(52, 17),
  ultradian(90, 20),
  flowtime(null, 5),
  micro10(10, 2),
  micro15(15, 3);

  const PomodoroVariant(this.workMinutes, this.breakMinutes);
  final int? workMinutes;
  final int breakMinutes;
}

enum PomodoroPhase { work, shortBreak, longBreak }

/// Pure session clock. Delayed ticks carry over across phase boundaries.
class PomodoroSession extends Equatable {
  const PomodoroSession({
    required this.variant,
    this.longBreakMinutes = 20,
    this.phase = PomodoroPhase.work,
    this.completedWorkSessions = 0,
    this.elapsed = Duration.zero,
    this.flowBreak = const Duration(minutes: 5),
  }) : assert(longBreakMinutes >= 15 && longBreakMinutes <= 30);

  final PomodoroVariant variant;
  final int longBreakMinutes;
  final PomodoroPhase phase;
  final int completedWorkSessions;
  final Duration elapsed;
  final Duration flowBreak;

  bool get isFlowWork =>
      variant == PomodoroVariant.flowtime && phase == PomodoroPhase.work;

  Duration? get duration => switch (phase) {
    PomodoroPhase.work =>
      variant.workMinutes == null
          ? null
          : Duration(minutes: variant.workMinutes!),
    PomodoroPhase.longBreak => Duration(minutes: longBreakMinutes),
    PomodoroPhase.shortBreak =>
      variant == PomodoroVariant.flowtime
          ? flowBreak
          : Duration(minutes: variant.breakMinutes),
  };

  Duration? get remaining => duration == null ? null : duration! - elapsed;

  PomodoroSession reset() =>
      PomodoroSession(variant: variant, longBreakMinutes: longBreakMinutes);

  PomodoroSession finishFlowWork() {
    if (!isFlowWork || elapsed <= Duration.zero) return this;
    return _next();
  }

  PomodoroSession advance(Duration delta) {
    if (delta <= Duration.zero) return this;
    var session = this;
    var pending = delta;
    while (session.remaining != null && pending >= session.remaining!) {
      pending -= session.remaining!;
      session = session._next();
    }
    return PomodoroSession(
      variant: variant,
      longBreakMinutes: longBreakMinutes,
      phase: session.phase,
      completedWorkSessions: session.completedWorkSessions,
      elapsed: session.elapsed + pending,
      flowBreak: session.flowBreak,
    );
  }

  PomodoroSession _next() {
    final completed =
        completedWorkSessions + (phase == PomodoroPhase.work ? 1 : 0);
    return PomodoroSession(
      variant: variant,
      longBreakMinutes: longBreakMinutes,
      completedWorkSessions: completed,
      phase: phase != PomodoroPhase.work
          ? PomodoroPhase.work
          : variant == PomodoroVariant.traditional && completed % 4 == 0
          ? PomodoroPhase.longBreak
          : PomodoroPhase.shortBreak,
      flowBreak: isFlowWork
          ? Duration(
              microseconds: (elapsed.inMicroseconds ~/ 5).clamp(
                const Duration(minutes: 5).inMicroseconds,
                const Duration(minutes: 15).inMicroseconds,
              ),
            )
          : flowBreak,
    );
  }

  @override
  List<Object?> get props => [
    variant,
    longBreakMinutes,
    phase,
    completedWorkSessions,
    elapsed,
    flowBreak,
  ];
}
