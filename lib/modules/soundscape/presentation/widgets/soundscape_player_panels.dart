import 'pomodoro_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/language/generated/l10n.dart';
import '../cubit/soundscape_cubit.dart';
import '../cubit/soundscape_state.dart';
import 'endel_countdown_clock.dart';
import 'endel_timer_selector.dart';
import 'endel_visual_selector.dart';

/// Original control order: Tune Sound, visual styles, timer presets, then clock/play.
class ClassicPlaybackControls extends StatelessWidget {
  const ClassicPlaybackControls({
    super.key,
    required this.onTune,
    required this.onChooseVisual,
  });
  final VoidCallback onTune;
  final VoidCallback onChooseVisual;

  @override
  Widget build(BuildContext context) {
    final s = S.maybeOf(context);
    final colors = Theme.of(context).colorScheme;
    final cubit = context.read<SoundscapeCubit>();
    return Column(
      key: const Key('audio_player_panel'),
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton.icon(
          key: const Key('tune_sound_button'),
          onPressed: onTune,
          icon: const Icon(Icons.tune_rounded, size: 18),
          label: Text(s?.playerTune ?? 'Tune Sound'),
        ),
        Row(
          children: [
            Expanded(
              child: BlocBuilder<SoundscapeCubit, SoundscapeState>(
                buildWhen: (p, c) =>
                    p.activeWaveStyle != c.activeWaveStyle ||
                    p.isAutoVisual != c.isAutoVisual,
                builder: (context, state) => EndelVisualSelector(
                  activeWaveStyle: state.activeWaveStyle,
                  isAutoVisual: state.isAutoVisual,
                  onWaveStyleSelected: cubit.setManualWaveStyle,
                ),
              ),
            ),
            IconButton(
              key: const Key('choose_visual_button'),
              tooltip: s?.playerChangeVisual ?? 'Change visual',
              onPressed: onChooseVisual,
              icon: const Icon(Icons.dashboard_customize_outlined, size: 20),
            ),
          ],
        ),
        BlocSelector<SoundscapeCubit, SoundscapeState, bool>(
          selector: (state) => state.pomodoro != null,
          builder: (context, enabled) =>
              enabled ? const PomodoroControls() : const SizedBox.shrink(),
        ),
        BlocSelector<
          SoundscapeCubit,
          SoundscapeState,
          ({Duration? duration, bool pomodoro})
        >(
          selector: (state) => (
            duration: state.selectedDuration,
            pomodoro: state.pomodoro != null,
          ),
          builder: (context, timer) => timer.pomodoro
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: DecoratedBox(
                    key: const Key('session_timer_card'),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: .05),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: EndelTimerSelector(
                      key: const Key('session_timer_panel'),
                      scrollable: true,
                      selectedDuration: timer.duration,
                      onDurationSelected: cubit.selectDuration,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 8),
        BlocSelector<
          SoundscapeCubit,
          SoundscapeState,
          ({String time, bool playing, bool loading, double progress})
        >(
          selector: (state) => (
            time: state.formattedDisplayTime,
            playing: state.isPlaying,
            loading: state.isLoading,
            progress: state.timerProgress,
          ),
          builder: (context, clock) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                key: const Key('reset_timer_button'),
                tooltip: s?.playerReset ?? 'Reset timer',
                style: _sessionActionStyle(
                  context,
                  Theme.of(context).colorScheme.primary,
                ),
                onPressed: cubit.resetTimer,
                icon: const Icon(Icons.restart_alt_rounded, size: 25),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: EndelCountdownClock(
                  displayTime: clock.time,
                  isPlaying: clock.playing,
                  isLoading: clock.loading,
                  progress: clock.progress,
                  onTogglePlayPause: cubit.togglePlayPause,
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                key: const Key('stop_session_button'),
                tooltip: s?.playerStop ?? 'Stop session',
                style: _sessionActionStyle(
                  context,
                  Theme.of(context).colorScheme.secondary,
                ),
                onPressed: clock.loading ? null : cubit.stop,
                icon: const Icon(Icons.stop_rounded, size: 25),
              ),
            ],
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

ButtonStyle _sessionActionStyle(BuildContext context, Color accent) {
  final colors = Theme.of(context).colorScheme;
  return IconButton.styleFrom(
    minimumSize: const Size(48, 48),
    foregroundColor: accent,
    backgroundColor: Color.alphaBlend(
      accent.withValues(alpha: .16),
      colors.surface,
    ),
    side: BorderSide(color: accent.withValues(alpha: .55), width: 1.2),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    disabledForegroundColor: colors.onSurfaceVariant.withValues(alpha: .5),
    disabledBackgroundColor: colors.surfaceContainerHighest,
  );
}
