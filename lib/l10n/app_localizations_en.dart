// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get retryingResultSave => 'Could not save the result. Retrying…';

  @override
  String get pendingResult => 'Result awaiting delivery';

  @override
  String get dismissResultReminder => 'Dismiss reminder';

  @override
  String get syncingMatch => 'Checking the match';

  @override
  String get waitingForPosition =>
      'Waiting for both boards to agree. The clock is paused.';

  @override
  String get incompatiblePeer =>
      'Both phones need the updated version of AeroChess to play together.';

  @override
  String get recoveryPaused =>
      'Could not reconnect. Try again or return to the menu.';

  @override
  String get drawOfferFailed => 'Draw offer not confirmed. You can try again.';

  @override
  String get resign => 'Resign';

  @override
  String get resignConfirm => 'Resign this game?';

  @override
  String get reasonResigned => 'You resigned.';

  @override
  String get waitingResult => 'Waiting for the host to confirm the result.';

  @override
  String get errorPermissionCheckFailed => 'Failed to verify permissions.';

  @override
  String get errorAdvertisingFailed => 'Failed to start advertising the game.';

  @override
  String get errorDiscoveryFailed =>
      'Failed to start searching for nearby players.';

  @override
  String get errorConnectionRequestNotStarted =>
      'The connection request could not be initiated.';

  @override
  String get errorConnectionRequestFailed => 'The connection request failed.';

  @override
  String get errorAcceptConnectionFailed =>
      'Failed to accept the connection request.';

  @override
  String get errorConnectionRejectedOrDropped =>
      'The connection was rejected or dropped by the other device.';

  @override
  String get opponentFallbackName => 'Opponent';

  @override
  String get playerFallbackName => 'Player';

  @override
  String get meFallbackName => 'Me';

  @override
  String get connectionRequestTitle => 'Connection request';

  @override
  String connectionRequestMessage(String endpointName) {
    return '$endpointName would like to play with you.';
  }

  @override
  String get reject => 'Reject';

  @override
  String get accept => 'Accept';

  @override
  String get decline => 'Decline';

  @override
  String get statusInitializing => 'Initializing...';

  @override
  String get statusWaitingForOpponent => 'Waiting for opponent';

  @override
  String get statusSearchingDevices => 'Searching for devices';

  @override
  String get statusConnecting => 'Connecting...';

  @override
  String get statusConnected => 'Connected!';

  @override
  String get statusDisconnected => 'Connection lost';

  @override
  String get statusError => 'An error occurred';

  @override
  String get statusReconnecting => 'Reconnecting...';

  @override
  String get appBarHosting => 'Hosting';

  @override
  String get appBarSearching => 'Searching';

  @override
  String get callSignLabel => 'Call sign:  ';

  @override
  String get shareYourNameHint => 'Share your name with your opponent!';

  @override
  String get retry => 'Retry';

  @override
  String get noNearbyDevices => 'No nearby devices';

  @override
  String get ensureOpponentOpenedApp =>
      'Make sure your opponent has also opened the app!';

  @override
  String get connectButton => 'Connect';

  @override
  String get snackbarUsernameSaved => 'Username saved!';

  @override
  String get snackbarHistoryCleared => 'History cleared!';

  @override
  String get appBarSettings => 'Settings';

  @override
  String get usernameTitle => 'Username';

  @override
  String get labelName => 'Name';

  @override
  String get hintOpponentFindsYou => 'Your opponent will find you by this name';

  @override
  String get save => 'Save';

  @override
  String get matchHistoryTitle => 'Match history';

  @override
  String get clearHistoryWarning =>
      'All previous match history will be permanently deleted.';

  @override
  String get clearHistory => 'Clear history';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutVersion => 'AeroChess v1.1.2 - P2P Offline Chess';

  @override
  String get aboutBluetoothP2P => 'Bluetooth P2P connection';

  @override
  String get aboutNoInternetNeeded => 'No internet required';

  @override
  String get aboutPieces => 'Pieces by therealqtpi (Lichess)';

  @override
  String get aboutLicenses => 'Licenses';

  @override
  String get emptyHistoryMessage => 'You haven\'t played any matches yet.';

  @override
  String get snackbarStaleResume =>
      'The previous game had already ended, so a new game is starting.';

  @override
  String get snackbarReconnectSuccess => 'Reconnected successfully!';

  @override
  String get reasonConnectionNotRestored =>
      'The connection could not be restored.';

  @override
  String get reasonYourTimeExpired => 'Your time has expired.';

  @override
  String get reasonOpponentTimeExpired => 'The opponent\'s time has expired.';

  @override
  String get reasonCheckmate => 'Checkmate!';

  @override
  String get reasonStalemate => 'Draw - stalemate.';

  @override
  String get reasonInsufficientMaterial =>
      'Draw - insufficient material for checkmate.';

  @override
  String get reasonThreefoldRepetition => 'Draw - threefold repetition.';

  @override
  String get reasonFiftyMoveRule => 'Draw - fifty-move rule.';

  @override
  String reasonOpponentResigned(String opponentName) {
    return '$opponentName resigned.';
  }

  @override
  String get reasonTimeExpired => 'Time has expired.';

  @override
  String get reasonDrawByAgreement => 'Draw - by agreement.';

  @override
  String get snackbarDrawDeclined => 'The opponent declined the draw.';

  @override
  String get resultTitleWin => 'You won!';

  @override
  String get resultTitleLoss => 'You lost';

  @override
  String get resultTitleAbandoned => 'Game interrupted';

  @override
  String get resultTitleDraw => 'Draw';

  @override
  String get drawOfferTitle => 'Draw offer';

  @override
  String drawOfferMessage(String opponentName) {
    return '$opponentName offered a draw.';
  }

  @override
  String get snackbarDrawOfferSent => 'Draw offer sent.';

  @override
  String get drawButtonLabel => 'Draw';

  @override
  String get reconnectOverlayTitle => 'Connection lost';

  @override
  String get reconnectOverlaySubtitle => 'Attempting to reconnect...';

  @override
  String reconnectCountdownSeconds(int countdown) {
    return '$countdown sec';
  }

  @override
  String get reasonExitedReconnect => 'You exited the reconnection.';

  @override
  String get exit => 'Exit';

  @override
  String get yourTurn => 'Your turn';

  @override
  String get opponentTurn => 'Opponent\'s turn';

  @override
  String get backToMenu => 'Back to menu';

  @override
  String welcomeGreeting(String username) {
    return 'Hi, $username';
  }

  @override
  String get tooltipMatchHistory => 'Match history';

  @override
  String get tooltipSettings => 'Settings';

  @override
  String get createGameTitle => 'Host a game';

  @override
  String get createGameSubtitle =>
      'You play white. Your friend joins from their phone.';

  @override
  String get joinGameTitle => 'Join a game';

  @override
  String get joinGameSubtitle => 'You play black. Pick a host from the list.';

  @override
  String get interruptedMatchTitle => 'Interrupted match';

  @override
  String interruptedMatchOpponent(String opponentName) {
    return 'Opponent: $opponentName';
  }

  @override
  String get resume => 'Resume';

  @override
  String get discardSavedMatch => 'Discard saved match';

  @override
  String get onboardingSubtitle =>
      'Play chess with your friends over Bluetooth, without internet or an account.';

  @override
  String get labelUsername => 'Username';

  @override
  String get getStarted => 'Get started';

  @override
  String get promotionTitle => 'Promotion';

  @override
  String get permPrimerTitle => 'Play with someone nearby';

  @override
  String get permPrimerBody =>
      'Your phones talk to each other directly over Bluetooth and Wi-Fi. Your iPhone will ask you about this in a moment.';

  @override
  String get permNearbyTitle => 'Bluetooth';

  @override
  String get permNearbyBody =>
      'Lets AeroChess see your friend\'s phone and connect to it.';

  @override
  String get permNetworkTitle => 'Local network';

  @override
  String get permNetworkBody =>
      'Helps you find each other faster when you\'re on the same Wi-Fi.';

  @override
  String get permPrivacyTitle => 'Nothing leaves your phones';

  @override
  String get permPrivacyBody =>
      'Moves go straight to the other phone. You don\'t need an account or an internet connection.';

  @override
  String get permContinue => 'Continue';

  @override
  String get permNotNow => 'Not now';

  @override
  String get permNeededTitle => 'AeroChess can\'t see nearby phones';

  @override
  String get permNeededBody =>
      'Without this permission it can\'t find your opponent. You can allow it now.';

  @override
  String get permBlockedTitle => 'Permission is turned off';

  @override
  String get permBlockedBody =>
      'In Settings, allow Bluetooth and Local Network for AeroChess, then come back here.';

  @override
  String get permAllow => 'Allow';

  @override
  String get permOpenSettings => 'Open Settings';

  @override
  String get bluetoothOffTitle => 'Bluetooth is off';

  @override
  String get bluetoothOffBody =>
      'Turn it on and AeroChess will start looking for your opponent.';

  @override
  String get bluetoothTurnOn => 'Turn on Bluetooth';

  @override
  String get recentGamesTitle => 'Recent games';

  @override
  String get seeAllGames => 'See all';

  @override
  String get resultLetterWin => 'W';

  @override
  String get resultLetterLoss => 'L';

  @override
  String get resultLetterDraw => 'D';

  @override
  String resultWonAgainst(String opponent) {
    return 'Won against $opponent';
  }

  @override
  String resultLostAgainst(String opponent) {
    return 'Lost to $opponent';
  }

  @override
  String resultDrawWith(String opponent) {
    return 'Draw with $opponent';
  }

  @override
  String resultAbandonedWith(String opponent) {
    return 'Unfinished with $opponent';
  }
}
