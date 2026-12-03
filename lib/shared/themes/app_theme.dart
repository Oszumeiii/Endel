import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const background = Color(0xFF0C122B);
  static const gradientStart = Color(0xFF9581FF);
  static const gradientEnd = Color(0xFFFF8FFF);

  // Shared with the third onboarding page in light mode.
  static const lightAccent = Color(0xFF416E79);
  static const lightVisualInk = Color(0xFF0B4A91);

  static ThemeData get light => _build(brightness: Brightness.light);
  static ThemeData get dark => _build(brightness: Brightness.dark);

  static ThemeData _build({required Brightness brightness}) {
    final isDark = brightness == Brightness.dark;
    final scheme = isDark
        ? const ColorScheme(
            brightness: Brightness.dark,
            primary: gradientStart,
            onPrimary: background,
            primaryContainer: Color(0xFF2E285B),
            onPrimaryContainer: Color(0xFFF7F3FF),
            secondary: gradientEnd,
            onSecondary: background,
            secondaryContainer: Color(0xFF241B46),
            onSecondaryContainer: Color(0xFFF8F3FF),
            tertiary: Color(0xFF6FE6FF),
            onTertiary: background,
            tertiaryContainer: Color(0xFF132C4E),
            onTertiaryContainer: Color(0xFFEAFBFF),
            error: Color(0xFFFF7F9D),
            onError: background,
            errorContainer: Color(0xFF4C1E32),
            onErrorContainer: Color(0xFFFFEAF0),
            surface: background,
            onSurface: Color(0xFFFFFFFF),
            surfaceContainerHighest: Color(0xFF202640),
            onSurfaceVariant: Color(0xFFADB5CE),
            outline: Color(0xFF8E77D7),
            outlineVariant: Color(0xFF303753),
            shadow: Color(0xFF050817),
            scrim: Color(0xFF050817),
            inverseSurface: Color(0xFFF4F1FF),
            onInverseSurface: background,
            inversePrimary: Color(0xFF6F55D7),
            surfaceTint: gradientStart,
          )
        : const ColorScheme(
            brightness: Brightness.light,
            primary: lightAccent,
            onPrimary: Color(0xFFFFFFFF),
            primaryContainer: Color(0xFFD9EDF0),
            onPrimaryContainer: Color(0xFF173E48),
            secondary: Color(0xFF527E8B),
            onSecondary: Color(0xFFFFFFFF),
            secondaryContainer: Color(0xFFE0EFF3),
            onSecondaryContainer: Color(0xFF234752),
            tertiary: Color(0xFF416E79),
            onTertiary: Color(0xFFFFFFFF),
            tertiaryContainer: Color(0xFFDCEDEA),
            onTertiaryContainer: Color(0xFF234640),
            error: Color(0xFFB32647),
            onError: Color(0xFFFFFFFF),
            errorContainer: Color(0xFFFFE1E6),
            onErrorContainer: Color(0xFF60112A),
            surface: Color(0xFFF1F8FA),
            onSurface: Color(0xFF203A43),
            surfaceContainerLowest: Color(0xFFFBFEFF),
            surfaceContainerLow: Color(0xFFEBF4F7),
            surfaceContainer: Color(0xFFE4F0F3),
            surfaceContainerHigh: Color(0xFFDCEBEF),
            surfaceContainerHighest: Color(0xFFD2E5EB),
            onSurfaceVariant: Color(0xFF516B75),
            outline: Color(0xFF758F99),
            outlineVariant: Color(0xFFC6DCE3),
            shadow: Color(0xFF173E48),
            scrim: Color(0xFF152B33),
            inverseSurface: Color(0xFF203A43),
            onInverseSurface: Color(0xFFF1F8FA),
            inversePrimary: Color(0xFFA5D7E1),
            surfaceTint: lightAccent,
          );

    final base = ThemeData(
      brightness: brightness,
      useMaterial3: true,
      fontFamily: 'Roboto',
    );
    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      fontFamily: 'Roboto',
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      dialogTheme: DialogThemeData(
        backgroundColor: isDark
            ? const Color(0xFF151B36)
            : scheme.surfaceContainerLowest,
      ),
      extensions: [isDark ? LumaPalette.standard : LumaPalette.light],
      textTheme: base.textTheme
          .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface)
          .copyWith(
            headlineLarge: base.textTheme.headlineLarge?.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.2,
            ),
            titleLarge: base.textTheme.titleLarge?.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w700,
              letterSpacing: -.4,
            ),
          ),
      iconTheme: IconThemeData(color: scheme.onSurface),
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.surfaceContainerHighest,
          disabledForegroundColor: scheme.onSurfaceVariant,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 17),
          minimumSize: const Size(48, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.primary, width: 1.6),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.secondary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? const Color(0xFF151B36)
            : scheme.surfaceContainerLowest,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.primary,
        suffixIconColor: scheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.all(18),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: isDark
            ? const Color(0xFF171D38)
            : scheme.surfaceContainerLowest,
        selectedColor: isDark
            ? gradientStart.withValues(alpha: .25)
            : scheme.primaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        labelStyle: TextStyle(fontFamily: 'Roboto', color: scheme.onSurface),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark
            ? const Color(0xFF111733)
            : scheme.surfaceContainerLow,
        modalBackgroundColor: isDark
            ? const Color(0xFF111733)
            : scheme.surfaceContainerLow,
        showDragHandle: true,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: isDark ? .9 : .7),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: scheme.secondary,
        inactiveTrackColor: scheme.outlineVariant,
        thumbColor: isDark ? scheme.onSurface : scheme.primary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: isDark
            ? const Color(0xFF232A48)
            : scheme.surfaceContainerHighest,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark
            ? scheme.surfaceContainerHighest
            : scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.surfaceContainerHighest,
        contentTextStyle: TextStyle(color: scheme.onSurface),
        actionTextColor: scheme.primary,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: Colors.transparent,
      ),
    );
  }
}

@immutable
class LumaPalette extends ThemeExtension<LumaPalette> {
  const LumaPalette({
    required this.covers,
    required this.ink,
    required this.paper,
    required this.gradient,
    required this.card,
    required this.cardStrong,
  });
  final List<Color> covers;
  final Color ink;
  final Color paper;
  final List<Color> gradient;
  final Color card;
  final Color cardStrong;

  static const standard = LumaPalette(
    covers: [
      Color(0xFF9581FF),
      Color(0xFFFF8FFF),
      Color(0xFF5BBFE9),
      Color(0xFF7E6BE8),
      Color(0xFFE774D1),
      Color(0xFF7DD8D5),
    ],
    ink: AppTheme.background,
    paper: Color(0xFFFFFFFF),
    gradient: [AppTheme.gradientStart, AppTheme.gradientEnd],
    card: Color(0xB3151B36),
    cardStrong: Color(0xF2171D38),
  );
  static const light = LumaPalette(
    covers: [
      Color(0xFF92DCE8),
      Color(0xFFA5D7DD),
      Color(0xFF8FC5D9),
      Color(0xFFB0DCE4),
      Color(0xFF9CC9CD),
      Color(0xFFB5DEE2),
    ],
    ink: Color(0xFF203A43),
    paper: Color(0xFFFBFEFF),
    gradient: [Color(0xFF92DCE8), Color(0xFFB9E4EB)],
    card: Color(0xFFEBF4F7),
    cardStrong: Color(0xFFFBFEFF),
  );

  @override
  LumaPalette copyWith({
    List<Color>? covers,
    Color? ink,
    Color? paper,
    List<Color>? gradient,
    Color? card,
    Color? cardStrong,
  }) => LumaPalette(
    covers: covers ?? this.covers,
    ink: ink ?? this.ink,
    paper: paper ?? this.paper,
    gradient: gradient ?? this.gradient,
    card: card ?? this.card,
    cardStrong: cardStrong ?? this.cardStrong,
  );

  @override
  LumaPalette lerp(covariant LumaPalette? other, double t) {
    if (other == null) return this;
    return LumaPalette(
      covers: t < .5 ? covers : other.covers,
      ink: Color.lerp(ink, other.ink, t)!,
      paper: Color.lerp(paper, other.paper, t)!,
      gradient: [
        Color.lerp(gradient.first, other.gradient.first, t)!,
        Color.lerp(gradient.last, other.gradient.last, t)!,
      ],
      card: Color.lerp(card, other.card, t)!,
      cardStrong: Color.lerp(cardStrong, other.cardStrong, t)!,
    );
  }
}
