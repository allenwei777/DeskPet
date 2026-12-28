# Contributing to DeskPet

Thanks for considering a contribution! DeskPet is a small, macOS-only native desktop pet. It is built with **Swift + AppKit**, has **no third-party dependencies**, and intentionally stays **offline and permission-light**. Contributions that respect those boundaries are very welcome.

## Good first issues

If you want a small, self-contained contribution, look for issues labeled **`good first issue`**. Typical candidates:

- Adding an original sample pet image or animated GIF pack (with its generator script or documentation)
- Adding a unit test for geometry, preferences, localization, or animation math
- Improving website accessibility, Chinese/English copy, or README clarity
- Polishing a macOS System Settings page layout or keyboard/VoiceOver behavior
- Adding a window-resize or localized-string edge-case check

Please open an issue (or comment on an existing one) before starting a larger feature so we can agree on behavior and privacy boundaries first.

## Ground rules

- **macOS only, native at heart**: Swift + AppKit. Do not add Electron, WebKit wrappers, npm/runtime dependencies, or cross-platform frameworks.
- **Privacy by default**: no network code, no analytics, no automatic folder scanning, no global keyboard/mouse input monitoring. If a feature needs a macOS permission, it must be **opt-in, default off**, and explain why in the UI and README.
- **Small and readable**: keep the codebase approachable. Prefer pure, testable helpers (e.g. `PetPresence`, `CustomPetAnimationLoader`, `MotionPolicy`) over logic buried in views.
- **No third-party character art**: sample packs must be original or clearly licensed for redistribution. Add an MIT-compatible attribution in the pack README.
- **No company information or private data** in code, docs, URLs, commit trailers, or screenshots.
- **Tests for logic changes**: add or update XCTest cases in `DeskPetTests/DeskPetTests.swift`. UI changes should include a real render/screenshot or a short description of manual verification.

## Development setup

Requirements for a full build with tests: macOS 13+, Xcode 15+, and Swift 5.9+. For a quick local build without full Xcode, Command Line Tools + `./build.sh` uses the `swiftc` fallback.

```bash
git clone git@github.com:allenwei777/DeskPet.git
cd DeskPet
./build.sh              # builds build/DeskPet.app
open build/DeskPet.app  # launch locally
```

Run unit tests (requires full Xcode):

```bash
xcodebuild test \
  -project DeskPet.xcodeproj \
  -scheme DeskPet \
  -destination 'platform=macOS'
```

Build the same universal distribution artifacts locally:

```bash
./package.sh            # dist/DeskPet.zip + dist/DeskPet.dmg (arm64 + x86_64, ad-hoc signed)
```

Regenerate sample/website artwork when its generator changes:

```bash
swift scripts/generate-mochi-sample.swift          # docs/sample-packs/mochi + docs/assets/sample-pack.png
swift scripts/generate-dmg-background.swift        # packaging/dmg-background.png
```

> If `swift` alone hits an SDK mismatch, use `swiftc -sdk /Library/Developer/CommandLineTools/SDKs/MacOSX15.5.sdk -target arm64-apple-macos13.0 <script>` as used by the build scripts.

## Making a change

1. Fork the repo and create a branch from `main` (`feat/...`, `fix/...`, or `docs/...`).
2. Keep commits focused and use clear messages:
   - `feat: ...`
   - `fix: ...`
   - `test: ...`
   - `docs: ...`
   - `docs(site): ...`
3. Update both `README.md` and `README.zh-CN.md` when user-facing behavior, copy, or privacy boundaries change; update `CHANGELOG.md` under `[Unreleased]`.
4. If you touch the website (`docs/index.html`), preview it locally:
   ```bash
   cd docs && python3 -m http.server 8000
   # open http://localhost:8000
   ```
   Use relative assets in `docs/assets/` and keep it a single self-contained HTML file.
5. Open a pull request using the PR template, fill in verification, and attach real screenshots/GIFs for visual changes.

## Release checklist (maintainers)

1. Confirm CI **Build** is green on `main`/PR; merge the release PR and update project version (`project.yml`, `DeskPet/Info.plist`).
2. Tag and push: `git tag -a vX.Y.Z -m "DeskPet vX.Y.Z" && git push origin vX.Y.Z`.
3. The `Release` workflow runs `./package.sh` on a macOS runner and publishes `DeskPet.dmg` + `DeskPet.zip`; if Actions runners are queued, `./package.sh` locally and `gh release create vX.Y.Z dist/DeskPet.zip dist/DeskPet.dmg --title "DeskPet vX.Y.Z" --generate-notes` produces the same artifacts.
4. Update the Homebrew Cask with the new release checksum:
   ```bash
   ./scripts/update-homebrew-cask.sh vX.Y.Z
   ```
   The maintained cask lives at `packaging/homebrew/deskpet.rb`; publish it to your `homebrew-tap` (or install locally with `brew install --cask --no-quarantine ./packaging/homebrew/deskpet.rb`).
5. Update website, READMEs, and `CHANGELOG.md`, and verify `https://allenwei777.github.io/DeskPet/` loads the new assets.

## Homebrew Cask

DeskPet is not in the official Homebrew Cask repository yet; `packaging/homebrew/deskpet.rb` is a ready-to-publish Cask pointing at the latest tagged GitHub Release (`v0.8.0` as of this writing). Keep it in sync with `scripts/update-homebrew-cask.sh` after each release. Because the app is ad-hoc signed and not notarized, Gatekeeper's first-launch approval still applies — use `--no-quarantine` only if you understand the tradeoff.

## Questions & security

- General usage questions: open a `question` issue or start a discussion.
- Security/privacy concerns: use [GitHub private vulnerability reporting](https://github.com/allenwei777/DeskPet/security/advisories/new) instead of a public issue.

By contributing, you agree that your contributions are licensed under the repository's [MIT License](LICENSE).
