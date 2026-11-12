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

  @override
  String get activityDetails => 'Activity details';

  @override
  String get yourGuide => 'Your guide';

  @override
  String get stagesTitle => 'Route stages';

  @override
  String stepOf(int n, int total) {
    return 'Step $n of $total';
  }

  @override
  String get meetingPoint => 'Meeting point';

  @override
  String get durationLabel => 'Duration';

  @override
  String get distanceLabel => 'Distance';

  @override
  String minutesValue(int n) {
    return '$n min';
  }

  @override
  String kmValue(double n) {
    return '$n km';
  }

  @override
  String get scanCheckpoint => 'Scan checkpoint';

  @override
  String get scanCheckpointHint => 'Point at the trail or lodge code.';

  @override
  String get checkpointScanned => 'Checkpoint recorded';

  @override
  String get syncedLabel => 'Synced';

  @override
  String get queuedOffline => 'Queued — will send when signal returns';

  @override
  String get rateExperience => 'How was your experience?';

  @override
  String get commentHint => 'Tell us more (optional)';

  @override
  String get send => 'Send';

  @override
  String get feedbackSent => 'Thank you! Your feedback helps us improve.';

  @override
  String get fullItinerary => 'Full itinerary';

  @override
  String get noActivities => 'No activities for now.';

  @override
  String get statusDone => 'Done';

  @override
  String get statusInProgress => 'In progress';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get impactTitle => 'Your impact';

  @override
  String get foundationDesc =>
      'Your stay protects the native forest. If you wish, you can add a contribution to the foundation.';

  @override
  String get donate => 'Donate';

  @override
  String get donateAmount => 'Choose an amount';

  @override
  String get otherAmount => 'Other amount';

  @override
  String get roomCharge => 'Charge to your room';

  @override
  String get donationThanks =>
      'Thank you! The charge will be applied to your room at check-out.';

  @override
  String get contactTeam => 'Contact the team';

  @override
  String get chatWithGuide => 'Chat with your guide';

  @override
  String get chatWithLodge => 'Chat with the lodge';

  @override
  String get typeMessage => 'Type a message…';

  @override
  String get lodgeInfo => 'Your base during the stay';
}
