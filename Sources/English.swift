import AppKit
import NaturalLanguage

// Decides whether keys that make both a Telex word and an English word ("this" / "thí") meant English.
// Uses the Mac's own English word list and language detector, on this Mac only, with the words typed before it.
enum English {
    // Real English words that are far more common as Vietnamese: awn is ăn, cos is có, sex is sẽ.
    // Each one is at least 50 times more frequent in Vietnamese film subtitles than in English ones
    // (github.com/hermitdave/FrequencyWords, 2018 lists).
    private static let mostlyVietnamese: Set<String> = [
        "cos", "sex", "coo", "thees", "tows", "toots", "boos", "treen", "teen", "awn", "har", "sats", "lys", "coos",
        "lex", "mays", "cams", "ver", "tris", "chis", "seeps", "bans", "bongs", "hoof", "tees", "bis", "mons", "sow",
        "mow", "dams", "thais", "sawn", "phis", "acs", "dix", "ruts", "toon", "sots", "huts", "boons",
    ]

    static func meant(_ keys: String, after recent: [String]) -> Bool {
        let lower = keys.lowercased(), before = Array(recent.suffix(5))
        let miss = NSSpellChecker.shared.checkSpelling(of: lower, startingAt: 0, language: "en", wrap: false,
                                                       inSpellDocumentWithTag: 0, wordCount: nil)
        guard lower.count > 1, miss.location == NSNotFound else { return false }
        // These need English words before them too, so "awn" at the start of a sentence gives "ăn".
        if mostlyVietnamese.contains(lower), !isEnglish(before) { return false }
        return isEnglish(before + [lower])
    }

    // The spell checker also accepts "ww", "iff" and "mixx"; this smaller list does not.
    private static let common = NLEmbedding.wordEmbedding(for: .english)
    static func isCommon(_ keys: String) -> Bool { common?.contains(keys.lowercased()) ?? false }

    private static func isEnglish(_ words: [String]) -> Bool {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.english, .vietnamese]
        recognizer.processString(words.joined(separator: " "))
        return recognizer.dominantLanguage == .english
    }
}
