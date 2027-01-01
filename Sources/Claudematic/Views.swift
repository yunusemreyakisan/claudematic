import ClaudematicCore
import SwiftUI

extension Level {
    var nsColor: NSColor? {
        switch self {
        case .normal: nil
        case .warning: .systemOrange
        case .critical: .systemRed
        }
    }

    var color: Color { nsColor.map(Color.init(nsColor:)) ?? .accentColor }
}

struct PopoverView: View {
    @ObservedObject var model: UsageModel

    var body: some View {
        TimelineView(.periodic(from: .now, by: 15)) { timeline in
            VStack(alignment: .leading, spacing: 14) {
                header
                if let error = model.error { ErrorView(model: model, error: error) }
                if let usage = model.usage {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(usage.windows) { LimitRow(window: $0, now: timeline.date) }
                    }
                    .opacity(model.error == nil ? 1 : 0.45)
                    Text(updatedText(usage, now: timeline.date))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if model.error == nil {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("Limit bilgisi alınıyor…").foregroundStyle(.secondary)
                    }
                }
                Divider()
                footer
            }
        }
        .padding(16)
        .frame(width: 300)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var header: some View {
        HStack {
            Text("Claudematic").font(.headline)
            Spacer()
            if let plan = model.usage?.plan {
                Text(plan.capitalized).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let problem = model.launchAtLoginProblem {
                Text(problem).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Button(model.isRefreshing ? "Yenileniyor…" : "Yenile") { model.refresh() }
                    .disabled(model.isRefreshing)
                Spacer()
                Button("Çıkış") { NSApp.terminate(nil) }
            }
        }
    }

    private func updatedText(_ usage: Usage, now: Date) -> String {
        let age = now.timeIntervalSince(usage.fetchedAt)
        let when = age < 60 ? "az önce" : "\(durationText(age)) önce"
        return model.error == nil ? "Güncellendi: \(when)" : "Son bilinen değerler: \(when)"
    }
}

private struct LimitRow: View {
    let window: LimitWindow
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(window.title).fontWeight(.medium)
                Spacer()
                Text("%\(window.remaining) kaldı").foregroundStyle(window.level.nsColor == nil ? .primary : window.level.color)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(.quaternary)
                    Capsule().fill(window.level.color)
                        .frame(width: geometry.size.width * min(1, max(0, window.percent / 100)))
                }
            }
            .frame(height: 6)
            HStack {
                Text("%\(window.used) kullanıldı")
                Spacer()
                if let reset = window.resetText(now: now) { Text(reset) }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}

private struct ErrorView: View {
    @ObservedObject var model: UsageModel
    let error: UsageError

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label {
                Text(model.isSigningIn ? "Tarayıcıda açılan sayfada girişi tamamla." : error.message)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: model.isSigningIn ? "safari" : "exclamationmark.triangle")
                    .foregroundStyle(model.isSigningIn ? Color.accentColor : .orange)
            }
            if model.isSigningIn {
                HStack {
                    ProgressView().controlSize(.small)
                    Button("Vazgeç") { model.cancelSignIn() }
                }
            } else if error.offersSignIn {
                signInButton
            }
        }
    }

    @ViewBuilder private var signInButton: some View {
        if error == .signInRequired {
            Button("Giriş yap") { model.signIn() }.buttonStyle(.borderedProminent)
        } else {
            Button("Yeniden giriş yap") { model.signIn() }
        }
    }
}
