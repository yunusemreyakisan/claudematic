import Foundation
import Testing
@testable import ClaudematicCore

/// Writes a stand-in for the `claude` command, so these tests need no account.
private func fakeClaude(_ script: String) throws -> ClaudeCLI {
    let dir = FileManager.default.temporaryDirectory.appending(path: "claudematic-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let file = dir.appending(path: "claude")
    try Data("#!/bin/bash\n\(script)\n".utf8).write(to: file)
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
    return ClaudeCLI(executable: file)
}

private let okReply = #"{"type":"control_response","response":{"subtype":"success","response":{"subscription_type":"pro","rate_limits_available":true,"rate_limits":{"five_hour":{"utilization":12,"resets_at":null}}}}}"#
private let notApplicable = #"{"type":"control_response","response":{"subtype":"success","response":{"subscription_type":null,"rate_limits_available":false,"rate_limits":null}}}"#

@Test func sendsUsageRequestAndReadsReply() async throws {
    let cli = try fakeClaude(#"read line; [[ "$line" == *'"get_usage"'* ]] && echo '\#(okReply)'"#)
    #expect(try await cli.fetchUsage().windows[0].used == 12)
}

@Test func keepsInputOpenUntilALateReplyArrives() async throws {
    // Exits without answering if its input closes within the first second.
    let cli = try fakeClaude(#"""
    read line
    perl -e 'vec($r,0,1)=1; exit(select($r,undef,undef,1) ? 3 : 0)' || exit 3
    echo '\#(okReply)'
    cat >/dev/null
    """#)
    #expect(try await cli.fetchUsage().windows[0].used == 12)
}

@Test func givesUpOnAHungCommand() async throws {
    let cli = try fakeClaude("trap '' TERM; while true; do sleep 0.2; done")
    let start = Date()
    await #expect(throws: UsageError.timedOut) { try await cli.fetchUsage(timeout: 0.5) }
    #expect(Date().timeIntervalSince(start) < 6)
}

@Test func asksToSignInWhenLoggedOut() async throws {
    let cli = try fakeClaude(#"if [ "$1" = auth ]; then echo '{ "loggedIn": false }'; exit 1; fi; read line; echo '\#(notApplicable)'"#)
    await #expect(throws: UsageError.signInRequired) { try await cli.fetchUsage() }
}

@Test func reportsNoPlanLimitsWhenLoggedInWithoutAPlan() async throws {
    let cli = try fakeClaude(#"if [ "$1" = auth ]; then echo '{ "loggedIn": true }'; exit 0; fi; read line; echo '\#(notApplicable)'"#)
    await #expect(throws: UsageError.limitsNotApplicable) { try await cli.fetchUsage() }
}

@Test func reportsMissingCommand() async {
    let cli = ClaudeCLI(executable: nil)
    await #expect(throws: UsageError.claudeNotFound) { try await cli.fetchUsage() }
}

@Test func commandThatExitsAtOnceReportsItsMessage() async throws {
    let cli = try fakeClaude("echo 'bad install' >&2; exit 1")
    await #expect(throws: UsageError.commandFailed("bad install")) { try await cli.fetchUsage() }
}

@Test func signInSucceedsAndFails() async throws {
    try await fakeClaude(#"[ "$1 $2" = "auth login" ]"#).signIn()
    let failing = try fakeClaude("echo 'Login failed'; exit 1")
    await #expect(throws: UsageError.signInFailed("Login failed")) { try await failing.signIn() }
    #expect(UsageError.signInFailed("").offersSignIn)
}

@Test func signInCanBeCancelled() async throws {
    let cli = try fakeClaude("sleep 30")
    let task = Task { try await cli.signIn() }
    try await Task.sleep(for: .milliseconds(300))
    let start = Date()
    task.cancel()
    await #expect(throws: CancellationError.self) { try await task.value }
    #expect(Date().timeIntervalSince(start) < 4)
}

/// Runs against the signed-in account: CLAUDE_LIVE=1 swift test --filter liveUsage
@Test(.enabled(if: ProcessInfo.processInfo.environment["CLAUDE_LIVE"] != nil))
func liveUsage() async throws {
    let usage = try await ClaudeCLI.installed().fetchUsage()
    for window in usage.windows {
        print("LIVE \(window.title): %\(window.used) kullanıldı, %\(window.remaining) kaldı, \(window.resetText(now: Date()) ?? "-")")
    }
    #expect(usage.windows.contains { $0.id == "five_hour" })
}
