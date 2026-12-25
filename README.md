<p align="center">
  <img src="docs/icon.png" width="160" alt="Logo Vireo">
</p>

<h1 align="center">Vireo</h1>

<p align="center">
  A small, fast launcher for macOS. Press <b>⌥⇧Space</b> and type.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-6E8B1F" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-SwiftUI-6E8B1F" alt="SwiftUI">
  <img src="https://img.shields.io/badge/licence-MIT-6E8B1F" alt="MIT">
</p>

<p align="center">
  <img src="docs/math.png" width="680" alt="Math right in the search field">
</p>

## Features

- **Launches** apps and finds files
- **Remembers** clipboard history and snippets
- **Calculates**, converts units and shows the time around the world
- **Generates passwords** and converts colors to RGB
- **Extends** with your own mods
- **Sends nothing** about you anywhere, your data stays on your Mac

<p align="center">
  <img src="docs/passwords.png" width="680" alt="Strong passwords">
</p>

<p align="center">
  <img src="docs/settings.png" width="680" alt="Settings">
</p>

## Install

**[Download Vireo](https://github.com/Universalin/vireo/releases/latest/download/Vireo-1.0.0.zip)** (macOS 14+, Apple silicon and Intel). No developer tools needed.

1. Unzip and drag **Vireo** into **Applications**.
2. Open it. macOS will refuse the first time, because the app is not notarized by Apple.
3. Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.

<details>
<summary>Build from source instead</summary>

You need the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/Universalin/vireo.git
cd vireo
./build.sh
cp -R build/Vireo.app /Applications/
```
</details>

## Controls

| Keys | What it does |
|---|---|
| ⌥⇧Space (changeable) | open / close |
| ⌘, | settings |
| ↑ ↓, Enter, ⌘1–9 | select and run |
| `c ` | clipboard history (⌘S saves as a snippet) |
| `s ` | snippets |
| `mods ` | list mods and create a new one |
| `style ` | pick a style (also in the menu bar menu) |
| Tab | actions for a result |
| ⌘L | large type |
| `time `, `quit ` | world clock, quit an app |
| `pass 20` | strong random password (kept out of history) |
| `#ff8800` | color in RGB |
| Esc | back / close |

## Mods

The quickest start: type `mods ` and pick **Create a new mod**. To install someone else's mod,
copy its folder into the mods folder (menu bar menu → Mods and data folder).

A mod is a folder `~/Library/Application Support/Vireo/Mods/<name>/` with a `mod.json` file.

Link: `{ "keyword": "yt", "name": "YouTube", "url": "https://…?q={query}" }`

Script: `{ "keyword": "date", "name": "Date", "script": "run.sh" }`. The script runs in zsh, gets your
query as `$1` and prints lines of `title<TAB>subtitle<TAB>value`.

**Warning:** a script mod can do anything on your Mac. Only install mods you trust.

## Privacy

Everything stays on your computer. Clipboard history (100 items) is stored unencrypted in
`clipboard.json`. Passwords that a password manager marks as secret are not saved.

## Icon

Rendered in Blender: `blender -b -P Art/ikona.py -- "$PWD/Art"`.

## License

MIT, see `LICENSE`. Original code, name and look.
