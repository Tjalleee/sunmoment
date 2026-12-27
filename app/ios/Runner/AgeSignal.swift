// The App Store's age signal, the iOS twin of AgeSignalChannel.kt. Only in
// a build with the compilation condition AGE_SIGNAL, which
// tool/age_signal.py --apply sets together with the entitlement
// com.apple.developer.declared-age-range when kAgeSignal (lib/config.dart)
// is on. Without it this file is empty: the framework is not in the app.
#if AGE_SIGNAL
  // requiredRegulatoryFeatures is in the iOS 26.4 SDK: Xcode 26.4, which
  // brings Swift 6.3.
  #if !canImport(DeclaredAgeRange) || compiler(<6.3)
    #error("AGE_SIGNAL needs Xcode 26.4 or newer")
  #endif
  import DeclaredAgeRange
  import Flutter
  import UIKit

  /// Channel "app.sunmoment/age" (lib/data/age_signal.dart):
  /// - "required": does iOS say that sharing the age range is required for
  ///   this person? Shows nothing. False before iOS 26.4.
  /// - "signal": the age range. Dart calls it only after "required" said
  ///   yes: elsewhere the system would ask the person a question.
  /// Nothing is stored or logged; how the age was checked is not read.
  enum AgeSignalChannel {
    static func register(with messenger: FlutterBinaryMessenger) {
      FlutterMethodChannel(name: "app.sunmoment/age", binaryMessenger: messenger)
        .setMethodCallHandler { call, result in
          switch call.method {
          case "required":
            guard #available(iOS 26.4, *) else { return result(false) }
            Task { @MainActor in result(await required()) }
          case "signal":
            guard #available(iOS 26.4, *) else {
              return result(failure("unsupported"))
            }
            Task { @MainActor in result(await signal()) }
          default:
            result(FlutterMethodNotImplemented)
          }
        }
    }

    private static func failure(_ code: String) -> FlutterError {
      FlutterError(code: code, message: nil, details: nil)
    }

    @available(iOS 26.4, *)
    @MainActor
    private static func required() async -> Any {
      do {
        let features = try await AgeRangeService.shared.requiredRegulatoryFeatures
        return features.contains(.declaredAgeRangeRequired)
      } catch {
        return failure("retry")
      }
    }

    @available(iOS 26.4, *)
    @MainActor
    private static func signal() async -> Any {
      guard let screen = topScreen() else { return failure("retry") }
      do {
        let response = try await AgeRangeService.shared.requestAgeRange(
          ageGates: 13, 16, 18, in: screen)
        switch response {
        case .sharing(let range):
          var reply: [String: Any] = ["state": "shared"]
          if let lower = range.lowerBound { reply["lower"] = lower }
          if let upper = range.upperBound { reply["upper"] = upper }
          return reply
        case .declinedSharing:
          return ["state": "notShared"]
        @unknown default:
          return ["state": "notShared"]
        }
      } catch AgeRangeService.Error.notAvailable {
        // Also what iOS says when the person chose not to share: do not
        // ask the same person again in this start of the app.
        return ["state": "notShared"]
      } catch AgeRangeService.Error.invalidRequest {
        return failure("unsupported")
      } catch {
        return failure("retry")
      }
    }

    /// The screen in front, for the system's own sheet.
    @MainActor
    private static func topScreen() -> UIViewController? {
      let scenes = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .filter { $0.activationState == .foregroundActive }
      var top = scenes.flatMap(\.windows).first(where: \.isKeyWindow)?
        .rootViewController
      while let next = top?.presentedViewController { top = next }
      return top
    }
  }
#endif
