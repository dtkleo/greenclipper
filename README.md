# GreenClipper

A minimal macOS screenshot utility inspired by Greenshot. It lives in the menu bar and provides a focused capture workflow: full screen, selected region, or the last-used region.

## Features

- **Capture full screen** — captures the display currently under the mouse cursor.
- **Capture region** — drag a selection box over the area you want.
- **Capture last region** — repeat the previous selection without drawing it again.
- **Time-lapse capture** — take repeated screenshots at a configurable interval for a configurable duration. Source can be full screen, the last-used region, or a freshly selected region.
- **Configurable filename patterns** with date/time/counter placeholders.
- **Save to file** with configurable folder and image format (PNG or JPEG, with adjustable JPEG quality).
- **Copy to clipboard** automatically (toggle in settings).
- **Play a capture sound** (toggle in settings).
- **Dock icon toggle** — run as a menu-bar-only app or with a Dock icon.
- **Customisable global keyboard shortcuts** — trigger captures from anywhere.

## Requirements

- macOS 13 (Ventura) or later
- Xcode 15 or later
- Swift 5.9 or later

## Building

### Option 1: Open in Xcode

1. Open `Package.swift` in Xcode.
2. Wait for packages to resolve.
3. Select the `GreenClipper` executable target and run.

### Option 2: Command line

```bash
cd GreenClipper
swift build
```

To run:

```bash
swift run GreenClipper
```

> Note: when running via `swift run`, the Screen Recording permission prompt may be associated with the terminal/shell rather than the app itself. For regular use, build an `.app` bundle in Xcode.

## First-run permissions

### Screen Recording

The first time you capture, macOS asks for **Screen & System Audio Recording** permission. Grant it in:

**System Settings → Privacy & Security → Screen & System Audio Recording**

Without this permission, GreenClipper cannot see the screen contents and captures will fail.

### Accessibility (for global keyboard shortcuts)

Custom global shortcuts require **Accessibility** permission so GreenClipper can listen for key events while it is not the active app. When you first trigger a shortcut, macOS prompts you. Grant it in:

**System Settings → Privacy & Security → Accessibility**

## Keyboard shortcuts

Default shortcuts:

| Action | Default shortcut |
|---|---|
| Capture full screen | `Cmd + Shift + 8` |
| Capture region | `Cmd + Shift + 9` |
| Capture last region | `Cmd + Shift + 0` |
| Start time-lapse | `Ctrl + Shift + Cmd + 9` |
| Stop time-lapse | `Ctrl + Shift + Cmd + 0` |

Open **Settings → Shortcuts** to change them. Click a shortcut field, press the desired key combination, then press **Return**. Use the circular-arrow button next to each field to reset to the default shortcut.

## Filename pattern placeholders

Use these placeholders inside braces in **Settings → Save → Filename pattern**:

| Placeholder | Meaning |
|---|---|
| `{yyyy}` | 4-digit year |
| `{MM}` | 2-digit month |
| `{dd}` | 2-digit day |
| `{HH}` | 2-digit hour (24-hour) |
| `{mm}` | 2-digit minute |
| `{ss}` | 2-digit second |
| `{nnnn}` | 4-digit counter |
| `{nnn}` | 3-digit counter |

Examples:

```
GreenClipper_{yyyy}-{MM}-{dd}_{nnnn}
GreenClipper_{yyyyMMdd}_{HHmmss}
```

## Project layout

| File | Responsibility |
|---|---|
| `main.swift` | Bootstraps `NSApplication` manually so the Dock-icon policy can be controlled. |
| `AppDelegate.swift` | Status-item menu, settings/about windows, capture result handling, global shortcuts. |
| `CaptureManager.swift` | Full-screen / region / last-region capture using ScreenCaptureKit and in-code cropping. |
| `RegionSelectorWindow.swift` | Full-screen transparent overlay for drag-to-select. |
| `Settings.swift` | `UserDefaults`-backed settings model. |
| `SettingsView.swift` | SwiftUI preferences panel. |
| `AboutView.swift` | About panel. |
| `FileSaver.swift` | Filename generation and image encoding. |
| `ClipboardExporter.swift` | Copies `NSImage` to the general pasteboard. |
| `SoundManager.swift` | Plays a system sound after capture. |
| `KeyboardShortcuts+Names.swift` | Global shortcut name definitions. |
| `TimeLapseController.swift` | Schedules repeated time-lapse captures. |
| `TooltipModifier.swift` | NSView-backed tooltip helper. |

## Licence

MIT — see About GreenClipper for details.
