import CryptoKit
import Flutter
import MessageUI
import Network
import Security
import StoreKit
import UIKit
import UniformTypeIdentifiers
import WidgetKit
// For setPluginRegistrantCallback: the "… aangezet" button in the morning
// message runs Dart in a background engine (notification_actions.dart).
import flutter_local_notifications
// The background refresh (BGAppRefreshTask, scheduler.dart: iosRefreshTask).
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Taps on a message reach the plugin (and so Dart), also while the app
    // is open (flutter_local_notifications README, "iOS setup").
    UNUserNotificationCenter.current().delegate = self
    // BGTaskScheduler only hands a task to an app that registered its
    // handler before launching ends (workmanager_apple README, UIScene
    // apps). The identifier is in Info.plist (BGTaskSchedulerPermittedIdentifiers).
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "app.sunmoment.refresh",
      earliestBeginInSeconds: NSNumber(value: 6 * 60 * 60))
    WorkmanagerPlugin.registerLaunchHandlers()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    // The background engines (a notification action, a background refresh)
    // need the plugins too (UIScene lifecycle variant from the READMEs),
    // and our own channels: the widget's redraw comes from there.
    FlutterLocalNotificationsPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
      SunMomentPlugin.registerIn(registry)
    }
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
      SunMomentPlugin.registerIn(registry)
    }
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    SunMomentPlugin.registerIn(engineBridge.pluginRegistry)
    // Only the app's own engine: a background engine has no screen and
    // plans with its own run.
    ClockObserver.start(engineBridge.pluginRegistry)
  }
}

/// The phone's time zone or clock changed (a flight, a manual change): Dart
/// plans the messages again (lib/background/scheduler.dart, clockChannel;
/// review 4, nr. 14). The iOS twin of ClockChangeReceiver.kt. iOS delivers
/// these while the app runs, and when it becomes active again after a
/// change in the background. A significant time change also comes at
/// midnight; one more run of the pipeline then does no harm.
enum ClockObserver {
  private static var channel: FlutterMethodChannel?
  private static var observers: [NSObjectProtocol] = []

  static func start(_ registry: FlutterPluginRegistry) {
    guard channel == nil,
      let registrar = registry.registrar(forPlugin: "SunMomentClock")
    else { return }
    let clock = FlutterMethodChannel(
      name: "app.sunmoment/clock", binaryMessenger: registrar.messenger())
    channel = clock
    let names: [Notification.Name] = [
      .NSSystemTimeZoneDidChange,
      UIApplication.significantTimeChangeNotification,
    ]
    for name in names {
      observers.append(
        NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
          clock.invokeMethod("changed", arguments: nil)
        })
    }
  }
}

/// The app's own native side, the iOS twin of SystemChannel.kt,
/// MainActivity.kt (widget channel) and ShortcutSync.kt:
/// - "app.sunmoment/system": app info, share sheet, feedback mail, links,
///   the App Store's rating question, the app's settings, and the quick
///   action that opened the app (lib/feedback/system.dart);
/// - "app.sunmoment/widget": hands the widget's texts to the widget
///   extension and asks it to redraw (lib/background/widget_sync.dart);
/// - quick actions on the app icon from the list Dart writes ("zn_shortcuts").
/// Nothing here sends data anywhere by itself.
class SunMomentPlugin: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate,
  MFMailComposeViewControllerDelegate, UIDocumentPickerDelegate
{
  /// The App Group shared with the widget extension (internal notes, 2e). It
  /// must be switched on for app.sunmoment0 and app.sunmoment0.widget.
  static let appGroup = "group.app.sunmoment0"

  /// What a quick action asked for ("morgen", "delen", "aan|day|id"),
  /// until Dart takes it (takeLaunchAction).
  static var pendingAction: String?

  /// Kept while a mail sheet is open (its delegate).
  private static var instances: [SunMomentPlugin] = []

  static func registerIn(_ registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SunMomentPlugin") else { return }
    register(with: registrar)
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = SunMomentPlugin()
    instances.append(instance)
    let system = FlutterMethodChannel(
      name: "app.sunmoment/system", binaryMessenger: registrar.messenger())
    system.setMethodCallHandler { call, result in instance.handleSystem(call, result) }
    let widget = FlutterMethodChannel(
      name: "app.sunmoment/widget", binaryMessenger: registrar.messenger())
    widget.setMethodCallHandler { call, result in instance.handleWidget(call, result) }
    let keychain = FlutterMethodChannel(
      name: "app.sunmoment/keychain", binaryMessenger: registrar.messenger())
    keychain.setMethodCallHandler { call, result in Keychain.handle(call, result) }
    // The household sync's encryption and the app's HTTPS: done by iOS
    // itself (lib/sync/crypto.dart, lib/data/os_http.dart).
    let crypto = FlutterMethodChannel(
      name: "app.sunmoment/crypto", binaryMessenger: registrar.messenger())
    crypto.setMethodCallHandler { call, result in SyncCrypto.handle(call, result) }
    let http = FlutterMethodChannel(
      name: "app.sunmoment/http", binaryMessenger: registrar.messenger())
    http.setMethodCallHandler { call, result in OsHttp.handle(call, result) }
    #if AGE_SIGNAL
      // The App Store's age signal (AgeSignal.swift; kAgeSignal, off).
      AgeSignalChannel.register(with: registrar.messenger())
    #endif
    // R13B (review 13 #1): finding the meter with the system's Bonjour
    // (lib/devices/discovery.dart); raw multicast needs an entitlement.
    let bonjour = FlutterMethodChannel(
      name: "app.sunmoment/bonjour", binaryMessenger: registrar.messenger())
    bonjour.setMethodCallHandler { call, result in BonjourSearch.handle(call, result) }
    // KOPPEL-3 on iOS: HomeWizard API v2 through URLSession with the
    // meter's certificate checked first (HomeWizardHttps.swift).
    let homewizard = FlutterMethodChannel(
      name: "app.sunmoment/homewizard", binaryMessenger: registrar.messenger())
    homewizard.setMethodCallHandler { call, result in HomeWizardHttps.handle(call, result) }
    registrar.addSceneDelegate(instance)
    // At start: the shortcuts and the widget match what was stored last.
    WidgetBridge.refresh()
    QuickActions.update()
  }

  // MARK: - System channel

  private func handleSystem(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "appInfo":
      result(Self.appInfo())
    case "phoneRegion":
      // Masterplan P11: Settings → Region, a hint for the country only.
      result((Locale.current as NSLocale).object(forKey: .countryCode) as? String)
    case "takeLaunchAction":
      result(Self.pendingAction)
      Self.pendingAction = nil
    case "openAppSettings":
      open(UIApplication.openSettingsURLString, result)
    case "openNotificationSettings":
      if #available(iOS 16.0, *) {
        open(UIApplication.openNotificationSettingsURLString, result)
      } else {
        open(UIApplication.openSettingsURLString, result)
      }
    case "keepScreenOn":
      // N1 machine1 (kMachineScreen): "Bij de machine" keeps the screen on
      // while it is open (UIApplication.isIdleTimerDisabled).
      UIApplication.shared.isIdleTimerDisabled = (args?["on"] as? Bool) == true
      result(true)
    case "secureScreen":
      // Review-001 (18 December 2026): iOS has no way to stop a screenshot.
      // False: nothing was blocked (Android sets FLAG_SECURE).
      result(false)
    case "openBatterySettings":
      // No such page on iOS.
      result(false)
    case "copySecret":
      // Group A, angle 9 (owner items, 17 November 2026): a pairing code on
      // the clipboard stays on this device (no Universal Clipboard) and is
      // gone after five minutes. UIPasteboard.setItems(_:options:), iOS 10+.
      // Dart falls back to the ordinary clipboard when this answers false.
      let text = args?["text"] as? String ?? ""
      if text.isEmpty {
        result(false)
      } else {
        UIPasteboard.general.setItems(
          [[UTType.utf8PlainText.identifier: text]],
          options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(300)])
        result(true)
      }
    case "clearSharedFiles":
      // Group A, angle 8: "Alles wissen" also removes the move file that
      // shareFile left in the temporary folder. Never fails.
      try? FileManager.default.removeItem(
        at: FileManager.default.temporaryDirectory.appendingPathComponent(
          "move", isDirectory: true))
      // Update 1 (u1house): and the picker's copies ("<bundle id>-Inbox").
      let tmp = FileManager.default.temporaryDirectory
      for name in (try? FileManager.default.contentsOfDirectory(atPath: tmp.path)) ?? []
      where name.hasSuffix("-Inbox") {
        try? FileManager.default.removeItem(at: tmp.appendingPathComponent(name))
      }
      result(true)
    case "share":
      share(
        subject: args?["subject"] as? String ?? "",
        text: args?["text"] as? String ?? "",
        email: args?["email"] as? String, result)
    case "shareFile":
      shareFile(
        name: args?["name"] as? String ?? "sunmoment.json",
        text: args?["text"] as? String ?? "",
        result)
    case "pickTextFile":
      pickTextFile(maxBytes: args?["maxBytes"] as? Int ?? 2 * 1024 * 1024, result)
    case "shareImage":
      // The month card as a picture (lib/ui/month_share.dart).
      shareImage(
        png: (args?["png"] as? FlutterStandardTypedData)?.data,
        subject: args?["subject"] as? String ?? "",
        text: args?["text"] as? String ?? "", result)
    case "requestReview", "openStoreListing":
      // The App Store decides whether the question shows. The store page
      // itself needs the app's Apple ID, which exists only once the app is
      // in App Store Connect (internal notes): until then the question.
      requestReview(result)
    case "openUrl":
      let url = args?["url"] as? String ?? ""
      // Only web pages: nothing else may be opened from Dart.
      if url.hasPrefix("https://") {
        open(url, result)
      } else {
        result(false)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func appInfo() -> [String: Any] {
    let info = Bundle.main.infoDictionary ?? [:]
    var system = utsname()
    uname(&system)
    let model = withUnsafePointer(to: &system.machine) {
      $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
    }
    return [
      "versionName": info["CFBundleShortVersionString"] as? String ?? "?",
      "versionCode": Int(info["CFBundleVersion"] as? String ?? "") ?? 0,
      // The Dart side reads the system version from this key (it is
      // printed as "ios: …" there).
      "android": "iOS \(UIDevice.current.systemVersion)",
      "sdk": 0,
      "device": "Apple \(model)",
    ]
  }

  private func open(_ string: String, _ result: @escaping FlutterResult) {
    guard let url = URL(string: string) else {
      result(false)
      return
    }
    UIApplication.shared.open(url, options: [:]) { ok in result(ok) }
  }

  /// The top view controller of the app's window, to present a sheet on.
  private static func presenter() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    let window = scene?.windows.first { $0.isKeyWindow } ?? scene?.windows.first
    var top = window?.rootViewController
    while let next = top?.presentedViewController { top = next }
    return top
  }

  /// With [email] (the feedback mail): the Mail sheet with the address,
  /// subject and text filled in; without Mail set up, a mailto: link (another
  /// mail app). Otherwise, or when that fails: the share sheet.
  private func share(
    subject: String, text: String, email: String?, _ result: @escaping FlutterResult
  ) {
    guard let presenter = Self.presenter() else {
      result(false)
      return
    }
    if let email = email, !email.isEmpty {
      if MFMailComposeViewController.canSendMail() {
        let mail = MFMailComposeViewController()
        mail.mailComposeDelegate = self
        mail.setToRecipients([email])
        mail.setSubject(subject)
        mail.setMessageBody(text, isHTML: false)
        presenter.present(mail, animated: true)
        result(true)
        return
      }
      var parts = URLComponents()
      parts.scheme = "mailto"
      parts.path = email
      parts.queryItems = [
        URLQueryItem(name: "subject", value: subject),
        URLQueryItem(name: "body", value: text),
      ]
      if let url = parts.url {
        UIApplication.shared.open(url, options: [:]) { ok in
          if ok {
            result(true)
          } else {
            self.shareSheet(subject: subject, text: text, on: presenter, result)
          }
        }
        return
      }
    }
    shareSheet(subject: subject, text: text, on: presenter, result)
  }

  private func shareSheet(
    subject: String, text: String, on presenter: UIViewController,
    _ result: @escaping FlutterResult
  ) {
    let sheet = UIActivityViewController(
      activityItems: [ShareText(subject: subject, text: text)], applicationActivities: nil)
    // iPad: the sheet is a popover and needs a place, or UIKit stops the app.
    if let popover = sheet.popoverPresentationController {
      popover.sourceView = presenter.view
      popover.sourceRect = CGRect(
        x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 0, height: 0)
      popover.permittedArrowDirections = []
    }
    presenter.present(sheet, animated: true)
    result(true)
  }

  // MARK: - "Naar een nieuwe telefoon" (lib/data/phone_move.dart)

  /// The file picker's caller, until the user picks or cancels.
  private var pickResult: FlutterResult?
  private var pickMax = 0

  /// Writes [text] to a file in the app's temporary folder and opens the
  /// share sheet with it (Mail, AirDrop, Save to Files). Only the newest
  /// file stays there.
  private func shareFile(name: String, text: String, _ result: @escaping FlutterResult) {
    guard let presenter = Self.presenter() else {
      result(false)
      return
    }
    // Only a plain file name: nothing can point outside the folder.
    let safe = String(name.filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "." })
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(
      "move", isDirectory: true)
    try? FileManager.default.removeItem(at: dir)
    do {
      try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
      let url = dir.appendingPathComponent(safe.isEmpty ? "sunmoment.json" : safe)
      try text.write(to: url, atomically: true, encoding: .utf8)
      let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
      // iPad: the sheet is a popover and needs a place, or UIKit stops the app.
      if let popover = sheet.popoverPresentationController {
        popover.sourceView = presenter.view
        popover.sourceRect = CGRect(
          x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 0, height: 0)
        popover.permittedArrowDirections = []
      }
      presenter.present(sheet, animated: true)
      result(true)
    } catch {
      result(false)
    }
  }

  /// The system's file picker (Files, iCloud Drive, a mail attachment saved
  /// there); the picked file's text, or nil.
  private func pickTextFile(maxBytes: Int, _ result: @escaping FlutterResult) {
    guard let presenter = Self.presenter() else {
      result(nil)
      return
    }
    // A picker that is still open: its caller gets nothing.
    pickResult?(nil)
    pickResult = result
    pickMax = maxBytes
    let picker = UIDocumentPickerViewController(
      forOpeningContentTypes: [.json, .plainText, .data], asCopy: true)
    picker.delegate = self
    picker.allowsMultipleSelection = false
    presenter.present(picker, animated: true)
  }

  func documentPicker(
    _ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]
  ) {
    let result = pickResult
    pickResult = nil
    guard let url = urls.first else {
      result?(nil)
      return
    }
    // Open points 16 Nov (cycle 2 round 6, open 2): too big, unreadable or
    // not UTF-8 text answers "unreadable", so the app can say so;
    // cancelling stays nil.
    // The size first: a film picked by mistake would otherwise be read into
    // memory whole, and iOS stops an app that takes that much.
    let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
    if size > pickMax {
      try? FileManager.default.removeItem(at: url)
      result?(FlutterError(code: "tooBig", message: nil, details: nil))
      return
    }
    let data = try? Data(contentsOf: url)
    // Update 1 (u1house, audit 30 dim. 20): the picker gave a copy
    // (asCopy) in this app's own Inbox folder: read once, then removed, so
    // the town, settings and logs do not stay in the app's container.
    try? FileManager.default.removeItem(at: url)
    // A-11 H4 (29 Nov 2026): a file larger than pickMax answers "tooBig",
    // so the app can say which of the two it is.
    if let data = data, data.count > pickMax {
      result?(FlutterError(code: "tooBig", message: nil, details: nil))
      return
    }
    guard let data = data, let text = String(data: data, encoding: .utf8)
    else {
      result?(FlutterError(code: "unreadable", message: nil, details: nil))
      return
    }
    result?(text)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    pickResult?(nil)
    pickResult = nil
  }

  /// The share sheet with a picture and its text. False without a picture.
  private func shareImage(
    png: Data?, subject: String, text: String, _ result: @escaping FlutterResult
  ) {
    guard let png = png, let image = UIImage(data: png),
      let presenter = Self.presenter()
    else {
      result(false)
      return
    }
    let sheet = UIActivityViewController(
      activityItems: [image, ShareText(subject: subject, text: text)],
      applicationActivities: nil)
    // iPad: the sheet is a popover and needs a place, or UIKit stops the app.
    if let popover = sheet.popoverPresentationController {
      popover.sourceView = presenter.view
      popover.sourceRect = CGRect(
        x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 0, height: 0)
      popover.permittedArrowDirections = []
    }
    presenter.present(sheet, animated: true)
    result(true)
  }

  func mailComposeController(
    _ controller: MFMailComposeViewController,
    didFinishWith result: MFMailComposeResult, error: Error?
  ) {
    controller.dismiss(animated: true)
  }

  private func requestReview(_ result: @escaping FlutterResult) {
    // R13B (review 13 #13): the scene is looked up inside the main-actor
    // task, so it never crosses into it (no Sendable warning).
    Task { @MainActor in
      let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      guard let scene = scenes.first(where: { $0.activationState == .foregroundActive })
      else {
        result(false)
        return
      }
      if #available(iOS 16.0, *) {
        AppStore.requestReview(in: scene)
      } else {
        SunMomentPlugin.legacyReview(scene)
      }
      result(true)
    }
  }

  /// iOS 15 only. Marked deprecated itself, so the deprecated StoreKit call
  /// inside gives no warning (review 13 #13).
  @available(iOS, deprecated: 16.0)
  @MainActor private static func legacyReview(_ scene: UIWindowScene) {
    SKStoreReviewController.requestReview(in: scene)
  }

  // MARK: - Widget channel

  private func handleWidget(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "update":
      WidgetBridge.refresh()
      QuickActions.update()
      result(nil)
    case "status":
      WidgetBridge.status(result)
    case "pin":
      // An app cannot put a widget on the Home Screen itself on iOS.
      result(false)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Scene events (quick actions)

  func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    // The app was started by a quick action.
    if let item = connectionOptions?.shortcutItem {
      return Self.take(item)
    }
    // Or by a tap on the widget.
    if let urls = connectionOptions?.urlContexts {
      return Self.take(urls.map { $0.url })
    }
    return false
  }

  /// A tap on the widget while the app runs or waits in the background.
  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool {
    Self.take(URLContexts.map { $0.url })
  }

  func windowScene(
    _ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem,
    completionHandler: @escaping (Bool) -> Void
  ) -> Bool {
    let handled = Self.take(shortcutItem)
    completionHandler(handled)
    return handled
  }

  func sceneWillResignActive(_ scene: UIScene) {
    // Leaving the app: the quick actions match this moment for the next
    // long press on the icon (Apple: set them when the app goes to the
    // background), and the widget has the newest texts.
    QuickActions.update()
    WidgetBridge.refresh()
  }

  private static func take(_ item: UIApplicationShortcutItem) -> Bool {
    guard let action = item.userInfo?["action"] as? String else { return false }
    pendingAction = action
    return true
  }

  /// The day the widget showed ("sunmoment://morgen",
  /// SunMomentWidget.swift), as the Android widget hands over. Any app can
  /// open such a link, so only a day to look at: nothing is logged or
  /// shared from a link. "sunmoment://open" only opens the app.
  static func dayAction(_ url: URL) -> String? {
    guard url.scheme == "sunmoment", let host = url.host,
      ["vandaag", "morgen", "beste"].contains(host)
    else { return nil }
    return host
  }

  private static func take(_ urls: [URL]) -> Bool {
    guard let action = urls.compactMap({ dayAction($0) }).first else { return false }
    pendingAction = action
    return true
  }
}

/// The text for the share sheet, with a subject for mail.
private class ShareText: NSObject, UIActivityItemSource {
  let subject: String
  let text: String
  init(subject: String, text: String) {
    self.subject = subject
    self.text = text
  }
  func activityViewControllerPlaceholderItem(_ controller: UIActivityViewController) -> Any {
    text
  }
  func activityViewController(
    _ controller: UIActivityViewController, itemForActivityType type: UIActivity.ActivityType?
  ) -> Any? {
    text
  }
  func activityViewController(
    _ controller: UIActivityViewController, subjectForActivityType type: UIActivity.ActivityType?
  ) -> String {
    subject
  }
}

/// R13B (review 13 #1): looks for a Bonjour service type on the home wifi
/// with NWBrowser (allowed by NSLocalNetworkUsageDescription and
/// NSBonjourServices; no multicast entitlement needed), for "ms"
/// milliseconds. Each service found is resolved to its address by a
/// short TCP connection, which is closed at once. Answers a list of
/// ["host": String, "port": Int, "txt": [String: String], "name": String]. All on the
/// main queue; nothing leaves the home network.
final class BonjourSearch {
  private static var running: [BonjourSearch] = []
  private let browser: NWBrowser
  private let result: FlutterResult
  private var connections: [NWConnection] = []
  private var found: [String: [String: Any]] = [:]
  private var done = false

  static func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    guard call.method == "browse", let args = call.arguments as? [String: Any],
      let type = args["type"] as? String
    else {
      result(FlutterMethodNotImplemented)
      return
    }
    let ms = args["ms"] as? Int ?? 5000
    let search = BonjourSearch(type: type, result: result)
    running.append(search)
    search.start(ms: ms)
  }

  private init(type: String, result: @escaping FlutterResult) {
    browser = NWBrowser(for: .bonjourWithTXTRecord(type: type, domain: nil), using: .tcp)
    self.result = result
  }

  private func start(ms: Int) {
    browser.browseResultsChangedHandler = { [weak self] results, _ in
      for item in results { self?.resolve(item) }
    }
    browser.stateUpdateHandler = { [weak self] state in
      // Local network access refused, or no wifi: what was found so far.
      if case .failed = state { self?.finish() }
    }
    browser.start(queue: .main)
    DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(ms)) { [weak self] in
      self?.finish()
    }
  }

  private func resolve(_ item: NWBrowser.Result) {
    guard !done, case .service(let name, _, _, _) = item.endpoint, found[name] == nil
    else { return }
    var txt: [String: String] = [:]
    if case .bonjour(let record) = item.metadata { txt = record.dictionary }
    found[name] = ["txt": txt, "name": name]
    let connection = NWConnection(to: item.endpoint, using: .tcp)
    connections.append(connection)
    connection.stateUpdateHandler = { [weak self, weak connection] state in
      guard case .ready = state, let self = self, let connection = connection else { return }
      if case .hostPort(let host, let port)? = connection.currentPath?.remoteEndpoint {
        var address: String?
        switch host {
        case .ipv4(let ip): address = "\(ip)"
        case .ipv6(let ip): address = "\(ip)"
        default: address = nil
        }
        if let address = address {
          // Without an interface suffix such as "%en0".
          self.found[name]?["host"] = address.components(separatedBy: "%")[0]
          self.found[name]?["port"] = Int(port.rawValue)
        }
      }
      connection.cancel()
    }
    connection.start(queue: .main)
  }

  private func finish() {
    guard !done else { return }
    done = true
    browser.cancel()
    for connection in connections { connection.cancel() }
    result(Array(found.values.filter { $0["host"] != nil }))
    BonjourSearch.running.removeAll { $0 === self }
  }
}

/// The household key (lib/sync/household.dart, KeychainVault): one generic
/// password per name, readable after the first unlock (the background
/// refresh needs it too) and on this device only. So it is not in an iCloud
/// or computer backup and does not move to another phone; after a restore
/// the app asks to link again. Nothing else is kept here.
enum Keychain {
  private static let service = "app.sunmoment.household"

  static func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    // R13B (review 13 #2/#3): every item of this service at once ("Opnieuw
    // beginnen", or a new install: iOS keeps Keychain items of a removed app).
    if call.method == "deleteAll" {
      let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: service,
      ]
      SecItemDelete(query as CFDictionary)
      result(nil)
      return
    }
    guard let args = call.arguments as? [String: Any],
      let name = args["name"] as? String
    else {
      result(FlutterError(code: "args", message: nil, details: nil))
      return
    }
    switch call.method {
    case "read":
      var query = base(name)
      query[kSecReturnData as String] = true
      query[kSecMatchLimit as String] = kSecMatchLimitOne
      var item: CFTypeRef?
      let status = SecItemCopyMatching(query as CFDictionary, &item)
      if status == errSecItemNotFound {
        result(nil)
      } else if status == errSecSuccess, let data = item as? Data,
        let text = String(data: data, encoding: .utf8)
      {
        result(text)
      } else {
        // For example locked before the first unlock: not "missing".
        result(FlutterError(code: "keychain", message: "\(status)", details: nil))
      }
    case "write":
      guard let value = args["value"] as? String else {
        result(false)
        return
      }
      let data = Data(value.utf8)
      let update: [String: Any] = [
        kSecValueData as String: data,
        kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
      ]
      var status = SecItemUpdate(base(name) as CFDictionary, update as CFDictionary)
      if status == errSecItemNotFound {
        var add = base(name)
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        status = SecItemAdd(add as CFDictionary, nil)
      }
      result(status == errSecSuccess)
    case "delete":
      SecItemDelete(base(name) as CFDictionary)
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func base(_ name: String) -> [String: Any] {
    [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: name,
    ]
  }
}

/// The cryptographic steps of the household sync, done by iOS itself
/// (product decision of 13 November 2026; Dart side: lib/sync/crypto.dart,
/// `AppleSyncCrypto`). Apple CryptoKit and SecRandomCopyBytes only, so
/// the app uses no encryption of its own on iOS.
///
/// The bytes must be the same as on Android (the Dart `cryptography`
/// package), or housemates cannot read each other:
///  * seal: AES-256-GCM, answer `nonce (12) | ciphertext | tag (16)`
///    (CryptoKit's `SealedBox.combined`);
///  * open: the same layout in; nil when it is not authentic;
///  * hmacSha256, sha256: 32 bytes;
///  * ecdhKeyPair, ecdh: P-256 (CryptoKit's P256.KeyAgreement), the
///    secret is the 32-byte X coordinate, as Android's KeyAgreement gives.
/// Every function gives the same answer for the same input (seal: when
/// the nonce is passed). RunnerTests.swift holds the vectors that
/// test/sync_crypto_test.dart checks against the Dart side.
enum SyncCrypto {
  static func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    func bytes(_ name: String) -> Data? {
      (args[name] as? FlutterStandardTypedData)?.data
    }
    func bad() {
      result(FlutterError(code: "args", message: call.method, details: nil))
    }
    switch call.method {
    case "seal":
      guard let key = bytes("key"), let plaintext = bytes("plaintext"),
        let aad = bytes("aad"),
        let sealed = seal(key: key, nonce: bytes("nonce"), plaintext: plaintext, aad: aad)
      else { return bad() }
      result(FlutterStandardTypedData(bytes: sealed))
    case "open":
      guard let key = bytes("key"), key.count == 32, let sealed = bytes("sealed"),
        let aad = bytes("aad")
      else { return bad() }
      // nil: not authentic (wrong key or household, changed, too short).
      if let clear = open(key: key, sealed: sealed, aad: aad) {
        result(FlutterStandardTypedData(bytes: clear))
      } else {
        result(nil)
      }
    case "hmacSha256":
      guard let key = bytes("key"), let data = bytes("data") else { return bad() }
      result(FlutterStandardTypedData(bytes: hmacSha256(key: key, data: data)))
    case "sha256":
      guard let data = bytes("data") else { return bad() }
      result(FlutterStandardTypedData(bytes: sha256(data)))
    case "nfc":
      // Back-up koppelsleutels (lib/data/backup_secrets.dart): the
      // passphrase in Unicode NFC before its key is derived, so an accent
      // typed as one sign or as a letter plus a mark gives the same key.
      // Encrypts nothing.
      guard let text = args["text"] as? String else { return bad() }
      result(text.precomposedStringWithCanonicalMapping)
    case "verifyEd25519":
      // Masterplan R4: the signed list of withdrawn rules (CryptoKit).
      guard let key = bytes("publicKey"), let data = bytes("data"),
        let sig = bytes("signature")
      else { return bad() }
      let pub = try? Curve25519.Signing.PublicKey(rawRepresentation: key)
      result(pub?.isValidSignature(sig, for: data) ?? false)
    case "random":
      guard let count = args["count"] as? Int, let out = random(count) else { return bad() }
      result(FlutterStandardTypedData(bytes: out))
    case "ecdhKeyPair":
      // SAFE-PAIR (lib/sync/invite.dart): one key pair per pairing.
      let (priv, pub) = ecdhKeyPair()
      result([
        "private": FlutterStandardTypedData(bytes: priv),
        "public": FlutterStandardTypedData(bytes: pub),
      ])
    case "ecdh":
      guard let priv = bytes("private"), let pub = bytes("public") else { return bad() }
      // nil: the peer's key is not a point of P-256 (or a key is malformed).
      if let secret = ecdh(privateKey: priv, peerPublicKey: pub) {
        result(FlutterStandardTypedData(bytes: secret))
      } else {
        result(nil)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// SAFE-PAIR: a new P-256 key pair: the private scalar (32 bytes) and
  /// the uncompressed public key (`04 | X | Y`, 65 bytes, X9.63).
  static func ecdhKeyPair() -> (Data, Data) {
    let k = P256.KeyAgreement.PrivateKey()
    return (k.rawRepresentation, k.publicKey.x963Representation)
  }

  /// SAFE-PAIR: the ECDH secret (the 32-byte X coordinate) of [privateKey]
  /// and the peer's uncompressed public key; CryptoKit checks that the
  /// peer's point lies on the curve. nil when a key is not valid.
  static func ecdh(privateKey: Data, peerPublicKey: Data) -> Data? {
    guard privateKey.count == 32, peerPublicKey.count == 65,
      let k = try? P256.KeyAgreement.PrivateKey(rawRepresentation: privateKey),
      let p = try? P256.KeyAgreement.PublicKey(x963Representation: peerPublicKey),
      let s = try? k.sharedSecretFromKeyAgreement(with: p)
    else { return nil }
    return s.withUnsafeBytes { Data($0) }
  }

  /// `nonce | ciphertext | tag`. Without [nonce] CryptoKit makes a new
  /// random one. nil: a key that is not 32 bytes or a nonce that is not 12.
  static func seal(key: Data, nonce: Data?, plaintext: Data, aad: Data) -> Data? {
    guard key.count == 32, nonce == nil || nonce?.count == 12 else { return nil }
    do {
      let n = try nonce.map { try AES.GCM.Nonce(data: $0) } ?? AES.GCM.Nonce()
      let box = try AES.GCM.seal(
        plaintext, using: SymmetricKey(data: key), nonce: n, authenticating: aad)
      return box.combined
    } catch {
      return nil
    }
  }

  static func open(key: Data, sealed: Data, aad: Data) -> Data? {
    guard key.count == 32, sealed.count >= 12 + 16,
      let box = try? AES.GCM.SealedBox(combined: sealed)
    else { return nil }
    return try? AES.GCM.open(box, using: SymmetricKey(data: key), authenticating: aad)
  }

  static func hmacSha256(key: Data, data: Data) -> Data {
    Data(HMAC<SHA256>.authenticationCode(for: data, using: SymmetricKey(data: key)))
  }

  static func sha256(_ data: Data) -> Data {
    Data(SHA256.hash(data: data))
  }

  static func random(_ count: Int) -> Data? {
    guard count > 0, count <= 1024 else { return nil }
    var out = [UInt8](repeating: 0, count: count)
    guard SecRandomCopyBytes(kSecRandomDefault, count, &out) == errSecSuccess else {
      return nil
    }
    return Data(out)
  }
}

/// The app's own HTTP requests, done by iOS (URLSession), so HTTPS is the
/// system's too (Dart side: lib/data/os_http.dart). Nothing is kept on the
/// phone: no cookies, no cache (an ephemeral session). Gzip is undone by
/// iOS.
///
/// Review R1 (16 Dec 2026): a redirect is followed only when Dart asked for it
/// ("follow"; netLogged never does), only for GET and HEAD, and only to the
/// same https origin ([sameOrigin]), at most "maxRedirects" times.
/// Otherwise the 3xx itself is the answer, so a write token or body never
/// goes to another host. Same rule as OsHttp.kt on Android.
///
/// Review R2: the answer is read up to "maxBytes" (after gzip, and a length
/// above it is refused before reading); past it the task is cancelled and
/// Dart gets "tooLarge".
enum OsHttp {
  /// The largest answer of any of the app's services (net_log.dart).
  static let defaultMaxBytes = 4 << 20

  /// One running request: what Dart asked for and what came so far.
  /// Only touched on the main queue (the session's delegate queue).
  final class Job {
    let id: Int?
    let method: String
    let follow: Bool
    let maxRedirects: Int
    let maxBytes: Int
    let result: FlutterResult
    var hops = 0
    var data = Data()
    var tooLarge = false

    init(id: Int?, method: String, follow: Bool, maxRedirects: Int, maxBytes: Int,
         result: @escaping FlutterResult) {
      self.id = id
      self.method = method
      self.follow = follow
      self.maxRedirects = maxRedirects
      self.maxBytes = maxBytes
      self.result = result
    }
  }

  private static let delegate = Delegate()

  private static let session: URLSession = {
    let config = URLSessionConfiguration.ephemeral
    config.requestCachePolicy = .reloadIgnoringLocalCacheData
    config.urlCache = nil
    config.httpCookieStorage = nil
    config.httpShouldSetCookies = false
    config.timeoutIntervalForRequest = 60
    // P032-2 (2026-11): without this, URLSession adds the user's own
    // language list (e.g. "nl-NL, en-GB;q=0.9") to every request; the
    // Android client sends none. "*" says nothing about the user.
    config.httpAdditionalHeaders = ["Accept-Language": "*"]
    return URLSession(configuration: config, delegate: delegate, delegateQueue: .main)
  }()

  /// The running requests by the id Dart gave them, so a time-out on the
  /// Dart side can cancel one (method "cancel"). Only touched on main.
  private static var running: [Int: URLSessionDataTask] = [:]

  /// The jobs by URLSession's own task number. Only touched on main.
  fileprivate static var jobs: [Int: Job] = [:]

  /// The same origin: https on both, the same host and port.
  static func sameOrigin(_ a: URL, _ b: URL) -> Bool {
    guard a.scheme?.lowercased() == "https", b.scheme?.lowercased() == "https",
      let ha = a.host?.lowercased(), let hb = b.host?.lowercased(), ha == hb
    else { return false }
    return (a.port ?? 443) == (b.port ?? 443)
  }

  /// Whether a redirect from [from] to [to] may be followed.
  static func mayFollow(
    from: URL, to: URL, method: String, follow: Bool, hops: Int, maxRedirects: Int
  ) -> Bool {
    follow && (method == "GET" || method == "HEAD") && hops < maxRedirects
      && sameOrigin(from, to)
  }

  static func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    if call.method == "cancel" {
      if let args = call.arguments as? [String: Any], let id = args["id"] as? Int {
        running.removeValue(forKey: id)?.cancel()
      }
      result(nil)
      return
    }
    guard call.method == "send" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard let args = call.arguments as? [String: Any],
      let text = args["url"] as? String, let url = URL(string: text),
      url.scheme == "https" || url.scheme == "http",
      let method = args["method"] as? String
    else {
      result(FlutterError(code: "args", message: "send", details: nil))
      return
    }
    var request = URLRequest(url: url)
    request.httpMethod = method
    for (name, value) in args["headers"] as? [String: String] ?? [:] {
      request.setValue(value, forHTTPHeaderField: name)
    }
    // P032-2: on the request too, so no default of the system fills it in.
    if request.value(forHTTPHeaderField: "Accept-Language") == nil {
      request.setValue("*", forHTTPHeaderField: "Accept-Language")
    }
    request.httpBody = (args["body"] as? FlutterStandardTypedData)?.data
    let id = args["id"] as? Int
    let asked = (args["maxBytes"] as? Int) ?? defaultMaxBytes
    let job = Job(
      id: id, method: method, follow: (args["follow"] as? Bool) == true,
      maxRedirects: (args["maxRedirects"] as? Int) ?? 5,
      maxBytes: min(max(asked, 1), defaultMaxBytes), result: result)
    let task = session.dataTask(with: request)
    jobs[task.taskIdentifier] = job
    if let id = id { running[id] = task }
    task.resume()
  }

  fileprivate static func finish(_ task: URLSessionTask, _ error: Error?) {
    guard let job = jobs.removeValue(forKey: task.taskIdentifier) else { return }
    if let id = job.id { running.removeValue(forKey: id) }
    if job.tooLarge {
      job.result(FlutterError(code: "tooLarge", message: "answer too big", details: nil))
      return
    }
    if let http = task.response as? HTTPURLResponse, error == nil {
      var headers: [String: String] = [:]
      for (name, value) in http.allHeaderFields {
        headers["\(name)".lowercased()] = "\(value)"
      }
      job.result([
        "status": http.statusCode,
        "headers": headers,
        "body": FlutterStandardTypedData(bytes: job.data),
      ] as [String: Any])
    } else {
      // Only the kind of error (a number), never the address.
      let code = (error as NSError?)?.code ?? 0
      job.result(FlutterError(code: "network", message: "URLSession \(code)", details: nil))
    }
  }

  final class Delegate: NSObject, URLSessionDataDelegate {
    func urlSession(
      _ session: URLSession, task: URLSessionTask,
      willPerformHTTPRedirection response: HTTPURLResponse,
      newRequest request: URLRequest,
      completionHandler: @escaping (URLRequest?) -> Void
    ) {
      guard let job = OsHttp.jobs[task.taskIdentifier],
        let from = response.url ?? task.currentRequest?.url, let to = request.url,
        OsHttp.mayFollow(
          from: from, to: to, method: job.method, follow: job.follow, hops: job.hops,
          maxRedirects: job.maxRedirects)
      else {
        // nil: the 3xx itself is the answer.
        completionHandler(nil)
        return
      }
      job.hops += 1
      completionHandler(request)
    }

    func urlSession(
      _ session: URLSession, dataTask: URLSessionDataTask,
      didReceive response: URLResponse,
      completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
      if let job = OsHttp.jobs[dataTask.taskIdentifier],
        response.expectedContentLength > Int64(job.maxBytes)
      {
        job.tooLarge = true
        completionHandler(.cancel)
        return
      }
      completionHandler(.allow)
    }

    func urlSession(
      _ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data
    ) {
      guard let job = OsHttp.jobs[dataTask.taskIdentifier], !job.tooLarge else { return }
      if job.data.count + data.count > job.maxBytes {
        job.tooLarge = true
        job.data = Data()
        dataTask.cancel()
        return
      }
      job.data.append(data)
    }

    func urlSession(
      _ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?
    ) {
      OsHttp.finish(task, error)
    }
  }
}

/// The widget's data: Dart writes it with shared_preferences into the app's
/// own UserDefaults (keys "flutter.zn_…", widget_sync.dart); the widget
/// extension can only read the App Group's. So it is copied there.
enum WidgetBridge {
  /// Copies the texts; true when one of them changed (X5, ronde 5: only
  /// then is the widget asked to redraw, see [refresh]).
  @discardableResult
  static func copyToGroup() -> Bool {
    guard let group = UserDefaults(suiteName: SunMomentPlugin.appGroup) else { return false }
    let all = UserDefaults.standard.dictionaryRepresentation()
    var changed = false
    for (key, value) in all where key.hasPrefix("flutter.zn_") {
      if (group.object(forKey: key) as? NSObject)?.isEqual(value) != true {
        group.set(value, forKey: key)
        changed = true
      }
    }
    // Keys Dart removed (a day that is gone) go from the copy too.
    for key in group.dictionaryRepresentation().keys
    where key.hasPrefix("flutter.zn_") && all[key] == nil {
      group.removeObject(forKey: key)
      changed = true
    }
    return changed
  }

  /// X5 (ronde 5): the copy, and a new timeline only when a text changed.
  /// iOS gives a widget a daily budget of reloads asked from the
  /// background; a reload for nothing (a background run, a tap that
  /// changed no text) used it up, and a copy without a reload (at the
  /// start, leaving the app) left the old timeline on screen.
  static func refresh() {
    if copyToGroup() { reload() }
  }

  static func reload() {
    WidgetCenter.shared.reloadAllTimelines()
  }

  /// "placed" when a SunMoment widget is on the Home Screen, "manual" when
  /// the app has one to add, "unsupported" when this build has no widget
  /// extension (internal notes: the extension target is added separately).
  static func status(_ result: @escaping FlutterResult) {
    let hasExtension = (Bundle.main.builtInPlugInsURL?
      .appendingPathComponent("SunMomentWidget.appex"))
      .map { FileManager.default.fileExists(atPath: $0.path) } ?? false
    guard hasExtension else {
      result("unsupported")
      return
    }
    WidgetCenter.shared.getCurrentConfigurations { configs in
      let placed = (try? configs.get())?.isEmpty == false
      DispatchQueue.main.async { result(placed ? "placed" : "manual") }
    }
  }
}

/// The quick actions on the app icon (long press), the twin of
/// ShortcutSync.kt: "Morgen", "Plan delen" and, while a run asks for a tap,
/// "Wasmachine aangezet" (at most two). Dart writes the list, already in
/// the app's language, with from/until times (widget_sync.dart,
/// "zn_shortcuts"); this picks the ones of this moment. iOS cannot change
/// them at a set time while the app is closed, so one can stay a little
/// too long; Dart checks again at the tap (today only, not logged yet).
enum QuickActions {
  private static let maxActions = 2

  static func update() {
    let defaults = UserDefaults.standard
    guard let raw = defaults.string(forKey: "flutter.zn_shortcuts"),
      let data = raw.data(using: .utf8),
      let list = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]]
    else {
      UIApplication.shared.shortcutItems = []
      return
    }
    // Runs marked done since (in the app, in a message, by a housemate).
    let done = Set(
      (defaults.string(forKey: "flutter.zn_done_flat") ?? "")
        .split(separator: ",").map(String.init))
    let now = Date().timeIntervalSince1970 * 1000
    var seen = Set<String>()
    var items: [UIApplicationShortcutItem] = []
    var actions = 0
    for entry in list {
      guard let id = entry["id"] as? String, let action = entry["action"] as? String,
        let title = entry["long"] as? String, !seen.contains(id)
      else { continue }
      let from = (entry["from"] as? NSNumber)?.doubleValue ?? 0
      let until = (entry["until"] as? NSNumber)?.doubleValue ?? 0
      if from > 0 && now < from { continue }
      if until > 0 && now >= until { continue }
      if action.hasPrefix("aan|") {
        let p = action.split(separator: "|").map(String.init)
        if p.count == 3 && done.contains("\(p[1])|\(p[2])") { continue }
        if actions >= maxActions { continue }
        actions += 1
      }
      seen.insert(id)
      let symbol: String
      switch id {
      case "morgen": symbol = "sun.max"
      case "delen": symbol = "square.and.arrow.up"
      // LAUNCH-FLAGS (kWhenShortcut): "Wanneer moet de wasmachine aan?".
      case "vraag": symbol = "questionmark.circle"
      default: symbol = "checkmark.circle"
      }
      items.append(
        UIApplicationShortcutItem(
          type: "app.sunmoment.\(id)", localizedTitle: title, localizedSubtitle: nil,
          icon: UIApplicationShortcutIcon(systemImageName: symbol),
          userInfo: ["action": action as NSString]))
    }
    UIApplication.shared.shortcutItems = items
  }
}
