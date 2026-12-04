import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvc_mobile_application/core/language/generated/l10n.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/enums/soundscape_category.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/widgets/soundscape_mode_message.dart';

void main() {
  for (final locale in ['en', 'vi']) {
    testWidgets('mode messages follow category and locale: $locale', (
      tester,
    ) async {
      final category = ValueNotifier(SoundscapeCategory.relax);
      addTearDown(category.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: Scaffold(
            body: ValueListenableBuilder<SoundscapeCategory>(
              valueListenable: category,
              builder: (_, value, _) => SoundscapeModeMessage(category: value),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      final s = S.of(tester.element(find.byType(SoundscapeModeMessage)));
      final expected = {
        SoundscapeCategory.focus: [
          s.playerMessageFocus,
          s.playerMessageFocus2,
          s.playerMessageFocus3,
          s.playerMessageFocus4,
          s.playerMessageFocus5,
        ],
        SoundscapeCategory.relax: [
          s.playerMessageRelax,
          s.playerMessageRelax2,
          s.playerMessageRelax3,
          s.playerMessageRelax4,
          s.playerMessageRelax5,
        ],
        SoundscapeCategory.sleep: [
          s.playerMessageSleep,
          s.playerMessageSleep2,
          s.playerMessageSleep3,
          s.playerMessageSleep4,
          s.playerMessageSleep5,
        ],
        SoundscapeCategory.activity: [
          s.playerMessageActivity,
          s.playerMessageActivity2,
          s.playerMessageActivity3,
          s.playerMessageActivity4,
          s.playerMessageActivity5,
        ],
        SoundscapeCategory.adhd: [
          s.playerMessageAdhd,
          s.playerMessageAdhd2,
          s.playerMessageAdhd3,
          s.playerMessageAdhd4,
          s.playerMessageAdhd5,
        ],
      };
      final previous = <SoundscapeCategory, String>{};
      for (final entry in [...expected.entries, ...expected.entries]) {
        category.value = entry.key;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        final displayed = tester.widget<Text>(find.byType(Text)).data!;
        expect(entry.value, contains(displayed));
        if (previous.containsKey(entry.key)) {
          expect(displayed, isNot(previous[entry.key]));
        }
        previous[entry.key] = displayed;
        expect(find.byType(Text), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 5));
        await tester.pump();
        expect(find.text(displayed), findsNothing);
      }
    });
  }
}
