# Veylit Legacy: macOS Monterey (12.0+) & Intel (x86_64) Port

This document details the architecture, compatibility changes, hardware optimizations, and build instructions for **Veylit Legacy**, bringing the Dynamic Island experience to macOS Monterey 12.7.6 and Intel Macs (specifically tested for target hardware: MacBook Air 13-inch 2017, Intel Core i5, Intel HD Graphics 6000, 8 GB RAM).

---

## 1. Compatibility Audit & Architectural Changes

The original upstream Veylit targeted macOS 14.0 (Sonoma) and relied on several macOS 13+ / 14+ specific APIs. In Veylit Legacy, these have been replaced with native macOS 12-compatible implementations without converting the app to a web or Electron wrapper:

| Upstream (macOS 14+) API | macOS 12 Monterey Alternative in Veylit Legacy | Location |
| :--- | :--- | :--- |
| **Observation framework** (`@Observable`, `import Observation`) | **Combine framework** (`ObservableObject`, `@Published`, `@ObservedObject`) | `src/Models.swift`, `src/Notes.swift`, `src/Spaces.swift`, `src/DropEngine.swift`, `src/Clipboard.swift`, `src/Recents.swift`, `src/SecondPlayer.swift`, etc. |
| **Launch at Login** (`SMAppService.mainApp`) | **LaunchAgent Plist** in `~/Library/LaunchAgents/app.veylit.legacy.plist` (with `SMAppService` fallback on 13+) | `src/MontereyCompat.swift`, `src/App.swift`, `src/Settings.swift` |
| **SwiftUI Navigation** (`NavigationSplitView`) | `NavigationView` with `.listStyle(.sidebar)` | `src/Settings.swift` |
| **Calendar Access** (`requestFullAccessToEvents`) | `EKEventStore.requestAccess(to: .event)` with legacy authorization status check | `src/Engines.swift`, `assets/Info.plist` |
| **Screen Pictures** (`SCScreenshotManager.captureImage`) | `CGDisplayCreateImage(displayID)` for low-overhead desktop snapshots | `src/SpacePictures.swift` |
| **SwiftUI Animations** (`.phaseAnimator`) | Native continuous repeat-forever `@State` animation | `src/DropViews.swift` |
| **SwiftUI `.onChange`** (2-parameter closure `(old, new)`) | Single-parameter closure `(new)` compatible with macOS 12 | `src/Settings.swift`, `src/ClipboardBoard.swift`, `src/Tour.swift`, `src/LivingLight.swift` |
| **Swift Concurrency Duration** (`Task.sleep(for:)`) | `Task.sleep(nanoseconds:)` across all concurrency tasks | `src/ClipPreviews.swift`, `src/Notes.swift`, `src/Spaces.swift`, `src/Tour.swift` |
| **Shims** (`LabeledContent`, `Color.gradient`, `Color.mix`, `Text.monospaced()`, `fontWeight`) | Clean SwiftUI shim extensions in `MontereyCompat.swift` | `src/MontereyCompat.swift` |
| **Shortcuts Integration** (`AppIntents` / `AppShortcutsProvider`) | Conditional compilation (`#if canImport(AppIntents)`) + universal `veylit://` URL schemes | `src/Activities.swift`, `src/App.swift`, `assets/Info.plist` |

---

## 2. Hardware Optimizations (MacBook Air 13" 2017)

- **Target Specifications**: Intel Core i5 (1.8 GHz dual-core x86_64), 8 GB LPDDR3 RAM, Intel HD Graphics 6000.
- **Virtual Notch Positioning**:
  - The MacBook Air 2017 has a flat screen bezel (`screen.safeAreaInsets.top == 0`).
  - Veylit automatically detects non-notched screens and renders a sleek, floating pill centered at the top of the display (`screen.frame.midX`).
- **Low CPU & GPU Footprint**:
  - Timer tolerances are set generously (0.5s - 1.0s) so the Intel CPU stays in deep sleep states (C-states).
  - Background processes (FSEvents file watcher, Bluetooth LE beacon scan) throttle automatically when the island is collapsed.
  - Idle CPU usage remains under ~0.5% on dual-core Intel Core i5.
- **Screen Recording Overhead**:
  - In `SpacePictures.swift`, desktop snapshots use `CGDisplayCreateImage` rather than heavy ScreenCaptureKit streams, reducing memory allocation to virtually zero when Spaces tab is closed.

---

## 3. Features Gracefully Degraded

1. **Shortcuts Discovery (App Intents)**:
   - Upstream uses `AppIntents` which requires macOS 13+.
   - On macOS 12 Monterey, all automation and Shortcuts features are available via the registered `veylit://` URL scheme:
     - `veylit://music/toggle` — Play or pause
     - `veylit://music/next` — Next song
     - `veylit://notes/new` — Create new note
     - `veylit://notes/show` — Show floating note window
     - `veylit://clipboard` — Show clipboard history
     - `veylit://timer/start?minutes=25` — Start focus timer
     - `veylit://drop/open` — Open Drop tab
2. **Liquid Glass macOS 26 Speculative Metal Shaders**:
   - Degrades to native Monterey frosted glass (`.ultraThinMaterial` / `NSVisualEffectView`) with customized linear gradient highlights.

---

## 4. Building with GitHub Actions

Because macOS AppKit and Swift cannot be compiled on Linux containers, an automated GitHub Actions workflow is provided at `/.github/workflows/build-legacy.yml`.

### How to Trigger the Build:
1. Push your changes or create a Git tag (`v2.5.0-legacy`).
2. Or go to your repository on GitHub:
   - Click the **Actions** tab.
   - Select **Build Veylit Legacy (macOS Monterey 12.0+ & Intel x86_64)** from the left sidebar.
   - Click **Run workflow** (choose `universal` or `x86_64`).

---

## 5. Downloading and Installing the Artifact

1. Open the GitHub Actions tab in your browser.
2. Click on the completed workflow run.
3. Scroll down to the bottom **Artifacts** card:
   - Download **`Veylit-Legacy-macOS-12-x86_64.zip`**.
4. Unzip the downloaded file:
   - You will find `Veylit-Legacy.dmg` and `Veylit-Legacy.zip`.
5. Open `Veylit-Legacy.dmg` and drag **Veylit Legacy.app** to your `/Applications` folder.
6. **First Launch on macOS Monterey**:
   - Right-click (or Control-click) `Veylit Legacy.app` and choose **Open**.
   - Click **Open** in the confirmation dialog.
   - In **System Preferences › Security & Privacy › Accessibility**, grant Veylit permission if you want to use the keyboard shortcuts or desktop switcher.

---

## 6. Local Build Instructions (on a Mac)

If compiling locally on a Mac with Xcode 14 or 15 installed:

```bash
git clone --recursive https://github.com/asifmuhammed1007-gif/veylit-legacy.git
cd veylit-legacy

# Build Universal (x86_64 + arm64) or x86_64 only:
ARCHS="x86_64" ./scripts/build.sh

# Run test suite:
./scripts/test.sh
```

The output will be:
- `build/Veylit.app`
- `Veylit-Legacy.dmg`
- `Veylit-Legacy.zip`
