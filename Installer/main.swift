// VN-EN Key Installer: a double-click copies the keyboard into place and turns it on.
// "--quiet" does the same without dialogs, for scripts, and leaves the current keyboard selected.
import AppKit
import Carbon

let keyboardID = "io.github.hungduong-projects.inputmethod.VNENKey"
let vietnamese = Locale.preferredLanguages.first?.hasPrefix("vi") ?? false
func say(_ en: String, _ vi: String) -> String { vietnamese ? vi : en }

func source(enabledOnly: Bool) -> TISInputSource? {
    let list = TISCreateInputSourceList([kTISPropertyInputSourceID: keyboardID] as CFDictionary, !enabledOnly)
    return (list?.takeRetainedValue() as? [TISInputSource])?.first
}

func copyKeyboard() throws -> URL {
    let files = FileManager.default
    let folder = files.homeDirectoryForCurrentUser.appendingPathComponent("Library/Input Methods")
    let new = Bundle.main.resourceURL!.appendingPathComponent("VNENKey.app"), installed = folder.appendingPathComponent("VNENKey.app")
    try files.createDirectory(at: folder, withIntermediateDirectories: true)
    // Copy beside the old version first, so a failed copy leaves the working keyboard alone.
    let copy = folder.appendingPathComponent(".VNENKey-new.app")
    try? files.removeItem(at: copy)
    try files.copyItem(at: new, to: copy)
    // macOS asked about the download when the installer was opened. Without this it can ask again for the keyboard.
    for file in [copy.path] + (files.subpaths(atPath: copy.path) ?? []).map({ copy.path + "/" + $0 }) {
        removexattr(file, "com.apple.quarantine", XATTR_NOFOLLOW)
    }
    if files.fileExists(atPath: installed.path) { try files.removeItem(at: installed) }
    try files.moveItem(at: copy, to: installed)
    // macOS starts the new version the next time the keyboard is used.
    NSRunningApplication.runningApplications(withBundleIdentifier: keyboardID).forEach { $0.terminate() }
    return installed
}

// macOS can take a few seconds to list a keyboard it has not seen before.
func turnOn(_ app: URL) -> Bool {
    for _ in 0..<20 {
        TISRegisterInputSource(app as CFURL)
        if let found = source(enabledOnly: false) { TISEnableInputSource(found) }
        if source(enabledOnly: true) != nil { return true }
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
    }
    return false
}

func ask(_ title: String, _ text: String, _ buttons: String...) -> Bool {
    let alert = NSAlert()
    alert.messageText = title
    alert.informativeText = text
    buttons.forEach { alert.addButton(withTitle: $0) }
    NSApp.activate(ignoringOtherApps: true)
    return alert.runModal() == .alertFirstButtonReturn
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let quiet = CommandLine.arguments.contains("--quiet")
if !quiet {
    let go = ask(say("Install VN-EN Key?", "Cài VN-EN Key?"),
                 say("Vietnamese Telex keyboard for Mac.", "Bàn phím tiếng Việt Telex cho máy Mac."),
                 say("Install", "Cài đặt"), say("Cancel", "Huỷ"))
    if !go { exit(0) }
}
do {
    let first = source(enabledOnly: true) == nil
    let installed = try copyKeyboard()
    let on = turnOn(installed)
    if quiet { print(on ? "installed and turned on" : "installed, but macOS does not list the keyboard yet"); exit(on ? 0 : 1) }
    if on {
        // Sandboxed apps keep their own list of keyboards, and macOS refreshes it at the next login.
        let use = ask(say("VN-EN Key is ready", "VN-EN Key đã sẵn sàng"),
                      say("To switch keyboards, press the Globe (fn) key.", "Để đổi bàn phím, nhấn phím Quả địa cầu (fn).")
                          + (first ? say("\n\nTo use it in Messages, Notes and similar apps, log out of your Mac and log in again once.",
                                         "\n\nĐể dùng trong Tin nhắn, Ghi chú và các app tương tự, hãy đăng xuất khỏi máy Mac rồi đăng nhập lại một lần.") : ""),
                      say("Use It Now", "Dùng ngay"), say("Later", "Để sau"))
        if use, let found = source(enabledOnly: true) { TISSelectInputSource(found) }
    } else {
        let open = ask(say("One more step", "Còn một bước nữa"),
                       say("Log out of your Mac and log in again. Then open Keyboard settings, click Edit next to Input Sources, click + and add VN-EN Key.",
                           "Đăng xuất khỏi máy Mac rồi đăng nhập lại. Sau đó mở cài đặt Bàn phím, bấm Sửa cạnh Nguồn đầu vào, bấm + và thêm VN-EN Key."),
                       say("Open Keyboard Settings", "Mở cài đặt Bàn phím"), say("Close", "Đóng"))
        if open { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension")!) }
    }
} catch {
    if quiet { print("failed: \(error.localizedDescription)"); exit(1) }
    _ = ask(say("VN-EN Key was not installed", "Chưa cài được VN-EN Key"), error.localizedDescription, say("Close", "Đóng"))
    exit(1)
}
