import 'package:flutter/services.dart';

/// OCR on-device del sistema: Vision en iOS (funciona también en el
/// simulador arm64) y ML Kit en Android. Ver AppDelegate / MainActivity.
abstract final class PassportOcr {
  static const _channel = MethodChannel('viravira/ocr');

  static Future<String> recognize(String imagePath) async =>
      await _channel.invokeMethod<String>('recognize', imagePath) ?? '';

  /// Abre los ajustes de la app (p. ej. para habilitar la cámara).
  static Future<void> openAppSettings() =>
      _channel.invokeMethod<void>('openSettings');
}
