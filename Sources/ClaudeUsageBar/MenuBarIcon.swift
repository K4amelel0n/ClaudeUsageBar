import AppKit

/// The SF Symbols the user can pick for the menu bar icon.
enum MenuBarIcon {
    static let defaultSymbol = "gauge.medium"

    static let options = [
        "gauge.medium", "speedometer", "chart.bar.fill", "chart.pie.fill", "battery.75", "timer",
        "hourglass", "sparkle", "brain", "bolt.fill", "flame.fill", "cpu",
    ]

    /// The stored symbol if it is one of the options and exists on this macOS, otherwise the default.
    static func resolved(_ name: String?) -> String {
        guard let name, options.contains(name),
              NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil
        else { return defaultSymbol }
        return name
    }
}
