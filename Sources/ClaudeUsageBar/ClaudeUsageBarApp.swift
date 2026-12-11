import SwiftUI

@main
struct ClaudeUsageBarApp: App {
    @StateObject private var service = UsageService()

    var body: some Scene {
        MenuBarExtra {
            UsageView(service: service)
        } label: {
            Text(service.menuBarTitle)
        }
        .menuBarExtraStyle(.window)
    }
}
