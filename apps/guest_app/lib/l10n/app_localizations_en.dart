// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Vira Vira';

  @override
  String get welcomeTitle => 'Welcome to Vira Vira';

  @override
  String get welcomeSubtitle =>
      'Scan the code reception gave you to see your stay.';

  @override
  String get chooseLanguage => 'Choose your language';

  @override
  String get scanRegistrationCode => 'Scan registration code';

  @override
  String get scanCodeTitle => 'Scan code';

  @override
  String get scanCodeHint => 'Point at the code reception showed you.';

  @override
  String get requiresConnection => 'Registration needs a connection.';

  @override
  String get invalidCode =>
      'Invalid or expired code. Ask reception for a new one.';

  @override
  String get askReception => 'No code? Ask at reception.';

  @override
  String get navToday => 'Today';

  @override
  String get navStay => 'My stay';

  @override
  String get navImpact => 'Impact';

  @override
  String get navLodge => 'Lodge';

  @override
  String get savedOffline => 'Saved offline';

  @override
  String goodMorning(String name) {
    return 'Good morning, $name';
  }

  @override
  String nextUpIn(String time) {
    return 'Up next · in $time';
  }

  @override
  String get bringList => 'I\'m bringing';

  @override
  String itemsReady(int done, int total) {
    return '$done of $total ready';
  }

  @override
  String get laterToday => 'Later';

  @override
  String get details => 'Details';

  @override
  String get mapOffline => 'Offline map';

  @override
  String get call => 'Call';

  @override
  String get help => 'Help';

  @override
  String get ratingPoor => 'Poor';

  @override
  String get ratingNeutral => 'Neutral';

  @override
  String get ratingGood => 'Good';

  @override
  String get ratingExcellent => 'Excellent';

  @override
  String get comingSoon => 'Coming soon';
}
