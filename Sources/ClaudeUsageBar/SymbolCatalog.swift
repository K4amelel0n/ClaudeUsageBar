import AppKit

/// All SF Symbols available on this Mac, read from the system's CoreGlyphs bundle.
///
/// There is no public API that lists SF Symbols. CoreGlyphs is an internal, undocumented
/// Apple bundle, so loading can fail on a future macOS; callers then get an empty catalog.
struct SymbolCatalog {
    struct Symbol: Identifiable {
        let name: String
        let keywords: [String]
        var id: String { name }

        func matches(_ query: String) -> Bool {
            name.localizedCaseInsensitiveContains(query)
                || keywords.contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }

    let symbols: [Symbol]

    var isEmpty: Bool { symbols.isEmpty }

    private static let resources = URL(
        fileURLWithPath: "/System/Library/CoreServices/CoreGlyphs.bundle/Contents/Resources")

    /// Script and right-to-left variants (e.g. `character.ar`) look like their base symbol in a picker.
    private static let localeSuffixes: Set<String> = [
        "ar", "bn", "el", "gu", "he", "hi", "ja", "km", "kn", "ko", "ml", "mni", "mr", "my",
        "or", "pa", "ru", "rtl", "sat", "si", "ta", "te", "th", "uk", "zh",
    ]

    /// Reads the plists; slow enough (~8k entries) that it should run off the main thread.
    static func load() -> SymbolCatalog {
        guard let data = try? Data(contentsOf: resources.appendingPathComponent("symbol_order.plist")),
              let order = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String]
        else { return SymbolCatalog(symbols: []) }

        var search: [String: [String]] = [:]
        if let data = try? Data(contentsOf: resources.appendingPathComponent("symbol_search.plist")),
           let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: [String]] {
            search = dict
        }

        let symbols = order
            .filter { name in
                guard let suffix = name.split(separator: ".").last else { return true }
                return !localeSuffixes.contains(String(suffix))
            }
            .map { Symbol(name: $0, keywords: search[$0] ?? []) }
        return SymbolCatalog(symbols: symbols)
    }
}
