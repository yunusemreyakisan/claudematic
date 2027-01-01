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
            return Snapshots.write(to: URL(filePath: folder))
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
            guard let button = self?.statusItem?.button else { return }
            StatusAppearance(usage: usage, error: error).apply(to: button)
        }
        model.start()
    }

    @objc private func togglePopover() {
        guard let button = statusItem?.button else { return }
        if popover.isShown { return popover.performClose(nil) }
        model.refreshIfOld()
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

    init(usage: Usage?, error: UsageError?) {
        if let error {
            // No number here: an old one would look current.
            let signIn = error == .signInRequired
            text = signIn ? "Giriş yap" : ""
            description = error.message
            color = nil
            image = NSImage(systemSymbolName: signIn ? "person.crop.circle" : "exclamationmark.triangle",
                            accessibilityDescription: nil)
        } else if let window = usage?.headline {
            text = window.id == "five_hour" ? "%\(window.remaining)" : "Hafta %\(window.remaining)"
            description = "\(window.title): %\(window.remaining) kaldı, %\(window.used) kullanıldı"
            color = window.level.nsColor
            image = Self.claudeIcon(color: window.level.nsColor)
        } else {
            text = "…"
            description = "Claude limiti alınıyor"
            color = nil
            image = Self.claudeIcon(color: nil)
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

    /// The menu bar icon of the installed Claude app.
    private static let claudeTemplate: NSImage? = NSWorkspace.shared
        .urlForApplication(withBundleIdentifier: "com.anthropic.claudefordesktop")
        .flatMap(Bundle.init(url:))?
        .image(forResource: "TrayIconTemplate")

    private static func claudeIcon(color: NSColor?) -> NSImage? {
        guard let template = claudeTemplate ?? NSImage(systemSymbolName: "asterisk", accessibilityDescription: nil) else {
            return nil
        }
        // Template images follow the menu bar's light or dark look.
        template.isTemplate = true
        guard let color else { return template }
        let tinted = NSImage(size: template.size, flipped: false) { bounds in
            template.draw(in: bounds)
            color.set()
            bounds.fill(using: .sourceAtop)
            return true
        }
        tinted.isTemplate = false
        return tinted
    }
}
