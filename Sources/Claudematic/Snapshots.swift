#if DEBUG
import ClaudematicCore
import SwiftUI

/// Draws each state to a PNG, so states that are hard to reach can be looked at.
@MainActor
enum Snapshots {
    static func write(to folder: URL) {
        _ = NSApplication.shared
        func usage(_ session: Double, _ week: Double) -> Usage {
            Usage(plan: "pro", windows: [
                LimitWindow(id: "five_hour", title: "5 saatlik limit", percent: session, resetsAt: .now + 17_790),
                LimitWindow(id: "seven_day", title: "Haftalık limit", percent: week, resetsAt: .now + 575_000),
            ], fetchedAt: .now - 130)
        }
        let states: [(String, UsageModel)] = [
            ("1-normal", UsageModel(usage: usage(3, 0))),
            ("2-uyari", UsageModel(usage: usage(78, 92))),
            ("3-giris", UsageModel(error: .signInRequired)),
            ("4-giris-suruyor", UsageModel(error: .signInRequired, isSigningIn: true)),
            ("6-bekliyor", UsageModel()),
            ("7-kritik", UsageModel(usage: usage(94, 61))),
            ("5-hata", UsageModel(usage: usage(40, 20), error: .temporarilyUnavailable)),
        ]
        for (name, model) in states {
            let button = NSStatusBarButton(frame: NSRect(x: 0, y: 0, width: 110, height: 24))
            let needle = Double(model.usage?.headline?.remaining ?? 0) / 100
            StatusAppearance(usage: model.usage, error: model.error, needle: needle).apply(to: button)
            save(button, to: folder.appending(path: "\(name)-bar.png"))
            let view = NSHostingView(rootView: PopoverView(model: model).background(Color(nsColor: .windowBackgroundColor)))
            view.frame.size = view.fittingSize
            save(view, to: folder.appending(path: "\(name).png"))
        }
    }

    private static func save(_ view: NSView, to file: URL) {
        let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = view
        view.layoutSubtreeIfNeeded()
        // The dial takes a moment to fill up.
        RunLoop.main.run(until: .now + 1.3)
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        try? bitmap.representation(using: .png, properties: [:])?.write(to: file)
    }
}
#endif
