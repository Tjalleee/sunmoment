import Flutter
import Foundation
import Security

// KOPPEL-3 on iOS: the HomeWizard P1 meter over API v2 (HTTPS in the home
// wifi), through iOS itself (URLSession), as the owner decided ("Versleuteling
// op iOS", internal notes). Dart: lib/devices/readers/homewizard_v2.dart,
// channel "app.sunmoment/homewizard".
//
// The same check as the app does on Android (homewizard_cert.dart), done
// here BEFORE iOS sends a byte of HTTP:
//   1. the certificate the meter shows must chain to HomeWizard's own
//      "Appliance Access CA" (and to nothing else: anchors only that CA);
//   2. it must be valid now (iOS checks dates and the RSA signature);
//   3. its common name must be `appliance/p1dongle/<12 hex>`, and, once
//      linked, carry the same serial as before.
// Anything else: the challenge is cancelled, the request never leaves.
// Dart checks the same certificate again afterwards (checkHomeWizardP1Cert).
// Only home-network IP addresses; no redirects; at most 64 KB; GET, plus
// the one POST of /api/user the docs prescribe for the token.
enum HomeWizardHttps {
  /// HomeWizard "Appliance Access CA", the same PEM as kHomeWizardCaPem.
  private static let caBase64 =
    "MIIDITCCAgkCFDn7cwYLioTM3VxdAygLl/Px9ovFMA0GCSqGSIb3DQEBCwUAME0xCzAJBgNVBAYTAk5MMQswCQYDVQQIDAJaSDETMBEGA1UECgwKSG9tZVdpemFyZDEcMBoGA1UEAwwTQXBwbGlhbmNlIEFjY2VzcyBDQTAeFw0yMTEyMTgxOTEyMTJaFw0zMTEyMTYxOTEyMTJaME0xCzAJBgNVBAYTAk5MMQswCQYDVQQIDAJaSDETMBEGA1UECgwKSG9tZVdpemFyZDEcMBoGA1UEAwwTQXBwbGlhbmNlIEFjY2VzcyBDQTCCASIwDQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBAPBIvW8NRffqdvzHZY0M32fQHiGmpJgNGhiaQmpJfRDhT9yihM0S/hYcN8IqnfrMqoCQb/56Ub0+dZizmtfcGsE+Lpm1K1znkWqSDlpnuTNOb70TrsxBmbFuNOZQEi/xOjzT2j98wT0GSfxz1RVq6lZhDRRzxoe08+Xo4+ttUGanfOggJi0BXygeFEVBpbctVVJ9EgqeEE9itjcMlcxMe1QN14f8hCcOnId+9PSsdmyUCLrTB0FVYrbNfbJPk/vMU57fu6swBjWhYBxPx9ZhFy+7WnPR9BFg4seHNVQIqZNrf1YwBXlmZQIL32SRPaiH/+AVNMrYGXBvncY0Km6ZHIMCAwEAATANBgkqhkiG9w0BAQsFAAOCAQEA6ybM8xm0PCXg8Rr/q0v1vPxQy44PmwXTDj0er2vW4ZMiEwXZCp0Kk2K16KJYz4iJyfiQk8ikAIMiRSbyXzmyQ7XmL1O4l4d8E1Pg8EImvcyoBxFhd0Lq7VKriLc8Bw8SXbahPMGT+Y8Yz0uIsLAYVwlkLfgppVPmBaLDQautcQnI8WxPvCIQf5anyzgAyJC5ac6/CkB+iyPcuWcG3RMYvXnC0QoTlRa5YMlEFweVDlT2C/MdDyOxiAD/H1EP/eaySnU0zsxyD0yNFRKsQfQ+UJEPd2GS1AGA1lTyCGdyYj/Gghrusw0hM4rYXQSERWGF0mpEnuJ+7bHDolHu0rzgTQ=="

  static let maxBytes = 64 * 1024

  static func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    guard call.method == "request" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard let args = call.arguments as? [String: Any],
      let host = args["host"] as? String,
      let port = args["port"] as? Int, port > 0, port < 65536,
      let path = args["path"] as? String, path.hasPrefix("/api/")
    else {
      result(FlutterError(code: "args", message: "request", details: nil))
      return
    }
    guard isPrivateAddress(host) else {
      result(FlutterError(code: "notPrivate", message: nil, details: nil))
      return
    }
    let createUser = (args["createUser"] as? Bool ?? false) && path == "/api/user"
    let serial = (args["serial"] as? String)?.lowercased()
    let token = args["token"] as? String
    let seconds = max(1.0, min(30.0, (args["timeoutMs"] as? Double ?? 5000) / 1000))

    // Open points 16 Nov (cycle 2 round 7, open 2): an IPv6 address (only
    // fd00::/8 passes isPrivateAddress, so never a zone id) goes in square
    // brackets in a URL (RFC 3986 §3.2.2). Built as text: whether
    // URLComponents.host adds the brackets itself differs between iOS
    // versions. IPv4 is built as before.
    let built: URL?
    if host.contains(":") {
      built = URL(string: "https://[\(host)]:\(port)\(path)")
    } else {
      var parts = URLComponents()
      parts.scheme = "https"
      parts.host = host
      parts.port = port
      parts.path = path
      built = parts.url
    }
    guard let url = built else {
      result(FlutterError(code: "args", message: "url", details: nil))
      return
    }
    var request = URLRequest(url: url)
    request.httpMethod = createUser ? "POST" : "GET"
    request.setValue("2", forHTTPHeaderField: "X-Api-Version")
    if let token = token {
      request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    }
    if createUser {
      request.setValue("application/json", forHTTPHeaderField: "Content-Type")
      request.httpBody = Data("{\"name\":\"local/sunmoment\"}".utf8)
    }

    let config = URLSessionConfiguration.ephemeral
    config.requestCachePolicy = .reloadIgnoringLocalCacheData
    config.urlCache = nil
    config.httpCookieStorage = nil
    config.httpShouldSetCookies = false
    config.connectionProxyDictionary = [:]
    config.timeoutIntervalForRequest = seconds
    config.timeoutIntervalForResource = seconds
    let check = CertCheck(serial: serial)
    let session = URLSession(configuration: config, delegate: check, delegateQueue: nil)
    session.dataTask(with: request) { data, response, error in
      session.finishTasksAndInvalidate()
      let answer: Any
      if let http = response as? HTTPURLResponse, error == nil,
        let leaf = check.leafDer, let got = check.serial
      {
        let body = data ?? Data()
        if body.count > maxBytes {
          answer = FlutterError(code: "tooBig", message: nil, details: nil)
        } else {
          answer = [
            "status": http.statusCode,
            "body": FlutterStandardTypedData(bytes: body),
            "cert": FlutterStandardTypedData(bytes: leaf),
            "serial": got,
          ] as [String: Any]
        }
      } else if check.refused {
        answer = FlutterError(code: "cert", message: nil, details: nil)
      } else {
        // Only the kind of error (a number), never the address.
        let code = (error as NSError?)?.code ?? 0
        answer = FlutterError(
          code: code == NSURLErrorTimedOut ? "timeout" : "network",
          message: "URLSession \(code)", details: nil)
      }
      DispatchQueue.main.async { result(answer) }
    }.resume()
  }

  /// Home-network IP addresses only (isPrivateHost in device_reader.dart);
  /// Dart has already turned a `.local` name into one.
  static func isPrivateAddress(_ host: String) -> Bool {
    var v4 = in_addr()
    if inet_pton(AF_INET, host, &v4) == 1 {
      let b = withUnsafeBytes(of: &v4) { Array($0) }
      return b[0] == 10 || (b[0] == 172 && b[1] >= 16 && b[1] <= 31)
        || (b[0] == 192 && b[1] == 168) || (b[0] == 169 && b[1] == 254)
    }
    var v6 = in6_addr()
    if inet_pton(AF_INET6, host, &v6) == 1 {
      let b = withUnsafeBytes(of: &v6) { Array($0) }
      return b[0] == 0xfd
    }
    return false
  }

  /// HomeWizard's CA as a certificate; nil only if the constant is broken.
  static let ca: SecCertificate? = {
    guard let der = Data(base64Encoded: caBase64) else { return nil }
    return SecCertificateCreateWithData(nil, der as CFData)
  }()

  /// Checks the certificate the meter showed (the leaf of [trust]): its
  /// own trust object is re-pointed at HomeWizard's CA only. Returns the
  /// serial (lower case) or nil.
  static func check(_ trust: SecTrust, leaf: SecCertificate, serial: String?) -> String? {
    guard let ca = ca else { return nil }
    // Basic X.509: chain, dates and signatures; no host name (the meter's
    // name is `appliance/…`, not its address).
    guard SecTrustSetPolicies(trust, SecPolicyCreateBasicX509()) == errSecSuccess,
      SecTrustSetAnchorCertificates(trust, [ca] as CFArray) == errSecSuccess,
      SecTrustSetAnchorCertificatesOnly(trust, true) == errSecSuccess
    else { return nil }
    var error: CFError?
    guard SecTrustEvaluateWithError(trust, &error) else { return nil }
    var name: CFString?
    guard SecCertificateCopyCommonName(leaf, &name) == errSecSuccess,
      let cn = (name as String?)?.lowercased()
    else { return nil }
    let prefix = "appliance/p1dongle/"
    guard cn.hasPrefix(prefix) else { return nil }
    let got = String(cn.dropFirst(prefix.count))
    let hex = Set("0123456789abcdef")
    guard got.count == 12, got.allSatisfy({ hex.contains($0) }) else { return nil }
    if let serial = serial, serial != got { return nil }
    return got
  }
}

/// The URLSession delegate: the certificate check, and no redirects.
private final class CertCheck: NSObject, URLSessionTaskDelegate {
  private let wanted: String?
  private(set) var leafDer: Data?
  private(set) var serial: String?
  private(set) var refused = false

  init(serial: String?) {
    wanted = serial
  }

  func urlSession(
    _ session: URLSession, task: URLSessionTask,
    didReceive challenge: URLAuthenticationChallenge,
    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
  ) {
    guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
      let trust = challenge.protectionSpace.serverTrust,
      let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate],
      let leaf = chain.first
    else {
      // No client certificates, no passwords: nothing else is answered.
      refused = true
      completionHandler(.cancelAuthenticationChallenge, nil)
      return
    }
    guard let got = HomeWizardHttps.check(trust, leaf: leaf, serial: wanted) else {
      refused = true
      completionHandler(.cancelAuthenticationChallenge, nil)
      return
    }
    leafDer = SecCertificateCopyData(leaf) as Data
    serial = got
    completionHandler(.useCredential, URLCredential(trust: trust))
  }

  func urlSession(
    _ session: URLSession, task: URLSessionTask,
    willPerformHTTPRedirection response: HTTPURLResponse,
    newRequest request: URLRequest,
    completionHandler: @escaping (URLRequest?) -> Void
  ) {
    completionHandler(nil)
  }
}
