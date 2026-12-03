import Flutter
import UIKit

/// Phần native iOS của XPromo (cùng kênh với bản Android): lưu trạng thái (UserDefaults "xpromo"),
/// kiểm tra app đã cài qua URL scheme (app nguồn khai báo `LSApplicationQueriesSchemes`), mở app / App Store.
public class XPromoPlugin: NSObject, FlutterPlugin {
  private let defaults = UserDefaults(suiteName: "xpromo") ?? .standard

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "com.huanhuynh.xpromo", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(XPromoPlugin(), channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "packageName":
      result(Bundle.main.bundleIdentifier)
    case "prefs":
      var out: [String: Any] = [:]
      for (k, v) in defaults.dictionaryRepresentation() where k.hasPrefix(Self.prefix) {
        out[String(k.dropFirst(Self.prefix.count))] = v
      }
      result(out)
    case "prefsPut":
      guard let key = args["key"] as? String else { result(nil); return }
      let value = args["value"]
      if value == nil || value is NSNull {
        defaults.removeObject(forKey: Self.prefix + key)
      } else {
        defaults.set(value, forKey: Self.prefix + key)
      }
      result(nil)
    case "installed":
      let schemes = args["schemes"] as? [String: String] ?? [:]
      var out: [String] = []
      for (id, scheme) in schemes {
        if let url = URL(string: scheme + "://"), UIApplication.shared.canOpenURL(url) { out.append(id) }
      }
      result(out)
    case "launch":
      guard let scheme = args["scheme"] as? String, let url = URL(string: scheme + "://") else { result(false); return }
      UIApplication.shared.open(url, options: [:]) { ok in result(ok) }
    case "open":
      let link = (args["web"] as? String) ?? (args["market"] as? String)
      guard let link, let url = URL(string: link) else { result(false); return }
      UIApplication.shared.open(url, options: [:]) { ok in result(ok) }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Khoá trong UserDefaults được thêm tiền tố để không đụng khoá của app chủ.
  private static let prefix = "xpromo."
}
