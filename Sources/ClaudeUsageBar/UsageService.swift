import Foundation
import SwiftUI

struct UsageWindow: Identifiable {
    let id: String
    let title: String
    let utilization: Double   // 0...100
    let resetsAt: Date?
}

@MainActor
final class UsageService: ObservableObject {
    @Published private(set) var windows: [UsageWindow] = []
    @Published private(set) var errorMessage: String?
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var isLoading = false

    /// Auto-refresh interval in minutes; 0 turns background refresh off.
    @Published var refreshIntervalMinutes: Int {
        didSet {
            UserDefaults.standard.set(refreshIntervalMinutes, forKey: Self.intervalKey)
            scheduleTimer()
        }
    }
    static let intervalOptions = [0, 1, 2, 5, 15, 30]
    nonisolated private static let intervalKey = "refreshIntervalMinutes"

    /// SF Symbol shown in the menu bar, chosen in the popover.
    @Published var menuBarIcon: String {
        didSet { UserDefaults.standard.set(menuBarIcon, forKey: Self.iconKey) }
    }
    nonisolated private static let iconKey = "menuBarIcon"
    private static let defaultIntervalMinutes = 5

    /// Opening the popover does not hit the API again within this window.
    private let minRefreshSpacing: TimeInterval = 30
    /// Utilization (in %) at which the menu bar icon turns into a warning.
    static let warningThreshold: Double = 85

    private var timer: Timer?
    private var lastAttempt: Date?

    nonisolated private static let titles: [String: String] = [
        "five_hour": "Session (5 h)",
        "seven_day": "Week (7 days)",
        "seven_day_opus": "Week – Opus",
        "seven_day_sonnet": "Week – Sonnet",
    ]
    nonisolated private static let order = ["five_hour", "seven_day", "seven_day_opus", "seven_day_sonnet"]

    init() {
        let stored = UserDefaults.standard.object(forKey: Self.intervalKey) as? Int
        refreshIntervalMinutes = stored ?? Self.defaultIntervalMinutes
        menuBarIcon = MenuBarIcon.resolved(UserDefaults.standard.string(forKey: Self.iconKey))
        scheduleTimer()
        Task { await refresh() }
    }

    var maxUtilization: Double? {
        windows.map(\.utilization).max()
    }

    var isNearLimit: Bool {
        (maxUtilization ?? 0) >= Self.warningThreshold
    }

    private func scheduleTimer() {
        timer?.invalidate()
        timer = nil
        guard refreshIntervalMinutes > 0 else { return }
        timer = Timer.scheduledTimer(withTimeInterval: TimeInterval(refreshIntervalMinutes * 60), repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.refresh() }
        }
    }

    /// Refresh triggered by showing the popover: throttled so repeated hovering does not spam the API.
    func refreshIfNeeded() {
        if isLoading { return }
        if let lastAttempt, Date().timeIntervalSince(lastAttempt) < minRefreshSpacing { return }
        Task { await refresh() }
    }

    func refresh() async {
        if isLoading { return }
        isLoading = true
        lastAttempt = Date()
        defer { isLoading = false }
        do {
            // The token is read on every refresh, so an account switch is picked up immediately.
            let token = try Keychain.readAccessToken()
            var request = URLRequest(url: URL(string: "https://api.anthropic.com/api/oauth/usage")!)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
            request.timeoutInterval = 15
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
            switch http.statusCode {
            case 200: break
            case 401: throw ServiceError.expired
            case 429: throw ServiceError.rateLimited
            default: throw ServiceError.http(http.statusCode)
            }
            windows = try Self.parse(data)
            lastUpdated = Date()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Only known limit windows (keys in `titles`) are shown; internal or code-named keys the API may add are ignored.
    nonisolated static func parse(_ data: Data) throws -> [UsageWindow] {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ServiceError.unexpectedFormat
        }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoPlain = ISO8601DateFormatter()

        var result: [UsageWindow] = []
        for (key, value) in root {
            guard let title = titles[key],
                  let dict = value as? [String: Any],
                  let util = (dict["utilization"] as? NSNumber)?.doubleValue else { continue }
            var reset: Date?
            if let s = dict["resets_at"] as? String {
                reset = iso.date(from: s) ?? isoPlain.date(from: s)
            }
            result.append(UsageWindow(
                id: key,
                title: title,
                utilization: util,
                resetsAt: reset))
        }
        guard !result.isEmpty else { throw ServiceError.unexpectedFormat }
        return result.sorted {
            (order.firstIndex(of: $0.id) ?? 99, $0.id) < (order.firstIndex(of: $1.id) ?? 99, $1.id)
        }
    }
}

enum ServiceError: LocalizedError {
    case expired, rateLimited, unexpectedFormat
    case http(Int)

    var errorDescription: String? {
        switch self {
        case .expired: return "Token expired. Run Claude Code to refresh it."
        case .rateLimited: return "Too many requests (429). Will retry later."
        case .unexpectedFormat: return "Unexpected API response format."
        case .http(let code): return "HTTP error \(code)."
        }
    }
}
