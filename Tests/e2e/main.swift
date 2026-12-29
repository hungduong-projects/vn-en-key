// Types into its own small window through the installed keyboard, then checks the text it got.
// It sends keys only to itself, so it needs no Accessibility permission. It puts the old input source back at the end.
// Usage: swift Tests/e2e/main.swift [input-source-id]
import AppKit
import Carbon

let codes: [Character: UInt16] = [
    "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12, "w": 13, "e": 14, "r": 15,
    "y": 16, "t": 17, "o": 31, "u": 32, "i": 34, "p": 35, "l": 37, "j": 38, "k": 40, "n": 45, "m": 46, " ": 49, "\r": 36,
]
let cases = [("awn cowm chuwa ", "ăn cơm chưa "), ("this is a test ", "this is a test "),
             ("tooi guiwr message ", "tôi gửi message "), ("boxx ", "box ")]
func id(_ s: TISInputSource) -> String {
    Unmanaged<CFString>.fromOpaque(TISGetInputSourceProperty(s, kTISPropertyInputSourceID)).takeUnretainedValue() as String
}
func pump(_ seconds: Double) {
    let end = Date().addingTimeInterval(seconds)
    while Date() < end { if let e = NSApp.nextEvent(matching: .any, until: end, inMode: .default, dequeue: true) { NSApp.sendEvent(e) } }
}
let want = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "io.github.hungduong-projects.inputmethod.VNENKey"
let all = TISCreateInputSourceList(nil, false).takeRetainedValue() as! [TISInputSource]
guard let keyboard = all.first(where: { id($0) == want }) else { print("not enabled: \(want)"); exit(2) }
let before = TISCopyCurrentKeyboardInputSource().takeRetainedValue()

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let window = NSWindow(contentRect: NSRect(x: 200, y: 200, width: 420, height: 80), styleMask: [.titled], backing: .buffered, defer: false)
let field = NSTextView(frame: window.contentView!.bounds)
window.contentView!.addSubview(field)
window.makeKeyAndOrderFront(nil)
app.finishLaunching()
app.activate(ignoringOtherApps: true)
window.makeFirstResponder(field)
pump(0.3)
TISSelectInputSource(keyboard)
pump(1.0)
var failed = 0
for (keys, expected) in cases {
    field.string = ""
    for ch in keys + "\r" {  // Return starts a new sentence, so the next case has no words before it
        for down in [true, false] {
            let e = CGEvent(keyboardEventSource: nil, virtualKey: codes[ch]!, keyDown: down)!
            e.flags = []
            e.postToPid(getpid())
        }
        pump(0.03)
    }
    pump(0.3)
    if field.string != expected + "\n" { print("FAIL \(keys): got \(field.string.dropLast()), want \(expected)"); failed += 1 }
}
print("active: \(app.isActive), source: \(id(TISCopyCurrentKeyboardInputSource().takeRetainedValue()))")
TISSelectInputSource(before)
pump(0.2)
print("Real keyboard: \(cases.count - failed)/\(cases.count) passed")
exit(failed == 0 ? 0 : 1)
