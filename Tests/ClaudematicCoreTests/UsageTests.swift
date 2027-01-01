import Foundation
import Testing
@testable import ClaudematicCore

private let now = Date(timeIntervalSince1970: 1_798_794_240) // 2027-01-01T09:04:00Z

private func reply(_ body: String) -> Data {
    Data(#"{"type":"control_response","response":{"subtype":"success","request_id":"u1","response":\#(body)}}"#.utf8)
}

@Test func readsSessionAndWeeklyLimits() throws {
    let data = reply(#"{"subscription_type":"pro","rate_limits_available":true,"rate_limits":{"five_hour":{"utilization":3.7,"resets_at":"2027-01-01T14:00:00.000Z"},"seven_day":{"utilization":0,"resets_at":"2027-01-08T01:00:00+00:00"}}}"#)
    let usage = try Language.$current.withValue(.turkish) { try UsageParser.parse(data, now: now) }
    #expect(usage.plan == "pro")
    #expect(usage.fetchedAt == now)
    #expect(usage.windows.map(\.title) == ["5 saatlik limit", "Haftalık limit"])
    #expect(usage.windows.map(\.used) == [3, 0])
    #expect(usage.windows.map(\.remaining) == [97, 100])
    Language.$current.withValue(.turkish) {
        #expect(usage.windows[0].resetText(now: now) == "4 sa 56 dk sonra sıfırlanır")
        #expect(usage.windows[1].resetText(now: now) == "6 gün 15 sa sonra sıfırlanır")
    }
    Language.$current.withValue(.english) {
        #expect(usage.windows[0].resetText(now: now) == "Resets in 4h 56m")
        #expect(usage.windows[1].resetText(now: now) == "Resets in 6d 15h")
    }
}

@Test func readsMicrosecondDates() throws {
    let data = reply(#"{"rate_limits_available":true,"rate_limits":{"five_hour":{"utilization":1,"resets_at":"2027-01-01T14:00:00.123456+00:00"}}}"#)
    #expect(try UsageParser.parse(data, now: now).windows[0].resetsAt != nil)
}

@Test func readsPerModelLimits() throws {
    let data = reply(#"{"rate_limits_available":true,"rate_limits":{"seven_day":{"utilization":10,"resets_at":null},"model_scoped":[{"display_name":"Opus","utilization":42,"resets_at":null},{"display_name":"X","utilization":null,"resets_at":null}]}}"#)
    let usage = try Language.$current.withValue(.english) { try UsageParser.parse(data, now: now) }
    #expect(usage.windows.map(\.title) == ["Weekly limit", "Weekly · Opus"])
    let turkish = try Language.$current.withValue(.turkish) { try UsageParser.parse(data, now: now) }
    #expect(turkish.windows.map(\.title) == ["Haftalık limit", "Haftalık · Opus"])
    #expect(usage.windows[0].resetText(now: now) == nil)
}

@Test func skipsLimitWithoutPercentage() throws {
    let data = reply(#"{"rate_limits_available":true,"rate_limits":{"five_hour":{"utilization":null,"resets_at":null},"seven_day":{"utilization":5,"resets_at":null}}}"#)
    #expect(try UsageParser.parse(data, now: now).windows.map(\.id) == ["seven_day"])
}

@Test func ignoresOtherLinesAroundTheReply() throws {
    var data = Data("Warning: something\n{\"type\":\"system\"}\n".utf8)
    data += reply(#"{"rate_limits_available":true,"rate_limits":{"five_hour":{"utilization":8,"resets_at":null}}}"#)
    data += Data("\ntrailing".utf8)
    #expect(try UsageParser.parse(data, now: now).windows[0].used == 8)
}

@Test func tellsFailuresApart() {
    #expect(throws: UsageError.limitsNotApplicable) {
        try UsageParser.parse(reply(#"{"subscription_type":null,"rate_limits_available":false,"rate_limits":null}"#), now: now)
    }
    #expect(throws: UsageError.temporarilyUnavailable) {
        try UsageParser.parse(reply(#"{"subscription_type":"pro","rate_limits_available":true,"rate_limits":null}"#), now: now)
    }
    #expect(throws: UsageError.temporarilyUnavailable) {
        try UsageParser.parse(reply(#"{"rate_limits_available":true,"rate_limits":{}}"#), now: now)
    }
    #expect(throws: UsageError.commandFailed("Unknown subtype")) {
        try UsageParser.parse(Data(#"{"type":"control_response","response":{"subtype":"error","error":"Unknown subtype"}}"#.utf8), now: now)
    }
    #expect(throws: UsageError.commandFailed("boom")) {
        try UsageParser.parse(Data("first\nboom\n".utf8), now: now)
    }
    #expect(throws: UsageError.unexpectedFormat) {
        try UsageParser.parse(reply(#"{"something":"else"}"#), now: now)
    }
}

@Test(arguments: [(0.0, Level.normal), (74.9, .normal), (75, .warning), (89.9, .warning), (90, .critical), (120, .critical)])
func levelThresholds(percent: Double, expected: Level) {
    #expect(Level(percent: percent) == expected)
}

@Test func overLimitNeverShowsNegativeRemaining() {
    let w = LimitWindow(id: "five_hour", title: "", percent: 104, resetsAt: nil)
    #expect(w.used == 104)
    #expect(w.remaining == 0)
}

@Test func menuBarShowsSessionUnlessAnotherLimitIsCloserToFull() {
    func usage(_ session: Double, _ week: Double) -> Usage {
        Usage(plan: nil, windows: [
            LimitWindow(id: "five_hour", title: "", percent: session, resetsAt: nil),
            LimitWindow(id: "seven_day", title: "", percent: week, resetsAt: nil),
        ], fetchedAt: now)
    }
    #expect(usage(3, 50).headline?.id == "five_hour")
    #expect(usage(3, 80).headline?.id == "seven_day")
    #expect(usage(95, 80).headline?.id == "five_hour")
}

@Test(arguments: [
    (Language.turkish, ["1 dakikadan az", "5 dk", "2 sa", "1 gün"], "Sıfırlandı, yenilenmesi bekleniyor", "%72"),
    (.english, ["less than a minute", "5m", "2h", "1d"], "Reset, waiting for an update", "72%"),
])
func textInEachLanguage(language: Language, durations: [String], reset: String, percent: String) {
    Language.$current.withValue(language) {
        #expect([30, 5 * 60, 2 * 3600, 24 * 3600].map(durationText) == durations)
        let w = LimitWindow(id: "x", title: "", percent: 1, resetsAt: now.addingTimeInterval(-5))
        #expect(w.resetText(now: now) == reset)
        #expect(percentText(72) == percent)
    }
}

@Test func everyErrorIsTranslated() {
    let errors: [UsageError] = [
        .claudeNotFound, .signInRequired, .limitsNotApplicable, .temporarilyUnavailable, .timedOut,
        .unexpectedFormat, .commandFailed(""), .commandFailed("x"), .signInFailed(""), .signInFailed("x"),
    ]
    for error in errors {
        let messages = Language.allCases.map { language in Language.$current.withValue(language) { error.message } }
        #expect(Set(messages).count == Language.allCases.count)
    }
}
