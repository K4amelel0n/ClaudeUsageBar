import AppKit
import SwiftUI

/// Searchable grid of every SF Symbol on this Mac. Picking one applies it to the menu bar immediately.
struct SymbolPickerView: View {
    @ObservedObject var service: UsageService
    let onDone: () -> Void

    @State private var catalog: SymbolCatalog?
    @State private var query = ""

    private let columns = [GridItem(.adaptive(minimum: 44, maximum: 56), spacing: 6)]

    private var results: [SymbolCatalog.Symbol] {
        guard let catalog else { return [] }
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? catalog.symbols : catalog.symbols.filter { $0.matches(trimmed) }
    }

    var body: some View {
        VStack(spacing: 0) {
            TextField("Search symbols", text: $query)
                .textFieldStyle(.roundedBorder)
                .padding(12)

            Divider()

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            HStack(spacing: 8) {
                MenuBarIconImage(name: service.menuBarIcon)
                Text(MenuBarIcon.displayName(service.menuBarIcon)).font(.callout).textSelection(.enabled)
                Spacer()
                Button("Reset") { service.menuBarIcon = MenuBarIcon.defaultSymbol }
                Button("Done", action: onDone).keyboardShortcut(.defaultAction)
            }
            .padding(12)
        }
        .frame(minWidth: 420, minHeight: 360)
        .task {
            let loaded = await Task.detached(priority: .userInitiated) { SymbolCatalog.load() }.value
            catalog = loaded
        }
    }

    @ViewBuilder
    private var content: some View {
        if let catalog {
            if catalog.isEmpty {
                message("Can't read the list of SF Symbols on this macOS.\nUse the icons in the popover instead.")
            } else if results.isEmpty {
                message("No symbols match “\(query)”.")
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(results) { symbol in
                            SymbolCell(name: symbol.name, isSelected: symbol.name == service.menuBarIcon) {
                                service.menuBarIcon = symbol.name
                            }
                        }
                    }
                    .padding(12)
                }
            }
        } else {
            ProgressView()
        }
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .multilineTextAlignment(.center)
            .foregroundStyle(.secondary)
            .padding()
    }
}

private struct SymbolCell: View {
    let name: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.title2)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isSelected ? Color.accentColor.opacity(0.25) : Color.primary.opacity(0.05))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 1.5)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Hosts `SymbolPickerView` in a regular window; the app has no Dock icon, so it activates itself first.
@MainActor
final class SymbolPickerWindowController {
    private let service: UsageService
    private var window: NSWindow?

    init(service: UsageService) {
        self.service = service
    }

    func show() {
        if window == nil {
            let hosting = NSHostingController(
                rootView: SymbolPickerView(service: service) { [weak self] in self?.window?.close() })
            let window = NSWindow(contentViewController: hosting)
            window.title = "Choose Menu Bar Icon"
            window.styleMask = [.titled, .closable, .resizable]
            window.setContentSize(NSSize(width: 480, height: 520))
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
