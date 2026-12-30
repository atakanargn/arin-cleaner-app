<div align="center">

<img src="assets/arin-logo.png" width="128" height="128" alt="Arın Logo" />

# arin-disk-studio

[Türkçe](README.md) · **English**

**An ultra-lightweight, zero-dependency native macOS disk visualizer, app component inspector, and zero-damage cache cleanup studio.**

[![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-000000?style=flat-square&logo=apple)](https://github.com/atakanargn/arin-disk-studio/releases/latest)
[![Swift](https://img.shields.io/badge/Swift-5.10%2B-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org/)
[![Engine](https://img.shields.io/badge/Engine-POSIX%20lstat%20%2F%20APFS-18D4E8?style=flat-square)](#safety--measurement-architecture)
[![Release](https://img.shields.io/badge/release-v1.0.0-22C55E?style=flat-square)](https://github.com/atakanargn/arin-disk-studio/releases/tag/v1.0.0)
[![License](https://img.shields.io/badge/license-MIT-green?style=flat-square)](LICENSE)

**Arın** transparently visualizes what consumes space on your macOS SSD and gives you full manual control over cleanup without harming installed applications, settings, browser profiles, Git repositories, or databases. Compiled in pure **SwiftUI + AppKit + POSIX** (~`1.3 MB` native binary), it brings together an interactive **Treemap & Sunburst** disk map, per-app component explorer, developer build scanner, orphan detector, and single-prompt Touch ID / admin system cleaners.

[Download v1.0.0 macOS Universal (.dmg)](https://github.com/atakanargn/arin-disk-studio/releases/tag/v1.0.0) · [Changelog](CHANGELOG.md)

<br />

<img src="screenshots/01-overview.png" width="840" alt="Arın Overview Studio on macOS" />

</div>

---

## Screenshots

| Safe Cache Center | Apps & Component Inspector |
| :---: | :---: |
| ![Safe Cache Center](screenshots/02-safe-cache.png) | ![Apps and Component Inspector](screenshots/03-apps-components.png) |
| **Interactive Disk Map (`Treemap`)** | **2-Ring Disk Map (`Sunburst`)** |
| ![Disk Map Treemap](screenshots/04-disk-map-treemap.png) | ![Disk Map Sunburst](screenshots/05-disk-map-sunburst.png) |
| **Developer Toolchains, Docker & Projects** | **Orphans, Large Files & System Cleaners** |
| ![Developer and Projects](screenshots/06-developer-projects.png) | ![Orphans and System Cleanup](screenshots/07-orphans-system.png) |

---

## Features

### Disk Overview Studio & Live Menu Bar
- **APFS Capacity Ring** — Displays used, raw free, and APFS *Purgeable* storage at a glance.
- **Category Breakdown & Quick Wins** — Instant summary cards for pure safe caches, uninstalled app orphans, project build folders, and developer SDKs.
- **Menu Bar Extra** — Live free SSD readout right in your macOS menu bar with one-click rescan and studio launch.
- **Live Bilingual UI (`TR` / `EN`)** — Turkish primary, English one click away (`Cmd + Shift + L`) without restarting.

### Zero-Damage Safe Cache Center
Targets strictly regenerable cache files while preserving app preferences, logins, bookmarks, extensions, and databases:
- **IDEs & Editors** — Antigravity IDE (`CachedData`, `Cache`, `logs`, `GPUCache`), VS Code, and Cursor caches (`User/` config and extensions strictly preserved).
- **Browsers** — Brave and Google Chrome system caches, `component_crx_cache`, `Service Worker/CacheStorage`, and GPU/Dawn caches (cookies, passwords, bookmarks, and history untouched).
- **Xcode & Swift** — `DerivedData`, `Interface Builder Support`, `CoreSimulator/Caches`, `SwiftPM`, and optional rebuildable `iOS DeviceSupport`.
- **Developer Toolchains** — `go-build`, `gopls`, `~/go/pkg/mod`, `uv`, `pip`, `npm`, `bun`, `node-gyp`, Homebrew download cache, `.dartServer`, `.pub-cache`, Arduino, Gradle, TypeScript.
- **Running-App Protection** — Detects live running apps via `NSWorkspace` and warns/skips active caches automatically.

### Apps & Component Inspector
- Lists every app in `/Applications` and `~/Applications` sorted by **Total Footprint**, not just `.app` bundle size.
- Maps each app to its `.app` bundle, `Application Support`, `Caches`, `Containers`, `Group Containers`, `Preferences`, `Logs`, `LaunchAgents/Daemons`, and SDK directories.
- One-click **"Stage Caches Only"** lets you trim gigabytes of app caches without touching user data.

### Interactive Disk Map (`Treemap` & `Sunburst`)
- **120 FPS Single-Pass `Canvas`** — Toggle seamlessly between a squarified **Treemap** and a 2-ring **Sunburst** chart.
- **Drill-Down & Breadcrumbs** — Click any tile or arc to dive deeper into `~`, `~/Library`, `/Applications`, `/Library`, `/opt/homebrew`, `/usr/local`, or any custom folder.
- **Direct Inspection** — Live hover HUD plus `Reveal in Finder`, `Open in Terminal`, and `Stage to Basket`.

### Developer & Project Build Scanner
- **SDKs & Package Managers** — Side-by-side breakdown of Xcode, Go, Flutter, Android SDK/NDK, ESP-IDF, Arduino, Apple Silicon `/opt/homebrew`, and legacy `/usr/local`.
- **Live Docker / OrbStack Inspector** — Reads live `docker system df` and lets you stage build cache or unused images without touching containers or volumes.
- **Project Build Artifacts** — Scans configurable project roots (`~/Documents/Github`, `~/Desktop`, or custom folders) for `node_modules`, `build`, `.build`, `.dart_tool`, `target`, `Pods`, `.next`, `.venv`, and `__pycache__` with **Git-tracked protection** and idle-age badges.

### Orphans, Large Files & Official System Cleaners
- **Uninstalled App Orphan Detector** — Catches leftover data from removed apps including sparse `Docker.raw` VM disks, orphaned `LaunchDaemons`, and stale Homebrew Casks.
- **Large File Finder (`100 MB+` / `1 GB+`)** — Displays both **true physical allocated size** and **logical sparse size** side by side.
- **Official Apple System Cleaners (Single Touch ID / Admin Prompt)** — SIP-compliant system cleanup right inside the app:
  - **Stale macOS Update Payload**: Removes unlocked `/System/Volumes/Data/macOS Install Data/UpdateBundle` without touching SIP `Locked Files`.
  - **iOS Simulator Runtime & dyld Cache**: Runs Apple's official `xcrun simctl runtime delete all` and `dyld_shared_cache remove --all`.
  - **Unified System Logs (`diagnostics`)**: Safely resets logs with `/usr/bin/log erase --all` without breaking `logd`.
  - **APFS Local Snapshots**: Thins local Time Machine snapshots cleanly via `tmutil thinlocalsnapshots`.

---

## Safety & Measurement Architecture

- **APFS Mount-Boundary (`st_dev`) Guard** — Never crosses mount boundaries into mounted iOS Simulator volumes or OrbStack/iCloud FUSE mounts; eliminates double-counting and scan hangs.
- **Physical Block & Hardlink Accuracy** — Uses `st_blocks * 512` and hardlink inode deduplication for accurate SSD usage.
- **Non-Blocking TCC / Full Disk Access Handling** — Safely skips protected containers without triggering macOS permission dialog storms when FDA is not yet granted, with a one-click jump to System Settings.
- **Pre-Flight Clean Basket & Trash Default** — Nothing is deleted on a single click. User files default to undoable **Move to Trash** (`FileManager.trashItem`); permanent deletion requires explicit confirmation. Root-owned and system actions batch into a single native macOS Touch ID / password prompt.
- **Immutable `SafetyGuard` Denylist** — Hard-blocks `/System`, `/usr/bin`, `~/.ssh`, `~/.gnupg`, `Keychains`, `CloudKit`, `.git`, `dont_delete`, browser `Cookies`/`Login Data`/`Bookmarks`, and IDE `User/` settings.

---

## Installation & Usage

### 1. Pre-Built macOS Universal Package (Apple Silicon + Intel)
1. Download **`Arin-1.0.0-macos-universal.dmg`** from [Releases](https://github.com/atakanargn/arin-disk-studio/releases/tag/v1.0.0).
2. Open the DMG and drag **`Arin.app`** into **`Applications`**.
3. Because the open-source release is ad-hoc signed, if macOS Gatekeeper warns on first launch, run once:
   ```bash
   xattr -cr /Applications/Arin.app
   ```
4. Launch **Arın**. Optionally grant **Full Disk Access** from the top bar status pill to measure protected app Containers (WhatsApp, Safari, Mail).

### 2. Build from Source
Requirements: macOS 13.0+, Swift 5.10+.

```bash
git clone https://github.com/atakanargn/arin-disk-studio.git
cd arin-disk-studio

./build_app.sh
open Arin.app
```

To build Universal `.dmg`, `.zip`, and `SHA256SUMS.txt` release artifacts:

```bash
./scripts/package_release.sh --universal
```

### 3. Companion Safe-Cache CLI (`clean_all.sh`)

```bash
./clean_all.sh --dry-run      # Preview only (zero deletions)
./clean_all.sh                # Interactive safe pure-cache cleanup
./clean_all.sh --deep-cache   # Include rebuildable iOS DeviceSupport & ~/go/pkg/mod
./clean_all.sh --flush-dns    # Optional macOS DNS cache flush
```

### Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `Cmd + R` | Rescan system |
| `Cmd + Shift + K` | Stage all pure safe caches into Clean Basket |
| `Cmd + Shift + L` | Switch UI language (`TR` / `EN`) |

---

## Project Structure

```text
arin-disk-studio/
├── Package.swift
├── README.md                          # Turkish primary documentation
├── README.en.md                       # English documentation
├── CHANGELOG.md                       # Bilingual release notes
├── LICENSE                            # MIT License
├── build_app.sh                       # WMO stripped macOS release builder & signer
├── clean_all.sh                       # Companion zero-damage safe-cache CLI script
├── .github/workflows/build.yml        # macOS CI build & artifact packaging workflow
├── assets/
│   └── arin-logo.png                  # Custom vector Arın emblem
├── screenshots/                       # Native macOS app screenshots (7 screens)
├── scripts/
│   ├── generate_icon.swift            # macOS .icns and logo PNG generator
│   └── package_release.sh             # Universal DMG, ZIP & SHA256SUMS packager
└── Sources/Arin/
    ├── ArinApp.swift                  # Window, commands, and MenuBarExtra entry point
    ├── Localization/                  # Live TR / EN language manager
    ├── Models/                        # APFS, Cache, App, DiskNode, Basket models
    ├── Engine/                        # POSIX DiskScanner, CacheCatalog, AppInventory, Dev/Orphan, SafetyGuard, CleanupExecutor
    └── Views/                         # SwiftUI studio views, Canvas Treemap/Sunburst & Clean Basket
```

---

## License

MIT License — see [LICENSE](LICENSE) for details.
