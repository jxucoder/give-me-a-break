<p align="center">
  <img src="assets/logo.png" alt="Give Me A Break" width="128">
</p>

<h1 align="center">Give Me A Break</h1>

<p align="center">
  <a href="README.md">English</a> &nbsp;&middot;&nbsp; 简体中文
</p>

<p align="center">
  <strong>一款轻量的 macOS 菜单栏应用，提醒你适时休息、调整姿势，并在坐姿和站姿之间轮换。</strong>
</p>

<p align="center">
  <a href="https://apps.apple.com/us/app/give-me-a-break-health-timer/id6759898658?mt=12"><img src="https://img.shields.io/badge/Mac_App_Store-0D96F6?style=for-the-badge&logo=app-store&logoColor=white" alt="Mac App Store"></a>
  <a href="https://github.com/jxucoder/give-me-a-break/releases/latest/download/GiveMeABreak.dmg"><img src="https://img.shields.io/badge/Download_DMG-1d1d1f?style=for-the-badge&logo=apple&logoColor=white" alt="下载 DMG"></a>
</p>

<p align="center">
  <a href="https://github.com/jxucoder/give-me-a-break/releases/latest"><img src="https://img.shields.io/github/v/release/jxucoder/give-me-a-break?style=flat-square&color=0D96F6" alt="最新版本"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/jxucoder/give-me-a-break?style=flat-square" alt="许可证"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-000?style=flat-square&logo=apple&logoColor=white" alt="macOS 14 或更高版本">
</p>

<p align="center">
  <a href="https://givemeabreak.app/">官网</a> &nbsp;&middot;&nbsp;
  <a href="https://github.com/jxucoder/give-me-a-break/releases">更新日志</a> &nbsp;&middot;&nbsp;
  <a href="https://givemeabreak.app/privacy.html">隐私政策</a>
</p>

<br>

<p align="center">
  <img src="assets/screenshot-menubar.png" alt="菜单栏控制项" width="340">
  &nbsp;&nbsp;
  <img src="assets/screenshot-fullscreen.png" alt="全屏提醒" width="340">
</p>

<br>

## 为什么做这个应用

工作一忙，很容易忘了离开屏幕、舒展身体或换个姿势。Give Me A Break 常驻菜单栏，在你设定的时间提醒你做这些事。

## 三种提醒

| 提醒 | 用途 |
|---|---|
| **休息一下** | 离开屏幕，让眼睛休息，伸展一下身体 |
| **调整姿势** | 检查当前姿势，坐直并放松肩膀和下巴 |
| **坐站轮换** | 提醒你在坐着和站着工作之间切换 |

每种提醒都独立计时，间隔可设为 5 分钟至 2 小时。菜单栏中的进度环显示剩余时间，也可以在这里暂停、重置或调整间隔。

### 提醒计时

- 修改间隔会保留已经过的时间，暂停时也一样。已安排的推迟时间会继续保留。
- 定时提醒至少间隔 2 分钟送达，多个计时器同时到期时也会错开。
- 停用某项提醒后，即使在旧通知中点击「完成」，也须手动重新启用才会恢复计时。

## 安装

### Mac App Store

[在 Mac App Store 获取](https://apps.apple.com/us/app/give-me-a-break-health-timer/id6759898658?mt=12)。

### 直接下载

下载最新的 [GiveMeABreak.dmg](https://github.com/jxucoder/give-me-a-break/releases/latest/download/GiveMeABreak.dmg)，打开后将应用拖到「应用程序」文件夹。

直装版通过 [Sparkle](https://sparkle-project.org/) 自动检查更新。

### 从源码构建

```bash
git clone https://github.com/jxucoder/give-me-a-break.git
cd give-me-a-break/GiveMeABreak
xcodebuild -scheme GiveMeABreak -configuration Release
```

也可以在 Xcode 中打开 `GiveMeABreak/GiveMeABreak.xcodeproj` 并点击运行。

需要 macOS 14（Sonoma）或更高版本，以及 Xcode 16 或更高版本。构建可选的 Apple Intelligence 功能需要 Xcode 26 或更高版本。

## 功能

| 功能 | 说明 |
|---|---|
| 独立计时 | 分别设置休息、姿势和坐站轮换提醒的间隔 |
| 进度环 | 用不同颜色显示各项提醒的剩余时间 |
| 菜单栏控制 | 直接暂停、继续、重置、停用或调整提醒 |
| 多种显示方式 | 每种提醒可选择系统通知、横幅或全屏 |
| 通知操作 | 在系统通知上推迟 5、10 或 15 分钟，也可点击「完成」 |
| 空闲和睡眠处理 | 可在空闲时跳过提醒，唤醒后也不会累积补发 |
| AI 提醒 | 在 macOS 26 或更高版本上，可使用 Apple Intelligence 在设备端生成提醒文案 |
| 自动更新 | 直装版内置 Sparkle 更新功能 |
| 登录时启动 | 可随 Mac 登录自动启动 |
| 隐私保护 | 无需账号，无跟踪或数据收集 |

## 设置

从菜单栏的下拉面板打开「设置」。

- **通用**可以设置语言、登录时启动、程序坞显示、通知提示音、空闲规则、浮层关闭时间，并在直装版检查更新。
- **提醒**可以启用或停用各项提醒，并设置间隔和显示方式。
- **AI 提醒**可以启用 AI 提醒、选择语气或填写自定义提示词。

### 应用语言

打开「设置 → 通用 → 语言」。默认为「自动（跟随系统）」，按 macOS 的首选语言显示。没有匹配的语言时使用英文。也可以手动选择语言，切换立即生效。

支持英文、简体中文、繁体中文、日语、韩语、俄语、西班牙语、德语和法语。

AI 提醒会让模型使用应用当前语言生成文案。模型不可用或生成失败时，应用会使用该语言的内置文案。

译文统一维护在 [应用的字符串目录](GiveMeABreak/GiveMeABreak/Resources/Localizable.xcstrings) 中。

## 发布

直装版和 Mac App Store 版使用独立的发布流程，两者均需要 Apple Developer Program 会员资格。常规的 GitHub 和 Sparkle 发布由自动化完成。

每次发布前，在 `GiveMeABreak.xcodeproj` 中更新两个值。

- `MARKETING_VERSION` 是用户看到的版本号，例如 `1.7.0`，须与 Git 标签对应。
- `CURRENT_PROJECT_VERSION` 是整数构建号，例如 `12`，须大于上次发布的构建号。Sparkle 使用该值比较新旧版本。

### 直装版

1. 将版本号修改提交到 `main`。
2. 创建并推送对应的 Git 标签，例如 `git tag v1.7.0 && git push origin v1.7.0`。
3. GitHub Actions 会对 Developer ID 构建进行公证、发布 GitHub Release，并更新 [appcast.xml](https://givemeabreak.app/appcast.xml)。

流程从仓库的 Secrets 读取证书和公证凭据。若 Developer ID 证书或 App 专用密码过期，可在 [Apple Developer](https://developer.apple.com/account) 更新。

### Mac App Store 版

1. 按上面的方式更新版本号和构建号。
2. 使用相同的版本号运行 **Release (App Store)** 工作流。
3. 构建会自动上传至 App Store Connect。前往 [App Store Connect](https://appstoreconnect.apple.com) 提交审核并发布。

## 隐私

Give Me A Break 不收集数据，所有设置都保存在本机。直装版只通过 [更新源](https://givemeabreak.app/appcast.xml) 检查更新。AI 提醒使用 Apple 的 Foundation Models 框架在设备端生成。

## 许可证

[Apache License 2.0](LICENSE)
