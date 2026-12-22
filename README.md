<p align="center">
  <img src="assets/logo.png" alt="Give Me A Break" width="128">
</p>

<h1 align="center">Give Me A Break V1</h1>

> **V1 is open source and no longer maintained.** The [Apache 2.0 license](LICENSE) still applies to V1. We now focus on [V2](https://givemeabreak.app/), a paid, closed-source edition in development.

<p align="center">
  <strong>A lightweight macOS menu bar app that reminds you to take breaks, fix your posture, and alternate between standing and sitting.</strong>
</p>

<p align="center">
  <a href="https://github.com/jxucoder/give-me-a-break/releases/download/v1.7.0/GiveMeABreak-1.7.0.dmg"><img src="https://img.shields.io/badge/Download_DMG-1d1d1f?style=for-the-badge&logo=apple&logoColor=white" alt="Download DMG"></a>
</p>

<p align="center">
  <a href="https://github.com/jxucoder/give-me-a-break/releases/latest"><img src="https://img.shields.io/github/v/release/jxucoder/give-me-a-break?style=flat-square&color=0D96F6" alt="Latest Release"></a>
  <a href="https://github.com/jxucoder/give-me-a-break/blob/main/LICENSE"><img src="https://img.shields.io/github/license/jxucoder/give-me-a-break?style=flat-square" alt="License"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-000?style=flat-square&logo=apple&logoColor=white" alt="macOS 14+">
</p>

<p align="center">
  <a href="https://givemeabreak.app/">V2 website</a> &nbsp;&middot;&nbsp;
  <a href="https://github.com/jxucoder/give-me-a-break/releases">V1 releases</a> &nbsp;&middot;&nbsp;
  <a href="https://givemeabreak.app/privacy.html">Privacy Policy</a>
</p>

<br>

<p align="center">
  <img src="assets/screenshot-menubar.png" alt="Menu bar controls" width="340">
  &nbsp;&nbsp;
  <img src="assets/screenshot-fullscreen.png" alt="Fullscreen reminder" width="340">
</p>

<br>

## Why?

Use separate timers for screen breaks, posture checks and changes of position without leaving your work.

## What It Does

| Reminder | What it does |
|---|---|
| **Take a Break** | Reminds you to step away from the screen, rest your eyes, and stretch |
| **Check Posture** | Nudges you to sit up straight, relax your shoulders, and unclench your jaw |
| **Stand / Sit** | Prompts you to alternate between standing and sitting at your desk |

Each reminder runs on its own independent timer (5 min to 2 hours). Visual progress rings show how much time remains at a glance. Pause, reset, or adjust any of them directly from the menu bar.

## Install V1

The last V1 release is [1.7.0](https://github.com/jxucoder/give-me-a-break/releases/tag/v1.7.0). No further updates or security fixes are planned. Download the [V1 disk image](https://github.com/jxucoder/give-me-a-break/releases/download/v1.7.0/GiveMeABreak-1.7.0.dmg), open it and drag the app to Applications.

### Build from Source

```bash
git clone --branch v1.7.0 https://github.com/jxucoder/give-me-a-break.git
cd give-me-a-break/GiveMeABreak
xcodebuild -scheme GiveMeABreak -configuration Release
```

Or open `GiveMeABreak/GiveMeABreak.xcodeproj` in Xcode and hit Run.

Requires macOS 14 (Sonoma) or later and Xcode 16+.

## Features

| Feature | Details |
|---|---|
| Three independent timers | Break, Posture, Stand/Sit with individual intervals and controls |
| Visual progress rings | Color-coded indicators show time remaining at a glance |
| Menu bar controls | Pause, resume, reset, disable, and adjust intervals without leaving your workflow |
| Flexible display modes | Notification, banner, or fullscreen overlay per reminder |
| Smart notifications | macOS notifications with snooze (5/10/15 min) and Done; snooze delays that timer |
| Idle and sleep aware | Skips reminders while you are away; missed timers do not pile up after sleep |
| AI messages | Optional on-device Apple Intelligence for varied reminder text (macOS 26+) |
| Update checks | Sparkle checks the V1 feed in direct downloads |
| Launch at login | Start automatically with your Mac |
| Privacy-first | Local settings and on-device messages, no app account |

## Settings

Open **Settings** from the menu bar dropdown:

- **General** — Launch at login, show in Dock, notification sounds, skip while idle, overlay duration, check for updates
- **Reminders** — Enable/disable each reminder, set intervals, choose display mode
- **AI Messages** — Enable Apple Intelligence, pick a tone, or write a custom prompt

## Optional companion theme (source only)

The main branch includes experimental integration added after 1.7.0. In direct builds from this branch, optional companions peek over the bottom of the display during banner and fullscreen reminders. Use the paw button in the menu bar to preview or dismiss them. The scene runs locally and reacts to the pointer in real time. Use Settings → General → Companions to install with a private code or preview an installed scene. System notifications keep their normal appearance.

This repository contains the integration code. The private pet creation pipeline, generation scripts, models, textures, animation code, shaders, packaged scenes and custom orders are excluded from this repository and its open-source license. The app builds and runs without them. Run `scripts/check-private-material.sh` to check the Git index before committing.

## Privacy

V1 stores settings and timer state locally. Optional AI messages use Apple’s on-device model. Direct builds can contact the [V1 update feed](https://givemeabreak.app/appcast.xml) and GitHub. In builds with companion support, installing a scene contacts Cloudflare. See the [privacy policy](https://givemeabreak.app/privacy.html).

## License

[Apache License 2.0](LICENSE) covers the V1 source. The [V2 user agreement](https://givemeabreak.app/terms.html) does not change your rights to V1.
