# Contributing to DeskPet

Thanks for your interest! DeskPet is a small, focused project. Contributions of all sizes are welcome — bug reports, docs fixes, and well-scoped features.

## Project principles

Every change should keep these promises:

- **Native only**: Swift + AppKit, drawn with `NSBezierPath`. No third-party dependencies, no image or XIB bundles.
- **No network**: the app must not contain networking code.
- **No file access**: the app must not read user files (only its own `UserDefaults`).
- **No permissions**: no camera, microphone, accessibility, notifications, etc.
- **Small and transparent**: keep the app bundle small; keep the source easy to read.
- **No personal or company information** in code, comments, commit messages, or assets.

If a feature needs any of the above, it will probably be declined. Please open an issue to discuss first.

## Development setup

- macOS 13 or later
- Xcode, or the Command Line Tools
- Optional: [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) if you change `project.yml`

```bash
xcodegen generate       # only needed after editing project.yml
./build.sh              # produces build/DeskPet.app
open build/DeskPet.app  # run
./package.sh            # produces dist/DeskPet.zip and dist/DeskPet.dmg
xcodebuild test -project DeskPet.xcodeproj -scheme DeskPet -destination 'platform=macOS'  # requires full Xcode
```

`DeskPet.xcodeproj` is generated from `project.yml`. If you add or remove source files, update `project.yml` and regenerate the project. Read more about the code in the [README](README.md).

## Sending a pull request

1. Find an existing [issue](https://github.com/allenwei777/DeskPet/issues) or open one describing what you plan to do. For anything larger than a small fix, wait for a quick thumbs-up first.
2. Create a topic branch, e.g. `feat/edge-sit` or `fix/mood-decay`.
3. Keep changes focused — one concern per PR. Avoid unrelated refactoring.
4. Commit using [Conventional Commits](https://www.conventionalcommits.org/): `feat:`, `fix:`, `docs:`, `chore:`, `ci:`, `refactor:`.
5. Verify locally:
   - `./build.sh` succeeds and `build/DeskPet.app` launches.
   - Smoke test the behavior you changed (drag, click, right-click menu, size, mood switching).
   - Check that saved preferences still work after the app quits and relaunches.
   - Run `xcodebuild test -project DeskPet.xcodeproj -scheme DeskPet -destination 'platform=macOS'` (requires full Xcode) and add tests for new pure logic in `DeskPetTests/`.
   - Time- and preference-dependent logic should be testable: `MoodStore` accepts an injected clock and `UserDefaults`, so tests use a fake clock and an isolated suite instead of real sleeps or the shared preferences.
   - If you changed visuals, attach a before/after screenshot to the PR.
6. Open the PR and fill in the template. The `Build` check (including unit tests) must pass before merging.

All PRs are reviewed by the maintainer. Describe clearly how you verified your change, especially UI behavior that unit tests cannot cover. If you add or move source files, update `project.yml` and regenerate `DeskPet.xcodeproj`; commit both.

## Reporting bugs

Use the [bug report template](https://github.com/allenwei777/DeskPet/issues/new?template=bug_report.yml). Include your macOS version, chip type (Apple Silicon / Intel), DeskPet version, and steps to reproduce.

## Releasing (maintainers)

1. Update `CFBundleShortVersionString` and `CFBundleVersion` in `project.yml` (and `DeskPet.xcodeproj` if you build from it).
2. Move the `[Unreleased]` entries in [CHANGELOG.md](CHANGELOG.md) into a new version section.
3. Commit, then push a tag:

   ```bash
   git tag v0.2.0
   git push origin v0.2.0
   ```

Pushing a `v*` tag triggers the [Release workflow](.github/workflows/release.yml), which builds a universal app, packages `DeskPet.zip` and `DeskPet.dmg`, and creates a GitHub Release with auto-generated notes. Please do a quick smoke test of the downloaded artifacts afterwards.

## License

By contributing, you agree that your contributions are licensed under the [MIT License](LICENSE).
