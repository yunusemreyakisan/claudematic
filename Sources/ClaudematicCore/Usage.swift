import Foundation

public enum Level: Sendable {
    case normal, warning, critical

    public init(percent: Double) {
        switch percent {
        case 90...: self = .critical
        case 75...: self = .warning
        default: self = .normal
        }
    }
}

public struct LimitWindow: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let percent: Double
    public let resetsAt: Date?

    public init(id: String, title: String, percent: Double, resetsAt: Date?) {
        self.id = id
        self.title = title
        self.percent = percent
        self.resetsAt = resetsAt
    }

    /// Rounded down, as Claude Code shows it.
    public var used: Int { Int(percent.rounded(.down)) }
    public var remaining: Int { max(0, 100 - used) }
    public var level: Level { Level(percent: percent) }

    public func resetText(now: Date) -> String? {
        guard let resetsAt else { return nil }
        let left = resetsAt.timeIntervalSince(now)
        return left > 0 ? "\(durationText(left)) sonra sıfırlanır" : "Sıfırlandı, yenilenmesi bekleniyor"
    }
}

public struct Usage: Equatable, Sendable {
    public let plan: String?
    public let windows: [LimitWindow]
    public let fetchedAt: Date

    public init(plan: String?, windows: [LimitWindow], fetchedAt: Date) {
        self.plan = plan
        self.windows = windows
        self.fetchedAt = fetchedAt
    }

    /// The limit to show in the menu bar: the 5-hour one, unless another limit
    /// has reached a warning level and is fuller.
    public var headline: LimitWindow? {
        guard let first = windows.first else { return nil }
        let fullest = windows.dropFirst().filter { $0.level != .normal }.max { $0.percent < $1.percent }
        if let fullest, fullest.percent > first.percent { return fullest }
        return first
    }
}

public enum UsageError: Error, Equatable, Sendable {
    case claudeNotFound
    case signInRequired
    case limitsNotApplicable
    case temporarilyUnavailable
    case timedOut
    case unexpectedFormat
    case commandFailed(String)
    case signInFailed(String)

    public var message: String {
        switch self {
        case .claudeNotFound:
            "Bu Mac'te claude komutu bulunamadı. Claude Code'u kurup yeniden dene."
        case .signInRequired:
            "Limitini görmek için Claude hesabınla giriş yapman gerekiyor."
        case .limitsNotApplicable:
            "Giriş yapılan hesapta plan limiti yok. Pro veya Max planının bağlı olduğu hesapla giriş yap."
        case .temporarilyUnavailable:
            "Limit bilgisi şu an alınamadı. İnternet bağlantını kontrol et. Sorun sürerse yeniden giriş yap."
        case .timedOut:
            "Claude zamanında yanıt vermedi."
        case .unexpectedFormat:
            "Claude'un yanıt biçimi değişmiş. Bu uygulamanın güncellenmesi gerekiyor."
        case .commandFailed(let detail):
            detail.isEmpty ? "claude komutu yanıt vermeden kapandı." : "claude komutu hata verdi: \(detail)"
        case .signInFailed(let detail):
            detail.isEmpty ? "Giriş tamamlanamadı." : "Giriş tamamlanamadı: \(detail)"
        }
    }

    public var offersSignIn: Bool {
        switch self {
        case .signInRequired, .limitsNotApplicable, .temporarilyUnavailable, .signInFailed: true
        default: false
        }
    }
}

public func durationText(_ seconds: TimeInterval) -> String {
    let minutes = Int(seconds) / 60
    let (days, hours, mins) = (minutes / 1440, minutes % 1440 / 60, minutes % 60)
    let parts: [String]
    if days > 0 {
        parts = ["\(days) gün", hours > 0 ? "\(hours) sa" : ""]
    } else if hours > 0 {
        parts = ["\(hours) sa", mins > 0 ? "\(mins) dk" : ""]
    } else {
        parts = [mins > 0 ? "\(mins) dk" : "1 dakikadan az"]
    }
    return parts.filter { !$0.isEmpty }.joined(separator: " ")
}

enum UsageParser {
    private struct Envelope: Decodable {
        struct Response: Decodable {
            let subtype: String
            let error: String?
            let response: Body?
        }
        let response: Response
    }

    private struct Body: Decodable {
        let subscription_type: String?
        let rate_limits_available: Bool
        let rate_limits: Limits?
    }

    private struct Limits: Decodable {
        let five_hour: Window?
        let seven_day: Window?
        let seven_day_sonnet: Window?
        let model_scoped: [ModelWindow]?
    }

    private struct Window: Decodable {
        let utilization: Double?
        let resets_at: String?
    }

    private struct ModelWindow: Decodable {
        let display_name: String
        let utilization: Double?
        let resets_at: String?
    }

    /// The complete reply line, once it has arrived.
    static func replyLine(in output: Data) -> Data? {
        output.split(separator: UInt8(ascii: "\n")).first { line in
            let object = try? JSONSerialization.jsonObject(with: line) as? [String: Any]
            return object?["type"] as? String == "control_response"
        }
    }

    static func parse(_ output: Data, now: Date) throws -> Usage {
        guard let line = replyLine(in: output) else {
            throw UsageError.commandFailed(lastLine(of: output))
        }
        guard let reply = try? JSONDecoder().decode(Envelope.self, from: line).response else {
            throw UsageError.unexpectedFormat
        }
        guard reply.subtype == "success" else { throw UsageError.commandFailed(reply.error ?? "") }
        guard let body = reply.response else { throw UsageError.unexpectedFormat }
        guard body.rate_limits_available else { throw UsageError.limitsNotApplicable }
        guard let limits = body.rate_limits else { throw UsageError.temporarilyUnavailable }

        var windows = [
            window("five_hour", "5 saatlik limit", limits.five_hour?.utilization, limits.five_hour?.resets_at),
            window("seven_day", "Haftalık limit", limits.seven_day?.utilization, limits.seven_day?.resets_at),
            window("seven_day_sonnet", "Haftalık · Sonnet", limits.seven_day_sonnet?.utilization, limits.seven_day_sonnet?.resets_at),
        ]
        windows += (limits.model_scoped ?? []).map {
            window("model_\($0.display_name)", "Haftalık · \($0.display_name)", $0.utilization, $0.resets_at)
        }
        let known = windows.compactMap { $0 }
        guard !known.isEmpty else { throw UsageError.temporarilyUnavailable }
        return Usage(plan: body.subscription_type, windows: known, fetchedAt: now)
    }

    static func lastLine(of output: Data) -> String {
        let text = String(decoding: output, as: UTF8.self)
        let line = text.split(whereSeparator: \.isNewline).last.map(String.init) ?? ""
        return String(line.trimmingCharacters(in: .whitespaces).prefix(200))
    }

    private static func window(_ id: String, _ title: String, _ percent: Double?, _ resetsAt: String?) -> LimitWindow? {
        guard let percent, percent.isFinite else { return nil }
        return LimitWindow(id: id, title: title, percent: percent, resetsAt: resetsAt.flatMap(date))
    }

    private static func date(_ text: String) -> Date? {
        // The fraction's length varies, and no single formatter option accepts every length.
        let whole = text.replacingOccurrences(of: #"\.\d+"#, with: "", options: .regularExpression)
        return ISO8601DateFormatter().date(from: whole)
    }
}
