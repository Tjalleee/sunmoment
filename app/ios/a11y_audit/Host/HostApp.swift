// An empty app: the UI test bundle needs one to build (project.yml).
import SwiftUI

@main
struct HostApp: App {
    var body: some Scene {
        WindowGroup { Text("A11yAudit") }
    }
}
