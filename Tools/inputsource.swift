// Lists, enables, disables or selects keyboard input sources, for scripts and AI agents.
// Usage: inputsource list | current | select <id> | enable <id-or-bundle-path> | disable <id>
import Carbon
import Foundation

func sources(_ all: Bool) -> [TISInputSource] {
    let filter = [kTISPropertyInputSourceCategory: kTISCategoryKeyboardInputSource] as CFDictionary
    return (TISCreateInputSourceList(filter, all)?.takeRetainedValue() as? [TISInputSource]) ?? []
}
func prop(_ s: TISInputSource, _ key: CFString) -> String {
    guard let p = TISGetInputSourceProperty(s, key) else { return "" }
    return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
}
func find(_ id: String) -> TISInputSource? { sources(true).first { prop($0, kTISPropertyInputSourceID) == id } }

let args = CommandLine.arguments, target = args.count > 2 ? args[2] : ""
switch args.count > 1 ? args[1] : "" {
case "list":
    for s in sources(false) { print(prop(s, kTISPropertyInputSourceID)) }
case "current":
    print(prop(TISCopyCurrentKeyboardInputSource().takeRetainedValue(), kTISPropertyInputSourceID))
case "select":
    guard let s = find(target) else { print("not found"); exit(1) }
    print(TISSelectInputSource(s) == noErr ? "ok" : "failed")
case "enable":
    if target.hasPrefix("/") {
        print(TISRegisterInputSource(URL(fileURLWithPath: target) as CFURL) == noErr ? "registered" : "register failed")
    } else if let s = find(target) {
        print(TISEnableInputSource(s) == noErr ? "ok" : "failed")
    } else { print("not found"); exit(1) }
case "disable":
    guard let s = find(target) else { print("not found"); exit(1) }
    print(TISDisableInputSource(s) == noErr ? "ok" : "failed")
default:
    print("usage: inputsource list|current|select <id>|enable <id|path>|disable <id>")
}
