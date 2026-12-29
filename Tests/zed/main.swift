import Cocoa
import InputMethodKit

// Acts like the terminal inside Zed: the caret is always reported at 0, text already typed cannot be
// read back, and a replacement range is ignored. Marked text is only drawn, never sent to the shell.
class ZedTerminal: NSObject, IMKTextInput {
    var sent = "", marked = ""
    func insertText(_ string: Any!, replacementRange: NSRange) { marked = ""; sent += string as? String ?? "" }
    func setMarkedText(_ string: Any!, selectionRange: NSRange, replacementRange: NSRange) { marked = string as? String ?? "" }
    func backspace() { sent = String(sent.dropLast()) }
    func selectedRange() -> NSRange { NSRange(location: 0, length: 0) }
    func markedRange() -> NSRange { NSRange(location: marked.isEmpty ? NSNotFound : 0, length: marked.utf16.count) }
    func attributedSubstring(from range: NSRange) -> NSAttributedString! { nil }
    func length() -> Int { 0 }
    func characterIndex(for point: NSPoint, tracking mappingMode: IMKLocationToOffsetMappingMode,
                        inMarkedRange: UnsafeMutablePointer<ObjCBool>!) -> Int { NSNotFound }
    func attributes(forCharacterIndex index: Int, lineHeightRectangle: UnsafeMutablePointer<NSRect>!) -> [AnyHashable: Any]! { [:] }
    func validAttributesForMarkedText() -> [Any]! { [] }
    func overrideKeyboard(withKeyboardNamed name: String!) {}
    func selectMode(_ identifier: String!) {}
    func supportsUnicode() -> Bool { true }
    func bundleIdentifier() -> String! { "dev.zed.Zed" }
    func windowLevel() -> CGWindowLevel { 0 }
    func supportsProperty(_ property: TSMDocumentPropertyTag) -> Bool { false }
    func uniqueClientIdentifierString() -> String! { "zed" }
    func string(from range: NSRange, actualRange: NSRangePointer!) -> String! { nil }
    func firstRect(forCharacterRange range: NSRange, actualRange: NSRangePointer!) -> NSRect { .zero }
}

// Acts like the address bar in Brave and Chrome: text can be replaced in place, and the rest of a suggested site
// is filled in and selected after the caret, but only while nothing is underlined.
final class AddressBar: ZedTerminal {
    var text = "", selected = NSRange(location: 0, length: 0)
    override func insertText(_ string: Any!, replacementRange: NSRange) {
        let range = replacementRange.location == NSNotFound ? selected : replacementRange, new = string as? String ?? ""
        let left = (text as NSString).replacingCharacters(in: range, with: new), caret = range.location + new.utf16.count
        let site = ["amazon.com", "github.com"].first { $0.hasPrefix(left) && caret == left.utf16.count } ?? left
        text = site; sent = String(site.prefix(left.count)); marked = ""
        selected = NSRange(location: caret, length: site.utf16.count - left.utf16.count)
    }
    override func setMarkedText(_ string: Any!, selectionRange: NSRange, replacementRange: NSRange) {
        marked = string as? String ?? ""; text = marked
        selected = NSRange(location: 0, length: text.utf16.count)  // the next insert replaces the underlined word
    }
    override func backspace() {
        let range = selected.length > 0 ? selected : NSRange(location: selected.location - 1, length: 1)
        text = (text as NSString).replacingCharacters(in: range, with: ""); sent = text
        selected = NSRange(location: range.location, length: 0)
    }
    override func selectedRange() -> NSRange { selected }
    override func attributedSubstring(from range: NSRange) -> NSAttributedString! { NSAttributedString(string: (text as NSString).substring(with: range)) }
    override func validAttributesForMarkedText() -> [Any]! { ["NSDictationHiliteMarkedText"] }
    override func bundleIdentifier() -> String! { "com.brave.Browser" }
}

// Presses each key; "⌫" is Backspace and "⌘" selects all the text. A key the keyboard does not take goes to the terminal, as macOS does.
func type(_ keys: String, activated: Bool = true, in app: ZedTerminal = ZedTerminal()) -> String {
    let keyboard = InputController()
    if activated { keyboard.activateServer(app) }
    for ch in keys {
        if ch == "⌘", let bar = app as? AddressBar { bar.selected = NSRange(location: 0, length: bar.text.utf16.count); continue }
        let back = ch == "⌫"
        let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
                                     context: nil, characters: back ? "\u{7f}" : String(ch),
                                     charactersIgnoringModifiers: String(ch), isARepeat: false, keyCode: back ? 51 : 0)!
        if !keyboard.handle(event, client: app) {
            if back { app.backspace() } else { app.insertText(String(ch), replacementRange: NSRange(location: NSNotFound, length: 0)) }
        }
    }
    return app.sent
}

let cases: [(String, String)] = [
    ("tieengs vieetj ", "tiếng việt "), ("write with window ", "write with window "),
    ("git show ", "git show "), ("dduwowcj. ", "được. "), ("chaof⌫⌫af ", "chà "), ("ab ⌫⌫c ", "ac "),
    ("awn cowm ", "ăn cơm "), ("con awn chuwa ", "con ăn chưa "), ("cos ", "có "), ("read the docs ", "read the docs "),
    ("docs ", "docs "), ("thats ", "thats "), ("ok rex ", "ok rẽ "), ("the teen ", "the teen "),
    ("the office is different ", "the office is different "), ("tooi guiwr message ", "tôi gửi message "),
    ("maays casi tests ", "mấy cái tests "), ("tooi pass ", "tôi pass "), ("tooi ddi off ", "tôi đi of "), ("boxxes ", "boxes "),
    ("ww ", "w "), ("ddd ", "dd "), ("tooi iff ", "tôi if "), ("tooi mixx ", "tôi mix "), ("tooi itss ", "tôi its "),
]
var failed = 0
for (keys, want) in cases where type(keys) != want {
    print("FAIL Zed terminal \(keys): got \(type(keys)), want \(want)")
    failed += 1
}
// After an update macOS starts the keyboard again inside the open app and sends keys without activating it first.
if type("write below ", activated: false) != "write below " {
    print("FAIL after a restart: got \(type("write below ", activated: false)), want write below ")
    failed += 1
}
// "git" must keep the suggested site, so that Down goes to the next row. A changed letter must drop the old suggestion.
let barCases = [("git", "github.com"), ("awn ", "ăn "), ("write below ", "write below "), ("a", "amazon.com"), ("tooi awn ", "tôi ăn "), ("a⌫wn ", "ăn "),
                ("git ⌘awn ", "ăn "), ("tooi awn ⌘write this ", "write this ")]
for (keys, want) in barCases {
    let bar = AddressBar(); _ = type(keys, in: bar)
    if bar.text != want { print("FAIL address bar \(keys): got \(bar.text), want \(want)"); failed += 1 }
}
// The user selects other text right after an unfinished word and leaves the app: only the word may change.
let note = AddressBar(), leaving = InputController()
leaving.activateServer(note)
note.text = " important text"
for ch in "this" {
    let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                                 characters: String(ch), charactersIgnoringModifiers: String(ch), isARepeat: false, keyCode: 0)!
    if !leaving.handle(event, client: note) { note.insertText(String(ch), replacementRange: NSRange(location: NSNotFound, length: 0)) }
}
note.selected.length = 10
leaving.deactivateServer(note)
if note.text != "this important text" { print("FAIL selected text: got \(note.text), want this important text"); failed += 1 }
let total = cases.count + 2 + barCases.count
print("Typing in apps: \(total - failed)/\(total) passed")
if failed > 0 { exit(1) }
