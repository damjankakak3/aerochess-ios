import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hu.dart';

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
    Locale('hu')
  ];

  /// No description provided for @retryingResultSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save the result. Retrying…'**
  String get retryingResultSave;

  /// No description provided for @pendingResult.
  ///
  /// In en, this message translates to:
  /// **'Result awaiting delivery'**
  String get pendingResult;

  /// No description provided for @dismissResultReminder.
  ///
  /// In en, this message translates to:
  /// **'Dismiss reminder'**
  String get dismissResultReminder;

  /// No description provided for @syncingMatch.
  ///
  /// In en, this message translates to:
  /// **'Checking the match'**
  String get syncingMatch;

  /// No description provided for @waitingForPosition.
  ///
  /// In en, this message translates to:
  /// **'Waiting for both boards to agree. The clock is paused.'**
  String get waitingForPosition;

  /// No description provided for @incompatiblePeer.
  ///
  /// In en, this message translates to:
  /// **'Both phones need the updated version of AeroChess to play together.'**
  String get incompatiblePeer;

  /// No description provided for @recoveryPaused.
  ///
  /// In en, this message translates to:
  /// **'Could not reconnect. Try again or return to the menu.'**
  String get recoveryPaused;

  /// No description provided for @drawOfferFailed.
  ///
  /// In en, this message translates to:
  /// **'Draw offer not confirmed. You can try again.'**
  String get drawOfferFailed;

  /// No description provided for @resign.
  ///
  /// In en, this message translates to:
  /// **'Resign'**
  String get resign;

  /// No description provided for @resignConfirm.
  ///
  /// In en, this message translates to:
  /// **'Resign this game?'**
  String get resignConfirm;

  /// No description provided for @reasonResigned.
  ///
  /// In en, this message translates to:
  /// **'You resigned.'**
  String get reasonResigned;

  /// No description provided for @waitingResult.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the host to confirm the result.'**
  String get waitingResult;

  /// No description provided for @errorPermissionCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to verify permissions.'**
  String get errorPermissionCheckFailed;

  /// No description provided for @errorAdvertisingFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to start advertising the game.'**
  String get errorAdvertisingFailed;

  /// No description provided for @errorDiscoveryFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to start searching for nearby players.'**
  String get errorDiscoveryFailed;

  /// No description provided for @errorConnectionRequestNotStarted.
  ///
  /// In en, this message translates to:
  /// **'The connection request could not be initiated.'**
  String get errorConnectionRequestNotStarted;

  /// No description provided for @errorConnectionRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'The connection request failed.'**
  String get errorConnectionRequestFailed;

  /// No description provided for @errorAcceptConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to accept the connection request.'**
  String get errorAcceptConnectionFailed;

  /// No description provided for @errorConnectionRejectedOrDropped.
  ///
  /// In en, this message translates to:
  /// **'The connection was rejected or dropped by the other device.'**
  String get errorConnectionRejectedOrDropped;

  /// No description provided for @opponentFallbackName.
  ///
  /// In en, this message translates to:
  /// **'Opponent'**
  String get opponentFallbackName;

  /// No description provided for @playerFallbackName.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get playerFallbackName;

  /// No description provided for @meFallbackName.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get meFallbackName;

  /// No description provided for @connectionRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection request'**
  String get connectionRequestTitle;

  /// No description provided for @connectionRequestMessage.
  ///
  /// In en, this message translates to:
  /// **'{endpointName} would like to play with you.'**
  String connectionRequestMessage(String endpointName);

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @statusInitializing.
  ///
  /// In en, this message translates to:
  /// **'Initializing...'**
  String get statusInitializing;

  /// No description provided for @statusWaitingForOpponent.
  ///
  /// In en, this message translates to:
  /// **'Waiting for opponent'**
  String get statusWaitingForOpponent;

  /// No description provided for @statusSearchingDevices.
  ///
  /// In en, this message translates to:
  /// **'Searching for devices'**
  String get statusSearchingDevices;

  /// No description provided for @statusConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting...'**
  String get statusConnecting;

  /// No description provided for @statusConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected!'**
  String get statusConnected;

  /// No description provided for @statusDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get statusDisconnected;

  /// No description provided for @statusError.
  ///
  /// In en, this message translates to:
  /// **'An error occurred'**
  String get statusError;

  /// No description provided for @statusReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting...'**
  String get statusReconnecting;

  /// No description provided for @appBarHosting.
  ///
  /// In en, this message translates to:
  /// **'Hosting'**
  String get appBarHosting;

  /// No description provided for @appBarSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching'**
  String get appBarSearching;

  /// No description provided for @callSignLabel.
  ///
  /// In en, this message translates to:
  /// **'Call sign:  '**
  String get callSignLabel;

  /// No description provided for @shareYourNameHint.
  ///
  /// In en, this message translates to:
  /// **'Share your name with your opponent!'**
  String get shareYourNameHint;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @noNearbyDevices.
  ///
  /// In en, this message translates to:
  /// **'No nearby devices'**
  String get noNearbyDevices;

  /// No description provided for @ensureOpponentOpenedApp.
  ///
  /// In en, this message translates to:
  /// **'Make sure your opponent has also opened the app!'**
  String get ensureOpponentOpenedApp;

  /// No description provided for @connectButton.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connectButton;

  /// No description provided for @snackbarUsernameSaved.
  ///
  /// In en, this message translates to:
  /// **'Username saved!'**
  String get snackbarUsernameSaved;

  /// No description provided for @snackbarHistoryCleared.
  ///
  /// In en, this message translates to:
  /// **'History cleared!'**
  String get snackbarHistoryCleared;

  /// No description provided for @appBarSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get appBarSettings;

  /// No description provided for @usernameTitle.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameTitle;

  /// No description provided for @labelName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get labelName;

  /// No description provided for @hintOpponentFindsYou.
  ///
  /// In en, this message translates to:
  /// **'Your opponent will find you by this name'**
  String get hintOpponentFindsYou;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @matchHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Match history'**
  String get matchHistoryTitle;

  /// No description provided for @clearHistoryWarning.
  ///
  /// In en, this message translates to:
  /// **'All previous match history will be permanently deleted.'**
  String get clearHistoryWarning;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get clearHistory;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'AeroChess v1.1.2 - P2P Offline Chess'**
  String get aboutVersion;

  /// No description provided for @aboutBluetoothP2P.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth P2P connection'**
  String get aboutBluetoothP2P;

  /// No description provided for @aboutNoInternetNeeded.
  ///
  /// In en, this message translates to:
  /// **'No internet required'**
  String get aboutNoInternetNeeded;

  /// No description provided for @aboutPieces.
  ///
  /// In en, this message translates to:
  /// **'Pieces by therealqtpi (Lichess)'**
  String get aboutPieces;

  /// No description provided for @aboutLicenses.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get aboutLicenses;

  /// No description provided for @emptyHistoryMessage.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t played any matches yet.'**
  String get emptyHistoryMessage;

  /// No description provided for @snackbarStaleResume.
  ///
  /// In en, this message translates to:
  /// **'The previous game had already ended, so a new game is starting.'**
  String get snackbarStaleResume;

  /// No description provided for @snackbarReconnectSuccess.
  ///
  /// In en, this message translates to:
  /// **'Reconnected successfully!'**
  String get snackbarReconnectSuccess;

  /// No description provided for @reasonConnectionNotRestored.
  ///
  /// In en, this message translates to:
  /// **'The connection could not be restored.'**
  String get reasonConnectionNotRestored;

  /// No description provided for @reasonYourTimeExpired.
  ///
  /// In en, this message translates to:
  /// **'Your time has expired.'**
  String get reasonYourTimeExpired;

  /// No description provided for @reasonOpponentTimeExpired.
  ///
  /// In en, this message translates to:
  /// **'The opponent\'s time has expired.'**
  String get reasonOpponentTimeExpired;

  /// No description provided for @reasonCheckmate.
  ///
  /// In en, this message translates to:
  /// **'Checkmate!'**
  String get reasonCheckmate;

  /// No description provided for @reasonStalemate.
  ///
  /// In en, this message translates to:
  /// **'Draw - stalemate.'**
  String get reasonStalemate;

  /// No description provided for @reasonInsufficientMaterial.
  ///
  /// In en, this message translates to:
  /// **'Draw - insufficient material for checkmate.'**
  String get reasonInsufficientMaterial;

  /// No description provided for @reasonThreefoldRepetition.
  ///
  /// In en, this message translates to:
  /// **'Draw - threefold repetition.'**
  String get reasonThreefoldRepetition;

  /// No description provided for @reasonFiftyMoveRule.
  ///
  /// In en, this message translates to:
  /// **'Draw - fifty-move rule.'**
  String get reasonFiftyMoveRule;

  /// No description provided for @reasonOpponentResigned.
  ///
  /// In en, this message translates to:
  /// **'{opponentName} resigned.'**
  String reasonOpponentResigned(String opponentName);

  /// No description provided for @reasonTimeExpired.
  ///
  /// In en, this message translates to:
  /// **'Time has expired.'**
  String get reasonTimeExpired;

  /// No description provided for @reasonDrawByAgreement.
  ///
  /// In en, this message translates to:
  /// **'Draw - by agreement.'**
  String get reasonDrawByAgreement;

  /// No description provided for @snackbarDrawDeclined.
  ///
  /// In en, this message translates to:
  /// **'The opponent declined the draw.'**
  String get snackbarDrawDeclined;

  /// No description provided for @resultTitleWin.
  ///
  /// In en, this message translates to:
  /// **'You won!'**
  String get resultTitleWin;

  /// No description provided for @resultTitleLoss.
  ///
  /// In en, this message translates to:
  /// **'You lost'**
  String get resultTitleLoss;

  /// No description provided for @resultTitleAbandoned.
  ///
  /// In en, this message translates to:
  /// **'Game interrupted'**
  String get resultTitleAbandoned;

  /// No description provided for @resultTitleDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get resultTitleDraw;

  /// No description provided for @drawOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'Draw offer'**
  String get drawOfferTitle;

  /// No description provided for @drawOfferMessage.
  ///
  /// In en, this message translates to:
  /// **'{opponentName} offered a draw.'**
  String drawOfferMessage(String opponentName);

  /// No description provided for @snackbarDrawOfferSent.
  ///
  /// In en, this message translates to:
  /// **'Draw offer sent.'**
  String get snackbarDrawOfferSent;

  /// No description provided for @drawButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get drawButtonLabel;

  /// No description provided for @reconnectOverlayTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get reconnectOverlayTitle;

  /// No description provided for @reconnectOverlaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Attempting to reconnect...'**
  String get reconnectOverlaySubtitle;

  /// No description provided for @reconnectCountdownSeconds.
  ///
  /// In en, this message translates to:
  /// **'{countdown} sec'**
  String reconnectCountdownSeconds(int countdown);

  /// No description provided for @reasonExitedReconnect.
  ///
  /// In en, this message translates to:
  /// **'You exited the reconnection.'**
  String get reasonExitedReconnect;

  /// No description provided for @exit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exit;

  /// No description provided for @yourTurn.
  ///
  /// In en, this message translates to:
  /// **'Your turn'**
  String get yourTurn;

  /// No description provided for @opponentTurn.
  ///
  /// In en, this message translates to:
  /// **'Opponent\'s turn'**
  String get opponentTurn;

  /// No description provided for @backToMenu.
  ///
  /// In en, this message translates to:
  /// **'Back to menu'**
  String get backToMenu;

  /// No description provided for @welcomeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {username}'**
  String welcomeGreeting(String username);

  /// No description provided for @tooltipMatchHistory.
  ///
  /// In en, this message translates to:
  /// **'Match history'**
  String get tooltipMatchHistory;

  /// No description provided for @tooltipSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tooltipSettings;

  /// No description provided for @createGameTitle.
  ///
  /// In en, this message translates to:
  /// **'Host a game'**
  String get createGameTitle;

  /// No description provided for @createGameSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You play white. Your friend joins from their phone.'**
  String get createGameSubtitle;

  /// No description provided for @joinGameTitle.
  ///
  /// In en, this message translates to:
  /// **'Join a game'**
  String get joinGameTitle;

  /// No description provided for @joinGameSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You play black. Pick a host from the list.'**
  String get joinGameSubtitle;

  /// No description provided for @interruptedMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Interrupted match'**
  String get interruptedMatchTitle;

  /// No description provided for @interruptedMatchOpponent.
  ///
  /// In en, this message translates to:
  /// **'Opponent: {opponentName}'**
  String interruptedMatchOpponent(String opponentName);

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @discardSavedMatch.
  ///
  /// In en, this message translates to:
  /// **'Discard saved match'**
  String get discardSavedMatch;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play chess with your friends over Bluetooth, without internet or an account.'**
  String get onboardingSubtitle;

  /// No description provided for @labelUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get labelUsername;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @promotionTitle.
  ///
  /// In en, this message translates to:
  /// **'Promotion'**
  String get promotionTitle;

  /// No description provided for @permPrimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Play with someone nearby'**
  String get permPrimerTitle;

  /// No description provided for @permPrimerBody.
  ///
  /// In en, this message translates to:
  /// **'Your phones talk to each other directly over Bluetooth and Wi-Fi. Your iPhone will ask you about this in a moment.'**
  String get permPrimerBody;

  /// No description provided for @permNearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get permNearbyTitle;

  /// No description provided for @permNearbyBody.
  ///
  /// In en, this message translates to:
  /// **'Lets AeroChess see your friend\'s phone and connect to it.'**
  String get permNearbyBody;

  /// No description provided for @permNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Local network'**
  String get permNetworkTitle;

  /// No description provided for @permNetworkBody.
  ///
  /// In en, this message translates to:
  /// **'Helps you find each other faster when you\'re on the same Wi-Fi.'**
  String get permNetworkBody;

  /// No description provided for @permPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing leaves your phones'**
  String get permPrivacyTitle;

  /// No description provided for @permPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Moves go straight to the other phone. You don\'t need an account or an internet connection.'**
  String get permPrivacyBody;

  /// No description provided for @permContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get permContinue;

  /// No description provided for @permNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get permNotNow;

  /// No description provided for @permNeededTitle.
  ///
  /// In en, this message translates to:
  /// **'AeroChess can\'t see nearby phones'**
  String get permNeededTitle;

  /// No description provided for @permNeededBody.
  ///
  /// In en, this message translates to:
  /// **'Without this permission it can\'t find your opponent. You can allow it now.'**
  String get permNeededBody;

  /// No description provided for @permBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Permission is turned off'**
  String get permBlockedTitle;

  /// No description provided for @permBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'In Settings, allow Bluetooth and Local Network for AeroChess, then come back here.'**
  String get permBlockedBody;

  /// No description provided for @permAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get permAllow;

  /// No description provided for @permOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get permOpenSettings;

  /// No description provided for @bluetoothOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is off'**
  String get bluetoothOffTitle;

  /// No description provided for @bluetoothOffBody.
  ///
  /// In en, this message translates to:
  /// **'Turn it on and AeroChess will start looking for your opponent.'**
  String get bluetoothOffBody;

  /// No description provided for @bluetoothTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on Bluetooth'**
  String get bluetoothTurnOn;

  /// No description provided for @recentGamesTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent games'**
  String get recentGamesTitle;

  /// No description provided for @seeAllGames.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAllGames;

  /// No description provided for @resultLetterWin.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get resultLetterWin;

  /// No description provided for @resultLetterLoss.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get resultLetterLoss;

  /// No description provided for @resultLetterDraw.
  ///
  /// In en, this message translates to:
  /// **'D'**
  String get resultLetterDraw;

  /// No description provided for @resultWonAgainst.
  ///
  /// In en, this message translates to:
  /// **'Won against {opponent}'**
  String resultWonAgainst(String opponent);

  /// No description provided for @resultLostAgainst.
  ///
  /// In en, this message translates to:
  /// **'Lost to {opponent}'**
  String resultLostAgainst(String opponent);

  /// No description provided for @resultDrawWith.
  ///
  /// In en, this message translates to:
  /// **'Draw with {opponent}'**
  String resultDrawWith(String opponent);

  /// No description provided for @resultAbandonedWith.
  ///
  /// In en, this message translates to:
  /// **'Unfinished with {opponent}'**
  String resultAbandonedWith(String opponent);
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
      <String>['en', 'hu'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hu':
      return AppLocalizationsHu();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
