import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aerochess/services/p2p_service.dart';
import 'package:nearby_connections/nearby_connections.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const nearbyChannel = MethodChannel('nearby_connections');
  const eventsChannel = MethodChannel('nearby_connections/events');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <String>[];

  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(eventsChannel, (_) async => null);
    messenger.setMockMethodCallHandler(nearbyChannel, (call) async {
      calls.add(call.method);
      if (call.method == 'requestConnection') {
        throw PlatformException(code: 'Failure', message: 'BLE channel closed');
      }
      if (call.method == 'startDiscovery') return true;
      return null;
    });
  });

  tearDown(() async {
    await P2PService().stopAll();
    messenger.setMockMethodCallHandler(nearbyChannel, null);
    messenger.setMockMethodCallHandler(eventsChannel, null);
  });

  test('failed request removes stale endpoint and restart rescans cleanly',
      () async {
    final service = P2PService();
    final lost = <String>[];
    service.onDeviceLost = lost.add;

    expect(await service.startDiscovering('Me'), isTrue);
    expect(await service.requestConnection('Me', 'stale-id'), isFalse);
    expect(service.state, P2PState.error);
    expect(service.error, P2PError.connectionRequestFailed);
    expect(service.errorDetails, 'BLE channel closed');
    expect(lost, ['stale-id']);

    expect(await service.restart(username: 'Me', isHost: false), isTrue);
    expect(service.state, P2PState.discovering);
    expect(service.errorDetails, isNull);
    expect(calls, [
      // Each start first stops a session a previous screen may have left.
      'stopDiscovery',
      'startDiscovery',
      'stopDiscovery',
      'requestConnection',
      'stopAdvertising',
      'stopDiscovery',
      'stopAllEndpoints',
      'stopDiscovery',
      'startDiscovery',
    ]);
  });

  test('transient radio errors are retried before giving up', () async {
    var attempts = 0;
    messenger.setMockMethodCallHandler(nearbyChannel, (call) async {
      calls.add(call.method);
      if (call.method == 'requestConnection') {
        attempts++;
        if (attempts < 3) {
          throw PlatformException(
              code: 'Failure', message: '8007: STATUS_RADIO_ERROR');
        }
        return true;
      }
      if (call.method == 'startDiscovery') return true;
      return null;
    });

    final service = P2PService();
    expect(await service.startDiscovering('Me'), isTrue);
    expect(await service.requestConnection('Me', 'peer'), isTrue);
    expect(attempts, 3);
    expect(service.state, P2PState.connecting);
  });

  test('ALREADY_DISCOVERING counts as a running discovery', () async {
    messenger.setMockMethodCallHandler(nearbyChannel, (call) async {
      calls.add(call.method);
      if (call.method == 'startDiscovery') {
        throw PlatformException(
            code: 'Failure', message: '8002: STATUS_ALREADY_DISCOVERING');
      }
      return null;
    });

    final service = P2PService();
    expect(await service.startDiscovering('Me'), isTrue);
    expect(service.state, P2PState.discovering);
  });

  test(
      'cancelling while iOS asks for permission finishes without starting the radio',
      () async {
    const channel = MethodChannel('aerochess/device');
    final asked = Completer<void>();
    final answer = Completer<void>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'bluetoothAccess') {
        return answer.isCompleted ? 'granted' : 'undetermined';
      }
      asked.complete();
      await answer.future;
      return 'on';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final service = P2PService();
    final result = service.reconnect(
        username: 'Me',
        isHost: true,
        targetName: 'Peer',
        targetIsPlaceholder: false);
    await asked.future;
    service.cancelReconnect();
    expect(await result, isFalse);
    answer.complete();
    await Future<void>.delayed(Duration.zero);
    expect(calls, isNot(contains('startAdvertising')));
    expect(service.state, P2PState.idle);
  });

  test(
      'closing an old session cannot restart it or clear the next screen callbacks',
      () async {
    final stopping = Completer<void>();
    final finish = Completer<void>();
    messenger.setMockMethodCallHandler(nearbyChannel, (call) async {
      calls.add(call.method);
      if (call.method == 'stopAdvertising' && !stopping.isCompleted) {
        stopping.complete();
        await finish.future;
      }
      return call.method == 'startDiscovery' ? true : null;
    });
    final service = P2PService();
    final old = service.reconnect(
        username: 'Me',
        isHost: true,
        targetName: 'Peer',
        targetIsPlaceholder: false);
    await stopping.future;
    final close = service.stopAll();
    service.claimCallbacks(Object());
    service.onDeviceFound = (id, name) {};
    final open = service.startDiscovering('Me');
    finish.complete();
    expect(await old, isFalse);
    await close;
    expect(await open, isTrue);
    expect(service.state, P2PState.discovering);
    expect(service.onDeviceFound, isNotNull);
    expect(calls, isNot(contains('startAdvertising')));
  });

  testWidgets(
      'a native 8003 without a connected event reaches the handshake deadline',
      (tester) async {
    messenger.setMockMethodCallHandler(nearbyChannel, (call) async {
      if (call.method == 'requestConnection') {
        throw PlatformException(
            code: 'Failure', message: '8003: already connected');
      }
      return call.method == 'startDiscovery' ? true : null;
    });
    final service = P2PService();
    expect(await service.startDiscovering('Me'), isTrue);
    expect(await service.requestConnection('Me', 'cached-id'), isTrue);
    await tester.pump(const Duration(seconds: 21));
    expect(service.state, P2PState.error);
    expect(service.error, P2PError.connectionRejectedOrDropped);
  });

  test(
      'payloads before the game screen listens are buffered, strangers dropped',
      () async {
    Future<void> emit(Map<String, dynamic> event) async {
      await messenger.handlePlatformMessage(
        eventsChannel.name,
        const StandardMethodCodec().encodeSuccessEnvelope(event),
        (_) {},
      );
    }

    Map<String, dynamic> payload(String endpointId, String type) => {
          'method': 'onPayloadReceived',
          'endpointId': endpointId,
          'type': PayloadType.BYTES.index,
          'bytes': Uint8List.fromList(utf8.encode(jsonEncode({'type': type}))),
          'payloadId': 1,
        };

    messenger.setMockMethodCallHandler(nearbyChannel, (call) async {
      calls.add(call.method);
      if (call.method == 'startAdvertising' ||
          call.method == 'acceptConnection') {
        return true;
      }
      return null;
    });

    final service = P2PService();
    expect(await service.startHosting('Me'), isTrue);
    await service.acceptConnection('peer');
    await emit({
      'method': 'ad.onConnectionResult',
      'endpointId': 'peer',
      'statusCode': Status.CONNECTED.index,
    });
    expect(service.connectedEndpointId, 'peer');

    // The ConnectionScreen -> GameScreen hand-over: nobody is listening.
    service.onPayloadReceived = null;
    await emit(payload('peer', 'HELLO'));
    await emit(payload('stranger', 'MOVE'));

    final received = <String>[];
    service.onPayloadReceived = (data) => received.add(data['type'] as String);
    await Future<void>.delayed(Duration.zero);
    expect(received, ['HELLO']);

    await emit(payload('peer', 'PING'));
    expect(received, ['HELLO', 'PING']);
  });

  test('a host stays advertised for the whole match and turns others away',
      () async {
    Future<void> emit(String method, String id, [Status? status]) =>
        messenger.handlePlatformMessage(
          eventsChannel.name,
          const StandardMethodCodec().encodeSuccessEnvelope({
            'method': 'ad.$method',
            'endpointId': id,
            'endpointName': id,
            if (status != null) 'statusCode': status.index,
          }),
          (_) {},
        );

    messenger.setMockMethodCallHandler(nearbyChannel, (call) async {
      calls.add(call.method == 'rejectConnection'
          ? 'reject ${call.arguments['endpointId']}'
          : call.method);
      return call.method == 'startAdvertising' ||
              call.method == 'acceptConnection'
          ? true
          : null;
    });

    final service = P2PService();
    final asked = <String>[];
    service.onConnectionRequested = (id, name) => asked.add(id);
    expect(await service.startHosting('Me'), isTrue);
    await emit('onConnectionInitiated', 'guest');
    await service.acceptConnection('guest');

    // On iOS this would remove the Bluetooth service the match runs on.
    calls.clear();
    await emit('onConnectionResult', 'guest', Status.CONNECTED);
    expect(service.connectedEndpointId, 'guest');
    expect(calls, isNot(contains('stopAdvertising')));

    await emit('onConnectionInitiated', 'stranger');
    await Future<void>.delayed(Duration.zero);
    expect(asked, ['guest']);
    expect(calls, contains('reject stranger'));
    expect(service.connectedEndpointId, 'guest');

    await emit('onDisconnected', 'guest');
    expect(service.connectedEndpointId, isNull);
    expect(calls, contains('stopAdvertising'));
  });
}
