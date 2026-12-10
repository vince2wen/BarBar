# BarBar

English | [简体中文](README.zh-CN.md)

A native, lightweight macOS top-edge window & Chrome multi-profile switcher built in pure Objective-C and AppKit.

**[Live Landing Page](https://vince2wen.github.io/BarBar/)** · **[Download Latest DMG](https://github.com/vince2wen/BarBar/releases/latest/download/BarBar.dmg)**

---

## Why BarBar

When juggling multiple Chrome profiles (Work, Personal, Research) alongside IDEs and daily tools, the macOS Dock hides all Chrome windows behind a single icon.

**BarBar** sits quietly at the top-center of your screen:
- **Hover top-center** to unfold a non-activating notch switcher without stealing keyboard focus — with customizable trigger depth/width and an optional expand/collapse animation toggle.
- **Add Chrome once** — every open Chrome window automatically displays its **Profile name** and page title.
- **Click once** to raise that exact window on its original display (or restore it if minimized).
- **Dual views**: switch between a compact **List** and **Horizontal Cards** with live `ScreenCaptureKit` window previews.
- **Three native themes × Light & Dark**: *Native Glass* (default), *Notch Ink*, and *Warm Paper & Zinc*, following macOS appearance automatically.
- **Ultra-lightweight**: pure Objective-C, ~15 MB memory footprint, zero memory leaks, zero idle background polling.
- **Thoughtful macOS UX**: automatically shows the Permission Guide on first launch when Accessibility is not yet granted, and re-opens the switcher panel when you double-click `BarBar.app` again.
- **Highly configurable**: multi-display selection, independent S/M/L/Custom panel sizing, 4 millisecond timing controls, custom typography scale, and built-in **简体中文 / English** switching.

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
```

---

## License

[MIT](LICENSE)
