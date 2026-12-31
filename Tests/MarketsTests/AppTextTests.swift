import BridgeContract
import Foundation
import Markets
import Testing

/// Texts that are right although they are the same as in English.
private let sameAsInEnglish: [Language: Set<AppText>] = [
    .id: [.total],
    .tr: [.coin],
]

@Test(arguments: Language.allCases)
func everyTextExistsInEveryLanguage(language: Language) {
    let empty = AppText.allCases.filter {
        $0.written(in: language).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    #expect(empty == [], "\(language)")
    guard language != .en else { return }
    let same = AppText.allCases.filter { $0.written(in: language) == $0.written(in: .en) }
    #expect(Set(same) == sameAsInEnglish[language], "\(language)")
}

@Test func noTextIsTheSameInIndonesianAndTurkish() {
    #expect(AppText.allCases.filter { $0.written(in: .id) == $0.written(in: .tr) } == [])
}

@Test(arguments: [
    (AppText.formFailed, "The order form didn’t open."), (.tryAgain, "Try again"), (.confirm, "Confirm"),
    (.cancel, "Cancel"), (.priceRisk, "Prices can fall as well as rise."),
    (.noAdvice, "This is not investment advice."),
])
func theWordsOfTheSpecAreUsed(text: AppText, english: String) {
    #expect(text.written(in: .en) == english)
}
