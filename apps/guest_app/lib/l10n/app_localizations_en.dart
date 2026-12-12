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
  String get enterCodeManually => 'Enter code manually';

  @override
  String get codeFieldHint => 'Paste the code from reception here';

  @override
  String get confirmButton => 'Confirm';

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
  String get activityStartRegistered =>
      'Activity start recorded — enjoy the trek!';

  @override
  String get activityReturnRegistered => 'Return recorded — welcome back';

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

  @override
  String get signOut => 'Sign out';

  @override
  String get exitStayTitle => 'Leave your stay?';

  @override
  String get exitStayWarning =>
      'If you leave now you won\'t be able to see your activities or itinerary. Your registration code is single-use: to sign back in you\'ll need to ask reception for a new one.';

  @override
  String get exitConfirm => 'Yes, leave';

  @override
  String get cancel => 'Cancel';

  @override
  String get stayEndedTitle => 'Your stay has ended';

  @override
  String get stayEndedBody =>
      'Thank you for staying with us — we hope you enjoyed the experience. If you need anything, please come to reception.';

  @override
  String get viewTrail => 'View route';

  @override
  String get trailGpsOn => 'Your GPS position is active — works offline';

  @override
  String get trailGpsSearching => 'Looking for GPS signal…';

  @override
  String get trailGpsOff => 'GPS unavailable — the route still shows';

  @override
  String get trailCenterGps => 'Center on my position';

  @override
  String get whoAreYouTitle => 'Who are you?';

  @override
  String get whoAreYouBody => 'Pick your name to see your own plan.';

  @override
  String get whoAreYouError =>
      'Couldn\'t save. Check your connection and try again.';
}
