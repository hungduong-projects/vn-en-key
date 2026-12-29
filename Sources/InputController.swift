import Cocoa
import InputMethodKit

// macOS sends this object only the keys typed while this keyboard is the selected input source.
@objc(InputController)
final class InputController: IMKInputController {
    private var start = ""        // text of the word before the keys below (after a Backspace)
    private var keys = ""         // letters typed for the current word
    private var word = ""         // the word as the app shows it now
    private var recent: [String] = []  // last finished words, to tell English from Vietnamese
    private var underline = false // true when this app cannot swap text in place
    private var ready = false     // true once `underline` is known for this app

    override func activateServer(_ sender: Any!) {
        reset()
        recent = []
        guard let client = sender as? IMKTextInput else { return }
        ready = true
        let app = client.bundleIdentifier() ?? ""
        // Zed's terminal reports the caret at 0 and ignores the replacement range, so "w" would stay "ư".
        underline = client.selectedRange().location == NSNotFound || app.hasPrefix("dev.zed.Zed")
            || (Self.isChromium(app) && !Self.isAddressBar(client))
    }

    override func deactivateServer(_ sender: Any!) { finish(sender) }
    override func commitComposition(_ sender: Any!) { finish(sender) }

    // Chrome, Brave, Edge and Electron apps (Claude, Slack, VS Code) ignore in-place replacement,
    // so letters get doubled or lost there. They get the underline instead.
    static var chromiumCache: [String: Bool] = [:]
    static func isChromium(_ bundleID: String) -> Bool {
        if let known = chromiumCache[bundleID] { return known }
        let frameworks = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)?
            .appendingPathComponent("Contents/Frameworks").path ?? ""
        let names = (try? FileManager.default.contentsOfDirectory(atPath: frameworks)) ?? []
        let found = names.contains { n in ["Electron", "Chrome", "Chromium", "Brave", "Edge"].contains { n.contains($0) } }
        chromiumCache[bundleID] = found
        return found
    }

    // In those browsers a web page says that it can draw an underline, and the address bar does not. The bar swaps
    // text in place, and an underlined word there hides the suggested site, so Down would skip a row.
    static func isAddressBar(_ client: IMKTextInput) -> Bool {
        !(client.validAttributesForMarkedText() ?? []).contains { "\($0)" == "NSUnderline" }
    }

    override func recognizedEvents(_ sender: Any!) -> Int {
        Int(NSEvent.EventTypeMask.keyDown.rawValue)
    }

    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        guard let event, event.type == .keyDown, let client = sender as? IMKTextInput else { return false }
        // After an update macOS starts the keyboard again inside the open app and sends keys without activating it first.
        if !ready { activateServer(sender) }
        let mods = event.modifierFlags.intersection([.command, .control, .option])
        let chars = event.characters ?? ""

        if event.keyCode == 51, mods.isEmpty, !word.isEmpty {  // Backspace removes the last letter shown
            if !underline, client.selectedRange().length > 0 { return false }  // it removes only the selected suggestion
            word.removeLast()
            start = word
            keys = ""
            if !underline { return false }
            show(word, client)
            return true
        }
        guard mods.isEmpty, chars.count == 1, let key = chars.first, key.isASCII, key.isLetter else {
            finish(client)  // space, digits, punctuation, arrows, shortcuts end the word
            if !mods.isEmpty || ".!?\r\n\t".contains(chars) || event.keyCode == 36 { recent = [] }  // new sentence
            return false
        }
        if !underline && !caretAtWord(client) { reset() }
        if !underline && word.isEmpty && client.selectedRange().location == 0 { recent = [] }  // the box is empty or all replaced
        let next = Telex.word(keys + String(key), from: start)
        defer { keys += String(key); word = next }
        if underline { show(next, client); return true }
        if next == word + String(key) { return false }  // plain letter: the app types it itself
        // An address bar selects the rest of its suggestion after the caret. A typed letter replaces that too.
        replace(with: next, client, alsoSelection: true)
        return true
    }

    // At the end of a word: undo accents on a word that is not Vietnamese, or that was meant as English.
    private func finish(_ sender: Any!) {
        guard !word.isEmpty, let client = sender as? IMKTextInput else { reset(); return }
        var final = Telex.word(keys, from: start, finished: true)
        // Two accent keys cancel out and drop a letter: "message" gives "mesage". A common English word
        // keeps its keys, but a double that ends in one of these five can be on purpose, so there the sentence decides.
        let dropped = final.allSatisfy(\.isASCII) && !["as", "of", "his", "bus", "its"].contains(final.lowercased())
        if final != keys, start.isEmpty, dropped ? English.isCommon(keys) : English.meant(keys, after: recent) {
            final = keys
        }
        if underline {
            client.insertText(final, replacementRange: NSRange(location: NSNotFound, length: 0))
        } else if final != word, caretAtWord(client) {
            replace(with: final, client)
        }
        recent = Array((recent + [final]).suffix(5))
        reset()
    }

    // True when the text just before the caret is still the word this keyboard typed.
    private func caretAtWord(_ client: IMKTextInput) -> Bool {
        let sel = client.selectedRange(), len = word.utf16.count
        guard sel.location != NSNotFound, sel.location >= len else { return false }
        return len == 0 || client.attributedSubstring(from: NSRange(location: sel.location - len, length: len))?.string == word
    }

    private func replace(with text: String, _ client: IMKTextInput, alsoSelection: Bool = false) {
        let sel = client.selectedRange(), len = word.utf16.count
        client.insertText(text, replacementRange: NSRange(location: sel.location - len, length: len + (alsoSelection ? sel.length : 0)))
    }

    private func show(_ text: String, _ client: IMKTextInput) {
        client.setMarkedText(text, selectionRange: NSRange(location: text.utf16.count, length: 0),
                             replacementRange: NSRange(location: NSNotFound, length: 0))
    }

    private func reset() { start = ""; keys = ""; word = "" }
}
