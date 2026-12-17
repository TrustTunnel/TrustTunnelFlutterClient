import BackgroundTasks
import Flutter
import shared_preferences_foundation
import UIKit
import vpn_plugin

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let subscriptionTaskId = "com.adguard.TrustTunnel.subscription-refresh"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    BGTaskScheduler.shared.register(forTaskWithIdentifier: subscriptionTaskId, using: .main) { [weak self] task in
      guard let self, let refresh = task as? BGAppRefreshTask else {
        task.setTaskCompleted(success: false)
        return
      }
      self.runSubscriptionRefresh(refresh)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    let registry = engineBridge.pluginRegistry
    GeneratedPluginRegistrant.register(with: registry)
    if let registrar = registry.registrar(forPlugin: "SubscriptionBackgroundScheduler") {
      configureSubscriptionChannel(registrar.messenger())
    }
  }

  private func scheduleSubscriptionRefresh(at date: Date?) throws {
    guard let date else {
      BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: subscriptionTaskId)
      return
    }
    let request = BGAppRefreshTaskRequest(identifier: subscriptionTaskId)
    request.earliestBeginDate = date
    try BGTaskScheduler.shared.submit(request)
  }

  private func configureSubscriptionChannel(
    _ messenger: FlutterBinaryMessenger,
    onCompleted: ((Bool) -> Void)? = nil
  ) {
    let channel = FlutterMethodChannel(name: subscriptionTaskId, binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, reply in
      switch call.method {
      case "schedule":
        let date = (call.arguments as? NSNumber).map {
          Date(timeIntervalSince1970: $0.doubleValue / 1_000)
        }
        do {
          try self?.scheduleSubscriptionRefresh(at: date)
          reply(nil)
        } catch {
          reply(FlutterError(code: "schedule_failed", message: nil, details: nil))
        }
      case "complete":
        guard let onCompleted else {
          reply(FlutterMethodNotImplemented)
          return
        }
        reply(nil)
        DispatchQueue.main.async { onCompleted(call.arguments as? Bool ?? false) }
      default:
        reply(FlutterMethodNotImplemented)
      }
    }
  }

  private func runSubscriptionRefresh(_ task: BGAppRefreshTask) {
    // If iOS expires the engine, leave a later opportunity to recheck the database.
    do {
      try scheduleSubscriptionRefresh(at: Date().addingTimeInterval(300))
    } catch {
      NSLog("Unable to schedule a follow-up subscription refresh")
    }

    let engine = FlutterEngine(name: subscriptionTaskId, project: nil, allowHeadlessExecution: true)
    let started = engine.run(
      withEntrypoint: "subscriptionIosBackgroundEntry",
      libraryURI: "package:trusttunnel/feature/server/subscription/background/subscription_background_worker.dart"
    )
    guard started else {
      task.setTaskCompleted(success: false)
      return
    }

    var finished = false
    let finish: (Bool) -> Void = { [weak task] success in
      guard !finished else { return }
      finished = true
      task?.expirationHandler = nil
      task?.setTaskCompleted(success: success)
      engine.destroyContext()
    }
    task.expirationHandler = { DispatchQueue.main.async { finish(false) } }
    if let registrar = engine.registrar(forPlugin: "SharedPreferencesPlugin") {
      SharedPreferencesPlugin.register(with: registrar)
    }
    VpnPlugin.registerSubscription(with: engine.binaryMessenger)
    configureSubscriptionChannel(engine.binaryMessenger, onCompleted: finish)
  }
}
