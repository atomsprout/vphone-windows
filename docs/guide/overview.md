---
title: Overview
---

vphone-windows runs a full iOS 27 virtual iPhone in a normal window on x86-64 Windows, with graphics rendered by your GPU. You need to make your own phone folder and to work within the [tested limits](../compatibility.md). It is developed and tested on one PC with an NVIDIA card.

You get an installer for the emulator, a window with phone controls, and tools for installing unencrypted apps. iOS is not included. The app makes the phone folder on your PC, and nothing else has to be installed for it.

## Where it stands

Release 0.6.2 (2026-12-31) is the current version.

| | |
|---|---|
| Phones | iPhone 16 (iOS 27.0.1), iPhone Duo (iOS 27.1) with folding, iPad mini (iPadOS 27.0.1) |
| Making one | One click; about 40 minutes on the test PC with the downloads; see [How long it takes](phone-folder.md#how-long-it-takes) |
| Starting one | About 70 seconds on the test PC; 7 to 8 minutes the first time |
| Speed | Scrolling is smooth, an app opens in about 3.5 to 5 seconds; see [Benchmarks](../benchmarks.md) |
| Apps and games | Unencrypted `.ipa` files, Metal and OpenGL ES; see [Compatibility](../compatibility.md) |
| Several at once | From 0.5.69; a second phone can be [copied](daily-use.md#a-second-phone-from-one-you-have) from the first; two need about 32 GB of memory. See [Several phones at once](../command-line.md#several-phones-at-once) |
| Jailbreak, SSH, tweaks | From a menu; see [Jailbreak](jailbreak.md) |
| Not possible | Apple ID, App Store, iMessage, encrypted apps, camera picture |
| Graphics cards | NVIDIA tested. AMD and Intel by users' reports only; see the [FAQ](faq.md#does-it-work-on-amd-or-intel-gpus) |

The last releases: 0.6.2 shares copied text with Windows and shuts down in about 10 seconds instead of up to 20. 0.6.1 fixes a stop of the emulator in the graphics translation (issue 65). 0.6.0 makes a phone without WSL. 0.5.71 copies a phone to make a second one. 0.5.70 works on processors without AVX. 0.5.69 runs several phones at once. 0.5.68 fixed starts at which the window could not reach iOS. 0.5.64 to 0.5.67
made making a phone much shorter. Everything else is in the
[changelog](https://github.com/atomsprout/vphone-windows/blob/main/CHANGELOG.md), and what is planned in the [Roadmap](../ROADMAP.md).

## Your setup path

1. Check [Requirements](requirements.md).
2. [Install](install.md) the Windows app.
3. Read [Why there is no ready-made phone](why-no-phone-image.md).
4. [Make a phone folder](phone-folder.md).
5. Follow [First start](first-start.md).
6. Learn [Daily use](daily-use.md).
7. [Install apps](install-apps.md).

```mermaid
flowchart TD
    A[Requirements] --> B[Install]
    B --> C[Why no phone image]
    C --> D[Make phone folder]
    D --> E[First start]
    E --> F[Daily use]
    F --> G[Install apps]
```

Use [Troubleshooting](troubleshooting.md) when a step fails and the [FAQ](faq.md) for common questions.
