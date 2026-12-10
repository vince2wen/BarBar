# BarBar

[English](README.md) | 简体中文

一款纯原生 Objective-C + AppKit 打造的轻量级 macOS 顶部悬停切窗与 Chrome 多账号（Profile）切换工具。

**[官网落地页](https://vince2wen.github.io/BarBar/)** · **[下载最新版 DMG](https://github.com/vince2wen/BarBar/releases/latest/download/BarBar.dmg)**

---

## 为什么做 BarBar

日常同时打开多个 Chrome 账号窗口（工作号、个人号、调研号）以及 IDE 和常用效率软件时，macOS 原生程序坞会把所有 Chrome 窗口折叠在同一个图标里，每次切换都要低头翻找。

**BarBar** 安静常驻在屏幕顶部中央（不占程序坞）：
- **悬停即展开**：鼠标移到屏幕顶部中央，不抢夺当前窗口焦点即可从顶部流畅展开切换面板；支持自定义顶部触发区域宽高与动画开关。
- **添加一次 Chrome，自动识别所有 Profile**：每一扇已打开的 Chrome 窗口都会独立显示对应的 **Profile 名称** 与当前网页标题。
- **点击一键直达**：点哪扇窗口就直接回到它原本所在的屏幕，最小化窗口也会顺手还原。
- **双视图切换**：支持紧凑高效的**列表模式**，以及通过官方 `ScreenCaptureKit` 实时抓取窗口缩略图的**横向卡片模式**。
- **三套原生打磨主题 × 日间 / 夜间自适应**：**原生液态玻璃**（默认）、**刘海一体极简**、**暖纸 & 炭黑**，支持跟随系统深浅色自动切换。
- **极致轻量**：纯原生 Objective-C 实现，无 Electron 壳子，无后台高频轮询，常驻约 **15 MB** 内存、经实测 **0 内存泄漏**。
- **顺手的 macOS 体验**：首次启动若未授权会自动弹出内置权限引导窗（支持直接拖入系统设置）；后台运行时再次双击 `BarBar.app` 图标会直接展开切换面板。
- **高自由度定制**：支持多显示器多选、列表与横向卡片各自独立设置「小 / 中 / 大 / 自定义宽高」、4 项毫秒级悬停/动画时间调节、自定义字号，以及内置 **简体中文 / English** 实时切换。

---

## 安装与使用

1. 前往 [Releases](https://github.com/vince2wen/BarBar/releases/latest) 下载 **`BarBar.dmg`**。
2. 双击打开 DMG，将 **BarBar.app** 拖入 **Applications（应用程序）** 文件夹。
3. 从「应用程序」启动 **BarBar**。
   - 本开源版本采用免费 Ad-hoc 签名，首次打开如遇 macOS Gatekeeper 拦截，可右键 **BarBar.app** → **打开**，或在终端执行：
     ```bash
     xattr -cr /Applications/BarBar.app
     ```
4. 按内置权限引导窗开启 **辅助功能** 权限即可使用（如需在横向卡片模式显示真实窗口画面，可按需再开启 **屏幕录制** 权限）。

> 支持 macOS 13+（横向卡片实时画面预览需 macOS 14+）。发布包为 Universal 通用二进制，原生支持 Apple Silicon 与 Intel 芯片 Mac。

---

## 从源码构建

零第三方依赖，只需系统自带的 `clang` 与 Xcode Command Line Tools：

```bash
# 运行单元测试、本地编译并直接启动
./script/build_and_run.sh

# 编译 Universal 通用二进制（arm64 + x86_64）并打包 dist/BarBar.dmg
./script/package_dmg.sh
```

---

## 开源协议

[MIT](LICENSE)
