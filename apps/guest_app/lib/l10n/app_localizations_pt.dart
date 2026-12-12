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
  String get enterCodeManually => 'Inserir código manualmente';

  @override
  String get codeFieldHint => 'Cole aqui o código da recepção';

  @override
  String get confirmButton => 'Confirmar';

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

  @override
  String get activityDetails => 'Detalhes da atividade';

  @override
  String get yourGuide => 'Seu guia';

  @override
  String get stagesTitle => 'Etapas do percurso';

  @override
  String stepOf(int n, int total) {
    return 'Passo $n de $total';
  }

  @override
  String get meetingPoint => 'Ponto de encontro';

  @override
  String get durationLabel => 'Duração';

  @override
  String get distanceLabel => 'Distância';

  @override
  String minutesValue(int n) {
    return '$n min';
  }

  @override
  String kmValue(double n) {
    return '$n km';
  }

  @override
  String get scanCheckpoint => 'Escanear checkpoint';

  @override
  String get scanCheckpointHint =>
      'Aponte para o código da trilha ou do lodge.';

  @override
  String get checkpointScanned => 'Checkpoint registrado';

  @override
  String get activityStartRegistered =>
      'Início da atividade registrado — bom trekking!';

  @override
  String get activityReturnRegistered =>
      'Retorno registrado — bem-vindo de volta';

  @override
  String get syncedLabel => 'Sincronizado';

  @override
  String get queuedOffline => 'Na fila — será enviado quando houver sinal';

  @override
  String get rateExperience => 'Como foi sua experiência?';

  @override
  String get commentHint => 'Conte-nos mais (opcional)';

  @override
  String get send => 'Enviar';

  @override
  String get feedbackSent => 'Obrigado! Sua opinião nos ajuda a melhorar.';

  @override
  String get fullItinerary => 'Itinerário completo';

  @override
  String get noActivities => 'Sem atividades por enquanto.';

  @override
  String get statusDone => 'Realizada';

  @override
  String get statusInProgress => 'Em andamento';

  @override
  String get statusCancelled => 'Cancelada';

  @override
  String get impactTitle => 'Seu impacto';

  @override
  String get foundationDesc =>
      'Sua estadia protege a mata nativa. Se quiser, você pode contribuir com a fundação.';

  @override
  String get donate => 'Doar';

  @override
  String get donateAmount => 'Escolha um valor';

  @override
  String get otherAmount => 'Outro valor';

  @override
  String get roomCharge => 'Cobrança no seu quarto';

  @override
  String get donationThanks =>
      'Obrigado! A cobrança será aplicada ao seu quarto no check-out.';

  @override
  String get contactTeam => 'Falar com a equipe';

  @override
  String get chatWithGuide => 'Falar com seu guia';

  @override
  String get chatWithLodge => 'Falar com o lodge';

  @override
  String get typeMessage => 'Escreva uma mensagem…';

  @override
  String get lodgeInfo => 'Sua base durante a estadia';

  @override
  String get signOut => 'Terminar sessão';

  @override
  String get exitStayTitle => 'Sair da sua estadia?';

  @override
  String get exitStayWarning =>
      'Se sair agora, não poderá ver as suas atividades nem o itinerário. O seu código de registo é de uso único: para voltar a entrar terá de pedir um novo na receção.';

  @override
  String get exitConfirm => 'Sim, sair';

  @override
  String get cancel => 'Cancelar';

  @override
  String get stayEndedTitle => 'A sua estadia terminou';

  @override
  String get stayEndedBody =>
      'Obrigado por nos visitar — esperamos que tenha desfrutado da experiência. Se precisar de algo, dirija-se à receção.';

  @override
  String get viewTrail => 'Ver percurso';

  @override
  String get trailGpsOn => 'A sua posição GPS está ativa — funciona sem sinal';

  @override
  String get trailGpsSearching => 'Procurando sinal GPS…';

  @override
  String get trailGpsOff => 'GPS indisponível — o percurso é mostrado igual';

  @override
  String get trailCenterGps => 'Centrar na minha posição';

  @override
  String get whoAreYouTitle => 'Quem é você?';

  @override
  String get whoAreYouBody => 'Escolha seu nome para ver seu próprio plano.';

  @override
  String get whoAreYouError =>
      'Não foi possível salvar. Verifique sua conexão e tente novamente.';
}
