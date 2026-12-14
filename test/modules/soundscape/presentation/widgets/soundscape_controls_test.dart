import 'package:flutter/cupertino.dart' show CupertinoTimerPicker;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/enums/soundscape_category.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/enums/wave_style.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/widgets/endel_countdown_clock.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/widgets/endel_timer_selector.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/widgets/endel_visual_selector.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/widgets/soundscape_category_bar.dart';

void main() {
  testWidgets('swiping reveals modes and all pills fit on wide screens', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var selected = SoundscapeCategory.relax;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: StatefulBuilder(
              builder: (context, update) => SoundscapeCategoryBar(
                selectedCategory: selected,
                onCategorySelected: (mode) => update(() => selected = mode),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('modes_scroll')),
      const Offset(-1200, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category_pomodoro')));
    await tester.pumpAndSettle();
    expect(selected, SoundscapeCategory.pomodoro);
    await tester.binding.setSurfaceSize(const Size(1000, 640));
    await tester.pumpAndSettle();
    for (final mode in SoundscapeCategory.values) {
      expect(
        find.byKey(Key('category_${mode.id}')).hitTestable(),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('play control invokes the playback callback', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EndelCountdownClock(
            displayTime: '15:00',
            isPlaying: false,
            isLoading: false,
            progress: 1,
            onTogglePlayPause: () => tapped = true,
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Play'));
    expect(tapped, isTrue);
  });

  testWidgets('timer presets only apply after confirmation', (tester) async {
    Duration? selected;
    await tester.pumpWidget(_timerHost((value) => selected = value));
    await tester.tap(find.text('Open timer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15 min'));
    await tester.pumpAndSettle();
    expect(selected, isNull);
    await tester.tap(find.byKey(const Key('apply_session_duration')));
    await tester.pumpAndSettle();
    expect(selected, const Duration(minutes: 15));
  });

  testWidgets('applying no time limit returns an unlimited duration', (
    tester,
  ) async {
    Duration? selected = const Duration(minutes: 45);
    await tester.pumpWidget(_timerHost((value) => selected = value));
    await tester.tap(find.text('Open timer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('unlimited_session_timer')));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoTimerPicker), findsNothing);
    await tester.tap(find.byKey(const Key('apply_session_duration')));
    await tester.pumpAndSettle();
    expect(selected, isNull);
  });

  testWidgets('category bar exposes all soundscape modes', (tester) async {
    var selectedCategory = SoundscapeCategory.relax;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SoundscapeCategoryBar(
              selectedCategory: selectedCategory,
              onCategorySelected: (category) {
                setState(() => selectedCategory = category);
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('RELAX'), findsOneWidget);
    expect(find.text('FOCUS'), findsOneWidget);
    expect(find.text('SLEEP'), findsOneWidget);
    expect(find.text('ACTIVITY'), findsOneWidget);
    expect(find.text('MOVE'), findsNothing);
    expect(find.text('ADHD'), findsOneWidget);

    await tester.tap(find.text('FOCUS'));
    await tester.pumpAndSettle();
    expect(selectedCategory, SoundscapeCategory.focus);
  });

  testWidgets('custom timer accepts its upper bound', (tester) async {
    Duration? selectedDuration;

    await tester.pumpWidget(_timerHost((value) => selectedDuration = value));
    await tester.tap(find.text('Open timer'));
    await tester.pumpAndSettle();
    tester
        .widget<CupertinoTimerPicker>(
          find.byKey(const Key('session_duration_picker')),
        )
        .onTimerDurationChanged(const Duration(hours: 8));
    await tester.pump();
    await tester.tap(find.text('APPLY'));
    await tester.pumpAndSettle();

    expect(selectedDuration, const Duration(hours: 8));
  });

  testWidgets('iPhone timer validates bounds and preserves seconds', (
    tester,
  ) async {
    Duration? selected;
    await tester.pumpWidget(_timerHost((value) => selected = value));
    await tester.tap(find.text('Open timer'));
    await tester.pumpAndSettle();
    final picker = tester.widget<CupertinoTimerPicker>(
      find.byKey(const Key('session_duration_picker')),
    );
    picker.onTimerDurationChanged(const Duration(seconds: 30));
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('apply_session_duration')))
          .onPressed,
      isNull,
    );
    picker.onTimerDurationChanged(const Duration(hours: 8, seconds: 1));
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('apply_session_duration')))
          .onPressed,
      isNull,
    );
    picker.onTimerDurationChanged(const Duration(minutes: 5, seconds: 15));
    await tester.pump();
    await tester.tap(find.byKey(const Key('apply_session_duration')));
    await tester.pumpAndSettle();
    expect(selected, const Duration(minutes: 5, seconds: 15));
    await tester.tap(find.text('Open timer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(selected, const Duration(minutes: 5, seconds: 15));
  });

  testWidgets('visual selector allows selecting auto and manual styles', (
    tester,
  ) async {
    WaveStyle? selectedStyle = WaveStyle.constellation;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => EndelVisualSelector(
              activeWaveStyle: selectedStyle ?? WaveStyle.aurora,
              isAutoVisual: selectedStyle == null,
              onWaveStyleSelected: (style) {
                setState(() => selectedStyle = style);
              },
            ),
          ),
        ),
      ),
    );

    Finder button(String id) => find.byKey(ValueKey('quick_visual_$id'));
    bool selected(String id) =>
        tester.widget<Semantics>(button(id)).properties.selected!;
    expect(find.text('Auto'), findsOneWidget);
    expect(find.text('Aurora'), findsOneWidget);
    expect(find.byTooltip('Constellation'), findsOneWidget);

    await tester.tap(button('aurora'));
    await tester.pumpAndSettle();
    expect(selectedStyle, WaveStyle.aurora);
    expect(selected('aurora'), isTrue);
    expect(selected('constellation'), isFalse);

    await tester.tap(button('auto'));
    await tester.pumpAndSettle();
    expect(selectedStyle, isNull);
    expect(selected('auto'), isTrue);
  });
}

Widget _timerHost(ValueChanged<Duration?> onApply) => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          final result = await SessionTimerSheet.show(
            context,
            initial: const Duration(minutes: 45),
          );
          if (result != null) onApply(result.duration);
        },
        child: const Text('Open timer'),
      ),
    ),
  ),
);
