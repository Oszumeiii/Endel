import 'package:flutter_test/flutter_test.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/entities/pomodoro_session.dart';

void main() {
  test('classic takes a long break every four completed work sessions', () {
    var session = const PomodoroSession(
      variant: PomodoroVariant.traditional,
      longBreakMinutes: 30,
    );
    for (var cycle = 1; cycle <= 8; cycle++) {
      session = session.advance(const Duration(minutes: 25));
      expect(session.completedWorkSessions, cycle);
      expect(
        session.phase,
        cycle % 4 == 0 ? PomodoroPhase.longBreak : PomodoroPhase.shortBreak,
      );
      expect(session.remaining, Duration(minutes: cycle % 4 == 0 ? 30 : 5));
      session = session.advance(session.remaining!);
      expect(session.phase, PomodoroPhase.work);
      expect(session.remaining, const Duration(minutes: 25));
    }
  });

  test('delayed ticks preserve elapsed time across multiple phases', () {
    final session = const PomodoroSession(
      variant: PomodoroVariant.traditional,
    ).advance(const Duration(minutes: 122));
    expect(session.completedWorkSessions, 4);
    expect(session.phase, PomodoroPhase.longBreak);
    expect(session.remaining, const Duration(minutes: 13));
  });

  for (final variant in [
    PomodoroVariant.deepWork,
    PomodoroVariant.ultradian,
    PomodoroVariant.micro10,
    PomodoroVariant.micro15,
  ]) {
    test('${variant.name} alternates correct work and break durations', () {
      var session = PomodoroSession(variant: variant);
      for (var i = 0; i < 4; i++) {
        session = session.advance(Duration(minutes: variant.workMinutes!));
        expect(session.phase, PomodoroPhase.shortBreak);
        expect(session.remaining, Duration(minutes: variant.breakMinutes));
        session = session.advance(session.remaining!);
        expect(session.phase, PomodoroPhase.work);
      }
    });
  }

  for (final (work, rest) in [(1, 5), (50, 10), (90, 15)]) {
    test('flowtime maps $work minutes to $rest minutes of rest', () {
      final working = const PomodoroSession(
        variant: PomodoroVariant.flowtime,
      ).advance(Duration(minutes: work));
      expect(working.isFlowWork, isTrue);
      expect(working.remaining, isNull);
      expect(working.completedWorkSessions, 0);
      final resting = working.finishFlowWork();
      expect(resting.remaining, Duration(minutes: rest));
      expect(resting.completedWorkSessions, 1);
      final next = resting.advance(Duration(minutes: rest, seconds: 2));
      expect(next.isFlowWork, isTrue);
      expect(next.elapsed, const Duration(seconds: 2));
      expect(next.reset().completedWorkSessions, 0);
    });
  }

  test('flowtime cannot count empty work as completed', () {
    const session = PomodoroSession(variant: PomodoroVariant.flowtime);
    expect(session.finishFlowWork(), session);
  });
}
