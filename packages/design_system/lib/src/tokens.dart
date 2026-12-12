import 'package:flutter/material.dart';

/// Tokens de diseño extraídos del mockup Vira Vira (specs/08).
/// Valores aproximados — refinar contra Figma cuando estén los tokens exactos.
abstract final class VvColors {
  /// Fondo crema cálido.
  static const background = Color(0xFFF5F0E4);

  /// Verde bosque: cards de actividad, CTAs, headers.
  static const primary = Color(0xFF1F3D2B);
  static const primaryDark = Color(0xFF16291D);
  static const onPrimary = Color(0xFFF5F0E4);

  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFEDE6D6);

  /// Dorado/mostaza: badge "Nuevo horario", acentos.
  static const accent = Color(0xFFC9A227);
  static const accentSoft = Color(0xFFF3E7C3);

  static const text = Color(0xFF23281F);
  static const textMuted = Color(0xFF6B6E5F);
  static const success = Color(0xFF2E7D4F);
  static const successSoft = Color(0xFFE4F1E6);
  static const error = Color(0xFFB3402E);

  /// Avisos informativos (azul) del mockup de recepción.
  static const info = Color(0xFF2F64B5);
  static const infoSoft = Color(0xFFE6EEFA);

  /// Visor de cámara del escáner de pasaporte.
  static const scanner = Color(0xFF151A15);

  /// Bordes finos de campos y tarjetas.
  static const border = Color(0xFFDCD6C8);
}

abstract final class VvRadii {
  static const card = 20.0;
  static const cardLarge = 28.0;
  static const chip = 999.0;
  static const field = 14.0;
}

abstract final class VvSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}
