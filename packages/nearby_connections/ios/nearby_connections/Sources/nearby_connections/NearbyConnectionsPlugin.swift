import Flutter
import NearbyConnections
import UIKit

/// iOS counterpart of the Android plugin: same channels, same method names and
/// the same status codes, so the Dart code does not need to know the platform.
/// Only byte payloads are supported, which is all AeroChess sends.
public class NearbyConnectionsPlugin: NSObject, FlutterPlugin {
  /// Which side opened a connection; the Dart API has separate callbacks for each.
  private enum Role: String {
    case advertiser = "ad"
    case discoverer = "dis"
  }

  private struct Link {
    let role: Role
    let name: String
    var answer: ((Bool) -> Void)?
    var isConnected = false
  }

  /// Hotspot, Wi-Fi Aware and Wi-Fi Direct need entitlements a sideloaded app cannot
  /// have, and WebRTC would use the internet.
  private static let mediums: Set<Medium> = [.ble, .bluetooth, .wifiLAN, .awdl]

  private var manager: ConnectionManager?
  // Both stay alive after stopping: they also deliver the events of open connections.
  private var advertiser: Advertiser?
  private var discoverer: Discoverer?
  private var serviceId = ""
  private var strategyIndex = -1

  private var links: [EndpointID: Link] = [:] { didSet { updateIdleTimer() } }
  private var isAdvertising = false { didSet { updateIdleTimer() } }
  private var isDiscovering = false { didSet { updateIdleTimer() } }
  private var isBusy: Bool { isAdvertising || isDiscovering || !links.isEmpty }
  private var background = UIBackgroundTaskIdentifier.invalid
  private var foundNames: [EndpointID: String] = [:]
  private var eventSink: FlutterEventSink?
  private let bluetooth = BluetoothGate()

  public static func register(with registrar: FlutterPluginRegistrar) {
    NearbyPatches.install()
    let instance = NearbyConnectionsPlugin()
    let messenger = registrar.messenger()
    registrar.addMethodCallDelegate(
      instance, channel: FlutterMethodChannel(name: "nearby_connections", binaryMessenger: messenger))
    FlutterEventChannel(name: "nearby_connections/events", binaryMessenger: messenger)
      .setStreamHandler(instance)
    FlutterMethodChannel(name: "aerochess/device", binaryMessenger: messenger)
      .setMethodCallHandler { [weak instance] call, result in
        instance?.bluetooth.handle(call, result: result)
      }
    let center = NotificationCenter.default
    center.addObserver(
      instance, selector: #selector(enteredBackground),
      name: UIApplication.didEnterBackgroundNotification, object: nil)
    center.addObserver(
      instance, selector: #selector(endBackgroundTask),
      name: UIApplication.willEnterForegroundNotification, object: nil)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "startAdvertising":
      prepare(args)
      isAdvertising = true
      advertiser?.startAdvertising(using: data(args["userNickName"]), mediums: Self.mediums) {
        [weak self] error in
        if error != nil { DispatchQueue.main.async { self?.isAdvertising = false } }
        Self.finish(error, result, true)
      }
    case "stopAdvertising":
      isAdvertising = false
      guard let advertiser = advertiser else { return result(nil) }
      advertiser.stopAdvertising { _ in Self.finish(nil, result) }
    case "startDiscovery":
      prepare(args)
      isDiscovering = true
      discoverer?.startDiscovery(mediums: Self.mediums) { [weak self] error in
        if error != nil { DispatchQueue.main.async { self?.isDiscovering = false } }
        Self.finish(error, result, true)
      }
    case "stopDiscovery":
      isDiscovering = false
      guard let discoverer = discoverer else { return result(nil) }
      discoverer.stopDiscovery { _ in Self.finish(nil, result) }
    case "requestConnection":
      requestConnection(args, result: result)
    case "acceptConnection":
      answer(args, accept: true, result: result)
    case "rejectConnection":
      answer(args, accept: false, result: result)
    case "sendPayload":
      guard let id = args["endpointId"] as? String,
        let bytes = args["bytes"] as? FlutterStandardTypedData, let manager = manager,
        links[id]?.isConnected == true
      else { return Self.fail(8011, "STATUS_ENDPOINT_UNKNOWN", result) }
      _ = manager.send(bytes.data, to: [id]) { Self.finish($0, result) }
    case "disconnectFromEndpoint":
      if let id = args["endpointId"] as? String { disconnect(id) }
      result(nil)
    case "stopAllEndpoints":
      links.keys.forEach(disconnect)
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Calls

  private func prepare(_ args: [String: Any]) {
    let id = args["serviceId"] as? String ?? "com.pkmnapps.nearby_connections"
    let index = args["strategy"] as? Int ?? 0
    if manager != nil, id == serviceId, index == strategyIndex { return }
    serviceId = id
    strategyIndex = index
    // Order of the Dart enum: P2P_CLUSTER, P2P_STAR, P2P_POINT_TO_POINT.
    let strategies: [Strategy] = [.cluster, .star, .pointToPoint]
    let manager = ConnectionManager(
      serviceID: id, strategy: strategies.indices.contains(index) ? strategies[index] : .cluster)
    manager.delegate = self
    let advertiser = Advertiser(connectionManager: manager)
    advertiser.delegate = self
    let discoverer = Discoverer(connectionManager: manager)
    discoverer.delegate = self
    self.manager = manager
    self.advertiser = advertiser
    self.discoverer = discoverer
  }

  private func requestConnection(_ args: [String: Any], result: @escaping FlutterResult) {
    guard let id = args["endpointId"] as? String, let discoverer = discoverer else {
      return Self.fail(8011, "STATUS_ENDPOINT_UNKNOWN", result)
    }
    if links[id]?.isConnected == true {
      return Self.fail(8003, "STATUS_ALREADY_CONNECTED_TO_ENDPOINT", result)
    }
    links[id] = Link(role: .discoverer, name: foundNames[id] ?? "")
    discoverer.requestConnection(
      to: id, using: data(args["userNickName"]), mediums: Self.mediums
    ) { [weak self] error in
      DispatchQueue.main.async {
        if error != nil { self?.links[id] = nil }
        Self.finish(error, result, true)
      }
    }
  }

  private func answer(_ args: [String: Any], accept: Bool, result: FlutterResult) {
    guard let id = args["endpointId"] as? String, let answer = links[id]?.answer else {
      return Self.fail(8011, "STATUS_ENDPOINT_UNKNOWN", result)
    }
    links[id]?.answer = nil
    answer(accept)
    result(true)
  }

  private func disconnect(_ id: EndpointID) {
    // A request that was never answered has to be refused, not disconnected.
    if let answer = links[id]?.answer {
      links[id]?.answer = nil
      answer(false)
    }
    manager?.disconnect(from: id)
    links[id] = nil
  }

  /// A phone that locks while its owner waits or thinks would drop off the radio.
  private func updateIdleTimer() {
    UIApplication.shared.isIdleTimerDisabled = isBusy
  }

  /// iOS suspends the app at once otherwise; this buys about 30 seconds.
  @objc private func enteredBackground() {
    guard isBusy, background == .invalid else { return }
    background = UIApplication.shared.beginBackgroundTask(withName: "match") { [weak self] in
      self?.endBackgroundTask()
    }
  }

  @objc private func endBackgroundTask() {
    guard background != .invalid else { return }
    UIApplication.shared.endBackgroundTask(background)
    background = .invalid
  }

  // MARK: - Helpers

  private func data(_ value: Any?) -> Data {
    Data((value as? String ?? "").utf8)
  }

  private func send(_ method: String, _ fields: [String: Any]) {
    var event = fields
    event["method"] = method
    eventSink?(event)
  }

  private static func finish(_ error: Error?, _ result: @escaping FlutterResult, _ value: Any? = nil) {
    DispatchQueue.main.async {
      guard let error = error as NSError? else { return result(value) }
      let (code, name) = playServicesStatus(error)
      fail(code, name, result)
    }
  }

  private static func fail(_ code: Int, _ name: String, _ result: FlutterResult) {
    result(FlutterError(code: "Failure", message: "\(code): \(name)", details: nil))
  }

  /// GNCErrorCode -> ConnectionsStatusCodes of Google Play services, which is
  /// what P2PService reads out of the error message.
  private static func playServicesStatus(_ error: NSError) -> (Int, String) {
    guard error.domain == "com.google.nearby.connections.error" else {
      return (13, "ERROR \(error.localizedDescription)")
    }
    switch error.code {
    case 1: return (8009, "STATUS_OUT_OF_ORDER_API_CALL")
    case 2: return (8008, "STATUS_ALREADY_HAVE_ACTIVE_STRATEGY")
    case 3: return (8001, "STATUS_ALREADY_ADVERTISING")
    case 4: return (8002, "STATUS_ALREADY_DISCOVERING")
    case 6: return (8012, "STATUS_ENDPOINT_IO_ERROR")
    case 7: return (8011, "STATUS_ENDPOINT_UNKNOWN")
    case 8: return (8004, "STATUS_CONNECTION_REJECTED")
    case 9: return (8003, "STATUS_ALREADY_CONNECTED_TO_ENDPOINT")
    case 10: return (8005, "STATUS_NOT_CONNECTED_TO_ENDPOINT")
    case 11, 12, 13, 17: return (8007, "STATUS_RADIO_ERROR")
    default: return (13, "ERROR")
    }
  }
}

extension NearbyConnectionsPlugin: FlutterStreamHandler {
  public func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    eventSink = events
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }
}

extension NearbyConnectionsPlugin: AdvertiserDelegate {
  public func advertiser(
    _ advertiser: Advertiser, didReceiveConnectionRequestFrom endpointID: EndpointID,
    with context: Data, connectionRequestHandler: @escaping (Bool) -> Void
  ) {
    links[endpointID] = Link(role: .advertiser, name: String(decoding: context, as: UTF8.self))
    // The question to the user comes with the verification code, right after this.
    connectionRequestHandler(true)
  }
}

extension NearbyConnectionsPlugin: DiscovererDelegate {
  public func discoverer(
    _ discoverer: Discoverer, didFind endpointID: EndpointID, with context: Data
  ) {
    let name = String(decoding: context, as: UTF8.self)
    foundNames[endpointID] = name
    send(
      "dis.onEndpointFound",
      ["endpointId": endpointID, "endpointName": name, "serviceId": serviceId])
  }

  public func discoverer(_ discoverer: Discoverer, didLose endpointID: EndpointID) {
    send("dis.onEndpointLost", ["endpointId": endpointID])
  }
}

extension NearbyConnectionsPlugin: ConnectionManagerDelegate {
  public func connectionManager(
    _ connectionManager: ConnectionManager, didReceive verificationCode: String,
    from endpointID: EndpointID, verificationHandler: @escaping (Bool) -> Void
  ) {
    guard let link = links[endpointID] else { return verificationHandler(false) }
    links[endpointID]?.answer = verificationHandler
    send(
      "\(link.role.rawValue).onConnectionInitiated",
      [
        "endpointId": endpointID, "endpointName": link.name,
        "authenticationToken": verificationCode, "isIncomingConnection": link.role == .advertiser,
      ])
  }

  public func connectionManager(
    _ connectionManager: ConnectionManager, didChangeTo state: ConnectionState,
    for endpointID: EndpointID
  ) {
    guard let link = links[endpointID] else { return }
    let role = link.role.rawValue
    // Status codes are the indexes of the Dart enum: CONNECTED, REJECTED, ERROR.
    switch state {
    case .connecting:
      return
    case .connected:
      links[endpointID]?.isConnected = true
      send("\(role).onConnectionResult", ["endpointId": endpointID, "statusCode": 0])
    case .rejected:
      links[endpointID] = nil
      send("\(role).onConnectionResult", ["endpointId": endpointID, "statusCode": 1])
    case .disconnected:
      links[endpointID] = nil
      if link.isConnected {
        send("\(role).onDisconnected", ["endpointId": endpointID])
      } else {
        send("\(role).onConnectionResult", ["endpointId": endpointID, "statusCode": 2])
      }
    @unknown default:
      return
    }
  }

  public func connectionManager(
    _ connectionManager: ConnectionManager, didReceive data: Data, withID payloadID: PayloadID,
    from endpointID: EndpointID
  ) {
    // Type 1 is PayloadType.BYTES.
    send(
      "onPayloadReceived",
      [
        "endpointId": endpointID, "type": 1, "payloadId": payloadID,
        "bytes": FlutterStandardTypedData(bytes: data),
      ])
  }

  // AeroChess never sends streams or files, so a peer that does is ignored.
  public func connectionManager(
    _ connectionManager: ConnectionManager, didReceive stream: InputStream,
    withID payloadID: PayloadID, from endpointID: EndpointID,
    cancellationToken token: CancellationToken
  ) {
    token.cancel()
  }

  public func connectionManager(
    _ connectionManager: ConnectionManager, didStartReceivingResourceWithID payloadID: PayloadID,
    from endpointID: EndpointID, at localURL: URL, withName name: String,
    cancellationToken token: CancellationToken
  ) {
    token.cancel()
  }

  public func connectionManager(
    _ connectionManager: ConnectionManager, didReceiveTransferUpdate update: TransferUpdate,
    from endpointID: EndpointID, forPayload payloadID: PayloadID
  ) {}
}
