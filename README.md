# VN-EN Key

Vietnamese Telex keyboard for Mac. Type Vietnamese and English in one sentence.

[Website](https://hungduong-projects.github.io/vn-en-key/en/) · [Tiếng Việt](https://hungduong-projects.github.io/vn-en-key/)

![Typing "hoom nay ddi office awn pizza" gives "hôm nay đi office ăn pizza"](docs/demo.gif)

## Why

Telex uses English letters as accent keys, so plain Telex turns "this" into "thí" and "office" into "ofice". VN-EN Key checks each word when you press Space:

- A word that cannot be Vietnamese goes back to the letters you typed: "write", "office", "message".
- A word that is both ("this" / "thí") follows the sentence around it.
- About 40 words that are far more common in Vietnamese ("awn" / "ăn", "cos" / "có") count as English only after other English words.

## Privacy

- The keyboard receives keys only while it is selected.
- It runs in the macOS App Sandbox with no network access.

## Install

VN-EN Key needs macOS 14 or later, on an Apple silicon or Intel Mac.

1. Download [VN-EN-Key-Installer.zip](https://github.com/hungduong-projects/vn-en-key/releases/latest/download/VN-EN-Key-Installer.zip) and open it.
2. Double-click **Install VN-EN Key**, then click **Install**.
3. Log out of your Mac and log in again once. Until then, Messages, Notes and similar apps switch back to your old keyboard.
4. Press the Globe (fn) key to switch between keyboards.

## For AI agents

An AI agent with terminal access can install the keyboard, type through it to check that it works, and change the code. Paste this into Claude Code, Codex or a similar tool:

```text
Install VN-EN Key on this Mac and prove that it works. Follow
https://raw.githubusercontent.com/hungduong-projects/vn-en-key/main/AGENTS.md
```

[AGENTS.md](AGENTS.md) holds the steps, the typing test and the rules for code changes.

## Typing

| Keys | Result |
|---|---|
| `aa` `ee` `oo` | â ê ô |
| `aw` `ow` `uw` | ă ơ ư |
| `w` alone | ư |
| `dd` | đ |
| `s` `f` `r` `x` `j` | á à ả ã ạ |
| `z` | removes the tone |

Tone marks use the new placement: hoá, thuý, khoẻ.

To force plain letters, press the accent key twice: "boxx" gives "box", and "ww" gives "w".

## Limits

- It supports Telex only. VNI and VIQR are not available.
- In Zed, and on pages in apps built on Chrome (Chrome, Brave, Edge, Slack, VS Code), the current word stays underlined until you press Space.
- The first word of a sentence has no context, so a word that exists in both languages can be guessed wrong there.
- Right after Vietnamese words, an English word that is also a Vietnamese syllable stays Vietnamese: "ăn cơm chưa this" gives "ăn cơm chưa thí".

## Build from source

You need the Xcode Command Line Tools.

1. Run `./build.sh`. The script runs the tests, builds the app and installs it in `~/Library/Input Methods`.
2. If this is the first install, add VN-EN Key in System Settings > Keyboard > Input Sources.

`./build.sh installer` builds the double-click installer.

| File | Purpose |
|---|---|
| `Sources/Telex.swift` | Telex rules |
| `Sources/English.swift` | Decides when a word was meant as English |
| `Sources/InputController.swift` | Receives keys from macOS and edits the text in the app |
| `Installer/` | The double-click installer |
| `docs/` | The website |
| `Tests/` | Rule tests, typing tests against stand-ins for Zed's terminal and a browser's address bar, and `e2e`, which types through the installed keyboard |
| `Tools/` | Icon and input source helpers, and the word lists for the website |

## Uninstall

1. Remove VN-EN Key in System Settings > Keyboard > Input Sources.
2. Delete `~/Library/Input Methods/VNENKey.app`.

## Credits

The list of words that are more common in Vietnamese comes from [FrequencyWords](https://github.com/hermitdave/FrequencyWords) by Hermit Dave, whose content is under CC BY-SA 4.0. The website uses the same lists in `docs/words.js`, [three.js](https://threejs.org) (MIT) and the [Bricolage Grotesque](https://github.com/ateliertriay/bricolage) font (OFL).

## License

[MIT](LICENSE)
