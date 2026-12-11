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

    private var timer: Timer?
    private let refreshInterval: TimeInterval = 120

    nonisolated private static let titles: [String: String] = [
        "five_hour": "Sesja (5 h)",
        "seven_day": "Tydzień (7 dni)",
        "seven_day_opus": "Tydzień – Opus",
        "seven_day_sonnet": "Tydzień – Sonnet",
    ]
    nonisolated private static let order = ["five_hour", "seven_day", "seven_day_opus", "seven_day_sonnet"]

    init() {
        Task { await refresh() }
        timer = Timer.scheduledTimer(withTimeInterval: refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.refresh() }
        }
    }

    var menuBarTitle: String {
        if errorMessage != nil && windows.isEmpty { return "Claude –" }
        let five = windows.first { $0.id == "five_hour" }
        let week = windows.first { $0.id == "seven_day" }
        var parts: [String] = []
        if let five { parts.append("5h \(Int(five.utilization.rounded()))%") }
        if let week { parts.append("7d \(Int(week.utilization.rounded()))%") }
        return parts.isEmpty ? "Claude …" : parts.joined(separator: " · ")
    }

    func refresh() async {
        do {
            // Token czytany przy każdym odświeżeniu, więc zmiana konta jest widoczna od razu.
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

    /// Tolerancyjne parsowanie: każdy klucz z obiektem zawierającym `utilization` jest oknem limitu.
    nonisolated static func parse(_ data: Data) throws -> [UsageWindow] {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ServiceError.unexpectedFormat
        }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoPlain = ISO8601DateFormatter()

        var result: [UsageWindow] = []
        for (key, value) in root {
            guard let dict = value as? [String: Any],
                  let util = (dict["utilization"] as? NSNumber)?.doubleValue else { continue }
            var reset: Date?
            if let s = dict["resets_at"] as? String {
                reset = iso.date(from: s) ?? isoPlain.date(from: s)
            }
            result.append(UsageWindow(
                id: key,
                title: titles[key] ?? key.replacingOccurrences(of: "_", with: " "),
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
        case .expired: return "Token wygasł. Uruchom Claude Code, aby go odświeżyć."
        case .rateLimited: return "Zbyt wiele żądań (429). Spróbuję ponownie później."
        case .unexpectedFormat: return "Nieoczekiwany format odpowiedzi API."
        case .http(let code): return "Błąd HTTP \(code)."
        }
    }
}
