import ClaudematicCore
import SwiftUI

extension Level {
    /// For the menu bar, where a normal level follows the bar's own look.
    var nsColor: NSColor? {
        switch self {
        case .normal: nil
        case .warning: .systemOrange
        case .critical: .systemRed
        }
    }

    var color: Color { nsColor.map(Color.init(nsColor:)) ?? Color(red: 0.20, green: 0.70, blue: 0.53) }
}

struct PopoverView: View {
    @ObservedObject var model: UsageModel

    var body: some View {
        TimelineView(.periodic(from: .now, by: 15)) { timeline in
            VStack(spacing: 14) {
                header
                if let error = model.error {
                    ErrorView(model: model, error: error).card()
                }
                if let usage = model.usage, let headline = usage.headline {
                    limits(usage, headline: headline, now: timeline.date)
                        .opacity(model.error == nil ? 1 : 0.45)
                } else if model.error == nil {
                    LimitDial(window: nil, now: timeline.date, openings: model.openings)
                }
                footer(now: timeline.date)
            }
        }
        .padding(16)
        .frame(width: 280)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var header: some View {
        HStack {
            Text("Claudematic").font(.headline)
            Spacer()
            if let plan = model.usage?.plan {
                Text(plan.capitalized)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(.primary.opacity(0.07), in: .capsule)
                    .accessibilityLabel("Plan: \(plan.capitalized)")
            }
        }
    }

    private func limits(_ usage: Usage, headline: LimitWindow, now: Date) -> some View {
        let others = usage.windows.filter { $0.id != headline.id }
        return VStack(spacing: 16) {
            LimitDial(window: headline, now: now, openings: model.openings)
            if !others.isEmpty {
                VStack(spacing: 14) {
                    ForEach(others) { LimitRow(window: $0, now: now) }
                }
                .card()
            }
        }
    }

    private func footer(now: Date) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if let problem = model.launchAtLoginProblem {
                Text(problem).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                IconButton(symbol: "arrow.clockwise", label: localized("Refresh", tr: "Yenile"), isBusy: model.isRefreshing) { model.refresh() }
                Text(statusText(now: now)).font(.caption).foregroundStyle(.secondary)
                Spacer()
                IconButton(symbol: "power", label: localized("Quit", tr: "Çıkış")) { NSApp.terminate(nil) }
            }
        }
    }

    private func statusText(now: Date) -> String {
        if model.isRefreshing { return localized("Refreshing…", tr: "Yenileniyor…") }
        guard let usage = model.usage else { return "" }
        let age = now.timeIntervalSince(usage.fetchedAt)
        let when = age < 60
            ? localized("just now", tr: "az önce")
            : localized("\(durationText(age)) ago", tr: "\(durationText(age)) önce")
        return model.error == nil
            ? localized("Updated \(when)", tr: "Güncellendi: \(when)")
            : localized("Last known values: \(when)", tr: "Son bilinen değerler: \(when)")
    }
}

/// The main limit: a large version of the menu bar's dial. It fills up each time the window opens.
private struct LimitDial: View {
    /// `nil` while the first answer is on its way.
    let window: LimitWindow?
    let now: Date
    let openings: Int
    @State private var shown = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var target: Double { Double(window?.remaining ?? 0) / 100 }

    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                DialTicks(position: shown, color: window?.level.color ?? .secondary)
                VStack(spacing: 0) {
                    if let window {
                        Text(percentText(window.remaining))
                            .font(.system(size: 42, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .foregroundStyle(window.level == .normal ? .primary : window.level.color)
                        Text(localized("left", tr: "kaldı")).font(.callout).foregroundStyle(.secondary)
                    } else {
                        ProgressView().controlSize(.small)
                        Text(localized("Loading…", tr: "Alınıyor…")).font(.callout).foregroundStyle(.secondary).padding(.top, 6)
                    }
                }
            }
            .frame(width: 168, height: 150)
            if let window {
                Text(window.title).font(.callout.weight(.medium))
                if let reset = window.resetText(now: now) {
                    Text(reset).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .onAppear { fill(from: 0) }
        .onChange(of: openings) { fill(from: 0) }
        .onChange(of: target) { fill(from: shown) }
    }

    private func fill(from start: Double) {
        guard !reduceMotion else { shown = target; return }
        shown = start
        withAnimation(.spring(duration: 0.9, bounce: 0.18)) { shown = target }
    }
}

private struct DialTicks: View, Animatable {
    var position: Double
    let color: Color
    nonisolated var animatableData: Double {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let count = 46
            let center = CGPoint(x: size.width / 2, y: size.width / 2), radius = size.width / 2 - 2
            for index in 0..<count {
                let fraction = Double(index) / Double(count - 1)
                let angle = (135 + 270 * fraction) * .pi / 180
                // A tick lights up as the value passes it.
                let lit = min(1, max(0, (position - fraction) * Double(count - 1) + 1))
                var tick = Path()
                tick.move(to: CGPoint(x: center.x + cos(angle) * (radius - 11), y: center.y + sin(angle) * (radius - 11)))
                tick.addLine(to: CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius))
                let style = StrokeStyle(lineWidth: 3.6, lineCap: .round)
                context.stroke(tick, with: .color(.primary.opacity(0.12)), style: style)
                if lit > 0, position > 0 { context.stroke(tick, with: .color(color.opacity(lit)), style: style) }
            }
        }
        .accessibilityHidden(true)
    }
}

private struct LimitRow: View {
    let window: LimitWindow
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline) {
                Text(window.title).font(.callout.weight(.medium))
                Spacer()
                Text(localized("\(percentText(window.remaining)) left", tr: "\(percentText(window.remaining)) kaldı"))
                    .font(.callout)
                    .foregroundStyle(window.level == .normal ? .primary : window.level.color)
            }
            // Shows what is left, like the dial.
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(.primary.opacity(0.12))
                    Capsule().fill(window.level.color)
                        .frame(width: geometry.size.width * Double(window.remaining) / 100)
                }
            }
            .frame(height: 5)
            if let reset = window.resetText(now: now) {
                Text(reset).font(.caption).foregroundStyle(.secondary)
            }
        }
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}

private struct IconButton: View {
    let symbol: String, label: String
    var isBusy = false
    let action: () -> Void
    @State private var isHovered = false
    @State private var turns = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .rotationEffect(.degrees(turns * 360))
                .frame(width: 26, height: 26)
                .background(.primary.opacity(isHovered && !isBusy ? 0.14 : 0.07), in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        .onHover { isHovered = $0 }
        .help(label)
        .accessibilityLabel(label)
        .task(id: isBusy) {
            // Whole turns only, so the arrow never stops halfway.
            while isBusy, !reduceMotion, !Task.isCancelled {
                withAnimation(.linear(duration: 0.8)) { turns += 1 }
                try? await Task.sleep(for: .seconds(0.8))
            }
        }
    }
}

private extension View {
    func card() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(.primary.opacity(0.05), in: .rect(cornerRadius: 12))
    }
}

private struct ErrorView: View {
    @ObservedObject var model: UsageModel
    let error: UsageError

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label {
                Text(model.isSigningIn ? localized("Finish signing in from your browser.", tr: "Tarayıcıda açılan sayfada girişi tamamla.") : error.message)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: model.isSigningIn ? "safari" : "exclamationmark.triangle")
                    .foregroundStyle(model.isSigningIn ? Color.accentColor : .orange)
            }
            if model.isSigningIn {
                HStack {
                    ProgressView().controlSize(.small)
                    Button(localized("Cancel", tr: "Vazgeç")) { model.cancelSignIn() }
                }
            } else if error.offersSignIn {
                signInButton
            }
        }
    }

    @ViewBuilder private var signInButton: some View {
        if error == .signInRequired {
            Button(localized("Sign in", tr: "Giriş yap")) { model.signIn() }.buttonStyle(.borderedProminent)
        } else {
            Button(localized("Sign in again", tr: "Yeniden giriş yap")) { model.signIn() }
        }
    }
}
