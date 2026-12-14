# BarBar

[English](README.md) | 简体中文

一款纯原生 Objective-C + AppKit 打造的轻量级 macOS 顶部悬停切窗与 Chrome 多账号（Profile）切换工具。

**[官网落地页](https://vince2wen.github.io/BarBar/)** · **[下载最新版 DMG](https://github.com/vince2wen/BarBar/releases/latest/download/BarBar.dmg)**

<p align="center">
  <img src="docs/assets/preview-notch-ink.png" alt="BarBar — 刘海一体极简（纯黑）列表模式" width="880" />
</p>

---

## 为什么做 BarBar

日常同时打开多个 Chrome 账号窗口（工作号、个人号、调研号）以及 IDE 和常用效率软件时，macOS 原生程序坞会把所有 Chrome 窗口折叠在同一个图标里，每次切换都要低头翻找。

**BarBar** 安静常驻在屏幕顶部中央（不占程序坞）：
- **悬停即展开**：鼠标移到屏幕顶部中央，不抢夺当前窗口焦点即可从顶部流畅展开切换面板；支持自定义顶部触发区域宽高与动画开关。
- **添加一次 Chrome，自动识别所有 Profile**：每一扇已打开的 Chrome 窗口都会独立显示对应的 **Profile 名称** 与当前网页标题。
- **点击一键直达**：点哪扇窗口就直接回到它原本所在的屏幕，最小化窗口也会顺手还原。
- **拖拽自由排序**：在列表或横向卡片中按住任意条目即可上下/横向拖动排序，支持实时让位动画与边缘自动滚动；App 顺序持久化保存，Chrome 多窗口也可自由调序。
- **关窗口不丢入口**：比如在「管理 App」勾选 Orca 后，关掉最后一个窗口，顶部仍留一张 Orca 卡片。点击会像点程序坞图标一样，请 Orca 重新打开窗口。只有退出 Orca 才会隐藏卡片，下次启动不用重新勾选。Chrome 关闭全部窗口后也只留一张应用卡。
- **双视图切换**：支持紧凑高效的**列表模式**，以及通过官方 `ScreenCaptureKit` 实时抓取窗口缩略图的**横向卡片模式**。
- **三套原生打磨主题**：**原生液态玻璃**（默认，日夜间自适应）、**刘海一体极简（纯黑）**（无论系统深浅色均保持物理纯黑 `#000000`，与 MacBook 刘海无缝融合）、**暖纸 & 炭黑**（日夜间自适应）。
- **限制预览图占用**：只给看得到的卡片截图，同时最多截 2 张；缓存中的解码位图合计不超过 **4 MiB**，收起面板就清空。这个上限不是整个 App 的内存上限。[如何在本机测量](docs/performance.md)。
- **顺手的 macOS 体验**：首次启动若未授权会自动弹出内置权限引导窗（支持直接拖入系统设置）；后台运行时再次双击 `BarBar.app` 图标会直接展开切换面板。
- **高自由度定制**：支持「所有屏幕 / 单显示器」互斥切换、列表与横向卡片各自独立设置「小 / 中 / 大 / 自定义宽高」、4 项毫秒级悬停/动画时间调节、顶部触发区域宽高定制、自定义字号，以及内置 **简体中文 / English** 实时切换。

---

## 界面预览

### 横向卡片 · 实时窗口画面预览
点击顶栏居中切换按钮即可进入横向卡片模式，支持官方 `ScreenCaptureKit` 实时缩略图、当前窗口高亮与悬停快捷关闭窗口。

<p align="center">
  <img src="docs/assets/preview-horizontal-cards.png" alt="BarBar — 横向卡片模式实时窗口预览" width="880" />
</p>

### 三套原生主题对比
提供通透的 **原生液态玻璃**、始终与物理刘海融为一体的 **刘海一体极简（纯黑）**，以及温润护眼的 **暖纸 & 炭黑**。

<p align="center">
  <img src="docs/assets/preview-themes.png" alt="BarBar — 原生液态玻璃、刘海纯黑与暖纸炭黑主题对比" width="880" />
</p>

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

# 可选：用独立的临时 App 实测关窗、重新打开和退出（需终端有辅助功能权限）
./Tests/windowless.sh
```

---

## 开源协议

[MIT](LICENSE)
