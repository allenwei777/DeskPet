## Summary

<!-- What changed, and why? Link related issues with "Closes #". -->

## How it was verified

- [ ] `./build.sh` succeeds locally (or CI Build is green)
- [ ] Unit tests added/updated when logic changed (`./DeskPetTests/DeskPetTests.swift`)
- [ ] Interaction/rendering checked on macOS (describe any manual checks)
- [ ] `./package.sh` succeeds when packaging or release files changed
- [ ] Docs/CHANGELOG/website updated when behavior or user-facing copy changed

## Screenshots or GIFs

<!-- If UI or visual behavior changed, attach real DeskPet renders/screenshots (not mockups). -->

## Project guardrails

- [ ] macOS-only native Swift + AppKit; no third-party dependencies, no network code, no analytics
- [ ] No new automatic file access or global keyboard/mouse monitoring; any new permission is opt-in and default off
- [ ] No private/company information or third-party copyrighted character art
- [ ] Existing `main` remains backwards compatible for preferences and saved custom-image libraries (or migration is documented/tested)
