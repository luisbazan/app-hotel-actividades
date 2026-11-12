// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Vira Vira';

  @override
  String get welcomeTitle => 'Bem-vindo ao Vira Vira';

  @override
  String get welcomeSubtitle =>
      'Escaneie o código entregue na recepção para ver sua estadia.';

  @override
  String get chooseLanguage => 'Escolha seu idioma';

  @override
  String get scanRegistrationCode => 'Escanear código de registro';

  @override
  String get scanCodeTitle => 'Escanear código';

  @override
  String get scanCodeHint => 'Aponte para o código mostrado na recepção.';

  @override
  String get requiresConnection => 'O registro precisa de conexão.';

  @override
  String get invalidCode =>
      'Código inválido ou expirado. Peça um novo na recepção.';

  @override
  String get askReception => 'Não tem um código? Peça na recepção.';

  @override
  String get navToday => 'Hoje';

  @override
  String get navStay => 'Minha estadia';

  @override
  String get navImpact => 'Impacto';

  @override
  String get navLodge => 'Lodge';

  @override
  String get savedOffline => 'Salvo sem sinal';

  @override
  String goodMorning(String name) {
    return 'Bom dia, $name';
  }

  @override
  String nextUpIn(String time) {
    return 'A seguir · em $time';
  }

  @override
  String get bringList => 'Estou levando';

  @override
  String itemsReady(int done, int total) {
    return '$done de $total prontos';
  }

  @override
  String get laterToday => 'Mais tarde';

  @override
  String get details => 'Detalhes';

  @override
  String get mapOffline => 'Mapa offline';

  @override
  String get call => 'Ligar';

  @override
  String get help => 'Ajuda';

  @override
  String get ratingPoor => 'Ruim';

  @override
  String get ratingNeutral => 'Regular';

  @override
  String get ratingGood => 'Bom';

  @override
  String get ratingExcellent => 'Excelente';

  @override
  String get comingSoon => 'Em breve';
}
