# VN-EN Key for AI agents

VN-EN Key is a Vietnamese Telex keyboard for macOS. This file tells an AI agent how to install it, prove that it works, and change its code. `README.md` explains the product.

Input source ID: `io.github.hungduong-projects.inputmethod.VNENKey`

## Install

You need macOS 14 or later and the Xcode Command Line Tools (`xcode-select -p` prints a path).

1. Get the code and the signed installer:

   ```sh
   git clone https://github.com/hungduong-projects/vn-en-key.git && cd vn-en-key
   curl -fsSL --create-dirs -o build/installer.zip https://github.com/hungduong-projects/vn-en-key/releases/latest/download/VN-EN-Key-Installer.zip
   ditto -x -k build/installer.zip build
   ```

2. Check the signature. The output must contain `source=Notarized Developer ID`. If it does not, delete the download and stop.

   ```sh
   spctl -a -vv -t exec "build/Install VN-EN Key.app"
   ```

3. Install the keyboard and turn it on. The command prints `installed and turned on`.

   ```sh
   "build/Install VN-EN Key.app/Contents/MacOS/Installer" --quiet
   ```

4. If step 3 says that macOS does not list the keyboard yet, ask the user to log out and log in, then do step 3 again.

5. If this is the first install, tell the user to log out and log in once. Until then, Messages, Notes and similar apps switch back to the old keyboard.

6. Do the typing test below.

7. Ask the user before you make VN-EN Key the current keyboard: `swift Tools/inputsource.swift select <ID>`.

## Prove that it works

```sh
swift Tests/e2e/main.swift
```

The test opens a small window for about 5 seconds, types through the installed keyboard and prints `Real keyboard: 4/4 passed`. It needs no Accessibility permission. Tell the user not to type while it runs, because the window takes the focus.

To prove that the test can fail, run it with a keyboard that has no Telex: `swift Tests/e2e/main.swift com.apple.keylayout.ABC`. It must report failures.

## Change the code

- `./build.sh app` runs the rule tests and builds `build/VNENKey.app`. It installs nothing.
- `./build.sh` does the same, then replaces the installed app and deletes `build/`.
- Add a failing case before you change a rule: `Tests/main.swift` for the Telex rules, `Tests/zed/main.swift` for the choice between English and Vietnamese.
- Keep the entitlements as they are. The keyboard must stay in the App Sandbox with no network access, and must not ask for Accessibility or Input Monitoring.
- Do not log or save what the user types.

## Uninstall

1. Turn the keyboard off: `swift Tools/inputsource.swift disable io.github.hungduong-projects.inputmethod.VNENKey`.
2. Delete `~/Library/Input Methods/VNENKey.app`.
