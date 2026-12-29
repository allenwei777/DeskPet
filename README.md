# DeskPet

[![Release](https://img.shields.io/github/v/release/allenwei777/DeskPet)](https://github.com/allenwei777/DeskPet/releases/latest)
![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-lightgrey)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![No dependencies](https://img.shields.io/badge/dependencies-0-brightgreen)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

**English** · [简体中文](README.zh-CN.md) · [项目介绍页 / Website](https://allenwei777.github.io/DeskPet/)

A tiny native macOS desktop cat that stays private by default: no network code, no global keyboard/mouse monitoring, no system permissions, and a small native Swift + AppKit app bundle. It is transparent, always on top, draggable anywhere, can sit on and walk clockwise around the edge of your screen, glances toward your cursor when it comes near, wiggles when petted, builds focus anticipation for a pomodoro, and can wear your own static or **GIF / APNG animated** images for each mood. It also ships a macOS System Settings–style sidebar window, optional system notifications, five coat colors, bilingual UI, Reduce Motion support, VoiceOver, and a mood that changes with the weekday.

![DeskPet in action: eyes follow the cursor, pat wiggle, pomodoro anticipation, and a custom animated GIF pet](docs/assets/presence.gif)

*Real AppKit rendering of DeskPet: ① nearby cursor gaze ② pat wiggle ③ pomodoro start anticipation ④ custom GIF pet. Web preview is a static first frame; open the [website](https://allenwei777.github.io/DeskPet/) or README on GitHub to see it animate.*

![macOS System Settings–style DeskPet settings window](docs/assets/settings-window.png)

![Chinese and English speech bubbles](docs/assets/i18n.png)

## Features

- **Transparent floating window**: borderless, always on top, and visible across every desktop space; no Dock icon.
- **Bilingual UI (Simplified Chinese / English)**: follows your system language by default and switches instantly from **Settings → General**; menus, bubbles, and status titles are all localized, and the choice is remembered.
- **Settings window (`⌘,`)**: right-click → **Settings…** opens a macOS System Settings–style window with a left sidebar — **Mood & Appearance**, **Custom Images**, **Desktop**, **Focus & Reminders**, **Notifications**, and **General** — covering every low-frequency option. Drag the top or bottom window edge to resize its height (width stays fixed, minimum height 500 pt); pages start directly with grouped cards rather than a redundant page header. Custom image management is embedded directly in the Custom Images page (no separate dialog), and control rows use native switches, pop-up buttons, and rounded grouped cards. The right-click menu is deliberately slim and keeps only high-frequency actions: status lines (mood, active pomodoro/sitting countdown), **Pat head**, **Pomodoro ▸**, **Snap to screen edge**, **Go for a walk** (changes to **Take a break** while walking), **Settings…**, **Reset position**, and **Quit**.
- **Low-permission liveliness**: when the pointer is nearby the cat's face and eyes gently turn toward it (a 1–2 pt head turn plus a subtle lean, never an invasive screen-wide animation); petting adds a short squish/wiggle, dragging lifts the body slightly before the release bounce, and starting (or restarting) a pomodoro triggers a brief two-beat “ready to focus” anticipation. Gaze only reads `NSEvent.mouseLocation` locally while the cursor is near the pet — no global event monitors, no Accessibility/Input Monitoring permission, no recording. Toggle it in **Settings → Desktop → Interaction** (on by default) and it is disabled by Reduce Motion.
- **Five coat themes**: Cream (default), Orange, Tuxedo, Black, and White — pure vector palettes that keep the same moods and animations.
- **Custom pet image library** (off by default): open **Settings… → Custom Images**. The page embeds five mood preview cards and the image library; **Add Images…** accepts multiple files at once and saves them to the library immediately; left-click an image to assign it to the current mood or right-click to assign any mood (the same image can be reused across moods). Images are trimmed, downscaled (longest side ≤1024 px), stored locally, and unset moods use the built-in vector cat. Nothing is uploaded.
- **Drag anywhere**: grab the cat and drop it anywhere; the position is remembered across restarts. Reset it from the menu at any time.
- **Five sizes**: 50% / 70% / 100% / 140% / 180%, scaling around the bottom center.
- **Optional screen-edge resting** (off by default): release the cat near any of the four edges of a display and it settles there — the same seated pose is rotated to face inward from the bottom, top, left, or right edge. Drag it away to float freely again.
- **Optional screen-edge walking** (off by default): an inchworm-style walk clockwise around all four screen edges, with adjustable speed in **Settings → Desktop** and a quick toggle in the right-click menu (**Go for a walk**; becomes **Take a break** while already walking). It snaps to the nearest edge when enabled off-edge, pauses and turns smoothly at corners, and stops immediately when you drag it.
- **Pomodoro focus timer** (off by default): start a 25-minute focus session from **right-click → Pomodoro** or **Settings → Focus & Reminders**; the right-click status line and Settings show the remaining time, a 5-minute break follows automatically, and phase endings trigger a bubble plus a brief happy reaction without changing your saved mood. Phase endings can also send an optional macOS notification.
- **Sitting / stretch reminder** (off by default): opt in from **Settings → Focus & Reminders** and the cat bubbles a short stretch reminder with a quick hop every N minutes (default 60); the right-click status line shows the countdown, and clicking, petting, or snoozing resets the timer. Reminders can also be delivered as an optional macOS notification.
- **Optional system notifications** (off by default): **Settings → Notifications → Use system notifications** requests macOS notification permission only when you turn it on and sends local notifications for pomodoro phase endings and sitting reminders; if denied, the pet bubbles still work.
- **Optional idle dozing** (off by default, configured in **Settings → Desktop**): after 5 / 10 (default) / 15 / 30 minutes without interaction, the cat closes its eyes with floating `z`s and slows its breathing; clicking, dragging, right-clicking, or a pomodoro/sitting-reminder event wakes it with a short bubble.
- **Gentle motion and idle power savings**: releasing a drag adds a brief squash-and-settle bounce without changing saved position; when no jump, crawl, bubble, celebration, bounce, or blink is animating, the loop drops from 30 fps to 10 fps.
- **Accessible by default**: honors the macOS **Reduce Motion** setting live (no relaunch needed) by disabling hops, breathing, crawl wriggle shape changes, corner tweens, settle bounce, decorative floating, gaze animation, pat wiggle, drag lift, and focus anticipation while keeping movement, snapping, crawling, bubbles, and menus intact; **VoiceOver** announces the pet with localized coat/mood/dozing state and a press action to pat it.
- **Five moods**: Super Happy, Happy, Calm, Sad, Very Sad, each with its own face, motion, and speech bubbles.
- **Weekly automatic mood** (on by default): the cat's mood follows the weekday, going from Monday's Very Sad to Friday's Super Happy.
- **Purely native**: Swift + AppKit, the built-in cat is drawn entirely with `NSBezierPath`. No third-party dependencies, no XIB; the binary is around 550 KB and the universal DMG is about 640 KB. The only bundled image assets are the optional original Mochi sample pack (~200 KB) for offline one-click import.
- **Private by design**: no network code, no automatic file access, no system permissions, and no global keyboard/mouse monitoring. When gaze follow is on it only samples the current pointer coordinates locally while the cursor is near the cat; it records nothing and uploads nothing. It reads only an image you explicitly pick and writes only its preferences plist plus that optional image copy.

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
| Right-click | Slim menu: status lines (mood / pomodoro / sitting countdown), **Pat head**, **Pomodoro ▸**, **Snap to screen edge**, **Go for a walk / Take a break**, **Settings… (⌘,)**, **Reset position**, **Quit** |
| Settings (`⌘,`) | macOS System Settings–style window with sidebar: **Mood & Appearance**, **Custom Images**, **Desktop**, **Focus & Reminders**, **Notifications**, **General** |

### Language and coat themes

The interface follows your system language by default: a Simplified Chinese system shows Chinese, any other system shows English. **Settings → General → Interface language** lets you pick **Follow System / 跟随系统**, **简体中文**, or **English**. The Settings window, context menu, speech bubbles, and status titles update immediately with a short confirmation bubble, and the choice is saved in `deskpet.ui.language` (`system` / `zh-Hans` / `en`, default `system`; invalid values fall back to `system`). No `.lproj` bundles are needed, so the single-binary build stays unchanged; English bubbles are shorter and auto-shrink to fit the bubble.

**Settings → Mood & Appearance → Coat** offers five vector coats: **Cream** (default), **Orange**, **Tuxedo**, **Black**, and **White**. Only the color palette changes — moods, motion, and behavior stay identical. Switching applies immediately, shows a short bubble, and is saved in `deskpet.appearance.coat` (invalid values fall back to Cream).

![Five coat themes: Cream, Orange, Tuxedo, Black, White](docs/assets/coats.png)

![Coat-switching demo GIF](docs/assets/coat-switch.gif)

### Custom pet image library (optional, off by default)

Want a different character — and different combinations for each mood? Bring your own image library inside **Settings… → Custom Images** (embedded in the settings window, no separate dialog):

- The page shows **five compact mood preview cards** (**Super Happy**, **Happy**, **Calm**, **Sad**, **Very Sad**) so all moods' current images are visible at once. Click a card to make that mood active (the active card is highlighted). Buttons next to the library handle **Use Built-in Cat for This Mood** (clears just the active mood) and **Add Images…**.
- Below is the **Image Library** grid containing every image you have added. Use **Add Images…** to pick one or more local files at once (PNG, JPEG, HEIC, TIFF, plus **animated GIF / APNG**; transparent PNG/HEIC or transparent animated GIF/APNG looks best). **Left-click any library image** to set it directly for the currently selected mood; **right-click any library image** to choose **Set as [mood] image** for any of the five moods, or **Remove from Library**. Either way the mood's preview card updates immediately (and a right-click assignment switches to that mood). **Newly added images are saved to the library immediately** — switching pages, closing Settings, or pressing **Revert** still keeps them in the library. Mood assignments (click/right-click assignment or clearing a mood) and **Remove from Library** are pending until you press **Save Changes**; **Revert** discards those pending changes but keeps already-added images. The same image can be assigned to several moods, and each library image shows small colored dots for the moods currently using it.
- Each selected file is never modified: static images are trimmed of transparent margins and saved as a normalized PNG (longest side capped at 1024 px) in `~/Library/Application Support/DeskPet/custom-images/<id>.png`; animated **GIF** and **APNG** files keep their original encoded bytes locally as `<id>.gif` / `<id>.png`, with decoded frames capped at 384 px and 120 frames for smooth rendering (all frames share the union transparent-margin crop so nothing jitters or leaves an edge gap). Mood assignments and library order live in `custom-images.json`. The library is restored on the next launch. Nothing is uploaded or sent anywhere. Legacy single `custom-pet.png` / per-mood `custom-pet-<mood>.png` files from earlier builds are migrated into the library automatically on save (or when you add the first new image).
- Each mood draws its assigned image proportionally inside the design canvas, anchored at the bottom center; when the pet is seated on an edge, the visible artwork sits flush against the screen edge. A mood's image replaces only the built-in vector cat drawing for that mood; dragging, edge snapping/crawling rotation and creep, drag-release bounce, dozing `z`s, speech bubbles, menu actions, Reduce Motion, and VoiceOver all keep working. Static pictures stay still; **GIF/APNG assignments play their frames in sync with the pet's animation clock** (30 fps) at the pet's graceful 10 fps idle cadence only when no animation is needed, and library thumbnails/preview cards show the first frame with a **GIF** badge. With Reduce Motion on, custom animations freeze on their first frame. Moods still change bubbles and behavior, and each mood shows its assigned picture instead of a redrawn expression.
- **Use Built-in Cat** on the Custom Images page (or picking a coat) deletes the whole custom library and returns to the vector cat. Images that cannot be read are skipped with a message on the page; if saving fails, the page shows an inline error and keeps your pending assignments.

### Official sample pet pack (Mochi)

![DeskPet sample pet pack Mochi: five mood images and GIF badge](docs/assets/sample-pack.png)

Want to try custom images right away? **The Mochi pack is bundled inside the app for offline one-click import.** Open **Settings → Custom Images** and click **Add Sample Pack**: it decodes all six images locally, adds them to the library immediately, assigns the five still-empty moods automatically (Super Happy / Calm / Sad / Very Sad use their PNGs; Happy uses the waving GIF), and saves. Re-clicking is idempotent, missing resources fail safely, and if you already assigned a mood, your choice is preserved — only unassigned moods are filled. No network request is made.

You can also download the same original pack as [DeskPet-Mochi-Sample-Pack.zip](docs/sample-packs/DeskPet-Mochi-Sample-Pack.zip) (or browse [the plain files](docs/sample-packs/mochi/)) to share it or import manually with **Add Images…**. It includes five transparent PNG moods plus an original waving-and-bouncing **GIF**; the generator lives in [`scripts/generate-mochi-sample.swift`](scripts/generate-mochi-sample.swift) and all sample artwork is original and released under the same MIT license as DeskPet.

### Size and position

- **Settings → Mood & Appearance → Size**: Ultra Small 50% / Small 70% / Standard 100% / Large 140% / Ultra Large 180%. The cat scales around the bottom center.
- Drag to move; the position is saved on release and restored on the next launch. If the saved position is outside every screen, the cat returns to the bottom-right corner.
- Right-click → **Reset Position (bottom-right)** or **Settings → General → Reset position** restores the default position.
- Storage keys: `deskpet.window.scale`, `deskpet.window.origin.x/y`.

### Screen-edge resting (off by default)

Turn it on from **Settings → Desktop** or the right-click toggle: **Snap to screen edge (top / bottom / left / right)**.

![Screen-edge resting: bottom, top, left and right poses](docs/assets/edge-sit.png)

- With the toggle on, release the cat within 36 pt of the top, bottom, left, or right edge of the **visible** screen area. It snaps to the nearest edge and uses the same seated pose rotated to face inward: 0° at the bottom, 180° at the top, ±90° at the left and right edges.
- **Dragging it away releases it** back to the normal floating pose. Edges follow the current display; on multi-display setups the cat snaps to the edge of the screen it is on. When a display is unplugged or the resolution / menu bar / Dock height changes, the cat re-anchors to the same edge on the remaining visible screen; a free-floating cat stranded off-screen is clamped back into the current visible area.
- The target is the screen's visible area, so it never hides under the Dock, the menu bar, or the notch area. If no edge is close enough, it simply stays where you dropped it.
- Changing the size while seated keeps the cat anchored to the same edge. **Reset Position** also releases it from the edge. Speech bubbles stay upright regardless of the pet's rotation.
- The setting and the current edge are remembered across launches (`deskpet.window.edgeSitting`, `deskpet.window.seatEdge`). Existing users stay in free-floating mode until they enable it.

### Screen-edge walking (off by default)

Turn it on from **Settings → Desktop** or the right-click toggle: **Go for a walk** (shown as **Take a break** when the cat is already crawling). It is a separate opt-in toggle and can be used alone or together with screen-edge resting.

![Screen-edge crawling: bottom edge and left edge](docs/assets/edge-crawl.gif)

- With the toggle on, release the cat within 36 pt of any visible screen edge and it starts an inchworm-style crawl along that edge: the body stretches and narrows, then bunches up and widens, creeping forward in pulses at roughly 15 pt per second instead of using paw-step animations.
- If the cat is not near any edge when you turn the toggle on, it **snaps to the nearest visible edge immediately** and starts crawling (with a short `Out for a walk~` speech bubble), so enabling the toggle never appears to do nothing. Clicking **Take a break** stops it and bubbles `Taking a break~`.
- It crawls **clockwise all the way around the screen perimeter**: bottom edge (right → left) → left edge (bottom → top) → top edge (left → right) → right edge (top → bottom) → bottom edge, and keeps looping. At each corner it pauses briefly (about 0.24 s) and smoothly rotates 90° clockwise to the next edge instead of reversing on one edge. Edges use the screen's visible frame, so the cat does not crawl underneath the Dock, the menu bar, or the notch.
- **Adjustable speed**: **Settings → Desktop → Walk speed** lets you choose **Slow (0.6×)** / **Normal (1×)** / **Fast (1.5×)** / **Very fast (2×)**. The change takes effect immediately with a short bubble and is saved in `deskpet.window.crawlSpeedMultiplier`.
- **Dragging always wins**: as soon as you drag the cat it stops crawling and returns to normal floating; dropping it near an edge again starts the crawl anew. Clicking still triggers the usual hop and speech bubble.
- **Right-click pauses crawling**: right-clicking the cat while it is crawling pauses it (frozen in place, including phase and corner turning) while the context menu is open, then resumes the original crawl from the same spot and phase as soon as the menu closes. The **Go for a walk / Take a break** action is not changed by opening the menu; choosing it stops the crawl, and resetting the position stops it too.
- If both edge toggles are on, releasing near an edge starts crawling; turning crawling off leaves the cat resting in place. If only crawling is on, turning it off releases the cat to float freely.
- Changing the size or multi-display setups keep the cat on the correct edge. Display changes re-anchor the crawling cat to the same edge and resync its crawl position and angle; **Reset Position** releases it. The toggle is stored in `deskpet.window.edgeClimbing` (default `false`), together with `deskpet.window.seatEdge`.

### Pomodoro focus timer (off by default)

A small focus helper available from the right-click **Pomodoro** submenu and **Settings → Focus & Reminders**; it only runs after you start it.

- Right-click → **Pomodoro** → **Start focus (25 min)** (or **Settings → Focus & Reminders → Start focus**) starts a 25-minute focus timer.
- While active, the top-level menu title shows the phase and remaining time, e.g. `Pomodoro: Focus 24:31`, `Pomodoro: Break 04:59`, or `Pomodoro: Paused 24:31` when paused.
- Submenu actions: **Pause / Resume** (also shows remaining time), **Skip focus / Skip break** (jump straight to the next phase, handy for quick checks), **Restart focus (25 min)**, and **Stop pomodoro**.
- When focus finishes, the cat automatically enters a 5-minute break, bubbles `Focus done! 5 min break~`, briefly shows a Super Happy face, and hops. When the break finishes, it returns to idle, bubbles `Break over! Ready?`, and briefly shows a Happy face.
- The celebration expression is temporary and **does not change `MoodStore`** or the weekly automatic mood value.
- Timer state is kept in memory only (not restored after quitting), and uses no network calls or third-party dependencies. Optional macOS notifications are sent on phase endings only if **Settings → Notifications → Use system notifications** is enabled.

### Sitting / stretch reminder (off by default)

A gentle periodic nudge to get up and move; it stays completely inside the app and does nothing until you enable it.

- **Settings → Focus & Reminders → Enable sitting reminder** enables it. While enabled, the right-click status line and Settings show the next reminder countdown, e.g. `Sitting reminder: 59:12`.
- **Reminder interval** offers 30 / 45 / 60 min (default) / 90 min. Changing the interval restarts the countdown.
- Submenu actions: **Snooze 10 min**, **Restart timer**, and **Remind me now (test)** (fire a reminder immediately so you can check the bubble and hop without waiting).
- When the timer is due, the cat bubbles `Time to stretch~` and hops once, then starts the next full interval. Even after a long sleep it fires at most one reminder per interval, so it never spams.
- Clicking, petting (**Pat head**), or dragging the cat resets the countdown to the full interval; snoozing sets it to 10 minutes.
- Settings persist in `deskpet.reminder.enabled` (default `false`) and `deskpet.reminder.interval` (seconds, default 3600; allowed 5–240 minutes, out-of-range values fall back to 60). Optional macOS notifications are sent only when enabled in **Settings → Notifications**; no network calls or third-party dependencies.

### Idle dozing (off by default)

A quiet companion state that only runs after you opt in; it never changes your saved mood.

- **Settings → Desktop → Enable doze when idle** turns it on; **Idle delay** offers 5 / 10 (default) / 15 / 30 minutes; changing either setting restarts the idle countdown.
- After the chosen idle time with no interaction, the cat closes its eyes into relaxed arcs, shows two floating `z`s, breathes more slowly, and pauses any active crawl. It does not modify `MoodStore` or the weekly automatic mood.
- Clicking, dragging, right-clicking, or a pomodoro / sitting-reminder event wakes the cat immediately; a short `Zzz... dozing off~` / `Yawn... I'm awake~` bubble marks the transition, and the idle timer starts over.
- Settings persist in `deskpet.nap.enabled` (default `false`) and `deskpet.nap.idleSeconds` (seconds, default 600; allowed 60–3600, invalid values fall back to 600). No notifications, permissions, network calls, or dependencies.

### Settle bounce and idle cadence

- Dropping the cat away from an edge plays a 0.28s squash-and-settle bounce around its bottom center; the saved window origin is unchanged, and snapping to an edge / starting a crawl skips the bounce.
- The animation timer runs at 30 fps while jumping, crawling, blinking, fading a bubble, celebrating, or bouncing; a quiet floating or dozing cat drops to 10 fps. Crawl position saves and bubble fades stay accurate at either rate.

### Accessibility and display changes

- **Reduce Motion**: DeskPet reads `NSWorkspace.shared.accessibilityDisplayShouldReduceMotion` and observes changes while running, so toggling **System Settings → Accessibility → Display → Reduce motion** applies immediately without relaunching.
  - When enabled, decorative hops, breathing scale, crawl stretch/squash shape changes, the 0.24s corner-turn tween, drag-release settle bounce, floating hearts, and floating dozing `z`s are skipped or frozen. The cat still moves, snaps, crawls around the perimeter, wakes from dozing, shows speech bubbles, and keeps every menu action working.
  - The pure decision logic lives in `MotionPolicy` (`DeskPet/Sources/MotionPolicy.swift`) and is unit-tested.
- **VoiceOver**: the pet is exposed as an accessibility button with a localized label, role description, help text, and a live value such as `Coat: Cream, Mood: Happy` (or `Dozing` while resting). Pressing the VoiceOver action pats the cat (`react()`), and value changes are announced after mood, coat, language, or dozing transitions. Context-menu items remain standard `NSMenuItem`s so VoiceOver reads their localized titles.
- **Displays, notch, and full screen**: all edge geometry uses each screen's `visibleFrame`, so the cat stays clear of the menu bar, Dock, and notch cutout. The pet window keeps `.canJoinAllSpaces`, `.stationary`, and `.fullScreenAuxiliary` so it can float over full-screen apps. On connect/disconnect or resolution changes, seated and crawling states re-anchor to the same edge and floating positions are clamped back on-screen.
- No network access, extra file access, additional permissions, or third-party dependencies are added for either feature.

### Mood system

The mood value (0–100) maps to five levels:

| Mood | Range | Appearance |
|---|---|---|
| Super Happy | 80–100 | `^ ^` smiling eyes, big smile, rosy cheeks, hearts floating beside the head, highest hop |
| Happy | 60–79 | Sparkling eyes, `ω` smile |
| Calm | 40–59 | Neutral face, medium blush |
| Sad | 20–39 | Dim eyes without highlights, down-turned mouth, one tear, faint blush |
| Very Sad | 0–19 | Closed eyes, two tears, crying mouth, no blush, low hop, slowest breathing |

- **Manual mode**: clicking gives +6 (0.35s cooldown); otherwise the selected mood stays fixed — it does **not** decay or auto-switch over time or at midnight. Pick any of the five levels in **Settings → Mood & Appearance → Set mood manually**; your choice persists until you change it or pet the cat enough to cross a mood threshold.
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

- In auto mode, clicking still makes the cat hop and bubble, but does not change the value. At midnight the cat switches to the new day's mood and shows a bubble. Turning daily auto-mood off keeps the current mood and stops weekday switching completely; the manual mood selector never shows more than one checked item.
- **Settings → Mood & Appearance → Daily auto mood (by weekday)** can be unchecked to return to manual mode; check it again to jump back to today's mood immediately. The manual mood selector on the same page is enabled only when daily auto mood is off.

### Homebrew Cask (optional)

A ready-to-publish Homebrew Cask lives at [`packaging/homebrew/deskpet.rb`](packaging/homebrew/deskpet.rb) and currently points at `v0.9.0` with its verified SHA-256. It is not in the official Homebrew Cask repository yet; maintainers can copy it into a `homebrew-tap` repository, or test it locally with your Homebrew's local-cask support (`brew install --cask --no-quarantine ./packaging/homebrew/deskpet.rb`). After each release run `./scripts/update-homebrew-cask.sh vX.Y.Z` to refresh `version` and `sha256`. Because DeskPet is ad-hoc signed, Gatekeeper's first-launch approval still applies.

## Community & contributing

DeskPet is a small macOS-only, native Swift + AppKit, offline-by-default project. Contributions that keep it lightweight, permission-light, and easy to audit are welcome!

- Look for issues labeled **`good first issue`** or open a feature request before starting larger work.
- Read [`CONTRIBUTING.md`](CONTRIBUTING.md) for build/test commands, privacy guardrails, sample-pack rules, and the maintainer release checklist.
- Bug reports and feature proposals use the issue forms under `.github/ISSUE_TEMPLATE/`; pull requests use `.github/PULL_REQUEST_TEMPLATE.md`.
- Never include private/company information or third-party character art.

## Privacy

- **No network**: there is no networking code at all.
- **No automatic file access**: DeskPet never scans Desktop, Documents, Downloads, or any other folder. The only file it reads is the custom image you explicitly choose in the system open panel, and that image is never uploaded.
- **No system permissions by default**: no camera, microphone, contacts, accessibility, or location. macOS notification permission is requested only if you turn on **Settings → Notifications → Use system notifications** (off by default); denying it leaves bubbles working.
- **Only local writes**: `~/Library/Preferences/com.allenwei777.deskpet.plist` stores size, position, mood, language, coat, edge/crawl/reminder/nap preferences, and `deskpet.notifications.enabled` (default `false`); if you add custom images, one downscaled PNG per library image is saved under `~/Library/Application Support/DeskPet/custom-images/` with mood assignments in `custom-images.json` (deleted when you restore the built-in cat).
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
- Run the unit tests (requires full Xcode): `xcodebuild test -project DeskPet.xcodeproj -scheme DeskPet -destination 'platform=macOS'`. The suite currently has 122 tests covering mood logic, edge snapping/crawling, crawl speed, display-change recovery geometry, pomodoro, sitting reminder, nap state/preferences, settle bounce math, animation cadence, Reduce Motion policy, language resolution/localized strings, accessibility strings, coat themes, and custom image library storage/immediate-add persistence/rollback/fitting/normalization/migration/assignment validation, PetPresence gaze/pat/focus motion math and gaze preference persistence, GIF/APNG decode/trimming/frame timing/import/persistence, bundled Mochi sample-pack loading/mapping/failure handling, settings-window bilingual strings, and system notification preference persistence; pull requests run them automatically in CI.

## Project structure

```
DeskPet/
  DeskPet/Sources/
    main.swift           Entry point
    AppDelegate.swift    Floating window setup, size and position persistence
    PetView.swift        Cat drawing, animation, mouse interaction, slim context menu, settings bridge
    PetSettingsWindow.swift macOS System Settings-style sidebar window (six sections) and snapshot/action protocol
    SystemNotifications.swift Optional UserNotifications authorization/send wrapper and preference key
    Mood.swift           Mood levels, weekly auto-mood, persistence
    Localization.swift   Language preference, system-language resolution, bilingual strings
    CoatTheme.swift      Five vector coat palettes and coat preference persistence
    Pomodoro.swift       Pomodoro timer state machine
    SittingReminder.swift Sitting reminder state machine
    NapState.swift       Idle dozing state machine and preference persistence
    CompanionMotion.swift Settle bounce math and animation cadence policy
    MotionPolicy.swift   Reduce Motion animation policy
    CustomPetImage.swift Custom image library storage, normalization, and fit geometry
    CustomPetImageEditor.swift Embedded Custom Images page: mood preview cards, library grid, click/right-click assignment, add/save/revert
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
