# Roadmap

DeskPet aims to stay small, native, and invisible to your privacy. This page lists what's next. Priorities may change based on feedback — please comment on the linked issues or open new ones.

## Released

### v0.3.0 — Small productivity helpers (2026-12-21)

- **Pomodoro timer**: right-click `番茄钟` submenu to start a 25-minute focus session, remaining time in the menu title, automatic 5-minute break, pause/resume, skip phase, restart, stop; bubbles and a temporary happy reaction at phase transitions without changing saved mood; in-memory timer with pure-logic state machine and tests
- **Sitting reminder**: opt-in right-click `久坐提醒` submenu with an enable toggle, 30/45/60 (default)/90-minute interval presets, countdown in the menu title, `暂缓 10 分钟` snooze, `重新计时` reset, and `立即提醒一次（测试）`; when due, one bubble plus a brief hop, with at most one reminder per interval even after a long sleep; clicking/petting/dragging resets the timer; preferences persisted; pure-logic state machine and tests
- Both helpers are kept **off by default**, using only an in-app timer and speech bubbles — no system notifications, no extra permissions
- XCTest suite expanded to 41 tests covering the new helpers

### v0.2.0 — More alive on the desktop (2026-12-21)

- **Screen-edge sitting**: opt-in snap within 36 pt of any of the four visible edges, one seated pose rotated to face inward, drag-away release, multi-display visible frames, preference persistence
- **Edge crawling (climbing)**: opt-in inchworm-style crawl clockwise around all four screen edges (bottom → right → top → left → loop), smooth 90° pause-and-turn at each corner, slow pulsed movement with adjustable speed presets (慢 0.6× / 标准 1× / 快 1.5× / 飞快 2×), enabling from off-edge snaps to the nearest visible edge with a speech bubble, drag cancels immediately, separate persisted preferences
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

### v0.4.0 — Quality and tests

- Unit tests for core logic — done, awaiting v0.4.0 release: `Mood.from`, weekly schedule, manual-interaction +6 / 0.35s cooldown / cap, 2-minute decay cadence with interaction reset and zero clamp, auto-mode pause and day rollover, edge-snap geometry, clockwise perimeter crawl/corner turns/clamping and nearest-edge snapping, Pomodoro countdown/phase transitions/pause/skip/formatting, sitting-reminder countdown/single-fire/snooze/interval clamping, and `WindowPrefs` / `MoodStore` persistence are covered by 48 tests in `DeskPetTests` and run in CI (`MoodStore` uses an injected clock and `UserDefaults`)
- Run tests in CI on pull requests — done (Build workflow runs `xcodebuild test`)
- More localized UI strings if needed

### Ongoing

- Bilingual documentation (English / 简体中文) kept in sync
- Clear issue triage and labels like `good first issue`
- Real demo GIFs and screenshots updated when features land

## Non-goals

- No auto-update framework, telemetry, analytics, or network calls
- No third-party dependencies
- No menu-bar item, login items, or System Extension for now
- No artificial commits or inflated history — quality over quantity

## How to help

- Pick an issue labeled `good first issue` or `help wanted`
- Propose a feature by opening an issue using the feature request template
- Improve docs, screenshots, or accessibility and submit a PR
