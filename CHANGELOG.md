# Changelog

All notable changes to this project are documented in this file. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/).

## [0.9.1] - 2026-12-28

### Fixed

- **Manual mood no longer auto-switches after disabling daily auto-mood**: removed the legacy time-based decay in manual mode. `MoodStore.tick()` now only checks day rollover while weekly auto-mood is enabled; with it off, the value/mood selected in **Settings → Mood & Appearance → Set mood manually** persists across hours, days, and app relaunches. Petting the cat still adds +6 in manual mode (so enough pets can intentionally cross a threshold). Updated MoodStore tests: manual mode keeps value/mood without decay or callbacks across time and reload; auto mode still follows weekday rollover and stops immediately when switched to manual.
- **Manual mood popup shows two checkmarks**: the settings window's 0.5s refresh timer could call `NSPopUpButton.selectItem(at:)` while the menu was open, leaving the previous item checked alongside the new one. The controller now pauses refresh while any `NSMenu` is tracking (via `NSMenu.didBeginTrackingNotification` / `didEndTrackingNotification`) and syncs every popup's selected index plus all menu-item states through `setPopUpSelection`, guaranteeing exactly one checked item. Updated the manual-mood hint to explain the selected mood stays fixed until changed or petted.

### Added

- **One-click offline Mochi sample pack in Custom Images**: the original Mochi pack is now bundled inside `DeskPet.app` under `Contents/Resources/SamplePacks/Mochi/` (project.yml folder reference + fallback `build.sh`/`package.sh` copy) and exposed as **Settings → Custom Images → Add Sample Pack** next to **Use Built-in Cat**. Clicking it decodes all 6 assets locally (five 512 px PNGs + the 8-frame GIF), immediately persists new items to the library, auto-assigns any moods that do not already have a custom image (Super Happy / Calm / Sad / Very Sad get their PNGs; Happy gets the waving GIF), saves those assignments automatically, and reports “6 new image(s), 5 mood(s) applied automatically”. Re-clicking is idempotent; existing mood assignments are preserved; missing or incomplete bundled resources fail safely without changing state; no network request is made, preserving the offline/no-network boundary. Added `SamplePetPack.swift` (`MochiSamplePack`), localized button/tooltip/status/error strings, concise footer hint copy, and 3 `MochiSamplePackTests` covering offline asset loading + mapping, incomplete/missing directory failure, and bilingual strings (suite now 122 tests). Also trimmed the Custom Images bottom hint to two lines and reserved 40 pt height to prevent clipping in English.
- Updated website, both READMEs, sample-pack README (including rebuilt ZIP), and progress to `0.9.1` (build `10`) in `project.yml` / `DeskPet/Info.plist`.

## [0.9.0] - 2026-12-28

### Added

- **Community & distribution infrastructure**: added `.github/ISSUE_TEMPLATE/` issue forms (bug report with macOS/version/area fields, feature request with native/offline/privacy guardrails, config links to website and private vulnerability reporting), `.github/PULL_REQUEST_TEMPLATE.md`, `.github/release.yml` release-note categories, `.github/RELEASE_NOTES_TEMPLATE.md`, and `CONTRIBUTING.md` (good-first-issue areas, macOS-only Swift/AppKit/no-dependency guardrails, build/test/sample-generator commands, PR/release checklist, Homebrew Cask instructions). Added `packaging/homebrew/deskpet.rb` (ready-to-publish Cask pinned to v0.8.0 with verified SHA-256) plus `scripts/update-homebrew-cask.sh` to refresh version/sha after a release. `package.sh` now assembles the DMG with a `DeskPet.app` + `Applications` symlink staging folder, copies original `packaging/dmg-background.png` (generated reproducibly by `scripts/generate-dmg-background.swift`) into `.background/`, and applies a best-effort Finder icon/background layout before converting to compressed UDZO (unattended environments keep a normal drag-to-Applications DMG).

- **Hero demo & sharper README/website positioning**: added `docs/assets/presence.gif` (1280×380, 18 frames) rendered from the real AppKit `PetView` showing nearby-cursor gaze, pat wiggle, pomodoro start anticipation, and an animated Mochi GIF pet. Both READMEs now lead with this animated demo plus the macOS settings window screenshot, refreshed intro copy around privacy/lightweight/native focus, and updated app-size wording (binary ~550 KB, universal DMG well under 2 MB). The website hero was rewritten around 「一只会看鼠标、陪你专注的桌面小猫」 with new tags, a demo section, a presence feature card, and updated zero-permission privacy copy.

- **Low-permission presence interactions**: the built-in cat gently turns its face/eyes toward nearby pointer coordinates (1–2 pt face shift, highlight offset, and subtle free-floating lean), adds a short squish-and-wiggle when petting, lifts slightly while dragging before the existing release bounce, and plays a two-beat anticipation squish plus a small hop when a pomodoro focus session starts or restarts. Gaze uses local `NSEvent.mouseLocation` sampling only while the pointer is within 340 pt of the pet — no global event monitors, no Accessibility/Input Monitoring permission, no recording or networking; toggle **Settings → Desktop → Interaction → Eyes follow cursor nearby** (on by default) and `deskpet.window.gazeFollow` persists it. All added motion is disabled when macOS Reduce Motion is on.
- **Official sample pet pack (Mochi) + showcase**: added an original MIT-licensed sample pack under `docs/sample-packs/mochi/` (five 512 px transparent mood PNGs, an 8-frame waving/bouncing GIF, and pack README), generated reproducibly by `scripts/generate-mochi-sample.swift`; added `docs/assets/sample-pack.png`, a website showcase section with a ZIP download (also hosted at `docs/sample-packs/DeskPet-Mochi-Sample-Pack.zip`), and bilingual README sections. No third-party character art is included.
- **Animated custom pet images (GIF / APNG)**: importing via **Settings → Custom Images → Add Images…** now supports animated GIF and APNG in addition to static images. Animated sources keep their original encoded bytes locally as `<id>.gif` / `<id>.png`; `CustomPetAnimationLoader` decodes up to 120 frames capped at 384 px, reads per-frame GIF/APNG delays, and crops every frame to the union transparent-margin bounds so playback never jitters or leaves edge gaps. Library items and mood preview cards show a **GIF** badge (first-frame thumbnails), the pet renders the timed frame on its animation clock, `needsSmoothAnimation` keeps 30 fps while an animated mood is displayed, and Reduce Motion freezes custom animations on frame 0. Static PNG/JPEG/HEIC imports still use the normalized PNG path. `CustomPetImageLibraryItem` adds `animation` / `fileExtension` and `CustomPetImageStore.importImage`, `loadSavedAssets`; 5 new `CustomPetAnimationTests` cover GIF/APNG decode/trim/delay/looping, animated import + persistence + reload, static fallback, and frame-index boundaries; suite is now 119 tests.

- `PetPresence.swift` pure logic (`GazeDirection`, `PetPresence.gazeTarget`, `smoothGaze`, `patWiggle`, `focusAnticipation`); 6 new `PetPresenceTests` cover gaze direction/clamping/dead-zone/far-cursor/rotation, smoothing convergence, pat and focus curves, and preference persistence.

### Changed

- Project version bumped to `0.9.0` (build `9`) in `project.yml`, `DeskPet/Info.plist`, and regenerated `DeskPet.xcodeproj`; unit test suite is now 119 tests.
- **Settings window height & chrome**: removed the redundant icon/title/subtitle header card from every settings page; the window now supports vertical resizing by dragging its top/bottom edge (width locked at 760 pt, minimum height 500 pt), with pages and the embedded custom-image manager following the height.
- **Go for a walk copy**: the right-click and Desktop switch now reads **Go for a walk** / 「去散步」, changes to **Take a break** / 「歇会」 while the pet is actively crawling (state is evaluated each time the menu opens), shows 「去散步啦～」/「歇会儿～」 feedback bubbles, and the speed row reads **Walk speed** / 「散步速度」.

## [0.8.0] - 2026-12-22

### Added

- **Settings window & slim right-click menu**: right-click → **Settings…** (`⌘,`) opens a macOS System Settings–style native AppKit window with a left sidebar and rounded grouped cards — **Mood & Appearance** (current mood, daily auto-mood switch, five-mood manual pop-up, coat, size), **Custom Images** (embedded image manager, no separate dialog), **Desktop** (edge sitting, edge crawling, crawl speed, idle dozing and delay), **Focus & Reminders** (live pomodoro status/start/pause/skip/restart/stop; sitting reminder enable, interval, snooze, restart, test), **Notifications** (optional system notifications switch and live permission status), and **General** (interface language, reset position, version and privacy note). The right-click menu is reduced to high-frequency actions: disabled status lines (mood, active pomodoro/sitting countdown), **Pat head**, **Pomodoro ▸**, **Snap to screen edge**, **Crawl along screen edges**, **Settings…**, **Reset position**, and **Quit**; low-frequency items (daily auto-mood, crawl speed, sitting reminder submenu, doze submenu, set-mood test, appearance, size, language) moved into Settings. `PetSettingsWindow.swift` defines `PetSettingsSnapshot` / `PetSettingsDelegate` and reuses PetView's existing action and persistence logic; the window refreshes dynamic status while visible and rebuilds localized pages immediately on language change
- **Custom pet image library (embedded in Settings → Custom Images)**: the page shows five compact mood preview cards (Super Happy, Happy, Calm, Sad, Very Sad) so every mood's current image is visible at once, a scrollable image library below, and embedded **Save Changes / Revert / Use Built-in Cat** buttons; there is no separate dialog window. Clicking a preview card selects that mood; **Add Images…** accepts multiple files at once and persists newly added images to the library immediately (closing Settings or pressing Revert keeps them); **left-click any library image** assigns it directly to the currently selected mood, while **right-click any library image** opens a menu to set it as the image for any mood or remove it from the library (both interactions coexist). The same image can be reused across several moods, and library thumbnails show colored dots for their current mood assignments. **Use Built-in Cat for This Mood** clears only the active mood; **Save Changes** applies pending mood assignments and removals, **Revert** discards pending changes but keeps already-added images; **Use Built-in Cat** / picking a coat deletes the whole library
- `DeskPet/Sources/CustomPetImage.swift`: `CustomPetImageStore` reads only user-selected files via ImageIO, normalizes EXIF orientation, caps the longest side at 1024 px, trims transparent margins, and saves library PNGs under `~/Library/Application Support/DeskPet/custom-images/<id>.png` with mood assignments plus library order in `custom-images.json`; loading restores all library images and assignments. Legacy single `custom-pet.png` and transitional per-mood `custom-pet-<mood>.png` files are migrated into the library (identical images deduplicated) and cleaned up on save. `addItems` persists newly added PNGs and appends manifest order immediately while preserving on-disk assignments and existing files, rolls back newly written files if a write fails, and migrates legacy files on first add; invalid IDs/dangling assignments are ignored; `CustomPetImageFit` provides proportional bottom-center fit geometry
- `DeskPet/Sources/CustomPetImageEditor.swift`: reusable `CustomPetImageManagerView` embedded in the Settings window, with five clickable mood preview cards, responsive library grid (`CustomPetLibraryGridView` computes columns from available width), `CustomPetLibraryItemView` click/context-menu assignment and mood dots, multi-file `NSOpenPanel`, save/revert/restore buttons, pending-state preservation across Settings language rebuilds, and inline status/error feedback
- Custom image import automatically trims transparent margins so the visible artwork fills the saved PNG; when seated on a screen edge, the custom image anchors flush to the window edge (rotation makes it touch all four edges) instead of leaving the vector-cat drawing inset
- Custom image rendering in `PetView`: selects `customPetImages[displayedMood]` and replaces only the built-in cat drawing for that mood, so dragging, edge sitting/crawling rotation and creep, drag-release bounce, dozing `z`s, bubbles, menus, Reduce Motion, and VoiceOver all continue to work; unconfigured moods still draw the vector cat, and uploaded images stay static
- **Optional system notifications**: `SystemNotifications.swift` wraps `UNUserNotificationCenter`; **Settings → Notifications → Use system notifications** is off by default and requests macOS notification permission only when enabled. On grant, pomodoro phase endings and sitting reminders also send local notifications (with foreground banner presentation via `UNUserNotificationCenterDelegate`); if denied, the pet bubbles keep working. Preference lives in `deskpet.notifications.enabled`
- **macOS-style settings chrome**: sidebar with colored SF Symbol icon tiles, selected blue row, centered page icon/title/subtitle header, rounded grouped cards, native `NSSwitch` / `NSPopUpButton` controls; language change rebuilds all sidebar/pages instantly while preserving pending custom-image edits
- Bilingual menu, dialog, context-menu, and bubble strings plus VoiceOver value (`Custom image, Mood: …` / `自定义图片，心情：…` and help text) for the custom image state
- `CustomPetImageTests` (20 tests) covering fit geometry, invalid sizes, PNG normalization/downscaling/transparent-margin trimming, safe item-ID validation, library save/load with reused images across moods, cleanup of unreferenced library files and legacy files, ignoring invalid IDs/dangling assignments, legacy single-image and per-mood migration/deduplication, immediate `addItems` persistence/migration/validation/rollback, save failure, remove-all, and localized strings/accessibility value; `PetSettingsTests` adds settings-window bilingual string coverage and `SystemNotificationPrefsTests` verifies the notification preference defaults off and persists; test suite is now 108 tests
### Fixed

- **Crawl direction**: screen-edge crawling now moves true clockwise around the visible perimeter — bottom edge right → left, left edge bottom → top, top edge left → right, right edge top → bottom — and turns 90° clockwise at each corner (previous order was bottom → right → top → left, which visually ran counterclockwise)
- Custom image import automatically trims transparent margins and seated custom images anchor flush to the window edge (zero edge gap); details above

### Changed

- Privacy copy now states the exact boundary: no automatic folder scanning, no network upload, and system notifications off by default (permission requested only when enabled); only explicitly chosen images are read, each library image is saved as a downscaled local PNG under `custom-images/` with assignments in `custom-images.json`, and the whole library is deleted by Use Built-in Cat
- Project version bumped to `0.8.0` (build `8`) in `project.yml` and regenerated `DeskPet/Info.plist` / `DeskPet.xcodeproj`
- Updated English/Chinese READMEs, ROADMAP, and landing-page feature cards/privacy text

## [0.7.0] - 2026-12-21

### Added

- **Reduce Motion accessibility support** (Issue #18): reads `NSWorkspace.shared.accessibilityDisplayShouldReduceMotion` and observes `NSWorkspace.accessibilityDisplayOptionsDidChangeNotification`, so toggling the system setting applies without relaunching. When enabled, decorative hops, breathing scale, crawl stretch/squash shape changes, the corner-turn tween, drag-release settle bounce, floating hearts, and floating dozing `z`s are skipped or frozen, while movement, edge snapping, perimeter crawling, waking, bubbles, and every menu action keep working
- `DeskPet/Sources/MotionPolicy.swift`: pure motion-policy helper for breathing scale, crawl creep scale, hop velocity, settle bounce, corner-turn progress/easing, and decorative float offsets
- **VoiceOver support**: `PetView` is an accessibility button with localized label, role description, help text, live coat/mood/dozing value, and a press action that pats the cat; value-changed notifications fire after mood, coat, language, or dozing transitions. Standard `NSMenuItem` controls keep their localized titles
- **Display-change recovery**: `AppDelegate` observes `NSApplication.didChangeScreenParametersNotification`; seated and crawling cats re-anchor to the same edge on the remaining visible screen, free-floating cats off-screen are clamped back via the new `WindowPrefs.clampedOrigin(origin:size:visibleFrame:)`. Notch, menu bar, and Dock avoidance continue to use each display's `visibleFrame`, and the window keeps `.fullScreenAuxiliary` for full-screen apps
- **Coat-switching demo GIF** (Issue #20): `docs/assets/coat-switch.gif` (720×420, 10 frames, ~95 KB, loops cleanly) composited from real `PetView` renders with all five coat names in English and Chinese; linked in both READMEs and the landing-page gallery while keeping `coats.png`
- **Tests**: `MotionPolicyTests` (7), `AccessibilityStringsTests` (1), and `ScreenRecoveryGeometryTests` (3) add 11 tests; the suite is now 86 tests
- Bilingual accessibility strings in `Strings`, updated English/Chinese READMEs, ROADMAP, and landing page feature cards/gallery

### Changed

- Project version bumped to `0.7.0` (build `7`) in `project.yml` and regenerated `DeskPet/Info.plist` / `DeskPet.xcodeproj`
- Fixed CHANGELOG comparison links (`Unreleased` now targets `v0.7.0...HEAD` and added the missing `0.6.0` / `0.7.0` compare links)

## [0.6.0] - 2026-12-21

### Added

- **Opt-in idle dozing** (Issue #19): right-click → `Doze when idle` (中文 `空闲打盹`) with an `Enable doze when idle` toggle and 5 / 10 (default) / 15 / 30-minute `Idle delay` presets; after the chosen idle time the cat draws relaxed closed eyes, floating `z`s, slower breathing, and pauses crawling without changing `MoodStore`; click, drag, right-click, or a pomodoro/sitting-reminder event wakes it with a short bubble. Preferences persist in `deskpet.nap.enabled` (default `false`) and `deskpet.nap.idleSeconds` (default 600, clamped 60–3600, invalid values fall back to 600)
- **Drag-release settle bounce** (Issue #17): dropping the cat away from an edge plays a 0.28s squash-and-settle bounce around the bottom center without changing the saved origin; edge snapping and crawl starts skip it
- **Idle animation cadence**: the timer drops from 30 fps to 10 fps when no jump, crawl, blink, bubble fade, celebration, or bounce is active; mood decay, crawl position persistence, and bubble fade now accumulate by elapsed time instead of fixed 30 fps tick counts
- `DeskPet/Sources/NapState.swift` (`NapState`, `NapPrefs`) and `DeskPet/Sources/CompanionMotion.swift` (`SettleBounce`, `AnimationCadence`) pure-logic helpers
- `NapStateTests`, `SettleBounceTests`, and `AnimationCadenceTests` (15 tests) covering default-off nap behavior, threshold/transition/wake logic, clamping and persistence, bounce scaling bounds, and frame-rate selection; test suite is now 75 tests
- Bilingual menu/bubble strings for dozing and updated English/Chinese READMEs, ROADMAP, landing page feature cards

### Changed

- Project version bumped to `0.6.0` (build `6`) in `project.yml` and regenerated `DeskPet/Info.plist` / `DeskPet.xcodeproj`

## [0.5.0] - 2026-12-21

### Added

- **Bilingual UI (Simplified Chinese / English)**: the app now follows the system language by default (a `zh*` system language shows Simplified Chinese, anything else falls back to English) and right-click → `Language / 语言` offers `Follow System / 跟随系统`, `简体中文`, and `English`; the context menu, speech bubbles, and status titles (mood, crawl speed, pomodoro, sitting reminder) switch immediately with a confirmation bubble and persist in `deskpet.ui.language` (`system` / `zh-Hans` / `en`, default `system`; invalid values fall back to `system`)
- **Five coat themes**: right-click → `Appearance → Coat` (中文 `外观 → 毛色`) offers Cream (default), Orange, Tuxedo, Black, and White; only the vector palette changes, moods and behavior stay identical, and the choice persists in `deskpet.appearance.coat` (invalid values fall back to `cream`)
- `DeskPet/Sources/Localization.swift`: `AppLanguage`, `ResolvedLanguage`, `LanguageStore` (injectable defaults and preferred languages), and centralized `Strings` for every menu/bubble/status string; no `.lproj` resource bundles are required, so the single-binary build stays unchanged
- `DeskPet/Sources/CoatTheme.swift`: `CatPalette` and `CoatTheme` palette definitions plus `AppearancePrefs` load/save helpers
- Speech bubbles now auto-shrink long text (15 pt semibold base, capped to the 170 pt max text width, never below 8 pt) so English strings fit inside the 200×200 design canvas
- `LocalizationTests` (7 tests) and `CoatThemeTests` (5 tests) covering system language resolution, explicit override persistence, invalid-value fallback, Chinese/English string coverage, English menu strings avoiding Chinese characters, five coats with Cream default, palette completeness, tuxedo-only patches, and localized coat names; test suite is now 60 tests
- Preview assets `docs/assets/i18n.png` (Chinese/English bubble comparison) and `docs/assets/coats.png` (five coat themes) plus bilingual README sections and updated landing page

### Changed

- Removed `Mood.title` / `Mood.bubbles`, `PomodoroPhase.title`, and `CrawlSpeedPreset.title`; those user-facing strings now come from `Strings` and `CrawlSpeedPreset` only carries its numeric `multiplier`
- Project version bumped to `0.5.0` (build `5`) in `project.yml` and regenerated `DeskPet/Info.plist` / `DeskPet.xcodeproj`

## [0.4.0] - 2026-12-21

### Fixed

- Manual mood decay now restarts its 2-minute window on click / pet, matching the documented "decays by 1 every 2 minutes without interaction" behavior; setting a mood from the menu and switching from auto mode back to manual also restart the decay clock instead of deducting earlier time
- Right-clicking the cat while it is crawling now pauses the crawl while the context menu is open (position, crawl phase, and corner-turn progress stay frozen) and resumes the original crawl from the same spot and phase after the menu closes; the `沿屏幕边缘蠕动` preference is unchanged, and turning it off or resetting the position from the menu still stops crawling as expected

### Changed

- `MoodStore` now accepts an injected clock and `UserDefaults` (`MoodStore(defaults:now:)`); the `+6` boost and `0.35s` cooldown moved into `MoodStore.interact()`, while auto-mode clicks still return `true` to keep hop and bubble feedback without changing the value

### Added

- `MoodStoreTests` (7 tests) covering the 0.35s cooldown boundary, +6 boost with 100 cap, interaction resetting the decay window, 2-minute decay cadence and remainder carry-over, zero clamp and mood-change callback, auto-mode decay pause/day rollover/manual switch, auto-mode click feedback, and persistence across reinitialization with an injected clock; test suite is now 48 tests

## [0.3.0] - 2026-12-21

### Added

- Opt-in **Pomodoro focus timer** (Issue #3): right-click `番茄钟` submenu with `开始专注（25 分钟）`, pause/continue, skip current phase, restart focus, and stop; remaining time shown in the menu title; focus completion automatically enters a 5-minute break with a bubble and a temporary Super Happy reaction, break completion returns to idle with a bubble and a temporary Happy reaction (saved mood and weekly auto-mood are untouched); state is in-memory only with no notifications, permissions, network, or dependencies
- `Pomodoro.swift` pure-logic state machine and `PomodoroTests` covering initial state, countdown, pause/resume, focus→rest→idle transitions, large elapsed deltas, skip, restart/stop, and formatting
- Opt-in **sitting / stretch reminder** (Issue #4): right-click `久坐提醒` submenu with an `开启久坐提醒` toggle, 30/45/60 (default)/90-minute `提醒间隔` presets, countdown in the top-level menu title, `暂缓 10 分钟` snooze, `重新计时` reset, and `立即提醒一次（测试）`; when due the cat bubbles `坐久啦，起来活动一下吧～` and hops once, then starts the next full interval (at most one reminder per interval even after a long sleep); clicking/petting or dragging the cat resets the timer; preferences persisted in `deskpet.reminder.enabled` (default `false`) and `deskpet.reminder.interval` (seconds, default 3600, clamped to 5–240 minutes, invalid values fall back to 60); no notifications, permissions, network, or dependencies
- `SittingReminder.swift` pure-logic state machine and `SittingReminderTests` covering default-off behavior, countdown, single fire on large elapsed deltas, interval presets/clamping, snooze, reset, disabled/non-positive advances, plus `WindowPrefs` persistence tests

## [0.2.0] - 2026-12-21

### Added

- English `README.md` as the default landing page, with `README.zh-CN.md` kept for Chinese readers
- Real application screenshot (`docs/assets/screenshot.png`) and weekly-mood demo GIF (`docs/assets/demo.gif`)
- `CONTRIBUTING.md`, `ROADMAP.md`, and this `CHANGELOG.md`
- Issue templates: bug report and feature request
- GitHub Actions CI: build check on pull requests and pushes to `main`
- GitHub Actions release workflow: pushing a `v*` tag packages `DeskPet.zip` and `DeskPet.dmg` and creates a GitHub Release with generated notes
- Opt-in **screen-edge resting**: right-click menu toggle `贴靠屏幕边缘（上 / 下 / 左 / 右）`, snap on release within 36 pt of any of the four visible edges (top / bottom / left / right); one seated pose rotated by edge (bottom 0°, top 180°, left/right ±90°), drag-away release, edge anchoring on resize, persisted edge preference, multi-display visible-frame handling, upright speech bubbles
- `docs/assets/edge-sit.png` showing all four edge poses
- Opt-in **screen-edge crawling (climbing)**: right-click menu toggle `沿屏幕边缘蠕动`, inchworm-style stretch/contract animation **clockwise around all four visible edges** (v0.2.0 originally moved bottom → right → top → left; corrected to true clockwise bottom → left → top → right in v0.8.0), smooth 90° pause-and-turn at each corner, slow pulsed movement with adjustable speed presets (`慢 0.6×` / `标准 1×` / `快 1.5×` / `飞快 2×`), enabling while away from an edge snaps to the nearest visible edge and shows a `出发～` bubble, drag cancels immediately, click reactions preserved, multi-display visible-frame handling, persisted `deskpet.window.edgeClimbing` and `deskpet.window.crawlSpeedMultiplier` preferences
- `docs/assets/edge-crawl.gif` showing bottom-edge and left-edge crawling
- XCTest target `DeskPetTests` covering mood thresholds, weekly schedule, edge-snap geometry, clockwise perimeter crawl/corner turns/clamping and nearest-edge snapping, crawl speed presets/clamping, and `WindowPrefs` persistence; Build workflow now runs `xcodebuild test`

### Fixed

- Screen-edge snapping no longer requires releasing exactly at the visible-area boundary: dragging the cat past the bottom/top edge (for example over the Dock or menu bar) now snaps to that edge instead of silently failing

### Changed

- PR template translated to English
- `README.md`, `README.zh-CN.md`, `ROADMAP.md`, and `CONTRIBUTING.md` updated for screen-edge sitting, edge crawling, and the new test suite

## [0.1.0] - 2026-12-18

Initial public release.

### Added

- Native macOS desktop pet written in Swift + AppKit, drawn with `NSBezierPath`
- Transparent borderless floating window, always on top, visible on all desktop spaces, no Dock icon
- Drag to move anywhere; position persisted across launches; reset to bottom-right from the menu
- Five sizes: Ultra Small 50%, Small 70%, Standard 100%, Large 140%, Ultra Large 180%
- Five moods (Super Happy, Happy, Calm, Sad, Very Sad) with distinct facial expressions, motion, and speech bubbles
- Manual mood mode: click for +6 mood (0.35s cooldown), decay by 1 every 2 minutes without interaction
- Weekly automatic mood (default on): Monday Very Sad, Tuesday Sad, Wednesday Calm, Thursday Happy, Friday Super Happy, Saturday Super Happy, Sunday Happy
- Universal binary (`arm64` + `x86_64`) for macOS 13+, packaged as `DeskPet.dmg` and `DeskPet.zip`, ad-hoc signed
- Privacy-first: no network, no file access, no permissions, no dependencies, no tracking
- Project landing page published on GitHub Pages: https://allenwei777.github.io/DeskPet/

[Unreleased]: https://github.com/allenwei777/DeskPet/compare/v0.8.0...HEAD
[0.8.0]: https://github.com/allenwei777/DeskPet/compare/v0.7.0...v0.8.0
[0.7.0]: https://github.com/allenwei777/DeskPet/compare/v0.6.0...v0.7.0
[0.6.0]: https://github.com/allenwei777/DeskPet/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/allenwei777/DeskPet/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/allenwei777/DeskPet/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/allenwei777/DeskPet/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/allenwei777/DeskPet/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/allenwei777/DeskPet/releases/tag/v0.1.0
