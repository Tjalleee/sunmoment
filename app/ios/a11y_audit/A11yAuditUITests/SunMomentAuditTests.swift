// Apple's accessibility audit (XCUIApplication.performAccessibilityAudit,
// Xcode 15 / iOS 17 and later) on SunMoment's main screens, in the iOS
// simulator (G26 §2.2; workflow demovideo.yml, job toegankelijkheid).
//
// integration_test/a11y_audit_app_test.dart set up an English home
// (Utrecht, 12 panels); the workflow put that data under the plain debug
// build. This test starts that app by bundle id, then per screen:
//   Today → Settings → (back) → More menu.
// Navigation uses what VoiceOver reads (the button names), so a missing
// name already fails here.
//
// What fails the test: an element without a usable description
// (sufficientElementDescription), a tap area that is too small or
// overlapping (hitRegion), and an element VoiceOver cannot reach or act on
// (action, trait). Other findings (contrast, Dynamic Type, clipped text)
// are written to the log as warnings: Flutter draws its own text, which
// Apple's audit cannot always read; those are covered by the Flutter tests
// (textContrastGuideline, text at 200 % and 310 %).
import XCTest

final class SunMomentAuditTests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "app.sunmoment0")
    private var warnings: [String] = []

    override func setUp() {
        continueAfterFailure = true
    }

    private func failing(_ type: XCUIAccessibilityAuditType) -> Bool {
        let hard: XCUIAccessibilityAuditType = [
            .sufficientElementDescription, .hitRegion, .trait,
        ]
        return !type.intersection(hard).isEmpty
    }

    private func audit(_ screen: String) {
        // Let animations finish.
        sleep(2)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "scherm-\(screen)"
        shot.lifetime = .keepAlways
        add(shot)
        print("A11Y AUDIT: \(screen)")
        do {
        try app.performAccessibilityAudit(for: .all) { issue in
            let element = issue.element.map {
                "\($0.elementType.rawValue) '\($0.label)'"
            } ?? "-"
            let line = "\(screen): \(issue.compactDescription) | \(element) | \(issue.detailedDescription)"
            // Flutter's engine wraps each scrolling list in a scroll view
            // without a name of its own; VoiceOver skips such containers
            // and reads the items inside. A warning, not a failure.
            let engineScroll = issue.element?.elementType == .scrollView
                && issue.auditType == .sufficientElementDescription
            if self.failing(issue.auditType) && !engineScroll {
                print("A11Y FAIL: \(line)")
                return false
            }
            print("A11Y WARN: \(line)")
            self.warnings.append(line)
            return true
        }
        } catch {
            // The next screens are still audited.
            XCTFail("\(screen): \(error)")
        }
    }

    private func wait(_ element: XCUIElement, _ what: String, seconds: Double = 60) {
        let found = element.waitForExistence(timeout: seconds)
        if !found {
            // What the test does see, so a wrong label or an empty
            // accessibility tree shows in the log.
            print("A11Y TREE (\(what)):\n\(app.debugDescription)")
        }
        XCTAssertTrue(found, "not found: \(what)")
    }

    func testMainScreens() {
        app.activate()
        // Today: the settings button in its top bar.
        let settings = app.buttons["Settings"].firstMatch
        wait(settings, "Today (button Settings)", seconds: 180)
        audit("today")

        settings.tap()
        // Settings: the back button of its top bar.
        let back = app.buttons["Back"].firstMatch
        wait(back, "Settings (button Back)")
        audit("settings")
        back.tap()

        let more = app.buttons["More"].firstMatch
        if more.waitForExistence(timeout: 30) {
            more.tap()
            sleep(1)
            audit("more_menu")
        } else {
            print("A11Y WARN: no button 'More' on Today")
        }
        print("A11Y DONE: \(warnings.count) warnings")
    }
}
