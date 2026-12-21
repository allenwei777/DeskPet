# Roadmap

DeskPet aims to stay small, native, and invisible to your privacy. This page lists what's next. Priorities may change based on feedback — please comment on the linked issues or open new ones.

## Released

### v0.1.0 — A cat on your desktop

- Transparent, always-on-top window across all desktop spaces, no Dock icon
- Drag anywhere with position remembered; reset position from the menu
- Five sizes (50%–180%)
- Five moods with distinct faces, motion, and speech bubbles
- Weekly automatic mood — Monday's Very Sad through Friday's Super Happy
- Universal binary, ad-hoc signed, under 200 KB, zero dependencies, no network, no permissions
- GitHub Pages landing page

## Planned

### v0.2.0 — More alive on the desktop (in progress, unreleased)

- **Screen-edge sitting** — implemented and awaiting release: opt-in snap within 36 pt of any of the four visible edges, one seated pose rotated to face inward, drag-away release, multi-display visible frames, preference persistence
- **Edge crawling (climbing)** — implemented in inchworm style: opt-in menu toggle, stretch-and-contract crawl clockwise around all four screen edges (bottom → right → top → left → loop), smooth 90° pause-and-turn at each corner, slow pulsed movement with adjustable speed presets (慢 0.6× / 标准 1× / 快 1.5× / 飞快 2×), enabling from off-edge snaps to the nearest visible edge with a speech bubble, drag cancels immediately, separate persisted preferences
- **Opt-in only**: disabled by default; enable from the right-click menu
- Mind multi-display setups, the notch, and full-screen apps (visible-frame clamping is in place; notch/full-screen edge cases are still open for feedback)

### v0.3.0 — Small productivity helpers

- **Pomodoro timer**: start a focus session from the right-click menu; the cat shows progress and bubbles when a session ends
- **Sitting reminder**: a gentle periodic nudge to stand up and move
- Kept **off by default**, using only an in-app timer and speech bubbles — no system notifications, no extra permissions

### v0.4.0 — Quality and tests

- Unit tests for core logic — **started**: `Mood.from`, weekly schedule, edge-snap geometry, clockwise perimeter crawl/corner turns/clamping and nearest-edge snapping, and `WindowPrefs` persistence are covered in `DeskPetTests` and run in CI; manual-interaction cooldown and decay-clock tests still need a testable clock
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
