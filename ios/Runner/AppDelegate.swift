import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Dart's side: lib/data/platform/television.dart (kDeviceChannel).
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ComicCatcherDevice") else { return }
    let device = FlutterMethodChannel(name: "comiccatcher/device", binaryMessenger: registrar.messenger())
    device.setMethodCallHandler { call, result in
      switch call.method {
      // Settings > Maintenance: the volume holding a path
      // (lib/data/platform/disk_space.dart). Free: what the system would
      // make room for, as the Settings app counts it.
      case "diskSpace":
        guard let args = call.arguments as? [String: Any], let path = args["path"] as? String,
              let values = try? URL(fileURLWithPath: path).resourceValues(
                forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]),
              let free = values.volumeAvailableCapacityForImportantUsage, let total = values.volumeTotalCapacity
        else {
          result(nil)
          return
        }
        result(["free": Int(free), "total": total])
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
