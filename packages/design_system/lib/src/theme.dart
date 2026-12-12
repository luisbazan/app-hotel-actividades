import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tokens.dart';

/// Tema Vira Vira: serif elegante para titulares, sans limpia para datos
/// (specs/08). Playfair Display + Inter como stand-ins del mockup.
abstract final class VvTheme {
  /// Staff app (mockups definitivos dic-2026): toda la tipografía en
  /// sans y botones de esquina redondeada en vez de píldora.
  static ThemeData staff() {
    final sans = GoogleFonts.figtree();
    final base = light(serif: sans, sans: sans);
    return base.copyWith(
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: VvColors.primary,
          foregroundColor: VvColors.onPrimary,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VvRadii.field),
          ),
          textStyle: sans.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: VvColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: VvSpacing.md,
          vertical: VvSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VvRadii.field),
          borderSide: const BorderSide(color: VvColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VvRadii.field),
          borderSide: const BorderSide(color: VvColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VvRadii.field),
          borderSide: const BorderSide(color: VvColors.primary, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData light({TextStyle? serif, TextStyle? sans}) {
    final base = ThemeData.light(useMaterial3: true);
    serif ??= GoogleFonts.playfairDisplay();
    sans ??= GoogleFonts.inter();

    final textTheme = base.textTheme.copyWith(
      displayMedium: serif.copyWith(
        fontSize: 34,
        fontWeight: FontWeight.w600,
        color: VvColors.text,
        height: 1.15,
      ),
      headlineSmall: serif.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: VvColors.text,
      ),
      titleLarge: serif.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: VvColors.text,
      ),
      titleMedium: sans.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: VvColors.text,
      ),
      bodyMedium: sans.copyWith(fontSize: 14, color: VvColors.text),
      bodySmall: sans.copyWith(fontSize: 12, color: VvColors.textMuted),
      labelSmall: sans.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: VvColors.textMuted,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: VvColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: VvColors.primary,
        primary: VvColors.primary,
        onPrimary: VvColors.onPrimary,
        surface: VvColors.surface,
        onSurface: VvColors.text,
        secondary: VvColors.accent,
      ),
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: VvColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VvRadii.card),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: VvColors.primary,
          foregroundColor: VvColors.onPrimary,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VvRadii.chip),
          ),
          textStyle: sans.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VvRadii.chip),
          ),
          side: const BorderSide(color: VvColors.primary),
          textStyle: sans.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: VvColors.surface,
        indicatorColor: VvColors.surfaceMuted,
        labelTextStyle: WidgetStatePropertyAll(
          sans.copyWith(fontSize: 11, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
