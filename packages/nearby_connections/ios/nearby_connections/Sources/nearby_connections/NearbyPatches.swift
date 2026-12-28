import Foundation

/// Fixes for bugs in google/nearby that break a match or the next one.
enum NearbyPatches {
  /// The socket being closed. Only touched on Nearby's Bluetooth queue.
  private static var closingSocket: AnyObject?

  static func install() {
    endPendingWrites()
    waitForOldListener()
  }

  /// Nearby waits for every Bluetooth write without a time limit. If the other
  /// phone drops out in the middle of one, nothing ends the wait, and all later
  /// calls hang until the app is restarted.
  private static func endPendingWrites() {
    // Guest: a pending write is forgotten when the link is lost.
    typealias WithError = @convention(c) (AnyObject, Selector, NSError?) -> Void
    replace("GNSCentralPeerManager", "bleDisconnectedWithError:") { type, selector, original in
      let disconnected = unsafeBitCast(original, to: WithError.self)
      let endWrite = NSSelectorFromString("callDataWriteCompletionWithError:")
      guard let method = class_getInstanceMethod(type, endWrite) else { return nil }
      let end = unsafeBitCast(method_getImplementation(method), to: WithError.self)
      let block: @convention(block) (AnyObject, NSError?) -> Void = { manager, error in
        end(manager, endWrite, NSError(domain: NSPOSIXErrorDomain, code: Int(ENOTCONN)))
        disconnected(manager, selector, error)
      }
      return block
    }

    // Host: queued writes are tried once more on closing, then forgotten.
    // Reporting them as sent ends them; the closed socket reports the loss.
    typealias WithSocket = @convention(c) (AnyObject, Selector, AnyObject) -> Void
    replace("GNSPeripheralManager", "socketDidDisconnect:") { _, selector, original in
      let didDisconnect = unsafeBitCast(original, to: WithSocket.self)
      let block: @convention(block) (AnyObject, AnyObject) -> Void = { manager, socket in
        closingSocket = socket
        didDisconnect(manager, selector, socket)
        closingSocket = nil
      }
      return block
    }
    typealias Update = @convention(c) (AnyObject, Selector, NSData, AnyObject) -> ObjCBool
    replace("GNSPeripheralManager", "updateOutgoingCharacteristic:onSocket:") {
      _, selector, original in
      let update = unsafeBitCast(original, to: Update.self)
      let block: @convention(block) (AnyObject, NSData, AnyObject) -> ObjCBool = {
        manager, data, socket in
        socket === closingSocket ? true : update(manager, selector, data, socket)
      }
      return block
    }
  }

  /// The Wi-Fi listener closes in the background, and until then a new one is
  /// refused without an error. A host that restarts right after losing its guest
  /// would only be visible over Bluetooth.
  private static func waitForOldListener() {
    typealias Flag = @convention(c) (AnyObject, Selector) -> ObjCBool
    replace("GNCNWFramework", "isListeningForAnyService") { _, selector, original in
      let isListening = unsafeBitCast(original, to: Flag.self)
      let block: @convention(block) (AnyObject) -> ObjCBool = { framework in
        // Called on a Nearby thread, never on the main one.
        for _ in 0..<100 {
          // Without the pool, the check itself would keep the old listener alive.
          let busy = autoreleasepool { isListening(framework, selector).boolValue }
          if !busy { return false }
          usleep(10_000)
        }
        return true
      }
      return block
    }
  }

  private static func replace(
    _ className: String, _ name: String, with make: (AnyClass, Selector, IMP) -> Any?
  ) {
    let selector = NSSelectorFromString(name)
    guard let type = NSClassFromString(className),
      let method = class_getInstanceMethod(type, selector),
      let block = make(type, selector, method_getImplementation(method))
    else { return assertionFailure("google/nearby changed: \(className) \(name)") }
    method_setImplementation(method, imp_implementationWithBlock(block))
  }
}
