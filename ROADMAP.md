# Roadmap

DeskPet aims to stay small, native, and invisible to your privacy. This page lists what's next. Priorities may change based on feedback — please comment on the linked issues or open new ones.

## Released

### v0.8.0 — Custom pet image & settings (2026-12-22)

- **Settings window & slim menu**: macOS System Settings–style native AppKit window with left sidebar (Mood & Appearance / Custom Images / Desktop / Focus & Reminders / Notifications / General), rounded grouped cards and native switches/pop-ups, opened from right-click **Settings…** (`⌘,`); covers all low-frequency settings plus live pomodoro/sitting status. Right-click menu slimmed to high-frequency actions (status lines, Pat head, Pomodoro submenu, edge sitting, edge crawling, Settings, Reset position, Quit). Reuses PetView actions/persistence through a snapshot/delegate bridge and rebuilds localized sidebar/pages on language change while preserving pending image edits
- **Custom Images merged into Settings**: the separate image dialog is gone; the custom-image manager is embedded as its own sidebar page with five mood preview cards, library grid, click/right-click assignment, add, Save Changes, Revert and Use Built-in Cat
- **Optional system notifications**: Notifications sidebar page with off-by-default switch; requests macOS notification permission only when enabled and sends local notifications for pomodoro phase endings and sitting reminders, falling back to pet bubbles when denied
- **Custom image library & per-mood assignments** (embedded in Settings → Custom Images): five compact preview cards show all moods' current images at once (click a card to select; active card highlighted), with a responsive library grid below; **Add Images…** supports multi-select upload and persists added images immediately (closing Settings or pressing Revert keeps them); left-clicking a library image assigns it to the currently selected mood while right-clicking sets it for any mood (both coexist; same image reusable across moods), and clearing affects just the active mood; **Save Changes** commits pending assignments/removals, **Revert** discards only pending changes
- **Local-only processing**: ImageIO normalizes orientation, trims transparent margins, and caps the longest side at 1024 px, then stores library images under `~/Library/Application Support/DeskPet/custom-images/` with mood assignments/order in `custom-images.json`; originals are untouched, nothing is uploaded, unreadable files are skipped with feedback, and legacy single/per-mood files migrate on save or first add
- **Crawl direction corrected**: edge crawling now travels true clockwise around the perimeter (bottom → left → top → right → bottom) with clockwise 90° corner turns
- **Behavior preserved**: each mood draws its assigned library image (unset moods use the built-in cat); proportional bottom-center fit, flush seated edges, dragging, crawling transforms, settle bounce, dozing `z` overlay, bubbles, Reduce Motion, and VoiceOver all continue to work; uploaded pictures stay static
- **Tests and docs**: 20 custom-image tests plus settings string and notification-preference tests (suite now 108), bilingual strings, README/landing-page/privacy updates

### v0.7.0 — Compatibility and accessibility (2026-12-21)

- **Reduce Motion (Issue #18)**: reads and observes the macOS Reduce Motion setting live; skips or freezes decorative hops, breathing, crawl wriggle shape changes, corner-turn tweening, settle bounce, floating hearts, and floating dozing `z`s while keeping movement, snapping, crawling, bubbles, and menus working
- **VoiceOver**: localized accessibility label, role description, help text, live coat/mood/dozing value, value-change announcements, and a press action that pats the cat; standard localized menu items remain readable
- **Display-change recovery**: unplugging displays, changing resolution, or menu bar/Dock height changes re-anchor seated and crawling cats to the same edge and clamp free-floating cats back into the visible area; notch/menu-bar/Dock avoidance uses `visibleFrame` and `.fullScreenAuxiliary` stays enabled
- **Coat-switching demo GIF (Issue #20)**: `docs/assets/coat-switch.gif` built from real `PetView` output with all five bilingual coat names, linked from both READMEs and the landing page alongside `coats.png`
- **Tests and docs**: 11 new tests (suite now 86), bilingual accessibility strings, updated READMEs, landing-page feature cards and gallery, and `MotionPolicy` helper

### v0.6.0 — Companionship and interaction (2026-12-21)

- **Idle dozing (off by default)**: `Doze when idle` menu toggle with 5 / 10 (default) / 15 / 30-minute idle delay; relaxed closed eyes, floating `z`s, slower breathing, crawling paused; any interaction or pomodoro/sitting-reminder event wakes it with a short bubble; persists in `deskpet.nap.enabled` / `deskpet.nap.idleSeconds`
- **Drag-release settle bounce**: 0.28s squash-and-settle around the bottom center after dropping away from an edge, saved position unchanged
- **Idle power savings**: animation cadence drops from 30 fps to 10 fps during quiet floating/dozing and returns to 30 fps for jumps, crawls, bubbles, celebrations, blinks, and bounces; timing uses elapsed time instead of fixed tick counts
- **Tests**: `NapStateTests`, `SettleBounceTests`, and `AnimationCadenceTests` add 15 tests (suite now 75) and bilingual docs/landing page are updated

### v0.5.0 — Bilingual UI and coat themes (2026-12-21)

- **Bilingual interface**: follows the system language by default (Simplified Chinese or English) and adds a `Language / 语言` right-click submenu with Follow System / 简体中文 / English; menus, speech bubbles, and status titles switch immediately and persist in `deskpet.ui.language`; long bubbles auto-shrink so English copy fits
- **Five coat themes**: `Appearance → Coat` submenu with Cream (default), Orange, Tuxedo, Black, and White vector palettes, persisted in `deskpet.appearance.coat`; moods, motion, and behavior are unchanged
- **Tests and assets**: `LocalizationTests` (7) and `CoatThemeTests` (5) bring the suite to 60 tests; new `docs/assets/i18n.png` and `docs/assets/coats.png` previews, bilingual READMEs, CHANGELOG, and landing page updates

### v0.4.0 — Quality and tests (2026-12-21)

- **Testable mood state**: `MoodStore` now accepts an injected clock and `UserDefaults` (`MoodStore(defaults:now:)`), keeping the `+6` interaction boost, `0.35s` cooldown, 100 cap, and auto-mode behavior in one tested place
- **Core logic test coverage**: `MoodStoreTests` adds 7 tests for cooldown boundaries, decay cadence with interaction reset, zero clamp and mood-change callbacks, auto-mode pause/day rollover/manual switch, and persistence across reinitialization; total suite is now 48 tests
- **Mood decay fix**: manual mode now restarts the 2-minute decay window on click/pet, on setting a mood from the menu, and when switching from auto mode back to manual, matching the documented behavior
- **Right-click pause**: right-clicking the cat while it is crawling pauses movement during the open context menu and resumes from the same position and phase after the menu closes, without changing the `沿屏幕边缘蠕动` preference
- CI keeps running `xcodebuild test` on pull requests and pushes to `main`; this release marks the completion of the core-logic testing milestone (Issue #5)

### v0.3.0 — Small productivity helpers (2026-12-21)

- **Pomodoro timer**: right-click `番茄钟` submenu to start a 25-minute focus session, remaining time in the menu title, automatic 5-minute break, pause/resume, skip phase, restart, stop; bubbles and a temporary happy reaction at phase transitions without changing saved mood; in-memory timer with pure-logic state machine and tests
- **Sitting reminder**: opt-in right-click `久坐提醒` submenu with an enable toggle, 30/45/60 (default)/90-minute interval presets, countdown in the menu title, `暂缓 10 分钟` snooze, `重新计时` reset, and `立即提醒一次（测试）`; when due, one bubble plus a brief hop, with at most one reminder per interval even after a long sleep; clicking/petting/dragging resets the timer; preferences persisted; pure-logic state machine and tests
- Both helpers are kept **off by default**, using only an in-app timer and speech bubbles — no system notifications, no extra permissions
- XCTest suite expanded to 41 tests covering the new helpers

### v0.2.0 — More alive on the desktop (2026-12-21)

- **Screen-edge sitting**: opt-in snap within 36 pt of any of the four visible edges, one seated pose rotated to face inward, drag-away release, multi-display visible frames, preference persistence
- **Edge crawling (climbing)**: opt-in inchworm-style crawl around all four screen edges (bottom → right → top → left → loop; direction corrected to true clockwise in v0.8.0), smooth 90° pause-and-turn at each corner, slow pulsed movement with adjustable speed presets (慢 0.6× / 标准 1× / 快 1.5× / 飞快 2×), enabling from off-edge snaps to the nearest visible edge with a speech bubble, drag cancels immediately, separate persisted preferences
- **Opt-in only**: disabled by default; enable from the right-click menu
- **Known limitation**: multi-display setups, the notch, and full-screen apps rely on visible-frame clamping; notch and full-screen edge cases remain open to feedback

### v0.1.0 — A cat on your desktop (2026-12-18)

- Transparent, always-on-top window across all desktop spaces, no Dock icon
- Drag anywhere with position remembered; reset position from the menu
- Five sizes (50%–180%)
- Five moods with distinct faces, motion, and speech bubbles
- Weekly automatic mood — Monday's Very Sad through Friday's Super Happy
- Universal binary, ad-hoc signed, under 200 KB, zero dependencies, no network, no permissions
- GitHub Pages landing page

## Planned

### Next — community-driven

No fixed version is promised yet; the next release will be shaped by open issues and feedback. Candidate areas:

- New `good first issue` items and feature proposals from the community
- Additional automated snapshot/UI checks for drawing, accessibility, and display changes
- More real demo assets and contributor walkthroughs

### Ongoing

- Bilingual documentation (English / 简体中文) kept in sync
- Clear issue triage and labels like `good first issue`
- Real demo GIFs and screenshots updated when features land
- Accessibility checks (Reduce Motion, VoiceOver, keyboard/menu navigation) on new features

## Non-goals

- No auto-update framework, telemetry, analytics, or network calls
- No third-party dependencies
- No menu-bar item, login items, or System Extension for now
- No artificial commits or inflated history — quality over quantity

## How to help

- Pick an issue labeled `good first issue` or `help wanted`
- Propose a feature by opening an issue using the feature request template
- Improve docs, screenshots, or accessibility and submit a PR
