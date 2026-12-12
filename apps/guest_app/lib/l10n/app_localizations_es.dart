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
  String get enterCodeManually => 'Ingresar código manualmente';

  @override
  String get codeFieldHint => 'Pega aquí el código de recepción';

  @override
  String get confirmButton => 'Confirmar';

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

  @override
  String get activityDetails => 'Detalles de la actividad';

  @override
  String get yourGuide => 'Tu guía';

  @override
  String get stagesTitle => 'Etapas del recorrido';

  @override
  String stepOf(int n, int total) {
    return 'Paso $n de $total';
  }

  @override
  String get meetingPoint => 'Punto de encuentro';

  @override
  String get durationLabel => 'Duración';

  @override
  String get distanceLabel => 'Distancia';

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
  String get scanCheckpointHint => 'Apunta al código del sendero o del lodge.';

  @override
  String get checkpointScanned => 'Checkpoint registrado';

  @override
  String get activityStartRegistered =>
      'Inicio de actividad registrado — ¡buen trek!';

  @override
  String get activityReturnRegistered =>
      'Regreso registrado — bienvenido de vuelta';

  @override
  String get syncedLabel => 'Sincronizado';

  @override
  String get queuedOffline => 'En cola — se enviará al recuperar señal';

  @override
  String get rateExperience => '¿Cómo fue tu experiencia?';

  @override
  String get commentHint => 'Cuéntanos más (opcional)';

  @override
  String get send => 'Enviar';

  @override
  String get feedbackSent => '¡Gracias! Tu opinión nos ayuda a mejorar.';

  @override
  String get fullItinerary => 'Itinerario completo';

  @override
  String get noActivities => 'Sin actividades por ahora.';

  @override
  String get statusDone => 'Realizada';

  @override
  String get statusInProgress => 'En curso';

  @override
  String get statusCancelled => 'Cancelada';

  @override
  String get impactTitle => 'Tu impacto';

  @override
  String get foundationDesc =>
      'Tu estadía protege el bosque nativo. Si quieres, puedes sumar un aporte a la fundación.';

  @override
  String get donate => 'Donar';

  @override
  String get donateAmount => 'Elige un monto';

  @override
  String get otherAmount => 'Otro monto';

  @override
  String get roomCharge => 'Cargo a tu habitación';

  @override
  String get donationThanks =>
      '¡Gracias! El cargo se aplicará a tu habitación al hacer check-out.';

  @override
  String get contactTeam => 'Contactar al equipo';

  @override
  String get chatWithGuide => 'Hablar con tu guía';

  @override
  String get chatWithLodge => 'Hablar con el lodge';

  @override
  String get typeMessage => 'Escribe un mensaje…';

  @override
  String get lodgeInfo => 'Tu base durante la estadía';

  @override
  String get signOut => 'Cerrar sesión';

  @override
  String get exitStayTitle => '¿Salir de tu estadía?';

  @override
  String get exitStayWarning =>
      'Si sales ahora no podrás ver tus actividades ni tu itinerario. Tu código de registro es de un solo uso: para volver a entrar tendrás que pedir uno nuevo en recepción.';

  @override
  String get exitConfirm => 'Sí, salir';

  @override
  String get cancel => 'Cancelar';

  @override
  String get stayEndedTitle => 'Tu estadía ha culminado';

  @override
  String get stayEndedBody =>
      'Gracias por visitarnos — esperamos que hayas disfrutado la experiencia. Si necesitas revisar algo, acércate a recepción.';

  @override
  String get viewTrail => 'Ver recorrido';

  @override
  String get trailGpsOn => 'Tu posición GPS está activa — funciona sin señal';

  @override
  String get trailGpsSearching => 'Buscando señal GPS…';

  @override
  String get trailGpsOff => 'GPS no disponible — el recorrido se ve igual';

  @override
  String get trailCenterGps => 'Centrar en mi posición';

  @override
  String get whoAreYouTitle => '¿Quién eres?';

  @override
  String get whoAreYouBody => 'Elige tu nombre para ver tu propio plan.';

  @override
  String get whoAreYouError =>
      'No se pudo guardar. Revisa tu conexión e intenta de nuevo.';
}
