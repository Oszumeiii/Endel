import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvc_mobile_application/data/local/shared_prefs/storage.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/entities/soundscape_item.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/entities/tune_sound_config.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/enums/soundscape_category.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/services/audio_player_service.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/services/tune_sound_mapper.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/cubit/soundscape_cubit.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/widgets/tune_sound_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Map<String, Object?> prefsStore = <String, Object?>{};

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/shared_preferences'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'getAll') {
              return Map<String, Object?>.from(prefsStore);
            }
            if (methodCall.method.startsWith('set')) {
              final args = methodCall.arguments as Map<dynamic, dynamic>;
              prefsStore[args['key'] as String] = args['value'];
              return true;
            }
            if (methodCall.method == 'remove') {
              final args = methodCall.arguments as Map<dynamic, dynamic>;
              prefsStore.remove(args['key'] as String);
              return true;
            }
            if (methodCall.method == 'clear') {
              prefsStore.clear();
              return true;
            }
            return null;
          },
        );
    await Storage.setup();
  });

  setUp(() {
    prefsStore.clear();
  });

  group('TunePosition & TuneSoundMapper (corners & bounds)', () {
    test('clamps out-of-bounds and NaN coordinates to [0.0, 1.0]', () {
      const negative = TunePosition(x: -0.4, y: -1.2);
      expect(negative.x, 0.0);
      expect(negative.y, 0.0);

      const overflow = TunePosition(x: 1.8, y: 2.5);
      expect(overflow.x, 1.0);
      expect(overflow.y, 1.0);

      final nanPos = TunePosition.clamped(double.nan, double.nan);
      expect(nanPos.x, 0.5);
      expect(nanPos.y, 0.5);
    });

    test('maps all 4 corners across all 5 modes with expected monotonicity', () {
      const intenseDense = TunePosition(x: 0.0, y: 1.0);
      const intenseSparse = TunePosition(x: 1.0, y: 1.0);
      const softDense = TunePosition(x: 0.0, y: 0.0);
      const softSparse = TunePosition(x: 1.0, y: 0.0);

      for (final mode in SoundscapeCategory.values) {
        final idAudio = TuneSoundMapper.mapToAudioParams(mode, intenseDense);
        final isAudio = TuneSoundMapper.mapToAudioParams(mode, intenseSparse);
        final sdAudio = TuneSoundMapper.mapToAudioParams(mode, softDense);
        final ssAudio = TuneSoundMapper.mapToAudioParams(mode, softSparse);

        // Intense > Soft for energy, loudness, mid/high EQ, and playback speed
        expect(idAudio.energyGain, greaterThan(sdAudio.energyGain));
        expect(isAudio.energyGain, greaterThan(ssAudio.energyGain));
        expect(idAudio.loudnessBoostDb, greaterThan(sdAudio.loudnessBoostDb));
        expect(idAudio.eqMidDb, greaterThan(sdAudio.eqMidDb));
        expect(idAudio.eqHighDb, greaterThan(sdAudio.eqHighDb));
        expect(idAudio.playbackSpeed, greaterThan(sdAudio.playbackSpeed));
        expect(ssAudio.energyGain, 0.0);

        // Dense > Sparse for texture layer gain & low-frequency warmth EQ
        expect(idAudio.textureGain, greaterThan(isAudio.textureGain));
        expect(sdAudio.textureGain, greaterThan(ssAudio.textureGain));
        expect(idAudio.eqLowDb, greaterThan(isAudio.eqLowDb));
        expect(sdAudio.eqLowDb, greaterThan(ssAudio.eqLowDb));
        expect(ssAudio.textureGain, 0.0);

        // Visuals: Intense > Soft for speed, deformation, brightness; Dense > Sparse for layers & stroke
        final idVisual = TuneSoundMapper.mapToVisualParams(mode, intenseDense);
        final ssVisual = TuneSoundMapper.mapToVisualParams(mode, softSparse);
        expect(idVisual.speedMultiplier, greaterThan(ssVisual.speedMultiplier));
        expect(
          idVisual.deformationMultiplier,
          greaterThan(ssVisual.deformationMultiplier),
        );
        expect(idVisual.brightness, greaterThan(ssVisual.brightness));
        expect(idVisual.layerDelta, greaterThan(ssVisual.layerDelta));
        expect(idVisual.strokeScale, greaterThan(ssVisual.strokeScale));
      }

      // Sleep mode should keep energy damped even at Intense compared to Activity
      final sleepIntense = TuneSoundMapper.mapToAudioParams(
        SoundscapeCategory.sleep,
        intenseDense,
      );
      final activityIntense = TuneSoundMapper.mapToAudioParams(
        SoundscapeCategory.activity,
        intenseDense,
      );
      expect(sleepIntense.energyGain, lessThan(activityIntense.energyGain));
      expect(
        sleepIntense.loudnessBoostDb,
        lessThan(activityIntense.loudnessBoostDb),
      );
    });
  });

  group('SoundscapeCubit per-mode persistence & audio mixer params', () {
    test(
      'preserves separate TunePosition per mode and sends exact params to audio mixer',
      () async {
        final audioService = _SpyAudioPlayerService();
        final cubit = SoundscapeCubit(audioService: audioService);
        addTearDown(cubit.close);

        // 1. Focus mode custom position
        await cubit.selectCategory(SoundscapeCategory.focus);
        const focusPos = TunePosition(x: 0.15, y: 0.90);
        await cubit.updateTunePosition(focusPos, persist: true);
        expect(cubit.state.tunePosition, focusPos);
        expect(
          audioService.appliedTuneParams.last,
          TuneSoundMapper.mapToAudioParams(SoundscapeCategory.focus, focusPos),
        );

        // 2. Switch to Sleep mode and set a different position
        await cubit.selectCategory(SoundscapeCategory.sleep);
        expect(
          cubit.state.tunePosition,
          TuneSoundMapper.defaultPositionFor(SoundscapeCategory.sleep),
        );
        const sleepPos = TunePosition(x: 0.85, y: 0.10);
        await cubit.updateTunePosition(sleepPos, persist: true);
        expect(
          audioService.appliedTuneParams.last,
          TuneSoundMapper.mapToAudioParams(SoundscapeCategory.sleep, sleepPos),
        );

        // 3. Switch back to Focus mode -> restores Focus position & mixer params
        await cubit.selectCategory(SoundscapeCategory.focus);
        expect(cubit.state.tunePosition, focusPos);
        expect(
          audioService.appliedTuneParams.last,
          TuneSoundMapper.mapToAudioParams(SoundscapeCategory.focus, focusPos),
        );

        // 4. Switch back to Sleep mode -> restores Sleep position
        await cubit.selectCategory(SoundscapeCategory.sleep);
        expect(cubit.state.tunePosition, sleepPos);
      },
    );
  });

  group(
    'TuneSoundSheet UI, fixed labels, responsive sizing & tap-outside dismiss',
    () {
      testWidgets(
        'displays identical 4 edge labels across all 5 modes without overflow on narrow screens',
        (tester) async {
          final audioService = _SpyAudioPlayerService();
          final cubit = SoundscapeCubit(audioService: audioService);
          addTearDown(() {
            // Stream shutdown may still be queued in the widget test zone.
            unawaited(cubit.close());
          });

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 280,
                    height: 480,
                    child: TuneSoundSheet(cubit: cubit, hapticEnabled: false),
                  ),
                ),
              ),
            ),
          );

          for (final category in SoundscapeCategory.values) {
            await tester.runAsync(() => cubit.selectCategory(category));
            await tester.pump();

            expect(find.text('INTENSE'), findsOneWidget);
            expect(find.text('SOFT'), findsOneWidget);
            expect(find.text('DENSE'), findsOneWidget);
            expect(find.text('SPARSE'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        },
      );

      testWidgets(
        'dragging puck updates coordinates, visual theme, mixer params, stays open on release, and persists on tap-outside dismiss',
        (tester) async {
          final audioService = _SpyAudioPlayerService();
          final cubit = SoundscapeCubit(audioService: audioService);
          addTearDown(() {
            // Stream shutdown may still be queued in the widget test zone.
            unawaited(cubit.close());
          });
          await tester.runAsync(
            () => cubit.selectCategory(SoundscapeCategory.focus),
          );

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () {
                      showGeneralDialog<void>(
                        context: context,
                        barrierDismissible: true,
                        barrierLabel: 'Dismiss',
                        pageBuilder: (dialogContext, _, _) => Material(
                          type: MaterialType.transparency,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: GestureDetector(
                                  key: const Key('outside_barrier'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () =>
                                      Navigator.of(dialogContext).pop(),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                              Center(
                                child: TuneSoundSheet(
                                  cubit: cubit,
                                  hapticEnabled: false,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    child: const Text('Open Tune'),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Open Tune'));
          await tester.pumpAndSettle();

          final padFinder = find.byKey(const Key('tune_sound_pad'));
          expect(padFinder, findsOneWidget);

          final topLeft = tester.getTopLeft(padFinder);
          final padRect = tester.getRect(padFinder);

          // Drag to top-left corner (Dense + Intense => x ~ 0, y ~ 1)
          final gesture = await tester.startGesture(padRect.center);
          await gesture.moveTo(topLeft + const Offset(4, 4));
          await tester.pump();

          expect(cubit.state.tunePosition.x, lessThan(0.1));
          expect(cubit.state.tunePosition.y, greaterThan(0.9));

          // Modulated visual theme reflects Intense + Dense
          final baseTheme = cubit.state.selectedSoundscape.themeConfig;
          final modulated = cubit.state.modulatedThemeConfig;
          expect(modulated.waveSpeed, greaterThan(baseTheme.waveSpeed));
          expect(
            modulated.layerCount,
            greaterThanOrEqualTo(baseTheme.layerCount),
          );

          // Release puck -> stays open so user can keep adjusting freely
          await gesture.up();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byKey(const Key('tune_sound_pad')), findsOneWidget);

          // Tap outside -> dismisses and persists position in Storage
          await tester.tapAt(const Offset(20, 20));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('tune_sound_pad')), findsNothing);
          expect(
            Storage.soundscapeTuneX(SoundscapeCategory.focus.id),
            lessThan(0.1),
          );
          expect(
            Storage.soundscapeTuneY(SoundscapeCategory.focus.id),
            greaterThan(0.9),
          );
        },
      );
    },
  );
}

class _SpyAudioPlayerService implements AudioPlayerService {
  final StreamController<AudioEngineStatus> _statusController =
      StreamController<AudioEngineStatus>.broadcast();
  final List<TuneAudioParams> appliedTuneParams = [];
  List<SoundscapeItem> configuredStems = const [];

  @override
  AudioEngineStatus get currentStatus => AudioEngineStatus.idle;

  @override
  Stream<Duration> get positionStream => const Stream<Duration>.empty();

  @override
  Stream<double> get volumeStream => const Stream<double>.empty();

  @override
  Stream<AudioEngineStatus> get statusStream => _statusController.stream;

  @override
  Future<void> playSoundscape(
    SoundscapeItem soundscape, {
    Duration fadeInDuration = const Duration(milliseconds: 1500),
  }) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> fadeOut({required Duration duration}) async {}

  @override
  Future<void> stop({
    Duration fadeOutDuration = const Duration(milliseconds: 1000),
  }) async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> configureStems(List<SoundscapeItem> stemCandidates) async {
    configuredStems = stemCandidates;
  }

  @override
  Future<void> applyTuneParams(TuneAudioParams params) async {
    appliedTuneParams.add(params);
  }

  @override
  Future<void> dispose() async {
    await _statusController.close();
  }
}
