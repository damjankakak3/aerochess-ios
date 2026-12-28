import CoreBluetooth
import Flutter
import UIKit

/// Bluetooth permission and power state for the app's "what is missing" screen.
///
/// iOS has no call that asks for Bluetooth access: the system dialog appears
/// when the first CBCentralManager is created, and its first state update
/// comes after the user has answered.
final class BluetoothGate: NSObject, CBCentralManagerDelegate {
  private var central: CBCentralManager?
  private var waiting: [FlutterResult] = []

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "bluetoothAccess":
      result(Self.access)
    case "bluetoothState":
      let alert = (call.arguments as? [String: Any])?["alert"] as? Bool ?? false
      readState(alert: alert, result: result)
    case "openSettings":
      guard let url = URL(string: UIApplication.openSettingsURLString) else { return result(false) }
      UIApplication.shared.open(url) { result($0) }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static var access: String {
    guard #available(iOS 13.1, *) else { return "granted" }
    switch CBManager.authorization {
    case .notDetermined: return "undetermined"
    case .denied, .restricted: return "blocked"
    default: return "granted"
    }
  }

  private func readState(alert: Bool, result: @escaping FlutterResult) {
    waiting.append(result)
    // Asking twice while the dialog is open must not open a second manager.
    if waiting.count > 1 { return }
    central = CBCentralManager(
      delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: alert])
  }

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    let state: String
    switch central.state {
    case .unknown, .resetting: return
    case .poweredOn: state = "on"
    case .poweredOff: state = "off"
    case .unauthorized: state = "unauthorized"
    default: state = "unsupported"
    }
    let results = waiting
    waiting = []
    self.central = nil
    results.forEach { $0(state) }
  }
}
