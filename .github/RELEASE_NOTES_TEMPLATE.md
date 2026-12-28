# DeskPet vX.Y.Z

One-sentence highlight for users.

## Highlights

- ...

## Fixed

- ...

## Changed

- ...

## Privacy & permissions boundary

- No network access, analytics, or automatic file scanning.
- No global keyboard/mouse monitoring; permissions remain default-off and opt-in.
- Custom images/animated GIF/APNG are stored only under `~/Library/Application Support/DeskPet/custom-images/`.

## Verification

- [ ] `./build.sh` (local fallback or full Xcode)
- [ ] `xcodebuild test` / CI Build green
- [ ] `./package.sh` universal (`arm64 x86_64`), DMG contains DeskPet.app + Applications shortcut
- [ ] Release assets attached: `DeskPet.dmg`, `DeskPet.zip`
- [ ] Homebrew Cask updated with `./scripts/update-homebrew-cask.sh vX.Y.Z` (if publishing a tap)
- [ ] Website / README / CHANGELOG updated
