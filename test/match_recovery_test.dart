import 'dart:convert';

import 'package:aerochess/l10n/app_localizations.dart';
import 'package:aerochess/screens/connection_screen.dart';
import 'package:aerochess/screens/game_screen.dart';
import 'package:aerochess/screens/lobby_screen.dart';
import 'package:aerochess/services/db_service.dart';
import 'package:aerochess/services/p2p_service.dart';
import 'package:aerochess/widgets/chess_board_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:nearby_connections/nearby_connections.dart';

// The real game, storage and transport wrapper, with the Android boundary
// replaced. Each message refers to the HELLO from this particular connection.
class _Peer {
  final service = P2PService();
  final outgoing = <Map<String, dynamic>>[];
  final calls = <String>[];
  String peerLink = 'first-link';
  bool advertise = true;
  bool failSend = false;

  Map<String, dynamic> last(String type) =>
      outgoing.lastWhere((p) => p['type'] == type);
  String get localLink => last('HELLO')['linkId'];
  String? get gameId => last('HELLO')['gameId'];

  void install() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('nearby_connections/events'), (_) async => null);
    messenger.setMockMethodCallHandler(const MethodChannel('aerochess/device'),
        (c) async => c.method == 'bluetoothAccess' ? 'granted' : 'on');
    messenger.setMockMethodCallHandler(
        const MethodChannel('nearby_connections'), (c) async {
      calls.add(c.method);
      if (c.method == 'startAdvertising') return advertise;
      if (c.method == 'sendPayload') {
        if (failSend) throw PlatformException(code: 'Failure');
        outgoing.add(jsonDecode(utf8.decode(c.arguments['bytes'] as Uint8List))
            as Map<String, dynamic>);
      }
      return true;
    });
  }

  void hello(String? id, {bool resume = true, bool reply = true}) {
    service.onPayloadReceived!({
      'type': 'HELLO',
      'gameId': id,
      'linkId': peerLink,
      if (reply) 'replyTo': localLink,
      'resume': resume
    });
  }

  void send(String type, [Map<String, dynamic> fields = const {}]) {
    service.onPayloadReceived!({
      'type': type,
      'gameId': gameId,
      'linkId': peerLink,
      'replyTo': localLink,
      ...fields
    });
  }

  void state(List<String> moves, {int white = 900, int black = 900}) {
    send('SYNC_STATE',
        {'history': moves, 'whiteTime': white, 'blackTime': black});
  }

  Future<void> connectRadio() async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final fields in [
      {'method': 'ad.onConnectionInitiated', 'endpointName': 'Peer'},
      {'method': 'ad.onConnectionResult', 'statusCode': Status.CONNECTED.index},
    ]) {
      await messenger.handlePlatformMessage(
          'nearby_connections/events',
          const StandardMethodCodec()
              .encodeSuccessEnvelope({'endpointId': 'radio-link', ...fields}),
          (_) {});
    }
  }
}

Widget _app(Widget home) => MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home);

Future<void> _save({bool host = true}) => DBService.saveActiveGame({
      'version': 3,
      'gameId': 'saved',
      'isHost': host,
      'opponentName': 'Peer',
      'history': ['e4'],
      'myTime': 840,
      'opponentTime': 810,
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Peer peer;
  setUpAll(() async {
    for (final box in ['userBox', 'gameStateBox', 'historyBox']) {
      await Hive.openBox(box, bytes: Uint8List(0));
    }
  });
  tearDownAll(Hive.close);
  setUp(() async {
    await DBService.clearHistory();
    await DBService.clearActiveGame();
    peer = _Peer()..install();
  });

  Future<void> open(WidgetTester t,
      {bool host = true, bool resume = true}) async {
    peer.service.connectedEndpointId = 'initial-link';
    await t.pumpWidget(
        _app(GameScreen(isHost: host, isResume: resume, opponentName: 'Peer')));
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  }

  testWidgets(
      'failed start and timeout preserve the match; retry waits for the correct board',
      (t) async {
    await _save();
    await open(t);
    peer.hello('saved');
    peer.state(['e4']);
    await t.pump();
    peer.advertise = false;
    peer.service.onDisconnected!('initial-link');
    await t.pump();
    expect(find.text('Retry'), findsOneWidget);
    expect(DBService.getActiveGame()?['history'], ['e4']);
    expect(DBService.getHistory(), isEmpty);

    peer.advertise = true;
    await t.tap(find.text('Retry'));
    await t.pump();
    await t.pump(const Duration(seconds: 30));
    expect(find.text('Retry'), findsOneWidget);
    expect(DBService.getActiveGame()?['opponentTime'], 810);
    expect(DBService.getHistory(), isEmpty);

    await t.tap(find.text('Retry'));
    await t.pump();
    peer.peerLink = 'next-link';
    await peer.connectRadio();
    await t.pump();
    expect(find.text('Checking the match'), findsOneWidget);
    peer.hello('saved');
    peer.send('SYNC_STATE',
        {'gameId': 'other', 'history': [], 'whiteTime': 1, 'blackTime': 1});
    await t.pump(const Duration(seconds: 2));
    expect(find.text('13:30'), findsOneWidget);
    expect(find.text('Checking the match'), findsOneWidget);
    peer.state(['e4', 'e5'], white: 845, black: 815);
    await t.pump();
    expect(find.text('Checking the match'), findsNothing);
    expect(DBService.getActiveGame()?['history'], ['e4', 'e5']);
    expect(DBService.getActiveGame()?['opponentTime'], 810);
    expect(DBService.getActiveGame()?['myTime'], 840);
    await close(t);
  });

  testWidgets(
      'old guest HELLO never erases a fresh host move; one-way traffic does not count as a pong',
      (t) async {
    await open(t, resume: false);
    final id = peer.gameId!;
    peer.hello(id, resume: false);
    peer.state([]);
    await t.pump();
    t
        .widget<ChessBoardWidget>(find.byType(ChessBoardWidget))
        .onUserMove('e2', 'e4', null);
    peer.hello('previous-game');
    expect(DBService.getActiveGame()?['history'], ['e4']);
    await t.pump(const Duration(seconds: 5));
    peer.send('PING', {'seq': 12});
    expect(peer.last('PONG')['seq'], 12);
    await t.pump(const Duration(seconds: 5));
    expect(peer.calls, contains('startAdvertising'));
    expect(DBService.getActiveGame()?['gameId'], id);
    await close(t);
  });

  testWidgets(
      'guest replaces an old save only once the new host position is agreed',
      (t) async {
    await _save(host: false);
    await open(t, host: false);
    peer.hello('fresh', resume: false, reply: false);
    expect(peer.gameId, 'saved');
    peer.hello('fresh', resume: false);
    expect(DBService.getActiveGame()?['gameId'], 'saved');
    peer.state(['d4'], white: 887, black: 890);
    await t.pump();
    expect(DBService.getActiveGame()?['gameId'], 'fresh');
    expect(DBService.getActiveGame()?['history'], ['d4']);
    expect(DBService.getActiveGame()?['myTime'], 890);
    await close(t);
  });

  testWidgets(
      'lobby preserves a cancelled search, resign is confirmed and the menu refreshes after ACK',
      (t) async {
    await _save();
    await t.pumpWidget(_app(const LobbyScreen()));
    await t.tap(find.text('Join a game'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Resume'), findsOneWidget);
    await t.tap(find.text('Resume'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    peer.service.connectedEndpointId = 'radio-link';
    peer.service.onConnectionAccepted!('radio-link', 'Peer');
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    peer.hello('saved');
    peer.state(['e4']);
    await t.pump();

    peer.failSend = true;
    await t.tap(find.text('Draw'));
    await t.pump();
    expect(find.text('Draw offer sent.'), findsNothing);
    expect(find.text('Draw offer not confirmed. You can try again.'),
        findsWidgets);
    ScaffoldMessenger.of(t.element(find.byType(GameScreen)))
        .removeCurrentSnackBar();
    await t.pump();
    peer.failSend = false;
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Resign this game?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(DBService.getHistory(), isEmpty);
    await t.tap(find.byTooltip('Resign'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Resign'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(peer.last('RESULT')['outcome']['result'], 'Loss');
    expect(DBService.getActiveGame()?['pendingResult'], true);
    peer.send('GAME_OVER_ACK');
    await t.pump();
    await t.tap(find.text('Back to menu'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    expect(find.text('Resume'), findsNothing);
    expect(find.text('Recent games'), findsOneWidget);
    expect(DBService.getActiveGame(), isNull);
    await close(t);
  });

  testWidgets(
      'unacknowledged host result is replayed after restart and retired only for this match',
      (t) async {
    await _save();
    await open(t);
    peer.hello('saved');
    peer.state(['e4']);
    peer.send('DRAW_ACCEPT');
    await t.pump();
    expect(peer.last('RESULT')['outcome']['result'], 'Draw');
    await close(t);
    expect(DBService.getActiveGame()?['pendingResult'], true);
    await open(t);
    peer.outgoing.removeWhere((packet) => packet['type'] == 'RESULT');
    peer.peerLink = 'after-restart';
    peer.hello('saved');
    expect(peer.last('RESULT')['history'], ['e4']);
    peer.send('GAME_OVER_ACK', {'gameId': 'earlier'});
    expect(DBService.getActiveGame()?['pendingResult'], true);
    peer.send('GAME_OVER_ACK');
    await t.pump();
    expect(DBService.getActiveGame(), isNull);
    expect(DBService.getHistory(), hasLength(1));
    await close(t);
  });

  testWidgets(
      'guest archives a final position once and can receipt it on another pairing',
      (t) async {
    await _save(host: false);
    await open(t, host: false);
    peer.hello('saved');
    final result = {
      'outcome': {'result': 'Loss', 'reason': 'resigned'},
      'history': ['e4', 'e5'],
      'whiteTime': 700,
      'blackTime': 800
    };
    peer.send('RESULT', result);
    await t.pump();
    expect(peer.last('GAME_OVER_ACK')['gameId'], 'saved');
    expect(DBService.getHistory().single['result'], 'Win');
    expect(DBService.getActiveGame(), isNull);
    await close(t);
    await open(t, host: false, resume: false);
    peer.peerLink = 'returning-host';
    peer.hello('saved', reply: false);
    peer.send('RESULT', result);
    await t.pump();
    expect(peer.last('GAME_OVER_ACK')['replyTo'], 'returning-host');
    expect(DBService.getHistory(), hasLength(1));
    await close(t);
  });

  testWidgets('a guest decision survives restart until the host commits it',
      (t) async {
    await _save(host: false);
    await open(t, host: false);
    peer.hello('saved');
    peer.state(['e4']);
    await t.pump();
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(milliseconds: 350));
    await t.tap(find.text('Resign'));
    await t.pump();
    expect(DBService.getActiveGame()?['decision'], 'RESIGN');
    expect(DBService.getHistory(), isEmpty);
    await close(t);
    await open(t, host: false);
    peer.outgoing.removeWhere((packet) => packet['type'] == 'RESIGN');
    peer.hello('saved');
    peer.state(['e4']);
    expect(peer.last('RESIGN')['gameId'], 'saved');
    peer.send('RESULT', {
      'outcome': {'result': 'Win', 'reason': 'opponentResigned'},
      'history': ['e4'],
      'whiteTime': 810,
      'blackTime': 840
    });
    await t.pump();
    expect(DBService.getActiveGame(), isNull);
    expect(DBService.getHistory().single['reasonCode'], 'resigned');
    await close(t);
  });

  testWidgets(
      'draw offer success requires its matching receipt and a legacy peer cannot unlock a saved board',
      (t) async {
    await open(t, resume: false);
    peer.hello(peer.gameId, resume: false);
    peer.state([]);
    await t.pump();
    await t.tap(find.text('Draw'));
    await t.pump();
    final id = peer.last('DRAW_OFFER')['id'];
    peer.send('DRAW_OFFER_ACK', {'id': 'older-offer'});
    await t.pump();
    expect(find.text('Draw offer sent.'), findsNothing);
    peer.send('DRAW_OFFER_ACK', {'id': id});
    await t.pump();
    expect(find.text('Draw offer sent.'), findsWidgets);
    await close(t);
    await _save();
    await open(t);
    peer.service.onPayloadReceived!(
        {'type': 'HELLO', 'resume': true, 'gameId': 'saved'});
    await t.pump();
    expect(find.textContaining('updated version'), findsOneWidget);
    expect(DBService.getActiveGame()?['history'], ['e4']);
    expect(DBService.getHistory(), isEmpty);
    await close(t);
  });

  Future<void> background(WidgetTester t) async {
    for (final state in ['paused', 'resumed']) {
      await t.binding.defaultBinaryMessenger.handlePlatformMessage(
          'flutter/lifecycle',
          const StringCodec().encodeMessage('AppLifecycleState.$state'),
          (_) {});
    }
    await t.pump();
  }

  testWidgets('a guest without a save takes over the match the host resumes',
      (t) async {
    await open(t, host: false, resume: false);
    peer.hello('saved');
    peer.state(['e4'], white: 840, black: 810);
    await t.pump();
    expect(find.text('Retry'), findsNothing);
    expect(DBService.getActiveGame()?['history'], ['e4']);
    expect(DBService.getActiveGame()?['myTime'], 810);
    await close(t);
  });

  testWidgets('a resuming host does not scare off a guest without a save',
      (t) async {
    await _save();
    await open(t);
    expect(peer.last('HELLO')['resume'], true);
    peer.hello(null, resume: false);
    expect(peer.last('HELLO')['resume'], false);
    peer.hello('saved', resume: false);
    peer.state([]);
    expect(peer.last('SYNC_STATE')['history'], ['e4']);
    await close(t);
  });

  testWidgets('a late reconnect gets its own time for the handshake',
      (t) async {
    await _save();
    await open(t);
    peer.hello('saved');
    peer.state(['e4']);
    await t.pump();
    peer.service.onDisconnected!('initial-link');
    await t.pump(const Duration(seconds: 27));
    await peer.connectRadio();
    await t.pump();
    await t.pump(const Duration(seconds: 6));
    expect(find.text('Checking the match'), findsOneWidget);
    await close(t);
  });

  testWidgets('a bare king does not win on time', (t) async {
    const fen = '4k3/4p3/8/8/8/8/8/4K3 b - - 0 1';
    await DBService.saveActiveGame({
      'version': 3,
      'gameId': 'saved',
      'isHost': true,
      'opponentName': 'Peer',
      'baseFen': fen,
      'history': [],
      'myTime': 60,
      'opponentTime': 1,
    });
    await open(t);
    peer.hello('saved');
    peer.send('SYNC_STATE',
        {'baseFen': fen, 'history': [], 'whiteTime': 60, 'blackTime': 1});
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(peer.last('RESULT')['outcome'],
        {'result': 'Draw', 'reason': 'insufficientMaterial'});
    await close(t);
  });

  testWidgets('an open draw offer cannot be sent twice', (t) async {
    await open(t, resume: false);
    peer.hello(peer.gameId, resume: false);
    peer.state([]);
    await t.pump();
    int offers() =>
        peer.outgoing.where((p) => p['type'] == 'DRAW_OFFER').length;
    Future<void> hideSnackBar() async {
      ScaffoldMessenger.of(t.element(find.byType(GameScreen)))
          .removeCurrentSnackBar();
      await t.pump();
    }

    await t.tap(find.text('Draw'));
    await t.pump();
    peer.send('DRAW_OFFER_ACK', {'id': peer.last('DRAW_OFFER')['id']});
    await t.pump();
    await hideSnackBar();
    await t.tap(find.text('Draw'));
    await t.pump();
    expect(offers(), 1);
    peer.send('DRAW_DECLINE');
    await t.pump();
    await hideSnackBar();
    await t.tap(find.text('Draw'));
    await t.pump();
    expect(offers(), 2);
    await close(t);
  });

  testWidgets('hosting and searching start over after the background',
      (t) async {
    int starts() => peer.calls.where((c) => c == 'startAdvertising').length;
    await t.pumpWidget(_app(const ConnectionScreen(isHost: true)));
    await t.pump(const Duration(milliseconds: 350));
    await t.pump();
    expect(starts(), 1);
    await background(t);
    await t.pump();
    expect(starts(), 2);
    await close(t);

    await _save();
    await open(t);
    peer.hello('saved');
    peer.state(['e4']);
    await t.pump();
    peer.service.onDisconnected!('initial-link');
    await t.pump();
    expect(starts(), 3);
    await background(t);
    await t.pump();
    expect(starts(), 4);
    expect(find.text('Retry'), findsNothing);
    await close(t);
  });

  testWidgets('a resumed match keeps the name the opponent knows', (t) async {
    final names = <Object?>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('nearby_connections'), (c) async {
      if (c.method == 'startAdvertising') {
        names.add(c.arguments['userNickName']);
      }
      return true;
    });
    await DBService.setUsername('New name');
    await _save();
    final game = {...DBService.getActiveGame()!, 'myName': 'Old name'};
    await t.pumpWidget(_app(ConnectionScreen(
        isHost: true,
        isResume: true,
        resumeGame: game,
        targetOpponent: 'Peer')));
    await t.pump(const Duration(milliseconds: 350));
    await t.pump();
    expect(names, ['Old name']);
    await close(t);
  });
}
