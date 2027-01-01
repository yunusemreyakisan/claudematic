import AppKit
import ClaudematicCore
import Combine
import SwiftUI

@main
@MainActor
enum Main {
    static func main() {
        #if DEBUG
        if let folder = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"] {
            let folder = URL(filePath: folder)
            let hero = ProcessInfo.processInfo.environment["HERO"] != nil
            return hero ? Snapshots.writeHero(to: folder) : Snapshots.write(to: folder)
        }
        #endif
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = UsageModel()
    private let popover = NSPopover()
    private var statusItem: NSStatusItem?
    private var changes: AnyCancellable?
    private let needle = Needle()
    private var shown: (usage: Usage?, error: UsageError?)

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(togglePopover)
        statusItem = item

        let content = NSHostingController(rootView: PopoverView(model: model))
        content.sizingOptions = .preferredContentSize
        popover.contentViewController = content
        popover.behavior = .transient

        changes = model.$usage.combineLatest(model.$error).sink { [weak self] usage, error in
            guard let self else { return }
            shown = (usage, error)
            if let window = usage?.headline { needle.move(to: Double(window.remaining) / 100) }
            updateStatusItem()
        }
        needle.onMove = { [weak self] in self?.updateStatusItem() }
        model.start()
    }

    private func updateStatusItem() {
        guard let button = statusItem?.button else { return }
        StatusAppearance(usage: shown.usage, error: shown.error, needle: needle.position).apply(to: button)
    }

    @objc private func togglePopover() {
        guard let button = statusItem?.button else { return }
        if popover.isShown { return popover.performClose(nil) }
        model.refreshIfOld()
        needle.sweep()
        model.openings += 1
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }
}

/// What the menu bar shows for a given state.
@MainActor
struct StatusAppearance {
    let text: String
    let description: String
    let color: NSColor?
    let image: NSImage?

    init(usage: Usage?, error: UsageError?, needle: Double) {
        if let error {
            // No number here: an old one would look current.
            let signIn = error == .signInRequired
            text = signIn ? localized("Sign in", tr: "Giriş yap") : ""
            description = error.message
            color = nil
            image = NSImage(systemSymbolName: signIn ? "person.crop.circle" : "exclamationmark.triangle",
                            accessibilityDescription: nil)
        } else if let window = usage?.headline {
            let left = percentText(window.remaining), used = percentText(window.used)
            text = window.id == "five_hour" ? left : localized("Week \(left)", tr: "Hafta \(left)")
            description = localized("\(window.title): \(left) left, \(used) used",
                                    tr: "\(window.title): \(left) kaldı, \(used) kullanıldı")
            color = window.level.nsColor
            image = GaugeGlyph.image(position: needle, color: window.level.nsColor)
        } else {
            text = "…"
            description = localized("Loading Claude limit", tr: "Claude limiti alınıyor")
            color = nil
            image = GaugeGlyph.image(position: needle, color: nil)
        }
    }

    func apply(to button: NSStatusBarButton) {
        var attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        ]
        if let color { attributes[.foregroundColor] = color }
        button.image = image
        button.imagePosition = text.isEmpty ? .imageOnly : .imageLeading
        button.attributedTitle = NSAttributedString(string: text, attributes: attributes)
        button.toolTip = description
        button.setAccessibilityLabel(description)
    }
}
