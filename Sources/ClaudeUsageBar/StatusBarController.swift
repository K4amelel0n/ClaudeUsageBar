import AppKit
import Combine
import SwiftUI

/// Icon-only menu bar item. Clicking or hovering shows the usage popover, and showing it triggers a refresh.
@MainActor
final class StatusBarController: NSObject, NSPopoverDelegate {
    private let service: UsageService
    private let statusItem: NSStatusItem
    private let popover = NSPopover()
    private var cancellables = Set<AnyCancellable>()

    /// Opened by a click: stays open until the user clicks elsewhere.
    private var isPinned = false
    private var isMouseOverIcon = false
    private var isMouseOverPopover = false
    private var pendingOpen: DispatchWorkItem?
    private var pendingClose: DispatchWorkItem?

    private let hoverOpenDelay: TimeInterval = 0.3
    private let hoverCloseDelay: TimeInterval = 0.3

    init(service: UsageService) {
        self.service = service
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        popover.contentViewController = NSHostingController(
            rootView: UsageView(service: service)
                .onHover { [weak self] inside in self?.popoverHoverChanged(inside) }
        )

        if let button = statusItem.button {
            button.target = self
            button.action = #selector(iconClicked)
            button.addTrackingArea(NSTrackingArea(
                rect: .zero,
                options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                owner: self,
                userInfo: nil))
        }

        updateIcon()
        service.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.updateIcon() }
            .store(in: &cancellables)
    }

    // MARK: Icon

    /// Ring filled to the highest utilization, with the percentage next to it; both turn red near the limit.
    private func updateIcon() {
        guard let button = statusItem.button else { return }
        let percent = service.maxUtilization
        let color: NSColor? = service.isNearLimit ? .systemRed : nil

        let image = UsageIcon.ring(percent: percent ?? 0, color: color)
        var description = "Claude usage"
        if let percent { description += " \(Int(percent.rounded()))%" }
        if service.isNearLimit { description += ", near limit" }
        image.accessibilityDescription = description
        button.image = image
        button.imagePosition = .imageLeading

        // No data yet (first load or error): show only the ring.
        let title = percent.map { "\(Int($0.rounded()))%" } ?? ""
        let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        if let color, !title.isEmpty {
            button.attributedTitle = NSAttributedString(
                string: title, attributes: [.font: font, .foregroundColor: color])
        } else {
            button.font = font
            button.title = title
        }
    }

    // MARK: Click

    @objc private func iconClicked() {
        cancelPendingOpen()
        cancelPendingClose()
        if popover.isShown && isPinned {
            popover.performClose(nil)
            return
        }
        isPinned = true
        NSApp.activate(ignoringOtherApps: true)
        showPopover()
    }

    // MARK: Hover

    @objc func mouseEntered(with event: NSEvent) {
        isMouseOverIcon = true
        cancelPendingClose()
        guard !popover.isShown else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.isMouseOverIcon, !self.popover.isShown else { return }
            self.showPopover()
        }
        pendingOpen = work
        DispatchQueue.main.asyncAfter(deadline: .now() + hoverOpenDelay, execute: work)
    }

    @objc func mouseExited(with event: NSEvent) {
        isMouseOverIcon = false
        cancelPendingOpen()
        scheduleHoverClose()
    }

    private func popoverHoverChanged(_ inside: Bool) {
        isMouseOverPopover = inside
        if inside {
            cancelPendingClose()
        } else {
            scheduleHoverClose()
        }
    }

    private func scheduleHoverClose() {
        guard popover.isShown, !isPinned else { return }
        cancelPendingClose()
        let work = DispatchWorkItem { [weak self] in
            guard let self, !self.isPinned, !self.isMouseOverIcon, !self.isMouseOverPopover else { return }
            self.popover.performClose(nil)
        }
        pendingClose = work
        DispatchQueue.main.asyncAfter(deadline: .now() + hoverCloseDelay, execute: work)
    }

    private func cancelPendingOpen() {
        pendingOpen?.cancel()
        pendingOpen = nil
    }

    private func cancelPendingClose() {
        pendingClose?.cancel()
        pendingClose = nil
    }

    // MARK: Popover

    private func showPopover() {
        guard let button = statusItem.button else { return }
        service.refreshIfNeeded()
        if !popover.isShown {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    nonisolated func popoverDidClose(_ notification: Notification) {
        MainActor.assumeIsolated {
            isPinned = false
            isMouseOverPopover = false
            cancelPendingClose()
        }
    }
}
