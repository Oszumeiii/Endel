import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/entities/pomodoro_session.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/widgets/pomodoro_controls.dart';
import 'package:rvc_mobile_application/shared/themes/app_theme.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('sheet supports narrow screens and large text ($dark)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      PomodoroVariant? chosen;
      int? longBreak;
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => PomodoroSelectorSheet(
                    vi: !dark,
                    onApply: (variant, minutes) {
                      chosen = variant;
                      longBreak = minutes;
                    },
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final apply = find.byKey(const Key('apply_pomodoro'));
      expect(apply.hitTestable(), findsOneWidget);
      final flow = find.byKey(const Key('pomodoro_flowtime'));
      await tester.scrollUntilVisible(
        flow,
        180,
        scrollable: find.descendant(
          of: find.byKey(const Key('pomodoro_choices')),
          matching: find.byType(Scrollable),
        ),
      );
      await Scrollable.ensureVisible(tester.element(flow), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(flow);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(apply.hitTestable(), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('pomodoro_selection_summary')))
            .data,
        contains('Flowtime'),
      );
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(chosen, PomodoroVariant.flowtime);
      expect(longBreak, 20);
      expect(find.byType(PomodoroSelectorSheet), findsNothing);
    });
  }
}
