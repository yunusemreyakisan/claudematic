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
                LimitWindow(id: "five_hour", title: localized("5-hour limit", tr: "5 saatlik limit"), percent: session, resetsAt: .now + 17_790),
                LimitWindow(id: "seven_day", title: localized("Weekly limit", tr: "Haftalık limit"), percent: week, resetsAt: .now + 575_000),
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

    /// The README's picture: SNAPSHOT_DIR=docs/images with HERO=1.
    static func writeHero(to folder: URL) {
        _ = NSApplication.shared
        for (name, appearance) in [("hero-light", NSAppearance.Name.aqua), ("hero-dark", .darkAqua)] {
            let view = NSHostingView(rootView: Hero())
            view.appearance = NSAppearance(named: appearance)
            view.frame.size = view.fittingSize
            save(view, to: folder.appending(path: "\(name).png"))
        }
    }

    private struct Hero: View {
        @Environment(\.colorScheme) private var scheme

        var body: some View {
            let dark = scheme == .dark
            HStack(spacing: 40) {
                state(session: 28, week: 41)
                state(session: 82, week: 47)
            }
            .padding(.init(top: 26, leading: 40, bottom: 26, trailing: 40))
            .background(LinearGradient(
                colors: dark
                    ? [Color(red: 0.30, green: 0.14, blue: 0.09), Color(red: 0.10, green: 0.07, blue: 0.06)]
                    : [Color(red: 0.97, green: 0.80, blue: 0.70), Color(red: 1.00, green: 0.98, blue: 0.96)],
                startPoint: .top, endPoint: .bottom), in: .rect(cornerRadius: 20))
        }

        private func state(session: Double, week: Double) -> some View {
            let usage = Usage(plan: "pro", windows: [
                LimitWindow(id: "five_hour", title: localized("5-hour limit", tr: "5 saatlik limit"), percent: session, resetsAt: .now + 9_830),
                LimitWindow(id: "seven_day", title: localized("Weekly limit", tr: "Haftalık limit"), percent: week, resetsAt: .now + 376_000),
            ], fetchedAt: .now)
            let level = usage.windows[0].level, left = usage.windows[0].remaining
            let ink = level.nsColor ?? (scheme == .dark ? .white : .black)
            return VStack(spacing: 16) {
                HStack(spacing: 5) {
                    Image(nsImage: GaugeGlyph.image(position: Double(left) / 100, color: ink))
                    Text(percentText(left)).font(.system(size: 17)).foregroundStyle(Color(nsColor: ink))
                }
                .frame(height: 28)
                PopoverView(model: UsageModel(usage: usage))
                    .background(scheme == .dark ? Color(white: 0.15) : Color(white: 0.98), in: .rect(cornerRadius: 14))
            }
        }
    }

    private static func save(_ view: NSView, to file: URL) {
        let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.backgroundColor = .clear
        window.isOpaque = false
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
