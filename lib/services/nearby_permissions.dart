import 'package:flutter/services.dart';

/// Whether iOS lets the app use the radios Nearby Connections needs.
enum NearbyAccess {
  granted,

  /// Not asked yet; asking shows the system dialog.
  denied,

  /// Refused; only the system Settings can fix it.
  blocked,
}

/// Bluetooth access and power state. The local network dialog has no API: iOS
/// shows it by itself when the search starts, and a refusal only means that the
/// phones talk over Bluetooth instead of Wi-Fi.
class NearbyPermissions {
  NearbyPermissions._();

  static const _channel = MethodChannel('aerochess/device');

  static Future<NearbyAccess> check() async {
    return switch (await _channel.invokeMethod<String>('bluetoothAccess')) {
      'undetermined' => NearbyAccess.denied,
      'blocked' => NearbyAccess.blocked,
      _ => NearbyAccess.granted,
    };
  }

  /// Shows the system dialog if it was not answered yet.
  static Future<NearbyAccess> request() async {
    final access = await check();
    if (access != NearbyAccess.denied) return access;
    await _state();
    return check();
  }

  static Future<bool> isBluetoothOn() async => await _state() != 'off';

  /// iOS apps cannot turn Bluetooth on. This shows the system alert that leads
  /// to Settings, and returns whether it is on now.
  static Future<bool> requestBluetooth() async =>
      await _state(alert: true) != 'off';

  static Future<void> openSettings() =>
      _channel.invokeMethod<void>('openSettings');

  static Future<String?> _state({bool alert = false}) =>
      _channel.invokeMethod<String>('bluetoothState', {'alert': alert});
}
