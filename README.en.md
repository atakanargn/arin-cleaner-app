<div align="center">

<img src="assets/arin-logo.png" width="112" alt="Arın logo" />

# Arın

**A lightweight, open-source disk cleaner for macOS.**
It shows what takes up space and cleans once you confirm.

[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-0c5f58?style=flat-square&logo=apple)](https://github.com/atakanargn/arin-cleaner-app/releases/latest)
[![Release](https://img.shields.io/github/v/release/atakanargn/arin-cleaner-app?style=flat-square&color=2edb8f)](https://github.com/atakanargn/arin-cleaner-app/releases/latest)
[![MIT](https://img.shields.io/badge/license-MIT-fac757?style=flat-square)](LICENSE)

[Türkçe](README.md) · **English**

### [Download](https://github.com/atakanargn/arin-cleaner-app/releases/latest) · [Website](https://atakanargn.github.io/arin-cleaner-app/en.html) · [Changelog](CHANGELOG.md)

<img src="docs/img/01-overview-en.png" width="860" alt="Arın overview" />

</div>

## Why Arın?

- **Small.** The universal app is about 3 MB with no third-party dependencies. Pure Swift and SwiftUI.
- **Careful.** Nothing is deleted in one click. Files go to a basket first, then to the Trash.
- **One permission.** It only needs Full Disk Access. Without it, protected folders are skipped without asking.
- **Private.** No network connection, account or analytics.

## What does it clean?

| Section | Contents |
| --- | --- |
| **Caches** | Brave, Chrome, Edge, Arc, Vivaldi (all profiles) · VS Code, Cursor, Antigravity · Xcode, SwiftPM · npm, pnpm, Yarn, Bun, pip, uv, Go, Cargo, CocoaPods, Gradle, Homebrew, Playwright · Docker · Spotify |
| **Orphans** | Data, service files and Homebrew records left by deleted apps |
| **Projects** | `node_modules`, `.build`, `target`, `Pods`, `.venv`, `.next` and the like, with how long they have been idle |
| **Developer** | Space used by Xcode, Android, Flutter, Go, Homebrew and other tools |
| **Large files** | Files over 100 MB at their true size on disk |
| **System** | Old macOS update files, iOS simulators, system logs, local snapshots |

Cookies, passwords, bookmarks, history, extensions and IDE settings never appear in the cache list.

## Screens

| Clean | Apps |
| :---: | :---: |
| ![Clean](docs/img/02-clean-en.png) | ![Apps](docs/img/03-apps-en.png) |
| **Map** | **Light theme** |
| ![Map](docs/img/04-map-treemap-en.png) | ![Light theme](docs/img/08-overview-light-en.png) |

<sub>Screenshots use sample data.</sub>

## Install

### Homebrew

```bash
brew install --cask atakanargn/tap/arin-cleaner && xattr -dr com.apple.quarantine /Applications/Arin.app
```

The first part installs Arın. The second lifts the macOS first-launch block, which applies because the app is not notarized by Apple. Run only the first part if you would rather decide for yourself.

Then open Arın, grant **Full Disk Access**, and relaunch it.

To update, use `upgrade` instead of `install`. To remove it, run `brew uninstall --cask arin-cleaner`.

### DMG

1. Download the `.dmg` from the [latest release](https://github.com/atakanargn/arin-cleaner-app/releases/latest) and drag **Arın** to Applications.
2. The app is not notarized by Apple, so macOS blocks it on first launch. Run this once in Terminal:
   ```bash
   xattr -dr com.apple.quarantine /Applications/Arin.app
   ```
3. Open Arın, grant **Full Disk Access**, and relaunch it.

### Why would macOS ask for permission again?

macOS ties permissions to an app's signature. The ready-made release is signed ad hoc: you grant access once per version, and once more after updating. When you build from source, `build_app.sh` signs with an Apple Development certificate from your Keychain if it finds one, and the permission survives rebuilds. Without a certificate, each build needs the permission again.

## Build from source

Requires Swift 5.10 or later.

```bash
git clone https://github.com/atakanargn/arin-cleaner-app.git
cd arin-cleaner-app
./build_app.sh --install        # build, sign, copy to /Applications
swift test                      # tests
./scripts/package_release.sh --universal   # DMG, ZIP and SHA-256
```

## Safety

- **Trash by default.** Files that need administrator rights are moved to the Trash too. Irreversible actions, such as Docker, simulator and log cleanup, are marked and need a separate confirmation.
- **Git aware.** Tracked folders, `.git` and repository roots cannot be deleted. If Git does not answer, the folder counts as tracked.
- **Locked paths.** System folders, `~/.ssh`, the Keychain, browser session files and IDE settings cannot be deleted. Symbolic links are resolved before checking.
- **Running apps** are skipped by default.
- **Honest sizes.** Hard links count once and other disks are not crossed. A measurement that stopped early is shown with `≥`.
- Put a file named `dont_delete` in a folder and Arın will not delete that folder.

Moving files to the Trash does not free space. You get it back after **Empty Trash**.

## Shortcuts

| Shortcut | Action |
| --- | --- |
| `⌘R` | Rescan |
| `⇧⌘K` | Add all safe caches to the basket |
| `⇧⌘L` | Turkish / English |

Prefer the terminal? `./clean_all.sh --dry-run` reports the same kind of caches without deleting anything.

## License

[MIT](LICENSE) © Atakan Argın
