// Two copies of this entry point find each other and exchange messages through
// the real P2PService and the native plugin. scripts/e2e.sh runs them in two
// simulators; the app itself never uses this file.
import 'dart:async';
import 'dart:io';

import 'package:aerochess/services/p2p_service.dart';
import 'package:flutter/widgets.dart';

/// Folder on the Mac, which simulators can write to. Dart has no environment
/// variables on iOS, so the path is built in.
const _dir = String.fromEnvironment('E2E_DIR');

void main() {
  // The first copy to start hosts, the second one joins.
  var host = true;
  try {
    File('$_dir/host.log').createSync(exclusive: true);
  } on FileSystemException {
    host = false;
  }
  final log = File('$_dir/${host ? 'host' : 'guest'}.log');
  void say(String line) =>
      log.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
  say('started');
  runZonedGuarded(() => _play(host, say), (e, _) => say('error $e'));
}

void _play(bool host, void Function(String) say) {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox.shrink());
  final p2p = P2PService();
  final me = host ? 'Hoszt' : 'Vendég';
  p2p.onStateChanged = (s) => say('state ${s.name} ${p2p.errorDetails ?? ''}');
  p2p.onConnectionRequested = (id, name) {
    say('request $name');
    p2p.acceptConnection(id);
  };
  p2p.onConnectionAccepted = (id, name) {
    say('connected $name');
    if (!host) p2p.sendData({'type': 'ping', 'text': 'Szia, őű'});
  };
  p2p.onPayloadReceived = (data) async {
    say('got ${data['type']} ${data['text']}');
    if (host) {
      await p2p.sendData({'type': 'pong', 'text': data['text']});
    } else {
      // Leave time for the host to log, then hang up so it sees the loss.
      await Future<void>.delayed(const Duration(seconds: 2));
      await p2p.stopAll(clearCallbacks: false);
    }
  };
  p2p.onDisconnected = (_) => say('disconnected');
  if (host) {
    unawaited(p2p.startHosting(me));
  } else {
    p2p.onDeviceFound = (id, name) {
      say('found $name');
      if (name == 'Hoszt') p2p.requestConnection(me, id);
    };
    unawaited(p2p.startDiscovering(me));
  }
}
