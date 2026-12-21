# DeskPet

[![Release](https://img.shields.io/github/v/release/allenwei777/DeskPet)](https://github.com/allenwei777/DeskPet/releases/latest)
![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-lightgrey)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![No dependencies](https://img.shields.io/badge/dependencies-0-brightgreen)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

**English** · [简体中文](README.zh-CN.md) · [项目介绍页 / Website](https://allenwei777.github.io/DeskPet/)

A tiny cat that lives on your macOS desktop. It is transparent, always on top, draggable anywhere, can optionally sit on the edge of your screen, and its mood changes with the day of the week.

![DeskPet screenshot](docs/assets/screenshot.png)

![DeskPet demo — the mood changes from Monday to Friday](docs/assets/demo.gif)

## Features

- **Transparent floating window**: borderless, always on top, and visible across every desktop space; no Dock icon.
- **Drag anywhere**: grab the cat and drop it anywhere; the position is remembered across restarts. Reset it from the menu at any time.
- **Five sizes**: 50% / 70% / 100% / 140% / 180%, scaling around the bottom center.
- **Optional screen-edge resting** (off by default): release the cat near any of the four edges of a display and it settles there — the same seated pose is rotated to face inward from the bottom, top, left, or right edge. Drag it away to float freely again.
- **Five moods**: Super Happy, Happy, Calm, Sad, Very Sad, each with its own face, motion, and speech bubbles.
- **Weekly automatic mood** (on by default): the cat's mood follows the weekday, going from Monday's Very Sad to Friday's Super Happy.
- **Purely native**: Swift + AppKit, drawn entirely with `NSBezierPath`. No third-party dependencies, no XIB, no images, less than 200 KB.
- **Private by design**: no network code, no file access, no system permissions. The only file it writes is its own preferences plist.

## Install

1. Download `DeskPet.dmg` (or `DeskPet.zip`) from [Releases](https://github.com/allenwei777/DeskPet/releases/latest). Direct link: [DeskPet.dmg](https://github.com/allenwei777/DeskPet/releases/latest/download/DeskPet.dmg).
2. Open the DMG and drag `DeskPet` into `Applications`.
3. Because the app is ad-hoc signed and not notarized, Gatekeeper will block the first launch. Allow it once:
   - **macOS 15 Sequoia and later**: System Settings → Privacy & Security → scroll down → click **Open Anyway** → enter your password.
   - **macOS 14 and earlier**: right-click `DeskPet` in `Applications` → **Open** → click **Open** again.
   - Fallback: `xattr -dr com.apple.quarantine /Applications/DeskPet.app`
4. After allowing it once, you can launch it normally by double-clicking.

Requirements: macOS 13.0 or later. Universal binary for both Apple Silicon and Intel.

## Usage

| Action | Result |
|---|---|
| Drag | Move the cat; the position is saved when you release |
| Single click | Hop and show a speech bubble |
| Right-click | Menu: mood, daily auto-mood, screen-edge sitting, pet, switch mood (test), size, reset position, quit |

### Size and position

- Right-click → Size: Ultra Small 50% / Small 70% / Standard 100% / Large 140% / Ultra Large 180%. The cat scales around the bottom center.
- Drag to move; the position is saved on release and restored on the next launch. If the saved position is outside every screen, the cat returns to the bottom-right corner.
- Right-click → **Reset Position (bottom-right)** restores the default position.
- Storage keys: `deskpet.window.scale`, `deskpet.window.origin.x/y`.

### Screen-edge resting (off by default)

Turn it on from the right-click menu: **贴靠屏幕边缘（上 / 下 / 左 / 右）** (rest on screen edge: top / bottom / left / right).

![Screen-edge resting: bottom, top, left and right poses](docs/assets/edge-sit.png)

- With the toggle on, release the cat within 36 pt of the top, bottom, left, or right edge of the **visible** screen area. It snaps to the nearest edge and uses the same seated pose rotated to face inward: 0° at the bottom, 180° at the top, ±90° at the left and right edges.
- **Dragging it away releases it** back to the normal floating pose. Edges follow the current display; on multi-display setups the cat snaps to the edge of the screen it is on.
- The target is the screen's visible area, so it never hides under the Dock, the menu bar, or the notch area. If no edge is close enough, it simply stays where you dropped it.
- Changing the size while seated keeps the cat anchored to the same edge. **Reset Position** also releases it from the edge. Speech bubbles stay upright regardless of the pet's rotation.
- The setting and the current edge are remembered across launches (`deskpet.window.edgeSitting`, `deskpet.window.seatEdge`). Existing users stay in free-floating mode until they enable it.

### Mood system

The mood value (0–100) maps to five levels:

| Mood | Range | Appearance |
|---|---|---|
| Super Happy | 80–100 | `^ ^` smiling eyes, big smile, rosy cheeks, hearts floating beside the head, highest hop |
| Happy | 60–79 | Sparkling eyes, `ω` smile |
| Calm | 40–59 | Neutral face, medium blush |
| Sad | 20–39 | Dim eyes without highlights, down-turned mouth, one tear, faint blush |
| Very Sad | 0–19 | Closed eyes, two tears, crying mouth, no blush, low hop, slowest breathing |

- **Manual mode**: clicking gives +6 (0.35s cooldown); without interaction the value decays by 1 every 2 minutes.
- **Daily auto-mood** (on by default) picks the mood by weekday:

| Weekday | Mood |
|---|---|
| Monday | Very Sad |
| Tuesday | Sad |
| Wednesday | Calm |
| Thursday | Happy |
| Friday | Super Happy |
| Saturday | Super Happy |
| Sunday | Happy |

- In auto mode, clicking still makes the cat hop and bubble, but does not change the value; decay is paused. At midnight the cat switches to the new day's mood and shows a bubble.
- Right-click → **Daily Auto-Mood (by weekday)** can be unchecked to return to manual mode; check it again to jump back to today's mood immediately.

## Privacy

- **No network**: there is no networking code at all.
- **No local files**: it does not read Desktop, Documents, Downloads, or any other folder.
- **No system permissions**: no camera, microphone, contacts, accessibility, notifications, or anything else.
- **Only local write**: `~/Library/Preferences/com.allenwei777.deskpet.plist` stores size, position, and mood.
- **No third-party dependencies, no tracking.**

## Build from source

Requires macOS 13+ with Xcode or the Command Line Tools. [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) is only needed if you change `project.yml`.

```bash
xcodegen generate      # regenerate DeskPet.xcodeproj and Info.plist from project.yml (optional)
./build.sh             # build build/DeskPet.app
open build/DeskPet.app # run
./package.sh           # build dist/DeskPet.zip and dist/DeskPet.dmg (universal, ad-hoc signed)
```

- With a full Xcode installation, `build.sh` uses `xcodebuild`.
- With only Command Line Tools, it falls back to compiling directly with `swiftc`.
- `package.sh` compiles arm64 and x86_64 separately and merges them into a universal binary with `lipo`.
- You can also open `DeskPet.xcodeproj` in Xcode and run it there.
- Run the unit tests (requires full Xcode): `xcodebuild test -project DeskPet.xcodeproj -scheme DeskPet -destination 'platform=macOS'`. Pull requests run them automatically in CI.

## Project structure

```
DeskPet/
  DeskPet/Sources/
    main.swift           Entry point
    AppDelegate.swift    Floating window setup, size and position persistence
    PetView.swift        Cat drawing, animation, mouse interaction, context menu
    Mood.swift           Mood levels, weekly auto-mood, persistence
  DeskPet/Info.plist     Generated by xcodegen from project.yml
  DeskPetTests/          XCTest unit tests for core logic
  DeskPet.xcodeproj/     Xcode project (generated by xcodegen)
  project.yml            Project definition
  build.sh               Local build script
  package.sh             Release packaging script
  docs/                  GitHub Pages site and README assets
  .github/workflows/     CI build and release automation
```

## Contributing · Roadmap · Changelog

- Want to help? Please read [CONTRIBUTING.md](CONTRIBUTING.md).
- Planned features live in [ROADMAP.md](ROADMAP.md) and in the [Issues](https://github.com/allenwei777/DeskPet/issues).
- Patch notes are in [CHANGELOG.md](CHANGELOG.md).

## License

[MIT](LICENSE)
