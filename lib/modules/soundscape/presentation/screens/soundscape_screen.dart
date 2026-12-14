import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/language/generated/l10n.dart';
import '../widgets/player_speed_dial.dart';
import '../../../../core/services/switch_theme/switch_theme_cubit.dart';
import '../../../../shared/themes/app_theme.dart';
import '../../../settings/settings_screen.dart';
import '../../../settings/settings_cubit.dart';
import '../../domain/enums/soundscape_category.dart';
import '../../domain/entities/visual_theme_config.dart';
import '../cubit/soundscape_cubit.dart';
import '../cubit/soundscape_state.dart';
import '../widgets/endel_visualizer.dart';
import '../widgets/session_ring_clock.dart';
import '../widgets/soundscape_category_bar.dart';
import '../widgets/soundscape_player_panels.dart';
import '../widgets/soundscape_hud_header.dart';
import '../widgets/soundscape_track_sheet.dart';
import '../widgets/tune_sound_sheet.dart';
import '../widgets/visual_selector_sheet.dart';

@RoutePage()
class SoundscapeScreen extends StatelessWidget {
  const SoundscapeScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SoundscapeCubit(),
    child: SoundscapePlayerView(
      onToggleTheme: () => context.read<SwitchThemeCubit>().toggleTheme(),
    ),
  );
}

/// Timer updates rebuild only the clock; audio and visual controls keep their state.
class SoundscapePlayerView extends StatefulWidget {
  const SoundscapePlayerView({super.key, this.onToggleTheme});
  final VoidCallback? onToggleTheme;

  @override
  State<SoundscapePlayerView> createState() => _SoundscapePlayerViewState();
}

class _SoundscapePlayerViewState extends State<SoundscapePlayerView> {
  bool _circularClock = false;

  Future<void> _showSettings(BuildContext context) async {
    final player = context.read<SoundscapeCubit>();
    context.read<SettingsCubit>().reload();
    final start = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    if (start != true || !context.mounted) return;
    final preferences = context.read<SettingsCubit>().state;
    await player.stop();
    await player.selectCategory(
      SoundscapeCategory.values.firstWhere(
        (mode) => mode.id == preferences.goal,
        orElse: () => SoundscapeCategory.relax,
      ),
    );
    player.selectDuration(Duration(minutes: preferences.minutes));
    await player.play();
  }

  void _showTracks(BuildContext context) {
    final cubit = context.read<SoundscapeCubit>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (_) => SoundscapeTrackSheet(cubit: cubit),
    );
  }

  void _showVisuals(BuildContext context) {
    final cubit = context.read<SoundscapeCubit>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (_) => VisualSelectorSheet(cubit: cubit),
    );
  }

  void _showTune(BuildContext context) {
    final cubit = context.read<SoundscapeCubit>();
    final s = S.maybeOf(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s?.playerTune ?? 'Tune Sound',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: s?.playerClose ?? 'Close',
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(height: 340, child: TuneSoundSheet(cubit: cubit)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final s = S.maybeOf(context);
    final cubit = context.read<SoundscapeCubit>();
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: BlocSelector<SoundscapeCubit, SoundscapeState, bool>(
        selector: (state) => state.isControlsVisible,
        builder: (context, visible) => Stack(
          children: [
            const Positioned.fill(child: _PlayerVisualizer()),
            Positioned.fill(
              child: Semantics(
                button: true,
                label: visible
                    ? s?.playerZen ?? 'Enter Zen mode'
                    : s?.playerExitZen ?? 'Show controls',
                child: GestureDetector(
                  key: Key(visible ? 'enter_zen_canvas' : 'zen_canvas'),
                  behavior: HitTestBehavior.opaque,
                  onTap: cubit.toggleControlsVisibility,
                ),
              ),
            ),
            if (visible) ...[
              if (!isLight)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0xFF080713).withValues(alpha: .85),
                            Colors.transparent,
                            const Color(0xFF080713).withValues(alpha: .95),
                          ],
                          stops: const [0, .35, 1],
                        ),
                      ),
                    ),
                  ),
                ),
              SafeArea(
                child: Theme(
                  data: theme,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final largeText =
                          MediaQuery.textScalerOf(context).scale(1) > 1.3;
                      final compact = constraints.maxHeight < 500;
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 760),
                          child: Column(
                            children: [
                              BlocBuilder<SoundscapeCubit, SoundscapeState>(
                                buildWhen: (p, c) =>
                                    p.selectedSoundscape !=
                                        c.selectedSoundscape ||
                                    p.audioStatus != c.audioStatus ||
                                    p.activeWaveStyle != c.activeWaveStyle,
                                builder: (context, state) => Padding(
                                  padding: const EdgeInsets.only(right: 16),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: SoundscapeHudHeader(
                                          soundscape: state.selectedSoundscape,
                                          audioStatus: state.audioStatus,
                                          activeWaveStyle:
                                              state.activeWaveStyle,
                                          isAutoVisual: state.isAutoVisual,
                                          onTapSoundscape: () =>
                                              _showTracks(context),
                                        ),
                                      ),
                                      PlayerSpeedDial(
                                        onSettings: () =>
                                            _showSettings(context),
                                        availableHeight: constraints.maxHeight,
                                        onTheme: widget.onToggleTheme,
                                        onClock: () => setState(() {
                                          _circularClock = !_circularClock;
                                        }),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child:
                                    BlocBuilder<
                                      SoundscapeCubit,
                                      SoundscapeState
                                    >(
                                      buildWhen: (p, c) =>
                                          p.selectedCategory !=
                                          c.selectedCategory,
                                      builder: (context, state) =>
                                          SoundscapeCategoryBar(
                                            selectedCategory:
                                                state.selectedCategory,
                                            onCategorySelected:
                                                cubit.selectCategory,
                                          ),
                                    ),
                              ),
                              Expanded(
                                child: _circularClock
                                    ? const SessionRingClock()
                                    : const SizedBox.expand(),
                              ),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxHeight: compact
                                      ? constraints.maxHeight * .35
                                      : largeText
                                      ? 300
                                      : 260,
                                ),
                                child: SingleChildScrollView(
                                  child: ClassicPlaybackControls(
                                    circularClock: _circularClock,
                                    onToggleClock: () => setState(() {
                                      _circularClock = !_circularClock;
                                    }),
                                    onTune: () => _showTune(context),
                                    onChooseVisual: () => _showVisuals(context),
                                  ),
                                ),
                              ),
                              SizedBox(height: 8),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ] else ...[
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: IconButton.filledTonal(
                      key: const Key('exit_zen_button'),
                      tooltip: s?.playerExitZen ?? 'Show controls',
                      onPressed: cubit.toggleControlsVisibility,
                      icon: const Icon(Icons.fullscreen_exit_rounded),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom: MediaQuery.paddingOf(context).bottom + 28,
                child: IgnorePointer(
                  child: Text(
                    s?.playerZenHint ?? 'Tap anywhere to show controls',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlayerVisualizer extends StatelessWidget {
  const _PlayerVisualizer();
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<SoundscapeCubit, SoundscapeState>(
    buildWhen: (p, c) =>
        p.isPlaying != c.isPlaying ||
        p.activeWaveStyle != c.activeWaveStyle ||
        p.tunePosition != c.tunePosition ||
        p.selectedSoundscape != c.selectedSoundscape,
    builder: (context, state) {
      final source = state.selectedSoundscape.themeConfig;
      final palette =
          Theme.of(context).extension<LumaPalette>() ?? LumaPalette.standard;
      final primary =
          palette.covers[state.selectedCategory.index % palette.covers.length];
      final config = state.tuneVisualParams.applyToTheme(
        VisualThemeConfig(
          waveStyle: source.waveStyle,
          drawBackdrop: Theme.of(context).brightness == Brightness.dark,
          primaryColor: primary,
          accentColor:
              palette.covers[(state.selectedCategory.index + 1) %
                  palette.covers.length],
          waveSpeed: source.waveSpeed,
          layerCount: source.layerCount,
          baseRadiusFactor: source.baseRadiusFactor,
          deformationIntensity: source.deformationIntensity,
        ),
      );
      final cubit = context.read<SoundscapeCubit>();
      return ColoredBox(
        key: const Key('player_visual_background'),
        color: Theme.of(context).colorScheme.surface,
        child: SoundscapeVisualSurface(
          child: EndelVisualizer(
            isPlaying: state.isPlaying,
            themeConfig: config,
            activeWaveStyle: state.activeWaveStyle,
            bpm: state.selectedCategory.bpm,
            audioPositionStream: cubit.audioPositionStream,
            audioVolumeStream: cubit.audioVolumeStream,
          ),
        ),
      );
    },
  );
}
