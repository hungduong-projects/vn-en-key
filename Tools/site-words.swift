// Writes docs/words.js: what this Mac's word lists say about common words, for the typing demo on the website.
// The word frequencies come from github.com/hermitdave/FrequencyWords (content/2018/en/en_50k.txt and vi/vi_50k.txt).
// Build: swiftc -parse-as-library Sources/Telex.swift Sources/English.swift Tools/site-words.swift -o build/site-words
// Run:   build/site-words en_50k.txt vi_50k.txt > docs/words.js
import Foundation

@main struct SiteWords {
    static func counts(_ path: String) -> [(String, Double)] {
        let rows = try! String(contentsOfFile: path, encoding: .utf8).split(separator: "\n").map { $0.split(separator: " ") }
        let total = rows.reduce(0) { $0 + Double($1[1])! }
        return rows.map { (String($0[0]), Double($0[1])! / total) }
    }
    static func main() {
        let en = counts(CommandLine.arguments[1]), vi = Dictionary(counts(CommandLine.arguments[2]), uniquingKeysWith: +)
        var english: [String] = [], vietnamese: [String] = [], both: [String] = [], dropped: [String] = [], aloneEn: [String] = [], aloneVi: [String] = []
        let sentence = ["the", "house", "is", "very", "good"]
        for (w, share) in en.prefix(30000) where w.count > 1 && w.allSatisfy({ $0.isASCII && $0.isLetter }) {
            if Telex.complete(w) {
                let other = vi[w] ?? 0
                if other > share * 8 { vietnamese.append(w) } else if share > other * 8 { english.append(w) } else { both.append(w) }
            }
            let final = Telex.word(w, finished: true)
            if final == w { continue }
            if final.allSatisfy(\.isASCII) { if English.isCommon(w) { dropped.append(w) } }
            else if English.meant(w, after: sentence) { if English.meant(w, after: []) { aloneEn.append(w) } else { aloneVi.append(w) } }
        }
        let known = Set(en.prefix(30000).map(\.0))
        for (w, share) in vi where share > 1e-6 && !known.contains(w) && w.allSatisfy(\.isASCII) && Telex.complete(w) { vietnamese.append(w) }
        print("""
        // Made by Tools/site-words.swift. Word frequencies: FrequencyWords by Hermit Dave, CC BY-SA 4.0, and so is this file.
        const words = text => new Set(text.split(" "));
        // Words that can be read in both languages, by where they are more common.
        export const english = words("\(english.joined(separator: " "))");
        export const vietnamese = words("\(vietnamese.sorted().joined(separator: " "))");
        export const both = words("\(both.joined(separator: " "))");
        // English words that lose a letter to Telex, such as "message".
        export const dropped = words("\(dropped.joined(separator: " "))");
        // English words that Telex turns into Vietnamese, such as "this", and whether macOS reads the word alone as English.
        export const alone = new Map([
          ..."\(aloneEn.joined(separator: " "))".split(" ").map(w => [w, true]),
          ..."\(aloneVi.joined(separator: " "))".split(" ").map(w => [w, false]),
        ]);
        """)
    }
}
