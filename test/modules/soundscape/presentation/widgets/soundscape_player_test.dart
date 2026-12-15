import 'package:flutter/cupertino.dart' show CupertinoTimerPicker;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:rvc_mobile_application/modules/soundscape/data/soundscape_registry.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/widgets/soundscape_track_artwork.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rvc_mobile_application/core/language/generated/l10n.dart';
import 'package:rvc_mobile_application/data/local/shared_prefs/storage.dart';
import 'package:rvc_mobile_application/modules/settings/usage/listening_history.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/entities/soundscape_item.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/entities/tune_sound_config.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/enums/wave_style.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/enums/soundscape_category.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/services/audio_player_service.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/cubit/soundscape_cubit.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/screens/soundscape_screen.dart';
import 'package:rvc_mobile_application/shared/themes/app_theme.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/widgets/soundscape_hud_header.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/widgets/endel_visualizer.dart';

class PlayerTestAudio extends AudioPlayerService {
  final statuses = StreamController<AudioEngineStatus>.broadcast(sync: true);
  AudioEngineStatus status = AudioEngineStatus.idle;
  int plays = 0;
  int stops = 0;
  @override
  AudioEngineStatus get currentStatus => status;
  @override
  Stream<AudioEngineStatus> get statusStream => statuses.stream;
  @override
  Stream<Duration> get positionStream => const Stream.empty();
  void update(AudioEngineStatus value) {
    status = value;
    statuses.add(value);
  }

  @override
  Future<void> playSoundscape(
    SoundscapeItem soundscape, {
    Duration fadeInDuration = const Duration(milliseconds: 1500),
  }) async {
    plays++;
    update(AudioEngineStatus.playing);
  }

  @override
  Future<void> pause() async => update(AudioEngineStatus.paused);
  @override
  Future<void> resume() async => update(AudioEngineStatus.playing);
  @override
  Future<void> stop({
    Duration fadeOutDuration = const Duration(milliseconds: 1000),
  }) async {
    stops++;
    update(AudioEngineStatus.idle);
  }

  @override
  Future<void> fadeOut({required Duration duration}) async {}
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> configureStems(List<SoundscapeItem> stemCandidates) async {}
  @override
  Future<void> applyTuneParams(TuneAudioParams params) async {}
  @override
  Future<void> dispose() async => statuses.close();
}

class _TestListeningTracker extends Fake implements ListeningTracker {
  @override
  void setPlaying(bool playing) {}

  @override
  Future<void> close() async {}
}

SoundscapeCubit _playerCubit(PlayerTestAudio audio) => SoundscapeCubit(
  audioService: audio,
  listeningTracker: _TestListeningTracker(),
);

Widget buildPlayerTestApp(
  SoundscapeCubit cubit, {
  bool dark = true,
  double textScale = 1,
  bool reduceMotion = true,
  VoidCallback? onToggleTheme,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: dark ? AppTheme.dark : AppTheme.light,
  locale: const Locale('en'),
  supportedLocales: S.delegate.supportedLocales,
  localizationsDelegates: const [
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      disableAnimations: reduceMotion,
      textScaler: TextScaler.linear(textScale),
    ),
    child: child!,
  ),
  home: BlocProvider.value(
    value: cubit,
    child: SoundscapePlayerView(onToggleTheme: onToggleTheme),
  ),
);

Future<void> tapPlayer(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  final visibility = tester.ensureVisible(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await visibility;
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SoundscapeCubit cubit;
  late PlayerTestAudio audio;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Storage.setup();
  });
  setUp(() async {
    await (await SharedPreferences.getInstance()).clear();
  });
  void playerWidgetTest(
    String description,
    Future<void> Function(WidgetTester) body,
  ) {
    testWidgets(description, (tester) async {
      try {
        await body(tester);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        // The timer is cancelled synchronously. Stream shutdown can wait for
        // listeners in the widget test's fake async zone.
        unawaited(cubit.close());
        await tester.pump();
      }
    });
  }

  test('every registered track has a distinct fallback icon', () async {
    audio = PlayerTestAudio();
    cubit = _playerCubit(audio);
    final tracks = SoundscapeRegistry.allSoundscapes;
    final icons = tracks.map(SoundscapeTrackArtwork.iconFor).toSet();
    expect(icons, hasLength(tracks.length));
    expect(icons, isNot(contains(Icons.audiotrack_rounded)));
    await cubit.close();
  });

  playerWidgetTest(
    'theme toggle updates player and sheets without resetting playback',
    (tester) async {
      audio = PlayerTestAudio();
      cubit = _playerCubit(audio);
      var dark = true;
      late StateSetter updateTheme;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            updateTheme = setState;
            return buildPlayerTestApp(
              cubit,
              dark: dark,
              onToggleTheme: () => updateTheme(() => dark = !dark),
            );
          },
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tapPlayer(tester, 'play_pause_button');
      final selected = cubit.state.selectedSoundscape;
      await tapPlayer(tester, 'toggle_theme_button');
      expect(dark, isFalse);
      expect(
        tester
            .widget<EndelVisualizer>(find.byType(EndelVisualizer))
            .themeConfig
            .drawBackdrop,
        isFalse,
      );
      final headerContext = tester.element(find.byType(SoundscapeHudHeader));
      expect(Theme.of(headerContext).brightness, Brightness.light);
      expect(
        tester
            .widget<ColoredBox>(
              find.byKey(const Key('player_visual_background')),
            )
            .color,
        AppTheme.light.colorScheme.surface,
      );
      expect(
        find.descendant(
          of: find.byType(SoundscapeVisualSurface).first,
          matching: find.byType(ColorFiltered),
        ),
        findsOneWidget,
      );
      expect(cubit.state.isPlaying, isTrue);
      expect(cubit.state.selectedSoundscape, selected);
      expect(audio.plays, 1);
      await tapPlayer(tester, 'tune_sound_button');
      expect(
        Theme.of(
          tester.element(find.byKey(const Key('tune_sound_pad'))),
        ).brightness,
        Brightness.light,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tapPlayer(tester, 'toggle_theme_button');
      expect(
        Theme.of(tester.element(find.byType(SoundscapeHudHeader))).brightness,
        Brightness.dark,
      );
      expect(
        find.descendant(
          of: find.byType(SoundscapeVisualSurface).first,
          matching: find.byType(ColorFiltered),
        ),
        findsNothing,
      );
      expect(cubit.state.isPlaying, isTrue);
      await tester.longPress(find.byKey(const Key('play_pause_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    },
  );

  playerWidgetTest(
    'timer changes and Zen mode preserve playback independently',
    (tester) async {
      audio = PlayerTestAudio();
      cubit = _playerCubit(audio);
      await tester.pumpWidget(buildPlayerTestApp(cubit));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const Key('session_timer_button')), findsOneWidget);
      expect(find.text('15 min'), findsNothing);
      expect(find.byKey(const Key('audio_player_panel')), findsOneWidget);
      await tapPlayer(tester, 'play_pause_button');
      expect(cubit.state.isPlaying, isTrue);
      await tapPlayer(tester, 'session_timer_button');
      await tester.tap(find.text('15 min'));
      await tester.pump();
      await tapPlayer(tester, 'apply_session_duration');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(cubit.state.selectedDuration, const Duration(minutes: 15));
      expect(cubit.state.isPlaying, isTrue);
      expect(audio.plays, 1);
      await tapPlayer(tester, 'clock_mode_button');
      expect(find.byKey(const Key('session_ring_clock')), findsOneWidget);
      expect(cubit.state.isPlaying, isTrue);
      expect(cubit.state.selectedDuration, const Duration(minutes: 15));
      await tapPlayer(tester, 'enter_zen_canvas');
      expect(cubit.state.isControlsVisible, isFalse);
      await tester.pump();
      expect(find.byKey(const Key('audio_player_panel')), findsNothing);
      expect(cubit.state.isPlaying, isTrue);
      await tapPlayer(tester, 'exit_zen_button');
      expect(find.byKey(const Key('session_ring_clock')), findsOneWidget);
      await tapPlayer(tester, 'clock_mode_button');
      expect(find.byKey(const Key('session_ring_clock')), findsNothing);
      expect(find.byKey(const Key('audio_player_panel')), findsOneWidget);
      await tester.longPress(find.byKey(const Key('play_pause_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(cubit.state.isPlaying, isFalse);
      expect(cubit.state.remainingDuration, cubit.state.selectedDuration);
    },
  );

  playerWidgetTest('Pomodoro uses its rhythm picker from the toolbar', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildPlayerTestApp(cubit = _playerCubit(PlayerTestAudio())),
    );
    await tester.pump();
    await tester.runAsync(
      () => cubit.selectCategory(SoundscapeCategory.pomodoro),
    );
    await tester.pump();
    expect(find.byKey(const Key('session_timer_button')), findsNothing);
    await tapPlayer(tester, 'pomodoro_selector');
    expect(find.byKey(const Key('pomodoro_choices')), findsOneWidget);
  });

  playerWidgetTest('settings icon is visible and active', (tester) async {
    audio = PlayerTestAudio();
    cubit = _playerCubit(audio);
    await tester.pumpWidget(buildPlayerTestApp(cubit));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.byKey(const Key('settings_button')))
          .onPressed,
      isNotNull,
    );
    expect(find.byTooltip('Settings'), findsOneWidget);
  });

  playerWidgetTest(
    'track picker, effect gallery and auto mode stay connected',
    (tester) async {
      audio = PlayerTestAudio();
      cubit = _playerCubit(audio);
      await tester.pumpWidget(buildPlayerTestApp(cubit));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final track = cubit.state.availableSoundscapes[1];
      await tapPlayer(tester, 'choose_track_button');
      await tapPlayer(tester, 'track_${track.id}');
      expect(cubit.state.selectedSoundscape.id, track.id);
      await tapPlayer(tester, 'choose_visual_button');
      await tester.tap(find.text('Geometric'));
      await tester.pump();
      expect(find.byKey(const Key('visual_aurora')), findsNothing);
      expect(find.byKey(const Key('visual_mesh')), findsOneWidget);
      await tapPlayer(tester, 'visual_bloom');
      expect(cubit.state.manualWaveStyle, WaveStyle.bloom);
      await tapPlayer(tester, 'choose_visual_button');
      await tapPlayer(tester, 'visual_orbit');
      expect(cubit.state.manualWaveStyle, WaveStyle.orbit);
      await tapPlayer(tester, 'choose_visual_button');
      await tapPlayer(tester, 'visual_auto');
      expect(cubit.state.manualWaveStyle, isNull);
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const Key('visual_auto')))
            .value,
        isTrue,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tapPlayer(tester, 'tune_sound_button');
      expect(find.byKey(const Key('tune_sound_pad')), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const Key('tune_sound_pad')), findsNothing);
    },
  );

  playerWidgetTest(
    'loading prevents duplicate playback and errors stay actionable',
    (tester) async {
      audio = PlayerTestAudio();
      cubit = _playerCubit(audio);
      await tester.pumpWidget(buildPlayerTestApp(cubit));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      audio.update(AudioEngineStatus.loading);
      await tester.pump();
      await tester.pump();
      expect(
        tester
            .widget<IconButton>(find.byKey(const Key('play_pause_button')))
            .onPressed,
        isNull,
      );
      audio.update(AudioEngineStatus.error);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.text('Unable to play audio. Please try again.'),
        findsOneWidget,
      );
      await tapPlayer(tester, 'play_pause_button');
      expect(cubit.state.isPlaying, isTrue);
      await tester.longPress(find.byKey(const Key('play_pause_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    },
  );

  for (final dark in [true, false]) {
    playerWidgetTest(
      '${dark ? 'Dark' : 'Light'} UI and sheets support 320px and large text',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        audio = PlayerTestAudio();
        cubit = _playerCubit(audio);
        await tester.pumpWidget(
          buildPlayerTestApp(cubit, dark: dark, textScale: 1.5),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        await tapPlayer(tester, 'choose_track_button');
        expect(find.byType(SoundscapeTrackArtwork), findsWidgets);
        expect(tester.takeException(), isNull);
        await tapPlayer(tester, 'track_${cubit.state.selectedSoundscape.id}');
        await tapPlayer(tester, 'choose_visual_button');
        await tester.scrollUntilVisible(
          find.byKey(const Key('visual_silk')),
          180,
          scrollable: find.descendant(
            of: find.byKey(const Key('visual_space_scroll')),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            ),
          ),
        );
        await tapPlayer(tester, 'visual_silk');
        expect(tester.takeException(), isNull);
        await tapPlayer(tester, 'tune_sound_button');
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Close'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tapPlayer(tester, 'clock_mode_button');
        expect(find.byKey(const Key('session_ring_clock')), findsOneWidget);
        await tapPlayer(tester, 'session_timer_button');
        expect(tester.takeException(), isNull);
        tester
            .widget<CupertinoTimerPicker>(
              find.byKey(const Key('session_duration_picker')),
            )
            .onTimerDurationChanged(const Duration(hours: 8));
        await tester.pump();
        await tapPlayer(tester, 'apply_session_duration');
        expect(cubit.state.selectedDuration, const Duration(hours: 8));
      },
    );
  }

  playerWidgetTest('portrait layout aligns tools and centers playback', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    audio = PlayerTestAudio();
    cubit = _playerCubit(audio);
    await tester.pumpWidget(buildPlayerTestApp(cubit));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final track = tester.getRect(find.byKey(const Key('choose_track_button')));
    final category = tester.getRect(find.byKey(const Key('category_relax')));
    final visuals = tester.getRect(
      find.byKey(const Key('choose_visual_button')),
    );
    final timer = tester.getRect(find.byKey(const Key('session_timer_button')));
    final clock = tester.getRect(find.byKey(const Key('session_clock')));
    final play = tester.getRect(find.byKey(const Key('play_pause_button')));
    expect(track.top, lessThan(30));
    expect(category.top, greaterThan(track.top));
    expect(visuals.top - category.bottom, greaterThan(844 * .35));
    expect(timer.top, closeTo(visuals.top, 1));
    final quickVisuals = find.byKey(const Key('visual_quick_selector'));
    expect(tester.getBottomLeft(quickVisuals).dy, lessThan(timer.top));
    for (final label in ['Timer', 'Tune Sound', 'Visuals', 'Clock']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey('quick_visual_aurora')));
    await tester.pump();
    expect(cubit.state.manualWaveStyle, WaveStyle.aurora);
    expect(clock.bottom, lessThan(timer.top));
    expect(find.byKey(const Key('stop_session_button')), findsNothing);
    expect(play.center.dy, closeTo(clock.center.dy, 1));
    expect(play.center.dx, greaterThan(clock.center.dx));
    expect(find.text('15 min'), findsNothing);
    expect(
      find.byKey(const Key('play_pause_button')).hitTestable(),
      findsOneWidget,
    );
  });

  playerWidgetTest(
    'wide layouts preserve the original top and bottom controls',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 768));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      audio = PlayerTestAudio();
      cubit = _playerCubit(audio);
      await tester.pumpWidget(buildPlayerTestApp(cubit));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final visual = tester.getSize(find.byKey(const Key('enter_zen_canvas')));
      final controls = tester.getRect(
        find.byKey(const Key('audio_player_panel')),
      );
      expect(visual, const Size(1024, 768));
      expect(controls.height, lessThan(340));
      expect(controls.bottom, greaterThan(740));
      expect(tester.takeException(), isNull);
    },
  );
}
