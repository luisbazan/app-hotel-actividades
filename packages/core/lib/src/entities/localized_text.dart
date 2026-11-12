import 'package:equatable/equatable.dart';

/// Texto localizable del contenido del hotel (RNF-7): el nombre de una
/// actividad puede existir en es/en/pt y se resuelve con fallback.
final class LocalizedText extends Equatable {
  const LocalizedText(this.translations, {this.fallbackLanguage = 'es'});

  /// Atajo para textos aún sin traducciones (solo idioma base).
  LocalizedText.single(String text, {String language = 'es'})
      : this({language: text}, fallbackLanguage: language);

  final Map<String, String> translations;
  final String fallbackLanguage;

  String of(String language) =>
      translations[language] ??
      translations[fallbackLanguage] ??
      translations.values.firstOrNull ??
      '';

  @override
  List<Object?> get props => [translations, fallbackLanguage];
}
