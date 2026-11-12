// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Vira Vira';

  @override
  String get welcomeTitle => 'Bienvenida a Vira Vira';

  @override
  String get welcomeSubtitle =>
      'Escanea el código que te entregó recepción para ver tu estadía.';

  @override
  String get chooseLanguage => 'Elige tu idioma';

  @override
  String get scanRegistrationCode => 'Escanear código de registro';

  @override
  String get scanCodeTitle => 'Escanear código';

  @override
  String get scanCodeHint => 'Apunta al código que te mostró recepción.';

  @override
  String get requiresConnection => 'El registro necesita conexión.';

  @override
  String get invalidCode =>
      'Código inválido o expirado. Pide uno nuevo en recepción.';

  @override
  String get askReception => '¿No tienes un código? Pídelo en recepción.';

  @override
  String get navToday => 'Hoy';

  @override
  String get navStay => 'Mi estadía';

  @override
  String get navImpact => 'Impacto';

  @override
  String get navLodge => 'Lodge';

  @override
  String get savedOffline => 'Guardado sin señal';

  @override
  String goodMorning(String name) {
    return 'Buenos días, $name';
  }

  @override
  String nextUpIn(String time) {
    return 'A continuación · en $time';
  }

  @override
  String get bringList => 'Llevo';

  @override
  String itemsReady(int done, int total) {
    return '$done de $total listos';
  }

  @override
  String get laterToday => 'Más tarde';

  @override
  String get details => 'Detalles';

  @override
  String get mapOffline => 'Mapa sin señal';

  @override
  String get call => 'Llamar';

  @override
  String get help => 'Ayuda';

  @override
  String get ratingPoor => 'Malo';

  @override
  String get ratingNeutral => 'Regular';

  @override
  String get ratingGood => 'Bueno';

  @override
  String get ratingExcellent => 'Excelente';

  @override
  String get comingSoon => 'Próximamente';
}
