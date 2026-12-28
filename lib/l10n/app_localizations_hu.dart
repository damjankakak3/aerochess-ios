// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hungarian (`hu`).
class AppLocalizationsHu extends AppLocalizations {
  AppLocalizationsHu([String locale = 'hu']) : super(locale);

  @override
  String get retryingResultSave =>
      'Nem sikerült menteni az eredményt. Újrapróbálás…';

  @override
  String get pendingResult => 'Az eredmény átadásra vár';

  @override
  String get dismissResultReminder => 'Emlékeztető elrejtése';

  @override
  String get syncingMatch => 'Játszma egyeztetése';

  @override
  String get waitingForPosition => 'A két tábla egyeztetéséig az óra áll.';

  @override
  String get incompatiblePeer =>
      'A közös játékhoz mindkét telefonon frissítsétek az AeroChesst.';

  @override
  String get recoveryPaused =>
      'Nem sikerült kapcsolódni. Próbáld újra, vagy térj vissza a menübe.';

  @override
  String get drawOfferFailed =>
      'Az ajánlatot a másik telefon nem igazolta vissza. Újrapróbálhatod.';

  @override
  String get resign => 'Feladás';

  @override
  String get resignConfirm => 'Feladod a játszmát?';

  @override
  String get reasonResigned => 'Feladtad a játszmát.';

  @override
  String get waitingResult =>
      'Várakozás az eredmény megerősítésére a másik telefonról.';

  @override
  String get errorPermissionCheckFailed =>
      'Nem sikerült ellenőrizni a jogosultságokat.';

  @override
  String get errorAdvertisingFailed =>
      'Nem sikerült elindítani a játék hirdetését.';

  @override
  String get errorDiscoveryFailed =>
      'Nem sikerült elindítani a közeli játékosok keresését.';

  @override
  String get errorConnectionRequestNotStarted =>
      'A kapcsolódási kérelem nem indítható el.';

  @override
  String get errorConnectionRequestFailed =>
      'A kapcsolódási kérelem sikertelen.';

  @override
  String get errorAcceptConnectionFailed =>
      'A kapcsolódási kérelem elfogadása sikertelen.';

  @override
  String get errorConnectionRejectedOrDropped =>
      'A kapcsolatot a másik eszköz elutasította vagy megszakította.';

  @override
  String get opponentFallbackName => 'Ellenfél';

  @override
  String get playerFallbackName => 'Játékos';

  @override
  String get meFallbackName => 'Én';

  @override
  String get connectionRequestTitle => 'Csatlakozási kérelem';

  @override
  String connectionRequestMessage(String endpointName) {
    return '$endpointName szeretne játszani veled.';
  }

  @override
  String get reject => 'Elutasítás';

  @override
  String get accept => 'Elfogadás';

  @override
  String get decline => 'Elutasít';

  @override
  String get statusInitializing => 'Inicializálás...';

  @override
  String get statusWaitingForOpponent => 'Várakozás ellenfélre';

  @override
  String get statusSearchingDevices => 'Eszközök keresése';

  @override
  String get statusConnecting => 'Csatlakozás...';

  @override
  String get statusConnected => 'Csatlakozva!';

  @override
  String get statusDisconnected => 'Megszakadt a kapcsolat';

  @override
  String get statusError => 'Hiba történt';

  @override
  String get statusReconnecting => 'Újracsatlakozás...';

  @override
  String get appBarHosting => 'Hostolás';

  @override
  String get appBarSearching => 'Keresés';

  @override
  String get callSignLabel => 'Hívójel:  ';

  @override
  String get shareYourNameHint => 'Oszd meg a neved az ellenféllel!';

  @override
  String get retry => 'Újrapróbálás';

  @override
  String get noNearbyDevices => 'Nincs közeli eszköz';

  @override
  String get ensureOpponentOpenedApp =>
      'Győződj meg róla, hogy az ellenfél is megnyitotta az appot!';

  @override
  String get connectButton => 'Csatlakozás';

  @override
  String get snackbarUsernameSaved => 'Felhasználónév mentve!';

  @override
  String get snackbarHistoryCleared => 'Előzmények törölve!';

  @override
  String get appBarSettings => 'Beállítások';

  @override
  String get usernameTitle => 'Felhasználónév';

  @override
  String get labelName => 'Név';

  @override
  String get hintOpponentFindsYou => 'Ezen talál rád az ellenfél';

  @override
  String get save => 'Mentés';

  @override
  String get matchHistoryTitle => 'Meccstörténet';

  @override
  String get clearHistoryWarning =>
      'Az összes korábbi meccs előzménye véglegesen törlődik.';

  @override
  String get clearHistory => 'Előzmények törlése';

  @override
  String get cancel => 'Mégse';

  @override
  String get delete => 'Törlés';

  @override
  String get aboutTitle => 'Az alkalmazásról';

  @override
  String get aboutVersion => 'AeroChess v1.1.3 - P2P Offline Sakk';

  @override
  String get aboutBluetoothP2P => 'Bluetooth P2P kapcsolat';

  @override
  String get aboutNoInternetNeeded => 'Nincs szükség internetre';

  @override
  String get aboutPieces => 'Bábuk: therealqtpi (Lichess)';

  @override
  String get aboutLicenses => 'Licencek';

  @override
  String get emptyHistoryMessage => 'Még nem játszottál egy meccset sem.';

  @override
  String get snackbarStaleResume =>
      'Az előző parti már véget ért, ezért új játszma indul.';

  @override
  String get snackbarReconnectSuccess => 'Sikeres újracsatlakozás!';

  @override
  String get reasonConnectionNotRestored => 'A kapcsolat nem állt helyre.';

  @override
  String get reasonYourTimeExpired => 'Lejárt az időd.';

  @override
  String get reasonOpponentTimeExpired => 'Az ellenfél ideje lejárt.';

  @override
  String get reasonCheckmate => 'Sakk-matt!';

  @override
  String get reasonStalemate => 'Döntetlen - patt.';

  @override
  String get reasonInsufficientMaterial =>
      'Döntetlen - nincs elég anyag a matthoz.';

  @override
  String get reasonThreefoldRepetition => 'Döntetlen - háromszori ismétlés.';

  @override
  String get reasonFiftyMoveRule => 'Döntetlen - 50 lépéses szabály.';

  @override
  String reasonOpponentResigned(String opponentName) {
    return '$opponentName feladta.';
  }

  @override
  String get reasonTimeExpired => 'Lejárt az idő.';

  @override
  String get reasonDrawByAgreement => 'Döntetlen - megegyezés.';

  @override
  String get snackbarDrawDeclined => 'Az ellenfél elutasította a döntetlent.';

  @override
  String get resultTitleWin => 'Nyertél!';

  @override
  String get resultTitleLoss => 'Vesztettél';

  @override
  String get resultTitleAbandoned => 'Megszakadt a játék';

  @override
  String get resultTitleDraw => 'Döntetlen';

  @override
  String get drawOfferTitle => 'Döntetlen ajánlat';

  @override
  String drawOfferMessage(String opponentName) {
    return '$opponentName döntetlent ajánlott.';
  }

  @override
  String get snackbarDrawOfferSent => 'Döntetlen ajánlat elküldve.';

  @override
  String get drawButtonLabel => 'Döntetlen';

  @override
  String get reconnectOverlayTitle => 'Megszakadt a kapcsolat';

  @override
  String get reconnectOverlaySubtitle => 'Újracsatlakozás kísérlete...';

  @override
  String reconnectCountdownSeconds(int countdown) {
    return '$countdown mp';
  }

  @override
  String get reasonExitedReconnect => 'Kiléptél az újracsatlakozásból.';

  @override
  String get exit => 'Kilépés';

  @override
  String get yourTurn => 'Te jössz';

  @override
  String get opponentTurn => 'Ellenfél jön';

  @override
  String get backToMenu => 'Vissza a menübe';

  @override
  String welcomeGreeting(String username) {
    return 'Szia, $username';
  }

  @override
  String get tooltipMatchHistory => 'Meccstörténet';

  @override
  String get tooltipSettings => 'Beállítások';

  @override
  String get createGameTitle => 'Játék indítása';

  @override
  String get createGameSubtitle =>
      'Te vagy a világos. A barátod a saját telefonjáról csatlakozik.';

  @override
  String get joinGameTitle => 'Csatlakozás';

  @override
  String get joinGameSubtitle =>
      'Te vagy a sötét. Válassz egy játékot a listából.';

  @override
  String get interruptedMatchTitle => 'Megszakadt meccs';

  @override
  String interruptedMatchOpponent(String opponentName) {
    return 'Ellenfél: $opponentName';
  }

  @override
  String get resume => 'Folytatás';

  @override
  String get discardSavedMatch => 'Mentett meccs elvetése';

  @override
  String get onboardingSubtitle =>
      'Játssz sakkot barátaiddal Bluetooth-on keresztül, internet és fiók nélkül.';

  @override
  String get labelUsername => 'Felhasználónév';

  @override
  String get getStarted => 'Kezdés';

  @override
  String get promotionTitle => 'Előléptetés';

  @override
  String get permPrimerTitle => 'Játék valakivel a közelben';

  @override
  String get permPrimerBody =>
      'A két telefon közvetlenül, Bluetooth-on és Wi-Fi-n beszél egymással. Az iPhone mindjárt rákérdez erre.';

  @override
  String get permNearbyTitle => 'Bluetooth';

  @override
  String get permNearbyBody =>
      'Ezzel látja az AeroChess a barátod telefonját, és így tud csatlakozni hozzá.';

  @override
  String get permNetworkTitle => 'Helyi hálózat';

  @override
  String get permNetworkBody =>
      'Ha ugyanazon a Wi-Fi-n vagytok, ezen gyorsabban megtaláljátok egymást.';

  @override
  String get permPrivacyTitle => 'Minden a két telefonon marad';

  @override
  String get permPrivacyBody =>
      'A lépések egyenesen a másik telefonra mennek. Nem kell hozzá fiók és internet sem.';

  @override
  String get permContinue => 'Tovább';

  @override
  String get permNotNow => 'Most nem';

  @override
  String get permNeededTitle => 'Az AeroChess nem látja a közeli telefonokat';

  @override
  String get permNeededBody =>
      'Engedély nélkül nem találja meg az ellenfeledet. Most megadhatod.';

  @override
  String get permBlockedTitle => 'Az engedély ki van kapcsolva';

  @override
  String get permBlockedBody =>
      'A Beállításokban engedélyezd az AeroChessnek a Bluetooth-t és a Helyi hálózatot, aztán gyere vissza ide.';

  @override
  String get permAllow => 'Engedélyezés';

  @override
  String get permOpenSettings => 'Beállítások megnyitása';

  @override
  String get bluetoothOffTitle => 'Ki van kapcsolva a Bluetooth';

  @override
  String get bluetoothOffBody =>
      'Kapcsold be, és az AeroChess elkezdi keresni az ellenfeledet.';

  @override
  String get bluetoothTurnOn => 'Bluetooth bekapcsolása';

  @override
  String get recentGamesTitle => 'Legutóbbi játékok';

  @override
  String get seeAllGames => 'Összes';

  @override
  String get resultLetterWin => 'GY';

  @override
  String get resultLetterLoss => 'V';

  @override
  String get resultLetterDraw => 'D';

  @override
  String resultWonAgainst(String opponent) {
    return 'Győzelem $opponent ellen';
  }

  @override
  String resultLostAgainst(String opponent) {
    return 'Vereség $opponent ellen';
  }

  @override
  String resultDrawWith(String opponent) {
    return 'Döntetlen $opponent ellen';
  }

  @override
  String resultAbandonedWith(String opponent) {
    return 'Félbemaradt $opponent ellen';
  }
}
