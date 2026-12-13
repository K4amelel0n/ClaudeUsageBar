import AppKit

/// The menu bar icon setting: either an SF Symbol name or one of the usage icons that show the percentage.
///
/// Quick picks appear in the popover; any other SF Symbol can be chosen in the symbol picker window.
enum MenuBarIcon {
    /// Usage icons are stored under these names; they don't collide with SF Symbol names.
    static let usageRing = "usage.ring"
    static let usageBars = "usage.bars"
    private static let usageIcons: Set<String> = [usageRing, usageBars]

    static let defaultSymbol = "gauge.medium"

    static let options = [
        usageRing, usageBars, "gauge.medium", "speedometer", "chart.bar.fill", "chart.pie.fill",
        "battery.75", "timer", "hourglass", "sparkle", "brain", "bolt.fill",
    ]

    /// Percentage shown by usage icons in pickers, so their shape is recognizable.
    static let previewPercent: Double = 60

    static func isUsageIcon(_ name: String) -> Bool {
        usageIcons.contains(name)
    }

    /// The stored icon if it is a usage icon or an SF Symbol that exists on this macOS, otherwise the default.
    static func resolved(_ name: String?) -> String {
        guard let name, !name.isEmpty else { return defaultSymbol }
        if isUsageIcon(name) { return name }
        guard NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil else { return defaultSymbol }
        return name
    }

    /// The image for an icon setting. Usage icons draw `percent`; `color` (e.g. red near the limit)
    /// replaces the template rendering that adapts to light and dark menu bars.
    static func image(for name: String, percent: Double, color: NSColor? = nil) -> NSImage? {
        let image: NSImage?
        switch resolved(name) {
        case usageRing:
            image = UsageIcon.ring(percent: percent, color: color)
        case usageBars:
            image = UsageIcon.bars(percent: percent, color: color)
        case let symbol:
            let base = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            if let color {
                image = base?.withSymbolConfiguration(NSImage.SymbolConfiguration(paletteColors: [color]))
                image?.isTemplate = false
            } else {
                image = base
                image?.isTemplate = true
            }
        }
        return image
    }

    /// Readable name for tooltips and VoiceOver.
    static func displayName(_ name: String) -> String {
        switch name {
        case usageRing: return "Usage ring (shows %)"
        case usageBars: return "Usage bars (shows %)"
        default: return name
        }
    }
}
