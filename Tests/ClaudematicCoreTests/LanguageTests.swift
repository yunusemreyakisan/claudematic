import Testing
@testable import ClaudematicCore

@Test(arguments: [
    (["tr-TR"], Language.turkish), (["tr"], .turkish), (["tr-TR", "en-US"], .turkish), (["de-DE", "tr-TR"], .turkish),
    (["en-TR", "tr-TR"], .english), (["en-US"], .english), (["de-DE"], .english), ([], .english),
])
func followsTheMacsLanguageOrder(preferences: [String], expected: Language) {
    #expect(Language.best(for: preferences) == expected)
}
