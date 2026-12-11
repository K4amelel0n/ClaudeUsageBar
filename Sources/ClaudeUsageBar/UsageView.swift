import SwiftUI

struct UsageView: View {
    @ObservedObject var service: UsageService

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Zużycie Claude").font(.headline)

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
            HStack {
                if let updated = service.lastUpdated {
                    Text("Aktualizacja: \(updated.formatted(date: .omitted, time: .shortened))")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Odśwież") { Task { await service.refresh() } }
                Button("Zakończ") { NSApplication.shared.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 280)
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
                Text("Reset: \(reset.formatted(.relative(presentation: .named)))")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
