import Foundation

public enum Language: String, CaseIterable, Sendable {
    // English comes first: macOS picks the first one when it has no match.
    case english = "en", turkish = "tr"

    /// Follows the Mac's language order, or the language picked for this app alone in System Settings.
    @TaskLocal public static var current = best(for: Locale.preferredLanguages)

    static func best(for preferences: [String]) -> Language {
        // Without explicit preferences, this call looks at the app bundle's own languages instead.
        let match = Bundle.preferredLocalizations(from: allCases.map(\.rawValue), forPreferences: preferences).first
        return match.flatMap(Language.init(rawValue:)) ?? .english
    }
}

public func localized(_ english: String, tr turkish: String) -> String {
    switch Language.current {
    case .english: english
    case .turkish: turkish
    }
}

public func percentText(_ value: Int) -> String { localized("\(value)%", tr: "%\(value)") }
