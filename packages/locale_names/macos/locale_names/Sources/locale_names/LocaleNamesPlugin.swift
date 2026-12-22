import Cocoa
import FlutterMacOS

public class LocaleNamesPlugin: NSObject, FlutterPlugin {
  private static let channelName = "trusttunnel/locale_names"

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: registrar.messenger)
    registrar.addMethodCallDelegate(LocaleNamesPlugin(), channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getLanguageNames":
      guard
        let arguments = call.arguments as? [String: Any],
        let tags = arguments["tags"] as? [String]
      else {
        result(
          FlutterError(
            code: "invalid_arguments",
            message: "Argument 'tags' is required.",
            details: nil
          )
        )
        return
      }

      var names: [String: String] = [:]
      for tag in tags {
        if let name = Self.languageName(for: tag) {
          names[tag] = name
        }
      }
      result(names)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func languageName(for tag: String) -> String? {
    let locale = Locale(identifier: tag)
    return locale.localizedString(forIdentifier: tag)
  }
}
