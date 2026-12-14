# BarBar

English | [简体中文](README.zh-CN.md)

A native, lightweight macOS top-edge window & Chrome multi-profile switcher built in pure Objective-C and AppKit.

**[Live Landing Page](https://vince2wen.github.io/BarBar/)** · **[Download Latest DMG](https://github.com/vince2wen/BarBar/releases/latest/download/BarBar.dmg)**

<p align="center">
  <img src="docs/assets/preview-notch-ink.png" alt="BarBar — Pure-Black Notch Ink List Mode" width="880" />
</p>

---

## Why BarBar

When juggling multiple Chrome profiles (Work, Personal, Research) alongside IDEs and daily tools, the macOS Dock hides all Chrome windows behind a single icon.

**BarBar** sits quietly at the top-center of your screen:
- **Hover top-center** to unfold a non-activating notch switcher without stealing keyboard focus — with customizable trigger depth/width and an optional expand/collapse animation toggle.
- **Add Chrome once** — every open Chrome window automatically displays its **Profile name** and page title.
- **Click once** to raise that exact window on its original display (or restore it if minimized).
- **Drag to reorder**: press and drag any card in List or Horizontal Cards mode to reorder apps (persisted across restarts) or Chrome windows, with smooth slot shifting and edge auto-scroll.
- **Keep a running app within reach**: close the last window of an app you've added, and its card stays. Click it to ask the app to reopen a window, just like clicking its Dock icon. Quitting hides the card without removing the app from your selection. Chrome also falls back to one app card when its last window closes.
- **Dual views**: switch between a compact **List** and **Horizontal Cards** with live `ScreenCaptureKit` window previews.
- **Three native themes**: *Native Glass* (default, Light & Dark), *Notch Ink (Pure Black)* matching the physical MacBook notch across Light & Dark desktops, and *Warm Paper & Zinc* (Light & Dark).
- **Bounded previews**: only visible tiles request screenshots, at most two at once. BarBar keeps at most **4 MiB of decoded preview bitmaps** in its cache and discards them when the panel hides. This is not a limit on total macOS process memory. [Measure it locally](docs/performance.md).
- **Thoughtful macOS UX**: automatically shows the Permission Guide on first launch when Accessibility is not yet granted, and re-opens the switcher panel when you double-click `BarBar.app` again.
- **Highly configurable**: mutually exclusive display selection (All Displays or a single display), independent S/M/L/Custom panel sizing, 4 millisecond timing controls, custom top trigger area, custom typography scale, and built-in **简体中文 / English** switching.

---

## Screenshots

### Horizontal Cards · Live Window Previews
Switch to Horizontal Cards mode via the centered header toggle for live `ScreenCaptureKit` thumbnails, active window highlight, and hover-to-close buttons.

<p align="center">
  <img src="docs/assets/preview-horizontal-cards.png" alt="BarBar — Horizontal Cards Mode with Live Previews" width="880" />
</p>

### Three Native Themes
Choose between translucent **Native Glass**, pure physical-black **Notch Ink** (melts seamlessly into the MacBook notch even on Light desktops), and warm **Warm Paper & Zinc**.

<p align="center">
  <img src="docs/assets/preview-themes.png" alt="BarBar — Native Glass, Notch Ink, and Warm Paper Themes" width="880" />
</p>

---

## Install

1. Download **`BarBar.dmg`** from [Releases](https://github.com/vince2wen/BarBar/releases/latest).
2. Open the DMG and drag **BarBar.app** into **Applications**.
3. Launch **BarBar** from Applications.
   - Because this open-source build is ad-hoc signed, macOS Gatekeeper may ask for confirmation on first launch. Right-click **BarBar.app** → **Open**, or run:
     ```bash
     xattr -cr /Applications/BarBar.app
     ```
4. Grant **Accessibility** permission via BarBar's built-in permission guide (and optional **Screen Recording** permission if you want live window thumbnails in Horizontal Card mode).

> Requires macOS 13+ (live `ScreenCaptureKit` thumbnails require macOS 14+). Universal binary supports both Apple Silicon and Intel Macs.

---

## Build from Source

No third-party dependencies — builds with Apple's system `clang` and Xcode Command Line Tools.

```bash
# Run unit tests, build locally, and launch
./script/build_and_run.sh

# Build a Universal Binary (arm64 + x86_64) and package dist/BarBar.dmg
./script/package_dmg.sh

# Optional: exercise close, reopen, and quit with a disposable app (requires Accessibility for the terminal)
./Tests/windowless.sh
```

---

## License

[MIT](LICENSE)
