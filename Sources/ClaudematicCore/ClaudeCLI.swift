import Foundation

/// Asks the installed `claude` command for plan usage. Credentials stay with that command.
public struct ClaudeCLI: Sendable {
    let executable: URL?

    init(executable: URL?) {
        self.executable = executable
    }

    public static func installed() -> ClaudeCLI {
        ClaudeCLI(executable: searchPath
            .map { URL(filePath: $0).appending(path: "claude") }
            .first { FileManager.default.isExecutableFile(atPath: $0.path) })
    }

    /// Apps opened from Finder do not get the shell's PATH.
    private static let searchPath: [String] = {
        let home = NSHomeDirectory()
        return ["\(home)/.local/bin", "\(home)/.claude/local", "/opt/homebrew/bin", "/usr/local/bin",
                "\(home)/.npm-global/bin", "\(home)/.bun/bin", "/usr/bin", "/bin"]
    }()

    public func fetchUsage(timeout: TimeInterval = 30) async throws -> Usage {
        let request = #"{"type":"control_request","request_id":"u1","request":{"subtype":"get_usage","skip_behaviors":true}}"# + "\n"
        let output = try await run(
            ["-p", "--input-format", "stream-json", "--output-format", "stream-json", "--verbose",
             "--no-session-persistence", "--setting-sources", "", "--strict-mcp-config", "--tools", ""],
            input: request, timeout: timeout, until: { UsageParser.replyLine(in: $0) != nil }
        ).output
        do {
            return try UsageParser.parse(output, now: Date())
        } catch UsageError.limitsNotApplicable {
            throw try await isSignedIn() ? UsageError.limitsNotApplicable : UsageError.signInRequired
        }
    }

    /// Opens the browser for sign-in and returns once it is finished there.
    public func signIn() async throws {
        let result: CommandResult
        do {
            result = try await run(["auth", "login"], timeout: 600)
        } catch UsageError.timedOut {
            throw UsageError.signInFailed(localized("timed out", tr: "süre doldu"))
        }
        guard result.status == 0 else {
            throw UsageError.signInFailed(UsageParser.lastLine(of: result.output))
        }
    }

    private func isSignedIn() async throws -> Bool {
        let output = try await run(["auth", "status"], timeout: 15).output
        let object = try? JSONSerialization.jsonObject(with: output) as? [String: Any]
        return object?["loggedIn"] as? Bool ?? false
    }

    private func run(
        _ arguments: [String], input: String = "", timeout: TimeInterval,
        until done: @escaping @Sendable (Data) -> Bool = { _ in false }
    ) async throws -> CommandResult {
        guard let executable else { throw UsageError.claudeNotFound }
        let home = NSHomeDirectory()
        let command = Command(
            executable: executable, arguments: arguments, input: input,
            environment: ["HOME": home, "USER": NSUserName(), "TERM": "dumb",
                          "TMPDIR": NSTemporaryDirectory(), "PATH": Self.searchPath.joined(separator: ":") + ":/usr/sbin:/sbin"],
            timeout: timeout, done: done)
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                DispatchQueue.global(qos: .utility).async {
                    continuation.resume(with: Result { try command.run() })
                }
            }
        } onCancel: {
            command.cancel()
        }
    }
}

struct CommandResult: Sendable {
    let output: Data
    let status: Int32
}

/// Runs one process to completion on the calling thread.
private final class Command: @unchecked Sendable {
    private let executable: URL
    private let arguments: [String]
    private let input: String
    private let environment: [String: String]
    private let timeout: TimeInterval
    private let done: @Sendable (Data) -> Bool
    private let lock = NSLock()
    private var cancelled = false

    init(executable: URL, arguments: [String], input: String, environment: [String: String],
         timeout: TimeInterval, done: @escaping @Sendable (Data) -> Bool) {
        self.executable = executable
        self.arguments = arguments
        self.input = input
        self.environment = environment
        self.timeout = timeout
        self.done = done
    }

    func cancel() { lock.withLock { cancelled = true } }
    private var isCancelled: Bool { lock.withLock { cancelled } }

    func run() throws -> CommandResult {
        let process = Process()
        let stdin = Pipe(), stdout = Pipe()
        process.executableURL = executable
        process.arguments = arguments
        process.environment = environment
        process.currentDirectoryURL = FileManager.default.temporaryDirectory
        process.standardInput = stdin
        process.standardOutput = stdout
        process.standardError = stdout
        do { try process.run() } catch { throw UsageError.commandFailed(error.localizedDescription) }
        defer { stop(process) }

        // A command that exits early must not take this app down with SIGPIPE.
        _ = fcntl(stdin.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
        try? stdin.fileHandleForWriting.write(contentsOf: Data(input.utf8))
        // Input stays open until the reply arrives: closing it may end the command first.
        defer { try? stdin.fileHandleForWriting.close() }

        let deadline = Date().addingTimeInterval(timeout)
        let fd = stdout.fileHandleForReading.fileDescriptor
        var output = Data()
        var buffer = [UInt8](repeating: 0, count: 65_536)
        while true {
            if isCancelled { throw CancellationError() }
            if Date() >= deadline { throw UsageError.timedOut }
            var descriptor = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
            guard poll(&descriptor, 1, 100) > 0 else { continue }
            let count = read(fd, &buffer, buffer.count)
            if count <= 0 { break }
            output.append(contentsOf: buffer[..<count])
            if done(output) { return CommandResult(output: output, status: 0) }
        }
        while process.isRunning {
            if isCancelled { throw CancellationError() }
            if Date() >= deadline { throw UsageError.timedOut }
            usleep(20_000)
        }
        return CommandResult(output: output, status: process.terminationStatus)
    }

    private func stop(_ process: Process) {
        guard process.isRunning else { return }
        process.terminate()
        let limit = Date().addingTimeInterval(2)
        while process.isRunning && Date() < limit { usleep(20_000) }
        if process.isRunning { kill(process.processIdentifier, SIGKILL) }
    }
}
