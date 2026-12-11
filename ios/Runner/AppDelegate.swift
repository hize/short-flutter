import AnyThinkSDK
import Flutter
import StoreKit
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
    let reviewChannel = FlutterMethodChannel(name: "shortflick/review", binaryMessenger: messenger)
    reviewChannel.setMethodCallHandler { call, result in
      guard call.method == "rate" || call.method == "review" else {
        result(FlutterMethodNotImplemented)
        return
      }
      if call.method == "review",
         let id = call.arguments as? String, !id.isEmpty, id.allSatisfy(\.isNumber),
         let url = URL(string: "https://apps.apple.com/app/id\(id)?action=write-review") {
        UIApplication.shared.open(url)
      } else if let scene = UIApplication.shared.connectedScenes
        .compactMap({ $0 as? UIWindowScene })
        .first(where: { $0.activationState == .foregroundActive }) {
        SKStoreReviewController.requestReview(in: scene)
      }
      result(nil)
    }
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
