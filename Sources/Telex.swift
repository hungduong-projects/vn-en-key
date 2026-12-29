// Telex rules: turns the current word plus one typed letter into the new word.
// The word is the only state, so Backspace just drops its last character.

enum Telex {
    // Base vowel -> its six tone forms: none, sắc(s), huyền(f), hỏi(r), ngã(x), nặng(j)
    static let toneTable: [Character: [Character]] = [
        "a": ["a", "á", "à", "ả", "ã", "ạ"], "ă": ["ă", "ắ", "ằ", "ẳ", "ẵ", "ặ"],
        "â": ["â", "ấ", "ầ", "ẩ", "ẫ", "ậ"], "e": ["e", "é", "è", "ẻ", "ẽ", "ẹ"],
        "ê": ["ê", "ế", "ề", "ể", "ễ", "ệ"], "i": ["i", "í", "ì", "ỉ", "ĩ", "ị"],
        "o": ["o", "ó", "ò", "ỏ", "õ", "ọ"], "ô": ["ô", "ố", "ồ", "ổ", "ỗ", "ộ"],
        "ơ": ["ơ", "ớ", "ờ", "ở", "ỡ", "ợ"], "u": ["u", "ú", "ù", "ủ", "ũ", "ụ"],
        "ư": ["ư", "ứ", "ừ", "ử", "ữ", "ự"], "y": ["y", "ý", "ỳ", "ỷ", "ỹ", "ỵ"],
    ]
    static let toneKeys: [Character: Int] = ["s": 1, "f": 2, "r": 3, "x": 4, "j": 5, "z": 0]
    static let onsets: Set<String> = ["", "b", "c", "ch", "d", "đ", "g", "gh", "gi", "h", "k", "kh", "l", "m",
                                      "n", "ng", "ngh", "nh", "p", "ph", "q", "qu", "r", "s", "t", "th", "tr", "v", "x"]
    static let codas: Set<String> = ["", "c", "ch", "m", "n", "ng", "nh", "p", "t"]
    static let hats: [Character: Character] = ["a": "â", "e": "ê", "o": "ô"]
    static let horns: [Character: Character] = ["a": "ă", "o": "ơ", "u": "ư"]

    // Lowercase letter -> (base vowel or the letter itself, tone index)
    static func split(_ c: Character) -> (Character, Int) {
        for (base, forms) in toneTable { if let t = forms.firstIndex(of: c) { return (base, t) } }
        return (c, 0)
    }
    static func isVowel(_ c: Character) -> Bool { toneTable[split(c).0] != nil }

    // One letter of the word: base form (lowercase, no tone), tone, and whether it was uppercase.
    struct Letter { var base: Character; var upper: Bool }

    struct Syllable {
        var onset: [Letter], vowels: [Letter], coda: [Letter], tone: Int
        var text: String { (onset + vowels + coda).map { String($0.base) }.joined() }
    }

    static func letters(_ word: String) -> ([Letter], Int) {
        var tone = 0
        let ls = word.map { ch -> Letter in
            let lower = Character(ch.lowercased())
            let (base, t) = split(lower)
            if t != 0 { tone = t }
            return Letter(base: base, upper: ch != lower)
        }
        return (ls, tone)
    }

    // Splits a word into onset + vowels + coda, or nil if it cannot be a Vietnamese syllable.
    static func parse(_ word: String) -> Syllable? {
        let (ls, tone) = letters(word)
        var i = 0
        while i < ls.count && !isVowel(ls[i].base) { i += 1 }
        var j = i
        while j < ls.count && isVowel(ls[j].base) { j += 1 }
        var s = Syllable(onset: Array(ls[..<i]), vowels: Array(ls[i..<j]), coda: Array(ls[j...]), tone: tone)
        // "qu" and "gi" own their u/i when another vowel follows: quá, giữa.
        let o = s.onset.map { String($0.base) }.joined()
        if s.vowels.count > 1, (o == "q" && s.vowels[0].base == "u") || (o == "g" && s.vowels[0].base == "i") {
            s.onset.append(s.vowels.removeFirst())
        }
        let onset = s.onset.map { String($0.base) }.joined(), coda = s.coda.map { String($0.base) }.joined()
        guard onsets.contains(onset), codas.contains(coda), s.vowels.count <= 3 else { return nil }
        if s.vowels.isEmpty && !(coda.isEmpty) { return nil }
        return s
    }

    // Vowel groups a Vietnamese syllable can have, without tone marks.
    static let nuclei: Set<String> = ["a", "ă", "â", "e", "ê", "i", "o", "ô", "ơ", "u", "ư", "y", "ai", "ao", "au", "ay",
        "âu", "ây", "eo", "êu", "ia", "iê", "iu", "oa", "oă", "oe", "oi", "ôi", "ơi", "oo", "ua", "uâ", "uê", "ui", "uô",
        "uơ", "uy", "ưa", "ưi", "ưu", "ươ", "yê", "iêu", "yêu", "oai", "oao", "oay", "oeo", "uây", "uôi", "uya", "uyê",
        "uyu", "ươi", "ươu"]
    static let noEnding: Set<String> = ["ai", "ao", "au", "ay", "âu", "ây", "eo", "êu", "ia", "iu", "oi", "ôi", "ơi", "ui",
        "ưi", "ưu", "ua", "ưa", "iêu", "yêu", "oai", "oao", "oay", "oeo", "uây", "uôi", "uya", "uyu", "ươi", "ươu"]
    static let needsEnding: Set<String> = ["ă", "â", "iê", "yê", "uyê", "uô", "ươ", "uâ", "oă", "oo"]
    static let plainVowel: [Character: Character] = ["ă": "a", "â": "a", "ê": "e", "ô": "o", "ơ": "o", "ư": "u"]
    static func plain(_ v: String) -> String { String(v.map { plainVowel[$0] ?? $0 }) }
    static let plainNuclei = Set(nuclei.map(plain))

    // False when no more keys can turn the word into Vietnamese ("ửit" from "writ").
    static func possible(_ word: String) -> Bool {
        guard let s = parse(word) else { return false }
        let v = String(s.vowels.map { $0.base }), coda = String(s.coda.map { $0.base })
        if !v.isEmpty && !plainNuclei.contains(plain(v)) { return false }
        if !coda.isEmpty && noEnding.contains(v) { return false }
        return !(["c", "ch", "p", "t"].contains(coda) && [2, 3, 4].contains(s.tone))
    }

    // True when the finished word is a whole Vietnamese syllable ("yé" from "yes" is not).
    static func complete(_ word: String) -> Bool {
        guard possible(word), let s = parse(word) else { return false }
        let v = String(s.vowels.map { $0.base }), coda = String(s.coda.map { $0.base })
        return nuclei.contains(v) && !(coda.isEmpty && needsEnding.contains(v))
    }

    // Types keys after `start` in order. Once the word cannot be Vietnamese, it goes back to the keys as typed.
    static func word(_ keys: String, from start: String = "", finished: Bool = false) -> String {
        var w = start
        let ks = Array(keys), lower = Array(keys.lowercased())
        for (i, k) in ks.enumerated() {
            // A second w after a lone w (one that made ư by itself) types a plain w: "ww" -> "w", "wwork" -> "work".
            if i > 0, lower[i] == "w", lower[i - 1] == "w", i < 2 || !"aou".contains(lower[i - 2]) {
                return start + String(ks[..<i]) + String(ks[(i + 1)...])
            }
            w = apply(w, k)
            if !w.allSatisfy(\.isASCII) && !possible(w) { return start + keys }
        }
        if finished && !w.allSatisfy(\.isASCII) && !complete(w) { return start + keys }
        return w
    }

    // Which vowel carries the tone (new style: hoá, khoẻ, thuý).
    static func tonePosition(_ s: Syllable) -> Int? {
        let v = s.vowels.map { $0.base }
        if v.isEmpty { return nil }
        if let k = v.lastIndex(where: { "ăâêôơư".contains($0) }) { return k }
        if v.count == 1 { return 0 }
        if !s.coda.isEmpty || v.count == 3 { return v.count == 3 ? 1 : v.count - 1 }
        return ["oa", "oe", "uy"].contains(String(v)) ? 1 : 0
    }

    static func render(_ s: Syllable) -> String {
        var s = s
        // ưo / uơ before more letters is always ươ (người, tương).
        if let k = (0..<max(0, s.vowels.count - 1)).first(where: {
            let pair = String([s.vowels[$0].base, s.vowels[$0 + 1].base])
            return pair == "ưo" || (pair == "uơ" && !s.coda.isEmpty)
        }) { s.vowels[k].base = "ư"; s.vowels[k + 1].base = "ơ" }
        let pos = tonePosition(s)
        var out = ""
        for (k, l) in (s.onset + s.vowels + s.coda).enumerated() {
            var c = l.base
            if let p = pos, k == s.onset.count + p { c = toneTable[c]![s.tone] }
            out += l.upper ? c.uppercased() : String(c)
        }
        return out
    }

    // Returns the word after typing `key`. A plain append means "let the app type the key".
    static func apply(_ word: String, _ key: Character) -> String {
        let plain = word + String(key)
        let k = Character(key.lowercased())
        guard var s = parse(word) else { return plain }

        if let t = toneKeys[k] {
            if s.vowels.isEmpty || (t == 0 && s.tone == 0) { return plain }
            if s.tone == t { s.tone = 0; return render(s) + String(key) }  // ss undoes the tone
            s.tone = t
            return render(s)
        }
        if k == "d", let first = s.onset.first, first.base == "d" || first.base == "đ" {
            let undo = first.base == "đ"
            s.onset[0].base = undo ? "d" : "đ"  // dd -> đ, đd -> dd
            return render(s) + (undo ? String(key) : "")
        }
        if let hat = hats[k], let idx = s.vowels.lastIndex(where: { $0.base == k || $0.base == hat }) {
            // aa -> â, âa -> aa; only when the same vowel is in the word.
            if s.vowels[idx].base == hat { s.vowels[idx].base = k; return render(s) + String(key) }
            s.vowels[idx].base = hat
            return render(s)
        }
        if k == "w" {
            let bases = s.vowels.map { $0.base }
            if let n = (0..<max(0, bases.count - 1)).first(where: {
                "uư".contains(bases[$0]) && "oơ".contains(bases[$0 + 1]) && !(bases[$0] == "ư" && bases[$0 + 1] == "ơ")
            }) { s.vowels[n].base = "ư"; s.vowels[n + 1].base = "ơ"; return render(s) }  // uo -> ươ
            if bases.contains(where: { "ăơư".contains($0) }) {  // a second w removes the horn: ơw -> ow
                for n in s.vowels.indices { s.vowels[n].base = ["ă": "a", "ơ": "o", "ư": "u"][s.vowels[n].base] ?? s.vowels[n].base }
                return render(s) + String(key)
            }
            if String(bases) == "ua", s.coda.isEmpty, s.onset.map({ $0.base }) != ["q"] {  // chuaw -> chưa
                s.vowels[0].base = "ư"; return render(s)
            }
            if let n = s.vowels.lastIndex(where: { horns[$0.base] != nil }) {
                s.vowels[n].base = horns[s.vowels[n].base]!; return render(s)
            }
            if s.vowels.isEmpty && s.coda.isEmpty {  // w alone types ư
                s.vowels = [Letter(base: "ư", upper: key.isUppercase)]; return render(s)
            }
            return plain
        }
        // Any other letter: re-place the tone so hóa + n stays right, or keep it literal.
        if let next = parse(plain), next.tone != 0 { return render(next) }
        return plain
    }
}
