import AnyThinkSDK
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var lifecycleChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(reportTermination),
      name: UIApplication.willTerminateNotification,
      object: application
    )
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    lifecycleChannel = FlutterMethodChannel(
      name: "shortflick/lifecycle",
      binaryMessenger: messenger
    )
    let cacheChannel = FlutterMethodChannel(name: "shortflick/cache", binaryMessenger: messenger)
    cacheChannel.setMethodCallHandler { call, result in
      guard call.method == "getDirectory" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let path = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?.path else {
        result(FlutterError(code: "cache_unavailable", message: "Cache directory is unavailable.", details: nil))
        return
      }
      result(path)
    }
    let adMixChannel = FlutterMethodChannel(
      name: "com.shortflick.playlets/topon_mix",
      binaryMessenger: messenger
    )
    adMixChannel.setMethodCallHandler { call, result in
      guard call.method == "pickWinner" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let arguments = call.arguments as? [String: Any]
      let placements = arguments?["placements"] as? [String] ?? []
      var seen = Set<String>()
      let candidates = placements.filter {
        !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && seen.insert($0).inserted
      }
      guard !candidates.isEmpty else {
        result(nil)
        return
      }
      let infos = candidates.map { ATCustomContentInfo(infoWithContentString: $0, contentObject: NSNull()) }
      let review: ATCustomContentInfo? = ATSDKGlobalSetting.sharedManager().customContentReviewResult(infos)
      let winner = review?.customContentString
      result(winner.flatMap { candidates.contains($0) ? $0 : nil })
    }
  }

  @objc private func reportTermination() {
    lifecycleChannel?.invokeMethod("terminate", arguments: nil)
  }
}
