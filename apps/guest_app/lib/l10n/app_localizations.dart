import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('pt'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In es, this message translates to:
  /// **'Vira Vira'**
  String get appTitle;

  /// No description provided for @welcomeTitle.
  ///
  /// In es, this message translates to:
  /// **'Bienvenida a Vira Vira'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Escanea el código que te entregó recepción para ver tu estadía.'**
  String get welcomeSubtitle;

  /// No description provided for @chooseLanguage.
  ///
  /// In es, this message translates to:
  /// **'Elige tu idioma'**
  String get chooseLanguage;

  /// No description provided for @scanRegistrationCode.
  ///
  /// In es, this message translates to:
  /// **'Escanear código de registro'**
  String get scanRegistrationCode;

  /// No description provided for @scanCodeTitle.
  ///
  /// In es, this message translates to:
  /// **'Escanear código'**
  String get scanCodeTitle;

  /// No description provided for @scanCodeHint.
  ///
  /// In es, this message translates to:
  /// **'Apunta al código que te mostró recepción.'**
  String get scanCodeHint;

  /// No description provided for @enterCodeManually.
  ///
  /// In es, this message translates to:
  /// **'Ingresar código manualmente'**
  String get enterCodeManually;

  /// No description provided for @codeFieldHint.
  ///
  /// In es, this message translates to:
  /// **'Pega aquí el código de recepción'**
  String get codeFieldHint;

  /// No description provided for @confirmButton.
  ///
  /// In es, this message translates to:
  /// **'Confirmar'**
  String get confirmButton;

  /// No description provided for @requiresConnection.
  ///
  /// In es, this message translates to:
  /// **'El registro necesita conexión.'**
  String get requiresConnection;

  /// No description provided for @invalidCode.
  ///
  /// In es, this message translates to:
  /// **'Código inválido o expirado. Pide uno nuevo en recepción.'**
  String get invalidCode;

  /// No description provided for @askReception.
  ///
  /// In es, this message translates to:
  /// **'¿No tienes un código? Pídelo en recepción.'**
  String get askReception;

  /// No description provided for @navToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get navToday;

  /// No description provided for @navStay.
  ///
  /// In es, this message translates to:
  /// **'Mi estadía'**
  String get navStay;

  /// No description provided for @navImpact.
  ///
  /// In es, this message translates to:
  /// **'Impacto'**
  String get navImpact;

  /// No description provided for @navLodge.
  ///
  /// In es, this message translates to:
  /// **'Lodge'**
  String get navLodge;

  /// No description provided for @savedOffline.
  ///
  /// In es, this message translates to:
  /// **'Guardado sin señal'**
  String get savedOffline;

  /// No description provided for @goodMorning.
  ///
  /// In es, this message translates to:
  /// **'Buenos días, {name}'**
  String goodMorning(String name);

  /// No description provided for @nextUpIn.
  ///
  /// In es, this message translates to:
  /// **'A continuación · en {time}'**
  String nextUpIn(String time);

  /// No description provided for @bringList.
  ///
  /// In es, this message translates to:
  /// **'Llevo'**
  String get bringList;

  /// No description provided for @itemsReady.
  ///
  /// In es, this message translates to:
  /// **'{done} de {total} listos'**
  String itemsReady(int done, int total);

  /// No description provided for @laterToday.
  ///
  /// In es, this message translates to:
  /// **'Más tarde'**
  String get laterToday;

  /// No description provided for @details.
  ///
  /// In es, this message translates to:
  /// **'Detalles'**
  String get details;

  /// No description provided for @mapOffline.
  ///
  /// In es, this message translates to:
  /// **'Mapa sin señal'**
  String get mapOffline;

  /// No description provided for @call.
  ///
  /// In es, this message translates to:
  /// **'Llamar'**
  String get call;

  /// No description provided for @help.
  ///
  /// In es, this message translates to:
  /// **'Ayuda'**
  String get help;

  /// No description provided for @ratingPoor.
  ///
  /// In es, this message translates to:
  /// **'Malo'**
  String get ratingPoor;

  /// No description provided for @ratingNeutral.
  ///
  /// In es, this message translates to:
  /// **'Regular'**
  String get ratingNeutral;

  /// No description provided for @ratingGood.
  ///
  /// In es, this message translates to:
  /// **'Bueno'**
  String get ratingGood;

  /// No description provided for @ratingExcellent.
  ///
  /// In es, this message translates to:
  /// **'Excelente'**
  String get ratingExcellent;

  /// No description provided for @comingSoon.
  ///
  /// In es, this message translates to:
  /// **'Próximamente'**
  String get comingSoon;

  /// No description provided for @activityDetails.
  ///
  /// In es, this message translates to:
  /// **'Detalles de la actividad'**
  String get activityDetails;

  /// No description provided for @yourGuide.
  ///
  /// In es, this message translates to:
  /// **'Tu guía'**
  String get yourGuide;

  /// No description provided for @stagesTitle.
  ///
  /// In es, this message translates to:
  /// **'Etapas del recorrido'**
  String get stagesTitle;

  /// No description provided for @stepOf.
  ///
  /// In es, this message translates to:
  /// **'Paso {n} de {total}'**
  String stepOf(int n, int total);

  /// No description provided for @meetingPoint.
  ///
  /// In es, this message translates to:
  /// **'Punto de encuentro'**
  String get meetingPoint;

  /// No description provided for @durationLabel.
  ///
  /// In es, this message translates to:
  /// **'Duración'**
  String get durationLabel;

  /// No description provided for @distanceLabel.
  ///
  /// In es, this message translates to:
  /// **'Distancia'**
  String get distanceLabel;

  /// No description provided for @minutesValue.
  ///
  /// In es, this message translates to:
  /// **'{n} min'**
  String minutesValue(int n);

  /// No description provided for @kmValue.
  ///
  /// In es, this message translates to:
  /// **'{n} km'**
  String kmValue(double n);

  /// No description provided for @scanCheckpoint.
  ///
  /// In es, this message translates to:
  /// **'Escanear checkpoint'**
  String get scanCheckpoint;

  /// No description provided for @scanCheckpointHint.
  ///
  /// In es, this message translates to:
  /// **'Apunta al código del sendero o del lodge.'**
  String get scanCheckpointHint;

  /// No description provided for @checkpointScanned.
  ///
  /// In es, this message translates to:
  /// **'Checkpoint registrado'**
  String get checkpointScanned;

  /// No description provided for @activityStartRegistered.
  ///
  /// In es, this message translates to:
  /// **'Inicio de actividad registrado — ¡buen trek!'**
  String get activityStartRegistered;

  /// No description provided for @activityReturnRegistered.
  ///
  /// In es, this message translates to:
  /// **'Regreso registrado — bienvenido de vuelta'**
  String get activityReturnRegistered;

  /// No description provided for @syncedLabel.
  ///
  /// In es, this message translates to:
  /// **'Sincronizado'**
  String get syncedLabel;

  /// No description provided for @queuedOffline.
  ///
  /// In es, this message translates to:
  /// **'En cola — se enviará al recuperar señal'**
  String get queuedOffline;

  /// No description provided for @rateExperience.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo fue tu experiencia?'**
  String get rateExperience;

  /// No description provided for @commentHint.
  ///
  /// In es, this message translates to:
  /// **'Cuéntanos más (opcional)'**
  String get commentHint;

  /// No description provided for @send.
  ///
  /// In es, this message translates to:
  /// **'Enviar'**
  String get send;

  /// No description provided for @feedbackSent.
  ///
  /// In es, this message translates to:
  /// **'¡Gracias! Tu opinión nos ayuda a mejorar.'**
  String get feedbackSent;

  /// No description provided for @fullItinerary.
  ///
  /// In es, this message translates to:
  /// **'Itinerario completo'**
  String get fullItinerary;

  /// No description provided for @noActivities.
  ///
  /// In es, this message translates to:
  /// **'Sin actividades por ahora.'**
  String get noActivities;

  /// No description provided for @statusDone.
  ///
  /// In es, this message translates to:
  /// **'Realizada'**
  String get statusDone;

  /// No description provided for @statusInProgress.
  ///
  /// In es, this message translates to:
  /// **'En curso'**
  String get statusInProgress;

  /// No description provided for @statusCancelled.
  ///
  /// In es, this message translates to:
  /// **'Cancelada'**
  String get statusCancelled;

  /// No description provided for @impactTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu impacto'**
  String get impactTitle;

  /// No description provided for @foundationDesc.
  ///
  /// In es, this message translates to:
  /// **'Tu estadía protege el bosque nativo. Si quieres, puedes sumar un aporte a la fundación.'**
  String get foundationDesc;

  /// No description provided for @donate.
  ///
  /// In es, this message translates to:
  /// **'Donar'**
  String get donate;

  /// No description provided for @donateAmount.
  ///
  /// In es, this message translates to:
  /// **'Elige un monto'**
  String get donateAmount;

  /// No description provided for @otherAmount.
  ///
  /// In es, this message translates to:
  /// **'Otro monto'**
  String get otherAmount;

  /// No description provided for @roomCharge.
  ///
  /// In es, this message translates to:
  /// **'Cargo a tu habitación'**
  String get roomCharge;

  /// No description provided for @donationThanks.
  ///
  /// In es, this message translates to:
  /// **'¡Gracias! El cargo se aplicará a tu habitación al hacer check-out.'**
  String get donationThanks;

  /// No description provided for @contactTeam.
  ///
  /// In es, this message translates to:
  /// **'Contactar al equipo'**
  String get contactTeam;

  /// No description provided for @chatWithGuide.
  ///
  /// In es, this message translates to:
  /// **'Hablar con tu guía'**
  String get chatWithGuide;

  /// No description provided for @chatWithLodge.
  ///
  /// In es, this message translates to:
  /// **'Hablar con el lodge'**
  String get chatWithLodge;

  /// No description provided for @typeMessage.
  ///
  /// In es, this message translates to:
  /// **'Escribe un mensaje…'**
  String get typeMessage;

  /// No description provided for @lodgeInfo.
  ///
  /// In es, this message translates to:
  /// **'Tu base durante la estadía'**
  String get lodgeInfo;

  /// No description provided for @signOut.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get signOut;

  /// No description provided for @exitStayTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Salir de tu estadía?'**
  String get exitStayTitle;

  /// No description provided for @exitStayWarning.
  ///
  /// In es, this message translates to:
  /// **'Si sales ahora no podrás ver tus actividades ni tu itinerario. Tu código de registro es de un solo uso: para volver a entrar tendrás que pedir uno nuevo en recepción.'**
  String get exitStayWarning;

  /// No description provided for @exitConfirm.
  ///
  /// In es, this message translates to:
  /// **'Sí, salir'**
  String get exitConfirm;

  /// No description provided for @cancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @stayEndedTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu estadía ha culminado'**
  String get stayEndedTitle;

  /// No description provided for @stayEndedBody.
  ///
  /// In es, this message translates to:
  /// **'Gracias por visitarnos — esperamos que hayas disfrutado la experiencia. Si necesitas revisar algo, acércate a recepción.'**
  String get stayEndedBody;

  /// No description provided for @viewTrail.
  ///
  /// In es, this message translates to:
  /// **'Ver recorrido'**
  String get viewTrail;

  /// No description provided for @trailGpsOn.
  ///
  /// In es, this message translates to:
  /// **'Tu posición GPS está activa — funciona sin señal'**
  String get trailGpsOn;

  /// No description provided for @trailGpsSearching.
  ///
  /// In es, this message translates to:
  /// **'Buscando señal GPS…'**
  String get trailGpsSearching;

  /// No description provided for @trailGpsOff.
  ///
  /// In es, this message translates to:
  /// **'GPS no disponible — el recorrido se ve igual'**
  String get trailGpsOff;

  /// No description provided for @trailCenterGps.
  ///
  /// In es, this message translates to:
  /// **'Centrar en mi posición'**
  String get trailCenterGps;

  /// No description provided for @whoAreYouTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Quién eres?'**
  String get whoAreYouTitle;

  /// No description provided for @whoAreYouBody.
  ///
  /// In es, this message translates to:
  /// **'Elige tu nombre para ver tu propio plan.'**
  String get whoAreYouBody;

  /// No description provided for @whoAreYouError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar. Revisa tu conexión e intenta de nuevo.'**
  String get whoAreYouError;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
