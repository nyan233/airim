import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AirIMState") else {
      return
    }
    let stateChannel = FlutterMethodChannel(name: "io.github.nyan233.airim/state", binaryMessenger: registrar.messenger())
    let notifications = FlutterMethodChannel(name: "airim/notifications", binaryMessenger: registrar.messenger())
    notifications.setMethodCallHandler { call, result in
      guard call.method == "clearRemote", let ref = call.arguments as? String,
            ref.hasPrefix("chat-") else { return result(FlutterMethodNotImplemented) }
      // APNs identifiers are strings managed by the OS. The local plugin
      // can only cancel the numeric IDs that it issued itself.
      let center = UNUserNotificationCenter.current()
      center.getDeliveredNotifications { delivered in
        let ids = delivered.compactMap { item -> String? in
          let request = item.request
          guard request.trigger is UNPushNotificationTrigger,
                request.content.threadIdentifier == ref else { return nil }
          return request.identifier
        }
        if !ids.isEmpty { center.removeDeliveredNotifications(withIdentifiers: ids) }
        DispatchQueue.main.async { result(nil) }
      }
    }
    stateChannel.setMethodCallHandler { call, result in
      guard call.method == "excludeFromBackup" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let path = call.arguments as? String, !path.isEmpty else {
        result(FlutterError(code: "invalid_path", message: "Missing state directory", details: nil))
        return
      }
      var directory = URL(fileURLWithPath: path, isDirectory: true)
      var properties = URLResourceValues()
      properties.isExcludedFromBackup = true
      do {
        try directory.setResourceValues(properties)
        result(nil)
      } catch {
        result(FlutterError(code: "backup_exclusion_failed", message: error.localizedDescription, details: nil))
      }
    }
  }
}
