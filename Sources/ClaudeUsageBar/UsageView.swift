import SwiftUI

struct UsageView: View {
    @ObservedObject var service: UsageService
    var onMoreIcons: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Claude usage").font(.headline)
                Spacer()
                if service.isLoading && !service.windows.isEmpty {
                    ProgressView().controlSize(.small)
                }
            }

            if service.windows.isEmpty && service.errorMessage == nil {
                ProgressView().frame(maxWidth: .infinity)
            }

            ForEach(service.windows) { window in
                WindowRow(window: window)
            }

            if let error = service.errorMessage {
                Text(error).font(.caption).foregroundStyle(.red)
            }

            Divider()
            Picker("Auto-refresh", selection: $service.refreshIntervalMinutes) {
                ForEach(UsageService.intervalOptions, id: \.self) { minutes in
                    Text(minutes == 0 ? "Off" : "Every \(minutes) min").tag(minutes)
                }
            }
            .pickerStyle(.menu)
            .font(.caption)

            IconPicker(selection: $service.menuBarIcon, onMore: onMoreIcons)

            HStack {
                if let updated = service.lastUpdated {
                    Text("Updated: \(updated.formatted(date: .omitted, time: .shortened))")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Refresh") { Task { await service.refresh() } }
                Button("Quit") { NSApplication.shared.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 280)
    }
}

private struct IconPicker: View {
    @Binding var selection: String
    let onMore: () -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 6)

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Menu bar icon").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("More…", action: onMore).font(.caption)
            }
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(MenuBarIcon.options, id: \.self) { symbol in
                    Button { selection = symbol } label: {
                        MenuBarIconImage(name: symbol)
                            .frame(maxWidth: .infinity, minHeight: 26)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(symbol == selection ? Color.accentColor.opacity(0.25) : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(symbol == selection ? Color.accentColor : Color.clear, lineWidth: 1)
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(MenuBarIcon.displayName(symbol))
                    .accessibilityLabel(MenuBarIcon.displayName(symbol))
                    .accessibilityAddTraits(symbol == selection ? .isSelected : [])
                }
            }
        }
    }
}

/// Preview of a menu bar icon setting; usage icons are drawn at `MenuBarIcon.previewPercent`.
struct MenuBarIconImage: View {
    let name: String

    var body: some View {
        if MenuBarIcon.isUsageIcon(name),
           let image = MenuBarIcon.image(for: name, percent: MenuBarIcon.previewPercent) {
            Image(nsImage: image).renderingMode(.template)
        } else {
            Image(systemName: MenuBarIcon.resolved(name))
        }
    }
}

private struct WindowRow: View {
    let window: UsageWindow

    private var color: Color {
        switch window.utilization {
        case ..<60: return .green
        case ..<85: return .orange
        default: return .red
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(window.title)
                Spacer()
                Text("\(Int(window.utilization.rounded()))%").monospacedDigit()
            }
            ProgressView(value: min(max(window.utilization, 0), 100), total: 100).tint(color)
            if let reset = window.resetsAt {
                Text("Resets \(reset.formatted(.relative(presentation: .named)))")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
