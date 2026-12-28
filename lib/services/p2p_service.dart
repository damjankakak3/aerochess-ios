import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:flutter/services.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'nearby_permissions.dart';
import '../utils/opponent_match.dart';

enum P2PState {
  idle,
  advertising,
  discovering,
  connecting,
  connected,
  disconnected,
  reconnecting,
  error,
}

enum P2PError {
  permissionCheckFailed,
  advertisingFailed,
  discoveryFailed,
  connectionRequestNotStarted,
  connectionRequestFailed,
  acceptConnectionFailed,
  connectionRejectedOrDropped,
}

/// Wrapper around Nearby Connections. There is one plugin for the whole app,
/// so a screen has to call [resetCallbacks] when it is disposed.
class P2PService {
  static final P2PService _instance = P2PService._internal();
  factory P2PService() => _instance;
  P2PService._internal();

  final Strategy strategy = Strategy.P2P_STAR;
  final Set<String> _acceptedEndpoints = <String>{};
  final Map<String, String> _endpointNames = <String, String>{};

  String? connectedEndpointId;
  String? connectedEndpointName;
  P2PState _state = P2PState.idle;
  P2PError? _error;
  String? _errorDetails;

  void Function(String endpointId, String endpointName)? onDeviceFound;
  void Function(String endpointId)? onDeviceLost;
  void Function(String endpointId, String endpointName)? onConnectionRequested;
  void Function(String endpointId, String endpointName)? onConnectionAccepted;
  void Function(String endpointId)? onDisconnected;
  void Function(Map<String, dynamic> data)? _payloadHandler;

  /// Payloads that arrived while no screen was listening, e.g. the peer's
  /// first messages during the ConnectionScreen -> GameScreen transition.
  final List<Map<String, dynamic>> _bufferedPayloads = <Map<String, dynamic>>[];
  static const int _maxBufferedPayloads = 64;

  void Function(Map<String, dynamic> data)? get onPayloadReceived =>
      _payloadHandler;

  set onPayloadReceived(void Function(Map<String, dynamic> data)? handler) {
    _payloadHandler = handler;
    if (handler == null || _bufferedPayloads.isEmpty) return;
    // Deliver after the current frame so the new screen is fully built.
    scheduleMicrotask(() {
      while (_bufferedPayloads.isNotEmpty && _payloadHandler == handler) {
        handler(_bufferedPayloads.removeAt(0));
      }
    });
  }

  void Function(P2PState state)? onStateChanged;

  void Function(String endpointId)? onConnectionFailed;

  /// Whether this side is the host of the current session.
  bool _hosting = false;

  /// Transport calls (start/stop) run one at a time, so a stop issued by a
  /// closing screen always finishes before the next screen starts again.
  Future<void>? _transportQueue;
  int _generation = 0;
  Object? _owner;

  void claimCallbacks(Object owner) {
    resetCallbacks();
    _owner = owner;
  }

  bool ownsCallbacks(Object owner) => identical(owner, _owner);

  Timer? _connectTimeout;
  String? _connectingId;
  static const Duration _connectTimeoutDuration = Duration(seconds: 20);
  static const Duration _reconnectAttemptTimeout = Duration(seconds: 9);

  /// Nearby status codes that are usually gone on a second try.
  static const Set<String> _transientCodes = {
    '8007', // STATUS_RADIO_ERROR
    '8012', // STATUS_ENDPOINT_IO_ERROR
    '13', // ERROR (generic)
  };

  Completer<bool>? _reconnectCompleter;
  Timer? _reconnectDeadline;
  String? _reconnectTargetName;
  bool _reconnectTargetIsPlaceholder = false;
  String? _reconnectUsername;
  bool _reconnectIsHost = false;
  bool _reconnectRequestStarted = false;
  bool _reconnectRetryInProgress = false;

  P2PState get state => _state;
  P2PError? get error => _error;
  String? get errorDetails => _errorDetails;

  void _setState(P2PState state) {
    _state = state;
    if (state != P2PState.error) {
      _error = null;
      _errorDetails = null;
    }
    onStateChanged?.call(state);
  }

  void _setError(P2PError error, {Object? cause}) {
    _error = error;
    _errorDetails = cause is PlatformException ? cause.message : null;
    _setState(P2PState.error);
  }

  Future<T> _serial<T>(Future<T> Function() op) {
    final result = (_transportQueue ?? Future<void>.value()).then((_) => op());
    final tail = result.then<void>((_) {}, onError: (_) {});
    _transportQueue = tail;
    tail.then((_) {
      if (identical(_transportQueue, tail)) _transportQueue = null;
    });
    return result;
  }

  static String? _statusCode(Object error) {
    if (error is! PlatformException) return null;
    final match = RegExp(r'\b(\d{1,4})\b')
        .firstMatch('${error.code} ${error.message ?? ''}');
    return match?.group(1);
  }

  static bool _isAlready(Object error, String code) =>
      _statusCode(error) == code;

  void _armConnectTimeout(String endpointId) {
    _connectTimeout?.cancel();
    if (_reconnectCompleter != null) {
      // The overall reconnect has its own deadline, but a single handshake
      // that never reports a result would otherwise block retries until it.
      _connectTimeout = Timer(_reconnectAttemptTimeout, () {
        if (_reconnectCompleter == null || connectedEndpointId != null) return;
        log('Reconnect handshake with $endpointId stalled, rescanning');
        Nearby().disconnectFromEndpoint(endpointId);
        _forgetEndpoint(endpointId);
        if (!_reconnectIsHost) _retryReconnectDiscovery();
      });
      return;
    }
    _connectTimeout = Timer(_connectTimeoutDuration, () {
      if (_state != P2PState.connecting) return;
      log('Connection to $endpointId timed out');
      Nearby().disconnectFromEndpoint(endpointId);
      _forgetEndpoint(endpointId);
      _connectionFailed(endpointId);
    });
  }

  /// A handshake that did not end in a connection. The host keeps
  /// advertising so the next request can come in; a joiner sees the error.
  void _connectionFailed(String endpointId) {
    _connectTimeout?.cancel();
    onConnectionFailed?.call(endpointId);
    if (_hosting) {
      _setState(P2PState.advertising);
    } else {
      _setError(P2PError.connectionRejectedOrDropped);
    }
  }

  /// Asks for Bluetooth access before Nearby starts using it.
  Future<bool> askPermissions() async {
    final generation = _generation;
    try {
      return await NearbyPermissions.request() == NearbyAccess.granted;
    } catch (error, stackTrace) {
      log('Unable to prepare Nearby Connections',
          error: error, stackTrace: stackTrace);
      if (generation == _generation) _setError(P2PError.permissionCheckFailed);
      return false;
    }
  }

  Future<bool> startHosting(String username) {
    final generation = _generation;
    return _serial(() async {
      if (generation != _generation) return false;
      _hosting = true;
      _setState(_reconnectCompleter == null
          ? P2PState.advertising
          : P2PState.reconnecting);
      try {
        // A previous session may still be advertising.
        await Nearby().stopAdvertising();
        if (generation != _generation) return false;
        final started = await Nearby().startAdvertising(
          username,
          strategy,
          onConnectionInitiated: (id, info) {
            if (generation == _generation) _onConnectionInitiated(id, info);
          },
          onConnectionResult: (id, status) {
            if (generation == _generation) _onConnectionResult(id, status);
          },
          onDisconnected: (id) {
            if (generation == _generation) _onDisconnected(id);
          },
        );
        if (generation != _generation) return false;
        if (!started) _setError(P2PError.advertisingFailed);
        return started;
      } catch (error, stackTrace) {
        if (generation != _generation) return false;
        if (_isAlready(error, '8001')) return true; // ALREADY_ADVERTISING
        log('Unable to start advertising',
            error: error, stackTrace: stackTrace);
        _setError(P2PError.advertisingFailed, cause: error);
        return false;
      }
    });
  }

  Future<bool> startDiscovering(String username) {
    final generation = _generation;
    return _serial(() async {
      if (generation != _generation) return false;
      _hosting = false;
      _setState(_reconnectCompleter == null
          ? P2PState.discovering
          : P2PState.reconnecting);
      try {
        // A previous session may still be discovering.
        await Nearby().stopDiscovery();
        if (generation != _generation) return false;
        final started = await Nearby().startDiscovery(
          username,
          strategy,
          onEndpointFound: (id, name, service) {
            if (generation == _generation) _onEndpointFound(id, name, service);
          },
          onEndpointLost: (id) {
            if (generation == _generation) _onEndpointLost(id);
          },
        );
        if (generation != _generation) return false;
        if (!started) _setError(P2PError.discoveryFailed);
        return started;
      } catch (error, stackTrace) {
        if (generation != _generation) return false;
        if (_isAlready(error, '8002')) return true; // ALREADY_DISCOVERING
        log('Unable to start discovery', error: error, stackTrace: stackTrace);
        _setError(P2PError.discoveryFailed, cause: error);
        return false;
      }
    });
  }

  Future<bool> requestConnection(String username, String endpointId) async {
    if (connectedEndpointId == endpointId) return true;
    if (_connectingId != null && _connectingId != endpointId) return false;
    _connectingId = endpointId;
    final generation = _generation;
    _setState(P2PState.connecting);
    // Nearby keeps discovered endpoints available after discovery stops.
    // Free the radio before the connection handshake (especially over BLE).
    try {
      await _serial(() => Nearby().stopDiscovery());
    } catch (_) {}

    const maxAttempts = 3;
    final elapsed = Stopwatch()..start();
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      if (generation != _generation) return false;
      try {
        final requested = await Nearby().requestConnection(
          username,
          endpointId,
          onConnectionInitiated: (id, info) {
            if (generation == _generation) _onConnectionInitiated(id, info);
          },
          onConnectionResult: (id, status) {
            if (generation == _generation) _onConnectionResult(id, status);
          },
          onDisconnected: (id) {
            if (generation == _generation) _onDisconnected(id);
          },
        );
        if (generation != _generation) return false;
        if (!requested) {
          _forgetEndpoint(endpointId);
          _setError(P2PError.connectionRequestNotStarted);
          return false;
        }
        if (_connectingId == endpointId) _armConnectTimeout(endpointId);
        return true;
      } catch (error, stackTrace) {
        // 8003: already connected to this endpoint, e.g. after a double tap.
        if (generation != _generation) return false;
        if (_isAlready(error, '8003')) {
          if (_connectingId == endpointId) _armConnectTimeout(endpointId);
          return true;
        }
        final code = _statusCode(error);
        // A slow failure means the peer is gone, not a busy radio.
        if (attempt < maxAttempts &&
            elapsed.elapsed < const Duration(seconds: 8) &&
            _transientCodes.contains(code)) {
          log('Connection request hit $code, retrying ($attempt)');
          await Future<void>.delayed(Duration(milliseconds: 700 * attempt));
          continue;
        }
        log('Connection request failed', error: error, stackTrace: stackTrace);
        _forgetEndpoint(endpointId);
        _setError(P2PError.connectionRequestFailed, cause: error);
        return false;
      }
    }
    return false;
  }

  /// Release stale Nearby endpoint IDs before scanning again after a failed
  /// request. Starting discovery a second time without stopping the previous
  /// session can fail with ALREADY_DISCOVERING.
  Future<bool> restart({required String username, required bool isHost}) async {
    _invalidateSession();
    final generation = _generation;
    try {
      await _serial(() => _stopTransport(disconnect: true));
    } catch (error, stackTrace) {
      log('Unable to reset Nearby Connections',
          error: error, stackTrace: stackTrace);
      _setError(isHost ? P2PError.advertisingFailed : P2PError.discoveryFailed,
          cause: error);
      return false;
    }
    if (generation != _generation) return false;
    return isHost ? startHosting(username) : startDiscovering(username);
  }

  /// Both sides have to accept before anything can be sent.
  Future<void> acceptConnection(String endpointId) async {
    final generation = _generation;
    if (_connectingId != null && _connectingId != endpointId) {
      await rejectConnection(endpointId);
      return;
    }
    if (!_acceptedEndpoints.add(endpointId)) return;
    _connectingId = endpointId;
    try {
      _setState(P2PState.connecting);
      _armConnectTimeout(endpointId);
      final accepted = await Nearby().acceptConnection(
        endpointId,
        onPayLoadRecieved: _onPayloadReceived,
        onPayloadTransferUpdate: (_, __) {},
      );
      if (generation != _generation) return;
      if (!accepted) {
        _forgetEndpoint(endpointId);
        _setError(P2PError.acceptConnectionFailed);
      }
    } catch (error, stackTrace) {
      if (generation != _generation) return;
      _forgetEndpoint(endpointId);
      log('Accept connection failed', error: error, stackTrace: stackTrace);
      _setError(P2PError.acceptConnectionFailed);
    }
  }

  Future<void> rejectConnection(String endpointId) async {
    _acceptedEndpoints.remove(endpointId);
    try {
      await Nearby().rejectConnection(endpointId);
    } catch (error, stackTrace) {
      log('Reject failed', error: error, stackTrace: stackTrace);
    }
  }

  Future<bool> sendData(Map<String, dynamic> data) async {
    final endpointId = connectedEndpointId;
    if (endpointId == null) return false;
    try {
      final bytes = Uint8List.fromList(utf8.encode(jsonEncode(data)));
      await Nearby().sendBytesPayload(endpointId, bytes);
      return true;
    } catch (error, stackTrace) {
      log('Payload send failed', error: error, stackTrace: stackTrace);
      return false;
    }
  }

  /// Starts over with advertising or discovery, because the old endpoint ID
  /// is useless after a disconnect.
  Future<bool> reconnect({
    required String username,
    required bool isHost,
    required String targetName,
    required bool targetIsPlaceholder,
    Duration timeout = const Duration(seconds: 25),
  }) {
    _invalidateSession();
    final attempt = Completer<bool>();
    _reconnectCompleter = attempt;
    _reconnectTargetName = targetName;
    _reconnectTargetIsPlaceholder = targetIsPlaceholder;
    _reconnectUsername = username;
    _reconnectIsHost = isHost;
    _setState(P2PState.reconnecting);

    Future<void> prepare() async {
      await _serial(() => _stopTransport(disconnect: true));
      if (_reconnectCompleter != attempt) return;
      final granted = await askPermissions();
      if (_reconnectCompleter != attempt) return;
      final started = granted &&
          (isHost
              ? await startHosting(username)
              : await startDiscovering(username));
      if (!started && _reconnectCompleter == attempt) cancelReconnect();
    }

    _reconnectDeadline = Timer(timeout, cancelReconnect);
    unawaited(prepare());
    return attempt.future;
  }

  void cancelReconnect() {
    if (_reconnectCompleter != null) unawaited(stopAll(clearCallbacks: false));
  }

  void _invalidateSession() {
    _generation++;
    _connectingId = null;
    _connectTimeout?.cancel();
    _completeReconnect(false);
    _reconnectTargetName = null;
    _reconnectTargetIsPlaceholder = false;
    _reconnectUsername = null;
    _reconnectRequestStarted = false;
    _reconnectRetryInProgress = false;
  }

  Future<void> stopAll({bool clearCallbacks = true}) {
    _invalidateSession();
    if (clearCallbacks) {
      resetCallbacks();
      _owner = null;
    }
    _setState(P2PState.idle);
    return _serial(() => _stopTransport(disconnect: true));
  }

  /// Drops the screen's callbacks but keeps the connection.
  void resetCallbacks() {
    onDeviceFound = null;
    onDeviceLost = null;
    onConnectionRequested = null;
    onConnectionAccepted = null;
    onDisconnected = null;
    onPayloadReceived = null;
    onStateChanged = null;
    onConnectionFailed = null;
  }

  Future<void> _stopTransport({required bool disconnect}) async {
    Future<void> quietly(Future<void> Function() op) async {
      try {
        await op();
      } catch (error, stackTrace) {
        log('Nearby stop call failed', error: error, stackTrace: stackTrace);
      }
    }

    final endpointId = connectedEndpointId;
    connectedEndpointId = null;
    connectedEndpointName = null;
    _acceptedEndpoints.clear();
    _endpointNames.clear();
    _bufferedPayloads.clear();
    await quietly(() => Nearby().stopAdvertising());
    await quietly(() => Nearby().stopDiscovery());
    if (disconnect && endpointId != null) {
      await quietly(() => Nearby().disconnectFromEndpoint(endpointId));
    }
    if (disconnect) await quietly(() => Nearby().stopAllEndpoints());
  }

  void _onEndpointFound(String id, String name, String serviceId) {
    _endpointNames[id] = name;
    onDeviceFound?.call(id, name);

    if (_reconnectCompleter != null &&
        !_reconnectIsHost &&
        !_reconnectRequestStarted &&
        _matchesReconnectTarget(name)) {
      _reconnectRequestStarted = true;
      final attempt = _reconnectCompleter;
      requestConnection(_reconnectUsername!, id).then((requested) {
        if (!requested && attempt == _reconnectCompleter) {
          _retryReconnectDiscovery();
        }
      });
    }
  }

  Future<void> _retryReconnectDiscovery() async {
    if (_reconnectCompleter == null ||
        _reconnectIsHost ||
        _reconnectRetryInProgress) {
      return;
    }
    _reconnectRetryInProgress = true;
    final attempt = _reconnectCompleter;
    _reconnectRequestStarted = true;
    try {
      // Without a pause, a cached endpoint is "found" again instantly and the
      // failing request repeats several times per second.
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (_reconnectCompleter != attempt) return;
      await _serial(() => Nearby().stopAllEndpoints());
      if (_reconnectCompleter == attempt) {
        _reconnectRequestStarted = false;
        final started = await startDiscovering(_reconnectUsername!);
        if (!started && _reconnectCompleter == attempt) cancelReconnect();
      }
    } catch (error, stackTrace) {
      if (_reconnectCompleter != attempt) return;
      log('Unable to restart discovery after a failed request',
          error: error, stackTrace: stackTrace);
      _setError(P2PError.discoveryFailed, cause: error);
      cancelReconnect();
    } finally {
      if (_reconnectCompleter == attempt) _reconnectRetryInProgress = false;
    }
  }

  bool _matchesReconnectTarget(String name) {
    return matchesOpponent(_reconnectTargetName, name,
        isPlaceholder: _reconnectTargetIsPlaceholder);
  }

  void _forgetEndpoint(String id) {
    if (_connectingId == id) _connectingId = null;
    _endpointNames.remove(id);
    _acceptedEndpoints.remove(id);
    onDeviceLost?.call(id);
  }

  void _onEndpointLost(String? id) {
    if (id == null) return;
    // Discovery stopping does not cancel an accepted handshake.
    if (_connectingId == id || _acceptedEndpoints.contains(id)) {
      onDeviceLost?.call(id);
    } else {
      _forgetEndpoint(id);
    }
  }

  void _onConnectionInitiated(String id, ConnectionInfo info) {
    // A host is still visible during the match.
    if (connectedEndpointId != null) {
      rejectConnection(id);
      return;
    }
    _endpointNames[id] = info.endpointName;
    onConnectionRequested?.call(id, info.endpointName);
  }

  void _onConnectionResult(String id, Status status) {
    if (connectedEndpointId != null) {
      if (connectedEndpointId == id && status != Status.CONNECTED) {
        _onDisconnected(id);
      }
      return;
    }
    if (_connectingId != null && _connectingId != id) return;
    if (status == Status.CONNECTED && !_acceptedEndpoints.contains(id)) return;
    _connectTimeout?.cancel();
    if (status != Status.CONNECTED) {
      _forgetEndpoint(id);
      _reconnectRequestStarted = false;
      if (_reconnectCompleter == null) {
        _connectionFailed(id);
      } else if (!_reconnectIsHost) {
        _retryReconnectDiscovery();
      }
      return;
    }

    _bufferedPayloads.clear();
    _connectingId = null;
    connectedEndpointId = id;
    connectedEndpointName = _endpointNames[id];
    _setState(P2PState.connected);
    Nearby().stopDiscovery();
    // Not stopAdvertising: on iOS that removes the Bluetooth service this
    // connection runs on, and the guest drops out at once.
    _completeReconnect(true);
    onConnectionAccepted?.call(id, connectedEndpointName ?? '');
  }

  void _onDisconnected(String id) {
    if (connectedEndpointId != id) {
      if (_acceptedEndpoints.remove(id)) _endpointNames.remove(id);
      return;
    }
    connectedEndpointId = null;
    connectedEndpointName = null;
    _endpointNames.remove(id);
    _acceptedEndpoints.remove(id);
    if (_hosting) Nearby().stopAdvertising();
    _setState(P2PState.disconnected);
    onDisconnected?.call(id);
  }

  void _onPayloadReceived(String endpointId, Payload payload) {
    if (payload.type != PayloadType.BYTES || payload.bytes == null) return;
    if (endpointId != connectedEndpointId) return;
    try {
      final decoded = jsonDecode(utf8.decode(payload.bytes!));
      if (decoded is! Map) return;
      final data = Map<String, dynamic>.from(decoded);
      final type = data['type'];
      if (type is! String || type.isEmpty) return;
      final handler = _payloadHandler;
      if (handler != null) {
        handler(data);
      } else if (_bufferedPayloads.length < _maxBufferedPayloads) {
        _bufferedPayloads.add(data);
      }
    } catch (error, stackTrace) {
      log('Discarding malformed P2P payload',
          error: error, stackTrace: stackTrace);
    }
  }

  void _completeReconnect(bool result) {
    _reconnectDeadline?.cancel();
    final completer = _reconnectCompleter;
    if (completer != null && !completer.isCompleted) completer.complete(result);
    _reconnectCompleter = null;
  }
}
