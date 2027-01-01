import AppKit
import ClaudematicCore
import ServiceManagement

@MainActor
final class UsageModel: ObservableObject {
    static let refreshInterval: TimeInterval = {
        #if DEBUG
        if let text = ProcessInfo.processInfo.environment["REFRESH_SECONDS"], let value = Double(text) { return value }
        #endif
        return 5 * 60
    }()

    @Published private(set) var usage: Usage?
    @Published private(set) var error: UsageError?
    @Published private(set) var isRefreshing = false
    @Published private(set) var isSigningIn = false
    @Published private(set) var launchAtLoginProblem: String?
    /// Counts window openings, so the dial can fill up each time.
    @Published var openings = 0

    private var timer: Timer?
    private var signInTask: Task<Void, Never>?

    init(usage: Usage? = nil, error: UsageError? = nil, isSigningIn: Bool = false) {
        self.usage = usage
        self.error = error
        self.isSigningIn = isSigningIn
    }

    func start() {
        launchAtLogin()
        let timer = Timer(timeInterval: Self.refreshInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = Self.refreshInterval / 20
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                // The network needs a moment after waking.
                try? await Task.sleep(for: .seconds(5))
                self?.refresh()
            }
        }
        refresh()
    }

    func refresh() {
        guard !isRefreshing else { return }
        isRefreshing = true
        Task {
            do {
                usage = try await ClaudeCLI.installed().fetchUsage()
                error = nil
            } catch {
                record(error)
            }
            isRefreshing = false
        }
    }

    func refreshIfOld() {
        if let usage, error == nil, Date().timeIntervalSince(usage.fetchedAt) < 60 { return }
        refresh()
    }

    func signIn() {
        guard !isSigningIn else { return }
        isSigningIn = true
        signInTask = Task {
            do {
                try await ClaudeCLI.installed().signIn()
                // A different account may have signed in.
                usage = nil
                error = nil
                refresh()
            } catch is CancellationError {
            } catch {
                record(error)
            }
            isSigningIn = false
        }
    }

    func cancelSignIn() { signInTask?.cancel() }

    /// Keeps the app in the login items. macOS still lets the user switch it off there.
    private func launchAtLogin() {
        // Development builds run outside an app bundle and cannot be login items.
        guard Bundle.main.bundleIdentifier != nil else { return }
        defer { NSLog("Login item enabled: %@", SMAppService.mainApp.status == .enabled ? "yes" : "no") }
        guard SMAppService.mainApp.status != .enabled else { return }
        do {
            try SMAppService.mainApp.register()
        } catch {
            NSLog("Login item registration failed: %@", error.localizedDescription)
        }
        if SMAppService.mainApp.status != .enabled {
            launchAtLoginProblem = localized(
                "To start with your Mac, allow Claudematic in System Settings › General › Login Items.",
                tr: "Mac açılınca başlaması için Sistem Ayarları › Genel › Giriş Öğeleri'nden izin ver.")
        }
    }

    private func record(_ error: Error) {
        self.error = error as? UsageError ?? .commandFailed(error.localizedDescription)
    }
}
