import SwiftUI
import WidgetKit

// SunMoment's Home Screen widget on iOS (internal notes, 2e): the twin of
// SunMomentWidgetProvider.kt / SunMomentWidgetViews.kt on Android. The app
// writes the texts, already in the user's language (widget_sync.dart); the
// app's AppDelegate.swift copies them into the App Group below. This only
// picks the day and the moment, and draws them.
//
// Like Android it wears the sky of the day's card (SkyTones in
// lib/ui/theme.dart) and the sun or cloud of _SkyPainter
// (lib/ui/sky_art.dart, as the widget drawables on Android); on the Lock
// Screen (iOS 16+) one line: "10:00–15:00 · Wasmachine" (review 4, #46;
// r4-w).
//
// Not (yet) on iOS: the "Timer gezet" button on the widget. On iOS that
// needs an App Intent (iOS 17) that logs the run without the Dart engine
// (the sun log, the start the plan shows, the household sync); it was not
// written without a Mac build to test it. A tap opens the app, where the
// card has the button.

private let appGroup = "group.app.sunmoment0"

/// The widget's texts for one moment, as SunMomentWidgetViews.read does.
struct WidgetContent {
  var label = ""
  var head = ""
  /// Ronde 7, groep AN (AN14): the window as VoiceOver says it ("van
  /// 10:00 tot 15:00"), not with a dash; empty: [head].
  var headSpoken = ""
  var note = ""
  var runs: [(name: String, time: String)] = []
  /// Ronde 7, groep AN (AN12): the end of each run's name that is its
  /// share of sun (" (ongeveer 70% zon)"), "" when none: the row shows
  /// it after the name, the Lock Screen's one line leaves it out.
  var runShares: [String] = []
  var extra = ""
  var updated = ""
  /// R13B (review 13 #7): the last update is more than 18 hours old.
  var old = false
  var icon = "sun"
  /// The look chosen in the app: "light", "dark", or (else) the phone's.
  var theme: String?
  /// No plan to show: the app's own text ("Open de app …"), or none yet.
  var message: String?
  /// u2widget: the app language is Arabic or Hebrew ("zn_rtl"); the
  /// widget follows the app, not the phone. Nil when the app wrote none.
  var rtl: Bool?
  /// What VoiceOver says for a row's "✓" and "–" (from the app; empty in
  /// an older version): the two signs sound alike.
  var markDone = ""
  var markSkipped = ""
  /// What VoiceOver says before the "+2" of runs that did not fit.
  var moreRuns = ""

  /// The day a tap opens in the app, as the Android widget (QuickTileText.kt):
  /// the day shown, or without a plan the day the app picks itself.
  var action = "beste"
  var tapURL: URL? { URL(string: "sunmoment://\(action)") }

  /// "Wasmachine: Aangezet" for a ticked row; nil for a row with a time.
  func spoken(_ run: (name: String, time: String)) -> String? {
    let mark = run.time == "✓" ? markDone : run.time == "–" ? markSkipped : ""
    return mark.isEmpty ? nil : "\(run.name): \(mark)"
  }

  static func read(at now: Date) -> WidgetContent {
    let defaults = UserDefaults(suiteName: appGroup)
    func get(_ key: String) -> String? { defaults?.string(forKey: "flutter.\(key)") }
    let nowMs = now.timeIntervalSince1970 * 1000
    for day in ["today", "tomorrow"] {
      guard let until = get("zn_\(day)_until").flatMap(Double.init), nowMs < until else {
        continue
      }
      // From local midnight of that day on, "Morgen …" becomes "Vandaag …".
      let from = get("zn_\(day)_from").flatMap(Double.init)
      let onDay = from != nil && nowMs >= from!
      func pick(_ key: String) -> String? {
        (onDay ? get("zn_\(day)_\(key)_on_day") : nil) ?? get("zn_\(day)_\(key)")
      }
      var c = WidgetContent()
      c.action = onDay ? "vandaag" : "morgen"
      if let head = pick("head") {
        c.label = pick("label") ?? ""
        c.head = head
        if !c.label.isEmpty { c.headSpoken = get("zn_\(day)_head_spoken") ?? "" }
        c.note = get("zn_\(day)_note") ?? ""
        c.runs = parseRuns(get("zn_\(day)_items"))
        c.runShares = parseShares(get("zn_\(day)_items"))
      } else {
        // An app version before the split lines.
        c.head = pick("title") ?? ""
        c.note = get("zn_\(day)_line") ?? ""
      }
      c.extra = pick("extra") ?? ""
      c.icon = get("zn_\(day)_icon") ?? "sun"
      c.theme = get("zn_theme")
      c.markDone = get("zn_mark_done") ?? ""
      c.markSkipped = get("zn_mark_skipped") ?? ""
      c.moreRuns = get("zn_more_runs") ?? ""
      let dayEnd = get("zn_updated_day_end").flatMap(Double.init)
      // u2widget (D13): from the second midnight on, the weekday, not
      // "gisteren".
      let ydayEnd = get("zn_updated_yday_end").flatMap(Double.init)
      if ydayEnd != nil && nowMs >= ydayEnd! {
        c.updated = get("zn_updated_older") ?? get("zn_updated_yday") ?? ""
      } else {
        c.updated =
          (dayEnd != nil && nowMs >= dayEnd! ? get("zn_updated_yday") : get("zn_updated")) ?? ""
      }
      c.rtl = get("zn_rtl").map { $0 == "1" }
      if let oldAt = get("zn_updated_old_at").flatMap(Double.init) { c.old = nowMs >= oldAt }
      return c
    }
    var c = WidgetContent()
    // update 4 (a50 #12): nothing written yet (before onboarding, the
    // gallery, after a start over): "Open SunMoment", as Android, never
    // an empty sky.
    c.message = get("zn_stale")
      ?? NSLocalizedString("widget_open_app", comment: "Widget without content")
    c.theme = get("zn_theme")
    c.rtl = get("zn_rtl").map { $0 == "1" }
    return c
  }

  /// The label, with "bijgewerkt …" after it when the plan is old and
  /// [showOld] asks for it: "Morgen zonnig · bijgewerkt 05:15" (fixer 31).
  func labelLine(old showOld: Bool) -> String {
    guard showOld && old && !updated.isEmpty else { return label }
    return label.isEmpty ? updated : "\(label) · \(updated)"
  }

  /// The Lock Screen line: the next run and its own time, as the Android
  /// tile, "Wasmachine · start 10:30" (fixer 96, review 251: the time is
  /// the advice, not the window); "10:00–15:00 · Wasmachine" when the run
  /// has no time, just the window when every run is done.
  var lockLine: String {
    // u1surf (dim 13): "–" is a run left alone today ("Vandaag niet"),
    // as done as "✓": never the next run to do.
    guard let at = runs.firstIndex(where: { $0.time != "✓" && $0.time != "–" }),
      !runs[at].name.isEmpty
    else {
      // Ronde 7, groep AN (AN9): a day whose head is its title (little
      // sun, "Vandaag weinig zon") says what to do in its note ("Bewaar
      // de was voor donderdag"); the Lock Screen showed the title alone,
      // so the advice itself never reached it. The title goes on the
      // small line above ([lockLabel]).
      if isTitleDay && !note.isEmpty { return note }
      return head
    }
    // AN12: the bare name, so the time follows it on the one line.
    let share = at < runShares.count ? runShares[at].trimmingCharacters(in: .whitespaces) : ""
    var name = runs[at].name.trimmingCharacters(in: .whitespaces)
    if !share.isEmpty && name.hasSuffix(share) {
      name = String(name.dropLast(share.count)).trimmingCharacters(in: .whitespaces)
    }
    let time = runs[at].time.trimmingCharacters(in: .whitespaces)
    if !time.isEmpty { return "\(name) · \(time)" }
    return "\(head) · \(name)"
  }

  /// Ronde 7, groep AN (AN9): the head is the day's title, not a
  /// window (no label: a day with little sun), and nothing is left to do.
  var isTitleDay: Bool {
    label.isEmpty && !head.isEmpty
      && runs.allSatisfy { $0.time == "✓" || $0.time == "–" }
  }

  /// The small line over [lockLine] on the Lock Screen: the label (with
  /// "bijgewerkt …" when old), or the title when [lockLine] is the note.
  var lockLabel: String {
    guard isTitleDay && !note.isEmpty else { return labelLine(old: true) }
    return old && !updated.isEmpty ? "\(head) · \(updated)" : head
  }

  private static func parseRuns(_ json: String?) -> [(name: String, time: String)] {
    guard let data = json?.data(using: .utf8),
      let list = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]]
    else { return [] }
    return list.map { ($0["name"] as? String ?? "", $0["time"] as? String ?? "") }
  }

  /// AN12: the share of sun of each row ("" when none).
  private static func parseShares(_ json: String?) -> [String] {
    guard let data = json?.data(using: .utf8),
      let list = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]]
    else { return [] }
    return list.map { $0["share"] as? String ?? "" }
  }

  /// Every moment the text changes after [now]: a day starts, a window
  /// ends, the midnight after the last update (as the Android alarm).
  static func switches(after now: Date) -> [Date] {
    let defaults = UserDefaults(suiteName: appGroup)
    let keys = [
      "zn_today_from", "zn_today_until", "zn_tomorrow_from", "zn_tomorrow_until",
      "zn_updated_day_end", "zn_updated_yday_end", "zn_updated_old_at",
    ]
    return
      keys
      .compactMap { defaults?.string(forKey: "flutter.\($0)").flatMap(Double.init) }
      .map { Date(timeIntervalSince1970: $0 / 1000 + 1) }
      .filter { $0 > now }
      .sorted()
  }
}

struct SunEntry: TimelineEntry {
  let date: Date
  let content: WidgetContent

  /// For a Smart Stack: a day with something left to start goes above a
  /// day with only a window, and that above no plan, an old plan or a grey
  /// day, so the stack turns to this widget when there is something to do.
  var relevance: TimelineEntryRelevance? {
    if content.message != nil || content.old || content.isTitleDay {
      return TimelineEntryRelevance(score: 0)
    }
    let open = content.runs.contains { $0.time != "✓" && $0.time != "–" }
    return TimelineEntryRelevance(score: open ? 2 : 1)
  }
}

struct Provider: TimelineProvider {
  func placeholder(in context: Context) -> SunEntry {
    SunEntry(date: Date(), content: WidgetContent(head: "10:00–15:00"))
  }

  func getSnapshot(in context: Context, completion: @escaping (SunEntry) -> Void) {
    let content = WidgetContent.read(at: Date())
    // Fixer 31: in the widget gallery, before there is a plan, the
    // sample window (as placeholder), not "Open SunMoment".
    if context.isPreview && content.message != nil {
      completion(placeholder(in: context))
      return
    }
    completion(SunEntry(date: Date(), content: content))
  }

  /// One entry now and one at each switch (a few a day). The app asks
  /// for a new timeline after every change (WidgetCenter.reloadAllTimelines).
  /// Fixer 95 (review #244): every switch is kept, also one a minute
  /// after now (a write at 23:57 must still switch at midnight); only
  /// equal moments are merged.
  func getTimeline(in context: Context, completion: @escaping (Timeline<SunEntry>) -> Void) {
    let now = Date()
    var dates = [now]
    // Fixer 31: a switch too close to the entry before it comes up to
    // 5 minutes late, never not at all (else a window that ends 3
    // minutes after a reload stays on screen all evening).
    for d in WidgetContent.switches(after: now) {
      dates.append(max(d, dates.last!.addingTimeInterval(5 * 60)))
    }
    let entries = dates.map { SunEntry(date: $0, content: WidgetContent.read(at: $0)) }
    // After the last switch: ask again in 6 hours (as Android's safety net).
    let next = (dates.last ?? now).addingTimeInterval(6 * 60 * 60)
    completion(Timeline(entries: entries, policy: .after(next)))
  }
}

extension Color {
  /// A colour from 0xRRGGBB, as in lib/ui/theme.dart.
  init(rgb: UInt32, alpha: Double = 1) {
    self.init(
      .sRGB,
      red: Double((rgb >> 16) & 0xFF) / 255,
      green: Double((rgb >> 8) & 0xFF) / 255,
      blue: Double(rgb & 0xFF) / 255,
      opacity: alpha)
  }
}

/// The sky of the day's card, top to bottom (SkyTones in
/// lib/ui/theme.dart), and the text on it (as the Android widget:
/// at least 7.4:1 on every tone).
struct Sky {
  let top: Color
  let bottom: Color
  let text: Color
  let secondary: Color

  static func of(_ icon: String, dark: Bool) -> Sky {
    let text = Color(rgb: dark ? 0xE0E2E8 : 0x142231)
    let secondary = Color(rgb: dark ? 0xC2C7CF : 0x42474E)
    let tones: (UInt32, UInt32)
    if icon == "cloud" {
      tones = dark ? (0x1A2027, 0x22272D) : (0xE0E6EC, 0xEFF1F3)
    } else if icon == "mixed" {
      tones = dark ? (0x18232F, 0x2A2720) : (0xDCE7F0, 0xF7EDD6)
    } else {
      tones = dark ? (0x15273A, 0x33291A) : (0xD3EAFB, 0xFFEDC9)
    }
    return Sky(
      top: Color(rgb: tones.0), bottom: Color(rgb: tones.1), text: text, secondary: secondary)
  }

  var gradient: LinearGradient {
    LinearGradient(
      gradient: Gradient(colors: [top, bottom]), startPoint: .top, endPoint: .bottom)
  }
}

/// One puff of a cloud, on the 24-unit canvas of the Android drawables.
struct Puff {
  let x: CGFloat
  let y: CGFloat
  let r: CGFloat
}

/// The sun's short rays (sunmoment_widget_sun.xml), on a 24-unit canvas.
struct Rays: Shape {
  func path(in rect: CGRect) -> Path {
    let k = min(rect.width, rect.height) / 24
    let lines: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
      (19.32, 15.03, 21.31, 15.86), (15.03, 19.32, 15.86, 21.31),
      (8.97, 19.32, 8.14, 21.31), (4.68, 15.03, 2.69, 15.86),
      (4.68, 8.97, 2.69, 8.14), (8.97, 4.68, 8.14, 2.69),
      (15.03, 4.68, 15.86, 2.69), (19.32, 8.97, 21.31, 8.14),
    ]
    var p = Path()
    for l in lines {
      p.move(to: CGPoint(x: rect.minX + l.0 * k, y: rect.minY + l.1 * k))
      p.addLine(to: CGPoint(x: rect.minX + l.2 * k, y: rect.minY + l.3 * k))
    }
    return p
  }
}

/// The day's picture, as the Android widget draws it (generated there
/// from _SkyPainter, lib/ui/sky_art.dart): the sun with a soft halo and
/// short rays; the sun behind a cloud; or two clouds.
struct SkyIcon: View {
  let icon: String
  let dark: Bool

  private let amber = Color(rgb: 0xF59E0B)

  var body: some View {
    GeometryReader { g in
      self.picture(k: min(g.size.width, g.size.height) / 24)
    }
    .accessibilityHidden(true)
  }

  @ViewBuilder
  private func picture(k: CGFloat) -> some View {
    if icon == "cloud" {
      ZStack {
        cloud(
          bar: CGRect(x: 8.88, y: 9.35, width: 12, height: 2.77),
          puffs: [Puff(x: 12.725, y: 9.6, r: 1.815), Puff(x: 16.08, y: 9.0, r: 2.52)],
          color: Color(rgb: dark ? 0x8593A5 : 0xCFD6DF), k: k)
        cloud(
          bar: CGRect(x: 2.16, y: 15.51, width: 15.84, height: 3.66),
          puffs: [Puff(x: 7.225, y: 15.84, r: 2.395), Puff(x: 11.665, y: 15.04, r: 3.325)],
          color: Color(rgb: dark ? 0x7D8A9A : 0xFFFFFF), k: k)
      }
    } else if icon == "mixed" {
      ZStack {
        sun(x: 14.88, y: 9.12, r: 4.8, halo: 9.6, rays: false, k: k)
        cloud(
          bar: CGRect(x: 2.64, y: 15.53, width: 14.88, height: 3.43),
          puffs: [Puff(x: 7.4, y: 15.84, r: 2.25), Puff(x: 11.565, y: 15.09, r: 3.125)],
          color: Color(rgb: dark ? 0x8C9AAB : 0xFFFFFF), k: k)
      }
    } else {
      sun(x: 12, y: 12, r: 5.76, halo: 12, rays: true, k: k)
    }
  }

  private func sun(
    x: CGFloat, y: CGFloat, r: CGFloat, halo: CGFloat, rays: Bool, k: CGFloat
  ) -> some View {
    ZStack {
      Circle()
        .fill(
          RadialGradient(
            gradient: Gradient(colors: [amber.opacity(0x5C / 255.0), amber.opacity(0)]),
            center: .center, startRadius: 0, endRadius: halo * k)
        )
        .frame(width: 2 * halo * k, height: 2 * halo * k)
        .position(x: x * k, y: y * k)
      if rays {
        Rays()
          .stroke(amber.opacity(0x99 / 255.0), style: StrokeStyle(lineWidth: 0.9 * k, lineCap: .round))
      }
      Circle()
        .fill(
          LinearGradient(
            gradient: Gradient(colors: [Color(rgb: 0xFCC447), amber]),
            startPoint: .top, endPoint: .bottom)
        )
        .frame(width: 2 * r * k, height: 2 * r * k)
        .position(x: x * k, y: y * k)
    }
  }

  /// A cloud: a bar with round ends and two puffs, with its soft shadow
  /// a little lower.
  private func cloud(bar: CGRect, puffs: [Puff], color: Color, k: CGFloat) -> some View {
    ZStack {
      shape(bar: bar, puffs: puffs, color: .black, k: k)
        .offset(y: 0.6 * k)
        .compositingGroup()
        .opacity(dark ? 0x40 / 255.0 : 0x14 / 255.0)
      shape(bar: bar, puffs: puffs, color: color, k: k)
    }
  }

  private func shape(bar: CGRect, puffs: [Puff], color: Color, k: CGFloat) -> some View {
    ZStack {
      Capsule()
        .fill(color)
        .frame(width: bar.width * k, height: bar.height * k)
        .position(x: bar.midX * k, y: bar.midY * k)
      ForEach(0..<puffs.count, id: \.self) { i in
        Circle()
          .fill(color)
          .frame(width: 2 * puffs[i].r * k, height: 2 * puffs[i].r * k)
          .position(x: puffs[i].x * k, y: puffs[i].y * k)
      }
    }
  }
}

struct SunMomentWidgetView: View {
  @Environment(\.widgetFamily) private var family
  @Environment(\.colorScheme) private var colorScheme
  /// Ronde 7, groep AN (AN3): the text size chosen on the iPhone.
  @Environment(\.dynamicTypeSize) private var typeSize
  let entry: SunEntry
  /// iOS 17+: false where the system took the sky away (StandBy). The
  /// text then follows the phone's own colours, not the app's theme:
  /// dark text from "light" would sit on a black screen.
  var backgroundShown = true

  private var maxRuns: Int {
    switch family {
    case .systemSmall: return 1
    case .systemMedium: return hugeText ? 1 : 2
    default: return hugeText ? 2 : 3
    }
  }

  /// Ronde 7, groep AN (AN3), as Android's HUGE_FONT_SCALE (X12): with
  /// the accessibility text sizes the label, the runs, the note and the
  /// extra line took all the height of Small and Medium, and the bottom
  /// lines fell out of the widget (cut off, not "…"). Then: the label on
  /// one line, one run fewer (the "+1" says there are more), and the
  /// extra line only on Large.
  private var hugeText: Bool { typeSize.isAccessibilitySize }

  /// Whether the extra line has room (X1): always on Large; on Medium
  /// next to fewer runs than fit; on Small only without runs or a note.
  private func showsExtra(_ c: WidgetContent) -> Bool {
    if hugeText && family != .systemLarge { return false }
    switch family {
    case .systemSmall: return c.runs.isEmpty && c.note.isEmpty
    case .systemMedium: return c.runs.count < maxRuns
    default: return true
    }
  }

  /// The Lock Screen family (iOS 16+).
  private var lockScreen: Bool {
    if #available(iOS 16.0, *) {
      return family == .accessoryRectangular
    }
    return false
  }

  /// The one line above the clock on the Lock Screen (iOS 16+).
  private var inlineLine: Bool {
    if #available(iOS 16.0, *) {
      return family == .accessoryInline
    }
    return false
  }

  /// As on Android: "light" or "dark" chosen in the app wins; else the
  /// phone's own.
  private var dark: Bool {
    if !backgroundShown { return colorScheme == .dark }
    switch entry.content.theme {
    case "dark": return true
    case "light": return false
    default: return colorScheme == .dark
    }
  }

  var body: some View {
    if let rtl = entry.content.rtl {
      // u2widget (low, dim 81): the app language's direction.
      widgetBody.environment(\.layoutDirection, rtl ? .rightToLeft : .leftToRight)
    } else {
      widgetBody
    }
  }

  @ViewBuilder
  private var widgetBody: some View {
    Group {
      if inlineLine {
        inlineView.lockBackground()
      } else if lockScreen {
        lockView.lockBackground()
      } else {
        homeView
      }
    }
    // A tap opens the day shown (AppDelegate.swift, dayAction).
    .widgetURL(entry.content.tapURL)
  }

  /// "Wasmachine · start 10:30" next to the date. An old plan says its
  /// age instead of a time that may be wrong: there is no room for both.
  private var inlineView: some View {
    let c = entry.content
    let line = c.message ?? (c.old && !c.updated.isEmpty ? c.updated : c.lockLine)
    return Text(line.isEmpty ? "SunMoment" : line)
  }

  /// "Vandaag zonnig" over "Wasmachine · start 10:30", in the Lock
  /// Screen's own tint.
  private var lockView: some View {
    let c = entry.content
    return VStack(alignment: .leading, spacing: 1) {
      if let message = c.message {
        // R13B (review 13 #8): body, not headline: three lines of
        // headline do not fit the rectangular Lock Screen widget.
        Text(message.isEmpty ? "SunMoment" : message)
          .font(.body)
          .lineLimit(3)
          .minimumScaleFactor(0.7)
      } else {
        // R13B (review 13 #7): an old plan says how old it is, next to
        // the label, which is the only line with the day (fixer 31).
        if !c.lockLabel.isEmpty {
          Text(c.lockLabel).font(.caption).lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        Text(c.lockLine)
          .font(.headline)
          .lineLimit(2)
          .minimumScaleFactor(0.7)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
  }

  private var homeView: some View {
    let c = entry.content
    let sky = Sky.of(c.message == nil ? c.icon : "sun", dark: dark)
    return VStack(alignment: .leading, spacing: 4) {
      if let message = c.message {
        SkyIcon(icon: "sun", dark: dark).frame(width: 28, height: 28)
        Text(message.isEmpty ? "SunMoment" : message)
          .font(.subheadline.weight(.semibold))
          .lineLimit(4)
      } else {
        HStack(spacing: 6) {
          SkyIcon(icon: c.icon, dark: dark).frame(width: 28, height: 28)
          // Fixer 31: an old plan says how old it is here too, as on
          // Android; systemLarge has its own "bijgewerkt" line.
          if !c.labelLine(old: family != .systemLarge).isEmpty {
            Text(c.labelLine(old: family != .systemLarge))
              .font(.caption.weight(.bold))
              .foregroundColor(sky.secondary)
              .lineLimit(hugeText ? 1 : 2)
              .minimumScaleFactor(hugeText ? 0.8 : 1)
          }
        }
        // The window big; it shrinks to fit rather than being cut.
        Text(c.head)
          .font(.title2.weight(.bold))
          .monospacedDigit()
          // A title (no label: a day with little sun) gets two lines, as
          // on Android (headIsTitle), also when the plan is old.
          .lineLimit(c.label.isEmpty ? 2 : 1)
          .minimumScaleFactor(0.6)
          // AN14: words for the window, as Today's head says it.
          .accessibilityLabel(Text(c.headSpoken.isEmpty ? c.head : c.headSpoken))
        if c.runs.isEmpty {
          if !c.note.isEmpty {
            // X1: two lines on Medium when the extra line comes under it.
            Text(c.note).font(.footnote)
              .lineLimit(
                family == .systemSmall || (family == .systemMedium && !c.extra.isEmpty) ? 2 : 3)
              // AN3: shrinks a little before it is cut.
              .minimumScaleFactor(0.85)
          }
        } else {
          ForEach(Array(c.runs.prefix(maxRuns).enumerated()), id: \.offset) { _, run in
            HStack(spacing: 6) {
              // The time never gives way to a long name (as Android).
              Text(run.time).font(.footnote.weight(.semibold)).monospacedDigit()
                .fixedSize().layoutPriority(1)
              Text(run.name).font(.footnote).lineLimit(1)
            }
            // One spoken element per run: time and name together.
            .accessibilityElement(children: .combine)
            // AN15 (ronde 7): name first, "Wasmachine: klaar 11:40", as a
            // ticked row says it.
            .accessibilityLabel(
              Text(c.spoken(run) ?? (run.time.isEmpty ? run.name : "\(run.name): \(run.time)")))
          }
          if c.runs.count > maxRuns {
            let more = c.runs.count - maxRuns
            // LRM first: in an RTL widget the "+" stays before the number;
            // VoiceOver says "More appliances: 2", not "plus two".
            Text("\u{200E}+\(more)").font(.caption).foregroundColor(sky.secondary)
              .accessibilityLabel(Text(c.moreRuns.isEmpty ? "+\(more)" : "\(c.moreRuns): \(more)"))
          }
        }
        // The extra line (off-grid "Batterij vanavond ±60%") on the row a
        // run leaves free, as Android's sizes do; always on Large. X1
        // (ronde 5): Medium is as low as Small (about 155 pt), and with
        // two runs and "+1" under the label and the window the extra line
        // pushed the rows out of the widget; there it now shows, on one
        // line, only next to fewer runs than fit (Android: MEDIUM).
        if !c.extra.isEmpty && showsExtra(c) {
          Text(c.extra).font(.caption).lineLimit(family == .systemMedium ? 1 : 2)
        }
        Spacer(minLength: 0)
        if family == .systemLarge && !c.updated.isEmpty {
          Text(c.updated).font(.caption2).foregroundColor(sky.secondary).lineLimit(1)
        }
      }
    }
    .foregroundColor(sky.text)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .widgetBackground(sky.gradient)
  }
}

extension View {
  /// iOS 17 wants the background through containerBackground; before that
  /// a plain padding. The sky of the day, as on Android.
  @ViewBuilder
  func widgetBackground(_ sky: LinearGradient) -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(for: .widget) { sky }
    } else {
      padding().background(sky)
    }
  }

  /// The Lock Screen draws its own (no) background; iOS 17 still asks
  /// for containerBackground.
  @ViewBuilder
  func lockBackground() -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(for: .widget) { Color.clear }
    } else {
      self
    }
  }
}

/// The widget, told on iOS 17+ whether its sky is shown (StandBy may
/// remove it).
struct SunMomentEntryView: View {
  let entry: SunEntry

  var body: some View {
    if #available(iOS 17.0, *) {
      BackgroundReader(entry: entry)
    } else {
      SunMomentWidgetView(entry: entry)
    }
  }
}

@available(iOS 17.0, *)
private struct BackgroundReader: View {
  @Environment(\.showsWidgetContainerBackground) private var shown
  let entry: SunEntry

  var body: some View {
    SunMomentWidgetView(entry: entry, backgroundShown: shown)
  }
}

@main
struct SunMomentWidget: Widget {
  /// The Home Screen sizes, and from iOS 16 the Lock Screen: the block
  /// under the clock and the line above it.
  private static var families: [WidgetFamily] {
    var f: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]
    if #available(iOS 16.0, *) {
      f.append(.accessoryRectangular)
      f.append(.accessoryInline)
    }
    return f
  }

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "SunMomentWidget", provider: Provider()) { entry in
      SunMomentEntryView(entry: entry)
    }
    .configurationDisplayName("SunMoment")
    // R13B (review 13 #11): the text under it in the widget gallery
    // (<lang>.lproj/Localizable.strings of this target).
    .description(Text("widget_desc"))
    .supportedFamilies(SunMomentWidget.families)
  }
}
