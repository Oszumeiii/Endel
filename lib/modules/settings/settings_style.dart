import 'package:flutter/material.dart';

Color settingsAccent(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFFA4B0F0)
    : const Color(0xFF34305F);

ColorScheme settingsColors(BuildContext context) {
  final colors = Theme.of(context).colorScheme;
  if (colors.brightness == Brightness.dark) {
    return colors.copyWith(
      onSurface: const Color(0xFFF2F3F8),
      onSurfaceVariant: const Color(0xFF9BA6BA),
      outlineVariant: const Color(0xFF2B2F45),
      surface: const Color(0xFF151725),
    );
  }
  return colors.copyWith(
    primary: const Color(0xFF5841D8),
    onSurface: const Color(0xFF1D2739),
    onSurfaceVariant: const Color(0xFF626D7D),
    outlineVariant: const Color(0xFFE5E7ED),
  );
}

Color settingsBackground(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF0D0F1B)
    : const Color(0xFFF7F8FA);

BoxDecoration settingsCardDecoration(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(14),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: dark
          ? const [Color(0xFF151725), Color(0xFF171927)]
          : const [Colors.white, Colors.white],
    ),
    border: Border.all(
      color: dark ? const Color(0xFF2B2F45) : const Color(0xFFE2E4EB),
    ),
    boxShadow: [
      if (!dark)
        BoxShadow(
          color: const Color(0xFF19263A).withValues(alpha: .04),
          blurRadius: 5,
          offset: const Offset(0, 2),
        ),
    ],
  );
}
