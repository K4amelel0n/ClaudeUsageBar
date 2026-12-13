import AppKit

/// Quick picks for the menu bar icon; any other SF Symbol can be chosen in the symbol picker window.
enum MenuBarIcon {
    static let defaultSymbol = "gauge.medium"

    static let options = [
        "gauge.medium", "speedometer", "chart.bar.fill", "chart.pie.fill", "battery.75", "timer",
        "hourglass", "sparkle", "brain", "bolt.fill", "flame.fill", "cpu",
    ]

    /// The stored symbol if it exists on this macOS, otherwise the default.
    static func resolved(_ name: String?) -> String {
        guard let name, !name.isEmpty,
              NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil
        else { return defaultSymbol }
        return name
    }
}
