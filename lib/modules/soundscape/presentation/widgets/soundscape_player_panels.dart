import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/language/generated/l10n.dart';
import '../cubit/soundscape_cubit.dart';
import '../cubit/soundscape_state.dart';
import 'endel_countdown_clock.dart';
import 'endel_timer_selector.dart';
import 'endel_visual_selector.dart';
import 'pomodoro_controls.dart';
import 'player_glass_surface.dart';

/// Session tools and transport, kept separate from the visualizer.
class ClassicPlaybackControls extends StatelessWidget {
  const ClassicPlaybackControls({
    super.key,
    required this.onTune,
    required this.onChooseVisual,
    required this.circularClock,
    required this.onToggleClock,
  });
  final VoidCallback onTune;
  final VoidCallback onChooseVisual;

  final bool circularClock;
  final VoidCallback onToggleClock;

  Future<void> _showTimer(BuildContext context) async {
    final cubit = context.read<SoundscapeCubit>();
    if (cubit.state.pomodoro != null) {
      await showPomodoroSelector(context);
      return;
    }
    final result = await SessionTimerSheet.show(
      context,
      initial: cubit.state.selectedDuration,
    );
    if (result != null && !cubit.isClosed && cubit.state.pomodoro == null) {
      cubit.selectDuration(result.duration);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.maybeOf(context);
    final cubit = context.read<SoundscapeCubit>();
    return Column(
      key: const Key('audio_player_panel'),
      mainAxisSize: MainAxisSize.min,
      children: [
        BlocBuilder<SoundscapeCubit, SoundscapeState>(
          buildWhen: (previous, current) =>
              previous.activeWaveStyle != current.activeWaveStyle ||
              previous.isAutoVisual != current.isAutoVisual,
          builder: (context, state) => EndelVisualSelector(
            key: const Key('visual_quick_selector'),
            activeWaveStyle: state.activeWaveStyle,
            isAutoVisual: state.isAutoVisual,
            onWaveStyleSelected: cubit.setManualWaveStyle,
          ),
        ),
        BlocSelector<SoundscapeCubit, SoundscapeState, bool>(
          selector: (state) => state.pomodoro != null,
          builder: (context, enabled) => enabled
              ? const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: PomodoroControls(),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 4),
        BlocSelector<
          SoundscapeCubit,
          SoundscapeState,
          ({
            String time,
            bool playing,
            bool loading,
            double progress,
            bool pomodoro,
          })
        >(
          selector: (state) => (
            time: state.formattedDisplayTime,
            playing: state.isPlaying,
            loading: state.isLoading,
            progress: state.timerProgress,
            pomodoro: state.pomodoro != null,
          ),
          builder: (context, clock) => Container(
            key: const Key('session_transport_surface'),
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: playerGlassDecoration(context, radius: 22),
            child: Row(
              key: const Key('session_transport_row'),
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                  key: Key(
                    clock.pomodoro
                        ? 'pomodoro_selector'
                        : 'session_timer_button',
                  ),
                  tooltip: clock.pomodoro
                      ? 'Pomodoro'
                      : s?.playerTimer ?? 'Session timer',
                  style: _sessionActionStyle(context),
                  onPressed: () => _showTimer(context),
                  icon: Icon(
                    clock.pomodoro
                        ? Icons.timelapse_rounded
                        : Icons.timer_outlined,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  key: const Key('reset_timer_button'),
                  tooltip: s?.playerReset ?? 'Reset timer',
                  style: _sessionActionStyle(context),
                  onPressed: cubit.resetTimer,
                  icon: const Icon(Icons.restart_alt_rounded, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: EndelCountdownClock(
                    displayTime: clock.time,
                    horizontal: true,
                    showTime: true,
                    timeReplacement: circularClock
                        ? Tooltip(
                            message:
                                Localizations.localeOf(context).languageCode ==
                                    'vi'
                                ? 'Đổi sang đồng hồ cổ điển'
                                : 'Switch to classic clock',
                            child: SizedBox.expand(
                              child: IconButton(
                                key: const Key('clock_mode_button'),
                                onPressed: onToggleClock,
                                style: IconButton.styleFrom(
                                  minimumSize: const Size(44, 44),
                                  foregroundColor:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? const Color(0xFFD5C1FF)
                                      : const Color(0xFF6536A2),
                                ),
                                icon: const Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 26,
                                ),
                              ),
                            ),
                          )
                        : null,
                    isPlaying: clock.playing,
                    isLoading: clock.loading,
                    progress: clock.progress,
                    onTogglePlayPause: cubit.togglePlayPause,
                    onStop: cubit.stop,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  key: const Key('tune_sound_button'),
                  tooltip: s?.playerTune ?? 'Tune Sound',
                  style: _sessionActionStyle(context),
                  onPressed: onTune,
                  icon: const Icon(Icons.tune_rounded, size: 22),
                ),
              ],
            ),
          ),
        ),
        BlocSelector<
          SoundscapeCubit,
          SoundscapeState,
          ({bool error, bool complete})
        >(
          selector: (state) =>
              (error: state.hasError, complete: state.isSessionComplete),
          builder: (context, status) => status.error || status.complete
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                    status.error
                        ? s?.playerError ??
                              'Unable to play audio. Please try again.'
                        : s?.playerComplete ?? 'Session complete.',
                    key: const Key('audio_status'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: status.error
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.tertiary,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

ButtonStyle _sessionActionStyle(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  final ink = dark ? Colors.white : Colors.black;
  return IconButton.styleFrom(
    minimumSize: const Size(44, 44),
    padding: const EdgeInsets.all(8),
    foregroundColor: ink,
    backgroundColor: ink.withValues(alpha: .07),
    side: BorderSide(color: ink.withValues(alpha: .23), width: 1),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    disabledForegroundColor: ink.withValues(alpha: .35),
    disabledBackgroundColor: ink.withValues(alpha: .04),
  );
}
