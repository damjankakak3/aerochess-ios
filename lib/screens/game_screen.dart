import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math';
import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../l10n/app_localizations.dart';
import '../models/match_reason.dart';
import '../services/db_service.dart';
import '../services/p2p_service.dart';
import '../theme.dart';
import '../ui/responsive.dart';
import '../ui/components.dart';
import '../ui/result_mark.dart';
import '../utils/material_score.dart';
import '../utils/opponent_match.dart';
import '../widgets/chess_board_widget.dart';

enum _LinkPhase { searching, syncing, playing, paused }

class GameScreen extends StatefulWidget {
  final bool isHost;
  final String opponentName;
  final bool opponentNameIsPlaceholder;
  final bool isResume;
  final Map<String, dynamic>? resumeGame;

  const GameScreen({
    super.key,
    required this.isHost,
    required this.opponentName,
    this.opponentNameIsPlaceholder = false,
    this.isResume = false,
    this.resumeGame,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  ch.Chess _game = ch.Chess();
  String? _baseFen;
  final P2PService _p2p = P2PService();
  final GlobalKey<ChessBoardWidgetState> _boardKey = GlobalKey();

  static const int _initialSeconds = 15 * 60;
  int myTimeLeft = _initialSeconds;
  int opponentTimeLeft = _initialSeconds;
  bool _gameEnded = false;
  Timer? _timer;

  _LinkPhase _phase = _LinkPhase.syncing;
  bool get _isReconnecting => _phase != _LinkPhase.playing;
  bool _leaving = false;
  bool _incompatible = false;
  bool _lockedMatch = false;
  bool _restoredSave = false;

  /// The name this match is known by on the other phone, even if the player
  /// has been renamed since.
  String? _savedName;
  String? get _radioName => _savedName ?? DBService.getUsername();

  bool _wasInBackground = false;
  int _searchNumber = 0;
  String _linkId = _newGameId();
  String? _peerLinkId;
  Timer? _reconnectTimer;
  int _reconnectCountdown = 30;

  Timer? _heartbeatTimer;
  static const int _heartbeatInterval = 5; // seconds
  int _pingSent = 0;
  int _pongReceived = 0;
  final Map<String, _PendingMove> _pendingMoves = <String, _PendingMove>{};
  bool _isDialogOpen = false;

  // Only the host decides a result. Anything the other side has not confirmed
  // is saved and sent again after a reconnect.
  String? _decision;
  Map<String, dynamic>? _outcome;
  bool _committing = false;
  bool _awaitingAck = false;
  bool _resultVisible = false;
  Timer? _resultTimer;
  Timer? _offerTimer;
  String? _offerId;
  bool _offerOpen = false; // The peer has our offer and has not answered yet.

  /// Never leave an offer or resignation confirmation open across a link loss.
  Route<dynamic>? _actionDialogRoute;

  /// Set by the host, and kept across restarts so an old save cannot be
  /// resumed into a different match.
  String? _gameId;

  ch.Color get _myColor => widget.isHost ? ch.Color.WHITE : ch.Color.BLACK;
  bool get _isMyTurn =>
      !_gameEnded &&
      !_committing &&
      _decision == null &&
      !_isReconnecting &&
      _game.turn == _myColor &&
      !_game.game_over;

  bool _matchesResumeOpponent(String name) =>
      matchesOpponent(widget.opponentName, name,
          isPlaceholder: widget.opponentNameIsPlaceholder);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _p2p.claimCallbacks(this);
    if (widget.isResume) _loadGameState();
    if (widget.isHost) _gameId ??= _newGameId();
    _p2p.onPayloadReceived = _handleIncomingData;
    _p2p.onDisconnected = (_) {
      if (_phase == _LinkPhase.syncing || _phase == _LinkPhase.playing) {
        _startReconnect();
      }
    };
    _p2p.onConnectionRequested = (endpointId, name) {
      if (_phase == _LinkPhase.searching && _matchesResumeOpponent(name)) {
        _p2p.acceptConnection(endpointId);
      } else {
        // Never leave a handshake pending: the other side would wait for
        // its whole timeout instead of trying again.
        _p2p.rejectConnection(endpointId);
      }
    };
    _startCountdown();
    _sendHello();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _saveGameState();
    }
    if (state == AppLifecycleState.paused) _wasInBackground = true;
    if (state != AppLifecycleState.resumed || !_wasInBackground) return;
    _wasInBackground = false;
    // iOS stops the radio of a suspended app, so that search is dead.
    if (_phase == _LinkPhase.searching) {
      _phase = _LinkPhase.paused;
      _startReconnect();
    }
  }

  void _loadGameState() {
    final data = widget.resumeGame ?? DBService.getActiveGame();
    if (data == null) return;
    _restore(data);
    _restoredSave = true;
    final id = _gameId;
    if (id != null) _restoreReceipt(DBService.finishedGame(id));
  }

  void _restore(Map data) {
    final gameId = data['gameId'];
    if (gameId is String) _gameId = gameId;
    _decision = data['decision'] as String?;
    _savedName = data['myName'] as String?;

    final history = data['history'];
    _baseFen = (history is List ? data['baseFen'] : data['fen']) as String?;
    _game = _replay(history ?? [], _baseFen) ?? ch.Chess();
    myTimeLeft =
        data['myTime'] is int ? data['myTime'] as int : _initialSeconds;
    opponentTimeLeft = data['opponentTime'] is int
        ? data['opponentTime'] as int
        : _initialSeconds;
  }

  static ch.Chess? _replay(dynamic history, dynamic baseFen) {
    if (history is! List) return null;
    final board = ch.Chess();
    if (baseFen != null && (baseFen is! String || !board.load(baseFen))) {
      return null;
    }
    for (final san in history) {
      if (san is! String || !board.move(san)) return null;
    }
    return board;
  }

  Map<String, dynamic> get _position => {
        if (_baseFen != null) 'baseFen': _baseFen,
        'history': _game.getHistory(),
        'whiteTime': _whiteTime,
        'blackTime': _blackTime,
      };

  Map<String, dynamic> _snapshot() => {
        'isHost': widget.isHost,
        'myName': _radioName,
        'opponentName': widget.opponentName,
        'opponentNameIsPlaceholder': widget.opponentNameIsPlaceholder,
        'version': 3,
        'gameId': _gameId,
        'fen': _game.fen,
        if (_baseFen != null) 'baseFen': _baseFen,
        'history': _game.getHistory(),
        'myTime': myTimeLeft,
        'opponentTime': opponentTimeLeft,
        if (_decision != null) 'decision': _decision,
      };

  Future<void> _saveGameState() async {
    // Keep an earlier save intact until a fresh pairing really succeeds.
    if (_gameEnded || _committing || (!_lockedMatch && !_restoredSave)) {
      return;
    }
    await DBService.saveActiveGame(_snapshot());
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _pingSent = 0;
    _pongReceived = 0;
    void ping() {
      if (_pingSent - _pongReceived >= 2) {
        _startReconnect();
        return;
      }
      _send({'type': 'PING', 'seq': ++_pingSent});
      if (_decision != null) _send({'type': _decision});
      _saveGameState();
    }

    ping();
    _heartbeatTimer = Timer.periodic(
        const Duration(seconds: _heartbeatInterval), (_) => ping());
  }

  Future<void> _startReconnect() async {
    if (!mounted ||
        _leaving ||
        _committing ||
        (_gameEnded && !_awaitingAck) ||
        _phase == _LinkPhase.searching) {
      return;
    }
    final attempt = ++_searchNumber;
    _closeActionDialog();
    _clearOffer();
    setState(() {
      _phase = _LinkPhase.searching;
      _peerLinkId = null;
      _incompatible = false;
    });
    _saveGameState();
    _timer?.cancel();
    _heartbeatTimer?.cancel();
    _resultTimer?.cancel();
    _startCountdown();

    // Endpoint IDs change every time, so look for the name instead.
    final username = _radioName ?? _l10n.playerFallbackName;
    final connected = await _p2p.reconnect(
      username: username,
      isHost: widget.isHost,
      targetName: widget.opponentName,
      targetIsPlaceholder: widget.opponentNameIsPlaceholder,
      timeout: const Duration(seconds: 30),
    );
    if (!mounted ||
        _leaving ||
        attempt != _searchNumber ||
        _phase != _LinkPhase.searching) {
      return;
    }
    if (connected) {
      setState(() {
        _phase = _LinkPhase.syncing;
        _linkId = _newGameId();
      });
      _startCountdown(); // The handshake gets its own time.
      _sendHello();
    } else {
      _pause();
    }
  }

  void _startCountdown() {
    _reconnectTimer?.cancel();
    _reconnectCountdown = 30;
    _reconnectTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_reconnectCountdown <= 1) {
        _pause();
        return;
      }
      setState(() => _reconnectCountdown--);
      if (_phase == _LinkPhase.syncing && _reconnectCountdown.isEven) {
        _sendHello();
      }
    });
  }

  void _ready() {
    if (_phase != _LinkPhase.syncing || _gameEnded) return;
    final recovered = _lockedMatch || widget.isResume;
    _lockedMatch = true;
    _reconnectTimer?.cancel();
    setState(() => _phase = _LinkPhase.playing);
    _startTimer();
    _startHeartbeat();

    if (recovered) {
      _notify(_l10n.snackbarReconnectSuccess);
    }
  }

  void _pause({bool incompatible = false}) {
    ++_searchNumber;
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    _timer?.cancel();
    _resultTimer?.cancel();
    _saveGameState();
    _p2p.stopAll(clearCallbacks: false);
    setState(() {
      _phase = _LinkPhase.paused;
      _incompatible = incompatible;
      _peerLinkId = null;
    });
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    _reconnectTimer?.cancel();
    _resultTimer?.cancel();
    try {
      await _saveGameState();
    } catch (error, stack) {
      developer.log('Could not save the match',
          error: error, stackTrace: stack);
    }
    if (!mounted) return;
    if (_p2p.ownsCallbacks(this)) await _p2p.stopAll();
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _startTimer() {
    _timer?.cancel();
    var lastTick = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      // A suspended app gets one tick for the whole absence. The peer notices
      // it and stops the match within 15 seconds.
      final now = DateTime.now();
      final elapsed = now.difference(lastTick).inSeconds.clamp(1, 15);
      lastTick = now;
      if (_gameEnded || _committing || _isReconnecting || _game.game_over) {
        return;
      }
      // Only the host's clock counts. The guest just shows it.
      if (!widget.isHost) return;
      setState(() {
        if (_game.turn == _myColor) {
          myTimeLeft = max(0, myTimeLeft - elapsed);
          if (myTimeLeft <= 0) _flagFall(mine: true);
        } else {
          // Not [elapsed]: their move may be waiting to be read.
          opponentTimeLeft = max(0, opponentTimeLeft - 1);
          if (opponentTimeLeft <= 0) _flagFall(mine: false);
        }
        _sendClock();
      });
    });
  }

  /// A bare king cannot win on time. Only the host (white) calls this.
  void _flagFall({required bool mine}) {
    final score = materialScore(_game);
    if ((mine ? score.black : score.white) == 0) {
      _endGame('Draw', MatchReason.insufficientMaterial);
    } else if (mine) {
      _endGame('Loss', MatchReason.yourTimeExpired);
    } else {
      _endGame('Win', MatchReason.opponentTimeExpired);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    _pendingMoves.clear();
    _resultTimer?.cancel();
    _offerTimer?.cancel();
    if (_p2p.ownsCallbacks(this)) _p2p.stopAll();
    super.dispose();
  }

  void _onUserMove(String from, String to, String? promotion) {
    if (!_isMyTurn) return;
    final moveMap = <String, dynamic>{'from': from, 'to': to};
    if (promotion != null) moveMap['promotion'] = promotion;

    // For the animation. After the move the captured piece is gone.
    final target = _game.get(to);
    final capturedSquare = target != null
        ? to
        : (_isEnPassant(from, to) ? '${to[0]}${from[1]}' : null);

    final ok = _game.move(moveMap);
    if (!ok) return;

    final san = _game.getHistory().last as String;
    _queueReliableMove(san);

    _saveGameState();

    setState(() {});
    _boardKey.currentState?.animateMove(
      from,
      to,
      capturedSquare: capturedSquare,
    );
    _checkGameOver();
  }

  bool _isEnPassant(String from, String to) {
    final piece = _game.get(from);
    if (piece == null || piece.type != ch.PieceType.PAWN) return false;
    // A pawn moving diagonally to an empty square.
    return from[0] != to[0] && _game.get(to) == null;
  }

  bool _applyRemoteMove(String san) {
    // SAN has no from square, and the animation needs one.
    final moves = _game.generate_moves();
    ch.Move? matched;
    for (final m in moves) {
      if (_game.move_to_san(m) == san) {
        matched = m;
        break;
      }
    }

    final isCapture = matched != null &&
        (matched.captured != null ||
            (matched.flags & ch.Chess.BITS_EP_CAPTURE) != 0);

    final ok = _game.move(san);
    if (!ok) return false;
    _offerOpen = false;

    _saveGameState();

    setState(() {});
    if (matched != null) {
      _boardKey.currentState?.animateMove(
        matched.fromAlgebraic,
        matched.toAlgebraic,
        capturedSquare: isCapture
            ? ((matched.flags & ch.Chess.BITS_EP_CAPTURE) != 0
                ? '${matched.toAlgebraic[0]}${matched.fromAlgebraic[1]}'
                : matched.toAlgebraic)
            : null,
      );
    }
    _checkGameOver();
    return true;
  }

  void _queueReliableMove(String san) {
    final ply = _game.getHistory().length;
    final id = '$ply-${DateTime.now().microsecondsSinceEpoch}';
    final message = <String, dynamic>{
      'type': 'MOVE',
      'id': id,
      'ply': ply,
      'move': san,
    };
    _pendingMoves[id] = _PendingMove(message);
    _sendPendingMove(id);
  }

  void _sendPendingMove(String id) {
    final pending = _pendingMoves[id];
    if (pending == null || _isReconnecting || _gameEnded || _committing) return;
    _send(pending.message);
    Future<void>.delayed(const Duration(seconds: 2), () {
      final current = _pendingMoves[id];
      if (!mounted || current == null || _isReconnecting) return;
      if (current.attempts >= 3) {
        _pendingMoves.remove(id);
        _requestStateSync();
        return;
      }
      current.attempts++;
      _sendPendingMove(id);
    });
  }

  void _checkGameOver() {
    if (_gameEnded) return;

    if (_game.in_checkmate) {
      // The side to move is the one that got mated.
      final iWon = _game.turn != _myColor;
      _endGame(iWon ? 'Win' : 'Loss', MatchReason.checkmate);
    } else if (_game.in_stalemate) {
      _endGame('Draw', MatchReason.stalemate);
    } else if (_game.insufficient_material) {
      _endGame('Draw', MatchReason.insufficientMaterial);
    } else if (_game.in_threefold_repetition) {
      _endGame('Draw', MatchReason.threefoldRepetition);
    } else if (_game.half_moves >= 100) {
      _endGame('Draw', MatchReason.fiftyMoveRule);
    }
  }

  void _handleIncomingData(Map<String, dynamic> data) {
    if (!mounted ||
        _leaving ||
        _phase == _LinkPhase.paused ||
        _phase == _LinkPhase.searching) {
      return;
    }
    final type = data['type'];
    if (type == 'HELLO') {
      _handleHello(data);
      return;
    }
    if (_peerLinkId == null ||
        data['gameId'] != _gameId ||
        data['linkId'] != _peerLinkId ||
        data['replyTo'] != _linkId) {
      return;
    }
    if (type == 'GAME_OVER_ACK') {
      if (_gameEnded && widget.isHost && _awaitingAck) _acknowledged();
      return;
    }
    if (type == 'RESULT') {
      if (!widget.isHost) _receiveResult(data);
      return;
    }
    if (_gameEnded || _committing) return;
    if (type == 'SYNC_REQUEST') {
      _sendStateSync();
      return;
    }
    if (type == 'SYNC_STATE') {
      _applyStateSync(data);
      return;
    }
    if (_isReconnecting) return;

    switch (type) {
      case 'PING':
        _send({'type': 'PONG', 'seq': data['seq']});
        break;
      case 'PONG':
        final seq = data['seq'];
        if (seq is int && seq > _pongReceived && seq <= _pingSent) {
          _pongReceived = seq;
        }
        break;
      case 'CLOCK':
        _applyClock(data);
        break;
      case 'MOVE':
        _handleIncomingMove(data);
        break;
      case 'MOVE_ACK':
        _pendingMoves.remove(data['id']);
        break;
      case 'RESIGN':
        if (widget.isHost) _endGame('Win', MatchReason.opponentResigned);
        break;
      case 'DRAW_OFFER':
        final id = data['id'];
        if (id is String && !_isDialogOpen && _decision == null) {
          _send({'type': 'DRAW_OFFER_ACK', 'id': id});
          _showDrawOfferDialog();
        }
        break;
      case 'DRAW_OFFER_ACK':
        if (_offerId != null && data['id'] == _offerId) {
          _clearOffer();
          setState(() => _offerOpen = true);
          _notify(_l10n.snackbarDrawOfferSent);
        }
        break;
      case 'DRAW_ACCEPT':
        if (widget.isHost) _endGame('Draw', MatchReason.drawByAgreement);
        break;
      case 'DRAW_DECLINE':
        if (mounted) {
          setState(() => _offerOpen = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_l10n.snackbarDrawDeclined)),
          );
        }
        break;
    }
  }

  void _handleIncomingMove(Map<String, dynamic> data) {
    final id = data['id'];
    final san = data['move'];
    final ply = data['ply'];
    if (id is! String || san is! String || ply is! int) {
      _requestStateSync();
      return;
    }

    final localPly = _game.getHistory().length;
    if (ply <= localPly) {
      if (ply > 0 && _game.getHistory()[ply - 1] == san) {
        _send({'type': 'MOVE_ACK', 'id': id});
      } else {
        _requestStateSync();
      }
      return;
    }
    if (ply != localPly + 1 ||
        _game.turn == _myColor ||
        !_applyRemoteMove(san)) {
      _requestStateSync();
      return;
    }
    _send({'type': 'MOVE_ACK', 'id': id});
  }

  int get _whiteTime => widget.isHost ? myTimeLeft : opponentTimeLeft;
  int get _blackTime => widget.isHost ? opponentTimeLeft : myTimeLeft;

  void _sendClock() {
    if (!widget.isHost || _gameEnded || _isReconnecting) return;
    _send({
      'type': 'CLOCK',
      'whiteTime': _whiteTime,
      'blackTime': _blackTime,
    });
  }

  void _applyClock(Map<String, dynamic> data) {
    if (widget.isHost) return;
    final white = data['whiteTime'];
    final black = data['blackTime'];
    if (white is! int || black is! int || white < 0 || black < 0) return;
    setState(() {
      myTimeLeft = black;
      opponentTimeLeft = white;
    });
  }

  static String _newGameId() {
    final random = Random.secure();
    return List.generate(
            16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'))
        .join();
  }

  Future<bool> _send(Map<String, dynamic> data) => _p2p.sendData({
        ...data,
        'gameId': _gameId,
        'linkId': _linkId,
        'replyTo': _peerLinkId,
      });

  void _sendHello({String? replyTo, bool peerHasNoGame = false}) {
    _p2p.sendData({
      'type': 'HELLO',
      'gameId': _gameId,
      'linkId': _linkId,
      'replyTo': replyTo,
      // The Android app refuses a resumed match it has no save of.
      'resume':
          !peerHasNoGame && (_lockedMatch || widget.isResume || _gameEnded),
    });
  }

  /// The host chooses the match *after* hearing what the guest is resuming.
  /// A guest only adopts that choice in a reply addressed to its current link.
  void _handleHello(Map<String, dynamic> data) {
    if (_committing) return;
    final link = data['linkId'];
    if (link is! String || link.isEmpty) {
      _pause(incompatible: true);
      return;
    }
    final id = data['gameId'];
    if (id != null && id is! String) return;
    final replyTo = data['replyTo'];
    if (replyTo != null && replyTo != _linkId) return;
    if (_phase == _LinkPhase.playing && _peerLinkId != link) return;
    // A new pairing may actually be the peer returning for a lost result.
    if (!_lockedMatch &&
        !_gameEnded &&
        id is String &&
        data['resume'] == true &&
        (id == _gameId || !widget.isResume)) {
      _restoreReceipt(DBService.finishedGame(id));
    }
    final adopt = !widget.isHost && id is String && id != _gameId;
    if (adopt) {
      if (replyTo == null) {
        _sendHello(replyTo: link);
        return;
      }
      if (_lockedMatch ||
          _gameEnded ||
          _decision != null ||
          (data['resume'] == true && _gameId != null)) {
        _pause();
        return;
      }
      if (_gameId != null) {
        _notify(_l10n.snackbarStaleResume);
        _game = ch.Chess();
        _baseFen = null;
        _restoredSave = false;
        myTimeLeft = opponentTimeLeft = _initialSeconds;
        _decision = null;
        _pendingMoves.clear();
      }
      _gameId = id;
    }
    if (replyTo == null || id != _gameId || adopt) {
      _sendHello(replyTo: link, peerHasNoGame: widget.isHost && id == null);
    }
    if (id == null || id != _gameId) return;
    _peerLinkId = link;
    if (_gameEnded) {
      _reconnectTimer?.cancel();
      setState(() => _phase = _LinkPhase.playing);
      if (widget.isHost) _deliverResult();
      _showRecordedResult();
    } else {
      _sendStateSync();
    }
  }

  void _requestStateSync() {
    if (!_gameEnded) _send({'type': 'SYNC_REQUEST'});
  }

  void _sendStateSync() {
    _send({'type': 'SYNC_STATE', ..._position});
  }

  void _applyStateSync(Map<String, dynamic> data) {
    final history = data['history'];
    final white = data['whiteTime'];
    final black = data['blackTime'];
    if (history is! List ||
        white is! int ||
        black is! int ||
        white < 0 ||
        black < 0) {
      return;
    }

    final restored = _replay(history, data['baseFen']);
    if (restored == null) return;
    final remoteHistory = List<String>.from(history);
    final localHistory = List<String>.from(_game.getHistory());
    final common = min(remoteHistory.length, localHistory.length);
    final samePrefix = data['baseFen'] == _baseFen &&
        Iterable<int>.generate(common)
            .every((i) => remoteHistory[i] == localHistory[i]);
    if ((samePrefix && remoteHistory.length < localHistory.length) ||
        (!samePrefix && widget.isHost)) {
      _sendStateSync();
      return;
    }
    setState(() {
      _game = restored;
      _baseFen = data['baseFen'] as String?;
      if (!widget.isHost) {
        myTimeLeft = black;
        opponentTimeLeft = white;
      }
    });
    _pendingMoves
        .clear(); // The peer has the accepted history, including retries.
    if (remoteHistory.length > localHistory.length) {
      final move = _game.history.last.move;
      _boardKey.currentState?.animateMove(move.fromAlgebraic, move.toAlgebraic);
    }
    if (_phase == _LinkPhase.syncing ||
        (widget.isHost && remoteHistory.length > localHistory.length)) {
      _sendStateSync();
    }
    _ready();
    _saveGameState();
    _checkGameOver();
  }

  void _restoreReceipt(Map<String, dynamic>? record) {
    if (record == null || record['outcome'] is! Map) return;
    final snapshot = record['snapshot'] as Map;
    if (snapshot['isHost'] != widget.isHost ||
        !_matchesResumeOpponent(snapshot['opponentName'])) {
      return;
    }
    _restore(snapshot);
    _outcome = Map<String, dynamic>.from(record['outcome']);
    _gameEnded = true;
    _awaitingAck = record['awaitingAck'] == true;
  }

  Future<void> _acknowledged() async {
    try {
      await DBService.acknowledgeResult(_gameId!);
    } catch (error, stack) {
      developer.log('Could not store the result acknowledgement',
          error: error, stackTrace: stack);
      return; // Still saved, it goes out again next time.
    }
    if (!mounted || _leaving) return;
    _resultTimer?.cancel();
    _awaitingAck = false;
    if (_p2p.ownsCallbacks(this)) await _p2p.stopAll();
  }

  void _deliverResult() {
    void send() => _send({
          'type': 'RESULT',
          'outcome': _outcome,
          ..._position,
        });
    send();
    if (_resultTimer?.isActive == true) return;
    _resultTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (timer.tick >= 5) {
        timer.cancel();
        if (_awaitingAck) _startReconnect();
      } else {
        send();
      }
    });
  }

  void _receiveResult(Map<String, dynamic> data) {
    if (_committing) return;
    if (_gameEnded) {
      _ackResult();
      return;
    }
    final outcome = data['outcome'];
    final history = data['history'];
    final white = data['whiteTime'];
    final black = data['blackTime'];
    if (outcome is! Map ||
        history is! List ||
        white is! int ||
        black is! int ||
        white < 0 ||
        black < 0) {
      return;
    }
    final reason = MatchReason.values.asNameMap()[outcome['reason']];
    final result = outcome['result'];
    if (reason == null || !const {'Draw', 'Win', 'Loss'}.contains(result)) {
      return;
    }
    final restored = _replay(history, data['baseFen']);
    if (restored == null) return;
    _baseFen = data['baseFen'] as String?;
    _game = restored;
    myTimeLeft = black;
    opponentTimeLeft = white;
    final localReason = switch (reason) {
      MatchReason.yourTimeExpired => MatchReason.opponentTimeExpired,
      MatchReason.opponentTimeExpired => MatchReason.yourTimeExpired,
      MatchReason.resigned => MatchReason.opponentResigned,
      MatchReason.opponentResigned => MatchReason.resigned,
      _ => reason,
    };
    _recordFinish(
        result == 'Win'
            ? 'Loss'
            : result == 'Loss'
                ? 'Win'
                : 'Draw',
        localReason,
        Map<String, dynamic>.from(outcome));
  }

  void _ackResult() {
    _send({'type': 'GAME_OVER_ACK'});
    // Stay around for a bit in case the ACK gets lost.
    _resultTimer?.cancel();
    _resultTimer = Timer(const Duration(seconds: 3), () {
      if (_p2p.ownsCallbacks(this)) _p2p.stopAll();
    });
  }

  void _endGame(String result, MatchReason matchReason) {
    if (!widget.isHost || _gameEnded || _committing) return;
    _recordFinish(
        result, matchReason, {'result': result, 'reason': matchReason.name});
  }

  Future<void> _recordFinish(String result, MatchReason matchReason,
      Map<String, dynamic> outcome) async {
    _committing = true;
    _pendingMoves.clear();
    _decision = null;
    _timer?.cancel();
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    _clearOffer();
    _closeActionDialog();
    final score = materialScore(_game);
    final record = {
      'gameId': _gameId!,
      'snapshot': _snapshot(),
      'outcome': outcome,
      'awaitingAck': widget.isHost,
      'date': DateTime.now().toString().split(' ')[0],
      'opponentName': widget.opponentName,
      'result': result,
      'reasonCode': matchReason.name,
      'reason': matchReason.localized(_l10n, widget.opponentName),
      'myPoints': widget.isHost ? score.white : score.black,
      'opponentPoints': widget.isHost ? score.black : score.white,
    };
    bool reported = false;
    while (mounted && !_leaving) {
      try {
        await DBService.recordResult(record);
        break;
      } catch (error, stack) {
        if (!mounted || _leaving) return;
        if (!reported) {
          developer.log('Could not store the match result',
              error: error, stackTrace: stack);
          _notify(_l10n.retryingResultSave);
          reported = true;
        }
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
    _committing = false;
    if (!mounted || _leaving) return;
    setState(() {
      _gameEnded = true;
      _awaitingAck = widget.isHost;
      _outcome = outcome;
      _phase = _LinkPhase.playing;
    });
    if (widget.isHost) {
      _deliverResult();
    } else {
      _ackResult();
    }
    _showRecordedResult();
  }

  void _showRecordedResult() {
    if (_resultVisible) return;
    final record = DBService.finishedGame(_gameId!)!;
    final result = record['result'] as String;
    final reason = MatchReason.fromHistory(record, _l10n);
    _resultVisible = true;
    final title = switch (result) {
      'Win' => _l10n.resultTitleWin,
      'Loss' => _l10n.resultTitleLoss,
      'Abandoned' => _l10n.resultTitleAbandoned,
      _ => _l10n.resultTitleDraw,
    };

    _isDialogOpen = true;
    // A bottom sheet, so the final position stays visible.
    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      // The result panel uses the app's design, not the table's blue theme.
      builder: (_) => Theme(
        data: AppTheme.darkTheme,
        child: _GameEndSheet(
          result: MatchResult.parse(result),
          title: title,
          reason: reason,
          myName: DBService.getUsername() ?? _l10n.meFallbackName,
          opponentName: widget.opponentName,
          myPoints: record['myPoints'] as int,
          opponentPoints: record['opponentPoints'] as int,
          onExit: _leave,
        ),
      ),
    ).whenComplete(() {
      _resultVisible = false;
      _isDialogOpen = false;
    });
  }

  void _notify(String text) {
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _clearOffer() {
    _offerTimer?.cancel();
    _offerId = null;
    _offerOpen = false;
  }

  Future<void> _offerDraw() async {
    if (_offerId != null) return;
    final id = _newGameId();
    _offerId = id;
    void failed() {
      if (!mounted || _offerId != id) return;
      _clearOffer();
      _notify(_l10n.drawOfferFailed);
    }

    _offerTimer = Timer(const Duration(seconds: 5), failed);
    if (!await _send({'type': 'DRAW_OFFER', 'id': id})) failed();
  }

  Future<void> _decide(String type) async {
    if (_gameEnded || _committing || _decision != null || _isReconnecting) {
      return;
    }
    if (widget.isHost) {
      if (type == 'RESIGN') {
        _endGame('Loss', MatchReason.resigned);
      } else {
        _endGame('Draw', MatchReason.drawByAgreement);
      }
    } else {
      setState(() => _decision = type);
      await _saveGameState();
      if (mounted && !_gameEnded && !_isReconnecting) {
        _send({'type': type});
        _notify(_l10n.waitingResult);
      }
    }
  }

  Future<void> _confirmResign() async {
    if (_isDialogOpen ||
        _isReconnecting ||
        _gameEnded ||
        _committing ||
        _decision != null) {
      return;
    }
    _isDialogOpen = true;
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          _actionDialogRoute = ModalRoute.of(ctx);
          return AlertDialog(title: Text(_l10n.resignConfirm), actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(_l10n.cancel)),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(_l10n.resign)),
          ]);
        });
    _actionDialogRoute = null;
    if (!mounted || _gameEnded) return;
    _isDialogOpen = false;
    if (confirmed == true) _decide('RESIGN');
  }

  void _closeActionDialog() {
    final route = _actionDialogRoute;
    _actionDialogRoute = null;
    if (route == null) return;
    if (route.isCurrent) {
      route.navigator?.pop();
    } else if (route.isActive) {
      route.navigator?.removeRoute(route);
    }
  }

  void _showDrawOfferDialog() {
    if (!mounted || _gameEnded || _isReconnecting || _isDialogOpen) return;
    _isDialogOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        _actionDialogRoute = ModalRoute.of(dialogContext);
        final l10n = AppLocalizations.of(dialogContext)!;
        return Theme(
          data: AppTheme.darkTheme,
          child: AlertDialog(
            title: Text(l10n.drawOfferTitle),
            content: Text(l10n.drawOfferMessage(widget.opponentName)),
            actions: [
              TextButton(
                onPressed: () {
                  if (_actionDialogRoute == null) return;
                  _send({'type': 'DRAW_DECLINE'});
                  _closeActionDialog();
                },
                child: Text(l10n.decline),
              ),
              FilledButton(
                onPressed: () {
                  // The game may have ended or the link dropped meanwhile.
                  if (_actionDialogRoute == null || _gameEnded) return;
                  _closeActionDialog();
                  _decide('DRAW_ACCEPT');
                },
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                child: Text(l10n.accept),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      _actionDialogRoute = null;
      // _endGame may already have opened the result sheet in its place.
      if (!_gameEnded) _isDialogOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final myName = DBService.getUsername() ?? l10n.meFallbackName;
    final myAdvantage = materialAdvantage(_game, _myColor);

    return PopScope(
      canPop: _gameEnded,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _leaving) return;
        if (_isReconnecting) {
          _leave();
        } else {
          _confirmResign();
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final opponentBar = _buildPlayerBar(
                    name: widget.opponentName,
                    time: opponentTimeLeft,
                    points: null,
                    isActive: !_gameEnded &&
                        !_isReconnecting &&
                        _game.turn != _myColor &&
                        !_game.game_over,
                    isMe: false,
                  );
                  final board = ChessBoardWidget(
                    key: _boardKey,
                    game: _game,
                    whiteAtBottom: widget.isHost,
                    interactable: _isMyTurn,
                    onUserMove: _onUserMove,
                  );
                  final myBar = _buildPlayerBar(
                    name: myName,
                    time: myTimeLeft,
                    points: myAdvantage,
                    isActive: _isMyTurn,
                    isMe: true,
                  );
                  final actions = Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _gameEnded ||
                                  _committing ||
                                  _isReconnecting ||
                                  _offerOpen ||
                                  _decision != null
                              ? null
                              : _offerDraw,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                            shape: const StadiumBorder(),
                          ),
                          icon: const Icon(Icons.handshake_outlined, size: 19),
                          label: Text(l10n.drawButtonLabel),
                        ),
                      ),
                      IconButton(
                          tooltip: l10n.resign,
                          icon: const Icon(Icons.flag_outlined),
                          onPressed: _gameEnded ||
                                  _committing ||
                                  _isReconnecting ||
                                  _decision != null
                              ? null
                              : _confirmResign),
                      const SizedBox(width: 12),
                      _buildMaterialBadge(myAdvantage),
                    ],
                  );

                  // Tablet in landscape: board on the left at full height,
                  // players and controls in a column beside it.
                  final sideBySide =
                      constraints.maxWidth > constraints.maxHeight &&
                          constraints.maxWidth >= 720;
                  if (sideBySide) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(child: Center(child: board)),
                          const SizedBox(width: 24),
                          SizedBox(
                            width: 360,
                            child: Column(
                              children: [
                                opponentBar,
                                const Spacer(),
                                myBar,
                                const SizedBox(height: 12),
                                actions,
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  // Tablet in portrait: one centered block.
                  if (Responsive.isTablet(context)) {
                    const chrome = 12 + 64 + 12 + 64 + 12 + 48 + 24;
                    final boardSize = (constraints.maxHeight - chrome)
                        .clamp(240.0, constraints.maxWidth - 32)
                        .clamp(240.0, 760.0);
                    return Center(
                      child: SingleChildScrollView(
                        child: SizedBox(
                          width: boardSize,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              opponentBar,
                              const SizedBox(height: 12),
                              SizedBox.square(
                                  dimension: boardSize, child: board),
                              const SizedBox(height: 12),
                              myBar,
                              const SizedBox(height: 12),
                              actions,
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        opponentBar,
                        const SizedBox(height: 12),
                        Expanded(child: Center(child: board)),
                        const SizedBox(height: 12),
                        myBar,
                        const SizedBox(height: 12),
                        actions,
                        const SizedBox(height: 12),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (_isReconnecting) _buildReconnectOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildMaterialBadge(int advantage) {
    final scheme = Theme.of(context).colorScheme;
    final color = advantage > 0
        ? AppTheme.statusWin
        : (advantage < 0 ? AppTheme.statusLoss : scheme.onSurfaceVariant);
    final icon = advantage > 0
        ? Icons.trending_up
        : (advantage < 0 ? Icons.trending_down : Icons.balance);
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(23),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            advantage > 0 ? '+$advantage' : '$advantage',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReconnectOverlay() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: Colors.black.withValues(alpha: 0.6),
      child: Center(
        child: Card(
          margin: const EdgeInsets.all(32),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PulseRadar(
                    size: 110,
                    color: AppTheme.statusWarn,
                    child: Icon(
                      Icons.bluetooth_disabled,
                      size: 26,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _phase == _LinkPhase.syncing
                        ? _l10n.syncingMatch
                        : _l10n.reconnectOverlayTitle,
                    style: Theme.of(context).textTheme.titleLarge!.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _phase == _LinkPhase.paused
                        ? (_incompatible
                            ? _l10n.incompatiblePeer
                            : _l10n.recoveryPaused)
                        : _phase == _LinkPhase.syncing
                            ? _l10n.waitingForPosition
                            : _l10n.reconnectOverlaySubtitle,
                    style: Theme.of(context).textTheme.bodySmall!.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 12),
                  if (_phase == _LinkPhase.paused)
                    FilledButton(
                        onPressed: _startReconnect, child: Text(_l10n.retry))
                  else
                    Text(
                      _l10n.reconnectCountdownSeconds(_reconnectCountdown),
                      style:
                          Theme.of(context).textTheme.headlineMedium!.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.statusWarn,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  const SizedBox(height: 20),
                  OutlinedButton(
                    onPressed: _leave,
                    child: Text(_l10n.backToMenu),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerBar({
    required String name,
    required int time,
    required int? points,
    required bool isActive,
    required bool isMe,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final lowTime = time < 60;
    final pawnPrefix =
        isMe ? (widget.isHost ? 'w' : 'b') : (widget.isHost ? 'b' : 'w');
    final clockColor = lowTime
        ? scheme.error
        : (isActive ? scheme.onSurface : scheme.onSurfaceVariant);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color:
            isActive ? scheme.secondaryContainer : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/pieces/pixel/${pawnPrefix}P.svg',
            width: 26,
            height: 26,
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 9,
            child: PulseDot(
              size: 7,
              active: isActive,
              color: isActive ? scheme.primary : scheme.outlineVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  style: Theme.of(context).textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isActive
                            ? scheme.onSurface
                            : scheme.onSurfaceVariant,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (isActive)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      isMe ? _l10n.yourTurn : _l10n.opponentTurn,
                      style: Theme.of(context).textTheme.bodySmall!.copyWith(
                            fontWeight: FontWeight.w600,
                            color: scheme.primary,
                          ),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  lowTime ? Icons.hourglass_bottom : Icons.schedule,
                  size: 15,
                  color: lowTime ? scheme.error : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 7),
                Text(
                  '${time ~/ 60}:${(time % 60).toString().padLeft(2, '0')}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: clockColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingMove {
  _PendingMove(this.message);

  final Map<String, dynamic> message;
  int attempts = 0;
}

class _GameEndSheet extends StatelessWidget {
  const _GameEndSheet({
    required this.result,
    required this.title,
    required this.reason,
    required this.myName,
    required this.opponentName,
    required this.myPoints,
    required this.opponentPoints,
    required this.onExit,
  });

  final MatchResult result;
  final String title;
  final String reason;
  final String myName;
  final String opponentName;
  final int myPoints;
  final int opponentPoints;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
        decoration: BoxDecoration(
          color: AppTheme.slate,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppTheme.line),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  ResultMark(result: result, size: 56),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text.headlineSmall),
                        const SizedBox(height: 2),
                        Text(
                          reason,
                          style:
                              text.bodyMedium!.copyWith(color: AppTheme.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildScoreRow(context),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onExit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  icon: const Icon(Icons.home_outlined),
                  label: Text(l10n.backToMenu),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Material points at the end: names above, points in the clock face.
  Widget _buildScoreRow(BuildContext context) {
    final text = Theme.of(context).textTheme;

    Widget side(String name, int points, {required bool isMe}) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              name,
              style: text.bodySmall!.copyWith(
                color: isMe ? AppTheme.chalk : AppTheme.muted,
                fontWeight: isMe ? FontWeight.w600 : FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Text(
              '$points',
              style: AppTheme.clock(34, isMe ? AppTheme.chalk : AppTheme.muted),
            ),
          ],
        );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: AppTheme.graphite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.line),
      ),
      child: Row(
        children: [
          Expanded(child: side(myName, myPoints, isMe: true)),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.scale, size: 16, color: AppTheme.muted),
              const SizedBox(height: 6),
              Text(':', style: AppTheme.clock(34, AppTheme.muted)),
            ],
          ),
          Expanded(child: side(opponentName, opponentPoints, isMe: false)),
        ],
      ),
    );
  }
}
