# vphone-windows

**English** | [简体中文](README.zh-CN.md)

**[Site](https://atomsprout.com/vphone-windows/)** · **[Documentation](https://atomsprout.com/vphone-windows/docs/guide/overview)** · **[How it works](https://atomsprout.com/vphone-windows/blog/2026/12/06/how-it-works)** · **[FAQ](https://atomsprout.com/vphone-windows/docs/guide/faq)** · **Videos: [iPhone Duo](https://www.youtube.com/shorts/Vtjr6on3_A0), [iPhone 16](https://www.youtube.com/shorts/Ipp85Rp3m1o)**

Run a full iOS 27 virtual iPhone as a normal windowed app on x86-64 Windows, with the screen
rendered by the host GPU.

<p>
  <img src="docs/images/window-home.png" width="260" alt="The vphone-windows window showing the iOS 27 home screen">
  <img src="docs/images/window-settings.png" width="260" alt="Settings in the vphone-windows window">
  <img src="docs/images/window-safari.png" width="260" alt="Safari showing Wikipedia in the vphone-windows window">
  <br>
  <img src="docs/images/window-duo-folded.png" width="242" alt="A folded iPhone Duo in the vphone-windows window">
  <img src="docs/images/window-duo.png" width="500" alt="An unfolded iPhone Duo in the vphone-windows window">
  <br>
  <sub>iPhone 16 (top) and iPhone Duo, folded and unfolded (bottom). <a href="https://atomsprout.com/vphone-windows/">More on the site</a>.</sub>
</p>

> **Status: 0.6.0 (2026-12-25).** An iPhone 16, an iPhone Duo and an iPad mini start and can be used in a
> window; scrolling is smooth, opening an app takes a few seconds. There is an installer for the emulator, and
> you make the phone yourself with one click, in about 40 minutes with the downloads on the test PC. Since 0.6.0
> that needs nothing else, no WSL either. It is developed and
> tested on one PC with an NVIDIA card. See [What works](#what-works) and [Known limits](#known-limits)
> before expecting anything.

## What it is

vphone-windows is a native Windows port of the [vphone-linux](https://github.com/YahiaAngelo/vphone-linux)
stack. Nothing runs inside WSL or a Linux VM at run time.

| Layer | What does it | Windows work in this repo |
|---|---|---|
| CPU | QEMU's TCG JIT translates arm64 to x86-64 (the `qemu-vphone` fork) | Native MSYS2/Clang build; guest RAM as a shareable section; automatic P-core placement on hybrid CPUs |
| GPU | `apple-gfx` device → reims-vgpu → metal2vulkan → the Windows Vulkan driver | Windows host support for both libraries (memory views, Win32 surface, threads, clocks) |
| Window and input | SDL3 window opened by the graphics library; USB touch and keyboard | Launcher, QMP helper scripts |
| VM image | `maker/` (firmware restore and patching), after vphone-linux's `create-vm.sh` | vphone-cli and idevicerestore built for Windows, a USB host and an APFS writer of our own |

This project is not affiliated with vphone-cli or vphone-linux. The name is similar because the
goal is the same.

## What works

Tested on one machine: Windows 11, Intel hybrid CPU (16 P-threads used), 32 GB RAM, RTX 4080 SUPER,
iOS 27.0.1 on an iPhone 16 (iPhone17,3, 2x display scale). An iPhone Duo (iOS 27.1) starts, takes touches
and folds; it is slower, and the speed figures below are not from it. An iPad mini (iPadOS 27.0.1) can be
made too; 46 of the 49 apps tried on it drew their screen.

- Boots to the lock screen in about a minute; the launcher then sets the clock and unlocks.
- Several phones at once, each in its own window (0.5.69). Two need about 32 GB of memory. A second phone
  can be copied from the first without installing iOS again (0.5.71).
- Home screen, Settings, Safari (real web pages), Weather with live data, home-screen widgets,
  video playback in Safari.
- Sound: iOS plays through a virtio sound device. Since 0.5.7 it is raised four times on the PC side.
- Touch (tap, swipe, long press) with the mouse on the window, and keyboard input.
- Battery level in the status bar, from an emulated battery that can be changed while running.
- One window with an icon: iPhone 16 starts with a floating OpenFrames device frame around the
  live picture. A pill with the title and menu sits above the phone and a status pill below. The menu
  button opens a drop-down with Phone, View and Help. Other models keep the classic window.
  - **Phone** menu: Home (Ctrl+H), Lock / Wake (Ctrl+L), Set location..., Use this PC's location, Volume up (Ctrl+Up),
    Volume down (Ctrl+Down), Mute (Ctrl+M, Silent Mode), Screenshot (Ctrl+S), Open screenshot
    folder, Pause (Ctrl+P), Shut down.
    **Phone > Auto-lock** offers Never / 2 / 5 minutes.
  - **View** menu: Actual size, 75%, 50%, Fit to screen. The window can also be resized by
    dragging; the picture scales with it. It opens at a size that leaves part of the screen free.
    On iPhone 16, View offers six frame colors and a switch to the classic window. The app
    remembers the selected view and color; Black is the first-launch frame color.
  - **Help** menu: Website, Discord, Telegram, Report a problem, Save logs for a report, Check for updates, About.
  - The status bar shows what iOS is doing ("iOS is starting", "Ready"), the result of an action
    (the volume level, where a screenshot was saved), install progress and plain failure
    reasons, and the current zoom.
- New-version check: when the window opens it asks GitHub's public release list once whether a
  newer version exists and, if so, shows "Version X is available" as a link in the status bar.
  Help > Check for updates does the same on demand. Nothing is sent except that request.
- Clean shutdown: closing the window asks, then shuts iOS down; so do Phone > Shut down and
  `app\vphone.cmd -Stop` (about 20 seconds).
- **Speed: smooth to scroll, slow to open apps**, and slow compared with a real phone:

| iPhone 16 on the test machine | Measured |
|---|---|
| Start until the window reaches iOS | 61 to 83 s in 40 starts (2026-12-24); the very first start of a new phone took 7 minutes |
| An app appears after the launch call | about 3.5–5 s (Settings once 5.53 s) |
| Scrolling in an open app | about 70 frames/s |
| osu! tutorial level, played by a script | 54 frames/s in the median second, 25 in the slowest |
| Idle on the Home Screen | 0.4–0.6 host cores |

App, scrolling and idle figures: six minutes after a start, with trimmed services and QEMU pinned to
performance cores. The first minutes after a start are slower. The figures come from different 0.x
versions; the method is in [docs/benchmarks.md](docs/benchmarks.md). The iPhone Duo is slower and needs about
five minutes to settle after a start; its frame rates have not been measured.

<p>
  <img src="docs/images/home-weather.jpg" width="200" alt="Home screen with battery and Weather widget">
  <img src="docs/images/weather.jpg" width="200" alt="Weather">
  <img src="docs/images/video.jpg" width="200" alt="Video in Safari">
</p>

Current measurements are in [docs/benchmarks.md](docs/benchmarks.md); the earlier log is in
[docs/experiment-log.md](docs/experiment-log.md).

## Games and apps

See [app and game compatibility](docs/compatibility.md). Seven free games were played for ten minutes each by
a script: Foxwick and DevilutionX ran at about 59 frames/s, Grimoji at about 45. The first ten apps tried on the test
machine are listed there too. All installed. The Metal apps work as far as tested, including RetroArch through
MoltenVK. From 0.5.32 tested OpenGL ES apps draw too: ClassiCube reaches a generated world;
PPSSPP opens its OpenGL ES menu without a setting; VCMI draws its language page, Delta its
empty Games screen, and iDOS its DOS prompt. Phira draws and accepts touch but has missing
or wrong letters and sliding-panel trails. Phones made before 0.5.32 need **Phone > Turn on
OpenGL ES...** once, then a shutdown and a new start; new phones need no action. Only an
NVIDIA GPU and iPhone 16 with iOS 27.0.1 were tried in this pass, for 30 seconds to a few
minutes per app, only as far as [recorded](docs/compatibility.md#why-opengl-es-fails).
DevilutionX draws from 0.5.23 (a new game starts and the character walks through the town).
From 0.3.0 the window automatically sets the launch watchdog scale to 10,
from the phone's next start; osu! and RetroArch then start. One level of osu! was
finished at about 54 frames/s, by a script moving the mouse. Keys and a controller can be bound to
places on the screen ([game controls](docs/guide/game-controls.md)); no controller was tested.

## Known limits

- **Sound may come late.** Since 0.5.7 it is raised four times (`VPHONE_SOUND_GAIN`, 1 to 16), as
  iOS plays at about a twentieth of full scale; the delay has not been measured. `sound=off` on the
  machine turns the sound device off; `audiodev=<id>` picks a QEMU audio backend.
- **Camera opens but shows no picture.** Nothing feeds it frames yet.
- **Slow for a few minutes after boot.** iOS background services keep several cores busy; frame
  rates are roughly a third lower until they finish.
- **Location Services are off in a fresh image.** The phone has no GPS. **Phone > Set location...**
  turns them on and sets a position, or **Phone > Use this PC's location** sets the position Windows
  has for this PC; Weather then asks for its permission once.
- **The installer has no phone image.** It contains the emulator, not iOS. Making the phone downloads 13.5 GB,
  needs about 75 GiB free and takes about 40 minutes on the test PC, longer on a slower PC or connection
  ([where the time goes](docs/guide/phone-folder.md#how-long-it-takes)).
- **Tested by us on one PC, with an NVIDIA card.** AMD and Intel cards are known only from users' reports; see
  the [FAQ](docs/guide/faq.md#does-it-work-on-amd-or-intel-gpus). Processors without AVX (before 2011) work
  from 0.5.70 but were only simulated here ([issue 58](https://github.com/atomsprout/vphone-windows/issues/58)).
- **Microsoft Defender removed the 0.5.66 installer on one user's PC** as `Trojan:Win32/Wacatac.B!ml`
  ([issue 64](https://github.com/atomsprout/vphone-windows/issues/64)); with 0.5.71 it no longer did. The installer is not
  code-signed, so SmartScreen warns about it; see
  [Troubleshooting](docs/guide/troubleshooting.md#defender-removes-the-installer).
- **The window is drawn by a helper process.** If that helper is closed forcibly, the picture
  goes away while iOS keeps running. `vphone.cmd -Stop` still shuts it down cleanly.
- **Little long-run testing.** Two hours of scripted play in two games had no crash (0.5.59, 2026-12-21); nothing
  longer was tried.
- The Windows code in the graphics libraries is new and only partly reviewed.

## Controlling the phone from scripts

iOS in this image runs a control daemon (vphoned, from vphone-cli). QEMU exposes it on a local
TCP port, and two small clients talk to it:

- `app\vphone-ctl.ps1` (no dependencies): `-Button home`, `-Unlock`, `-Clock`, `-Screenshot f.jpg`,
  `-Stop`, `-Rpc <method> -Params '<json>'`. `-Attend` and `-Bar` open the phone's window (menu
  bar, picture, status bar); the launcher uses them.
- `app/vphoned.py` (Python): the same plus `location <lat> <lon>`, `top` (busiest processes inside
  iOS) and `methods` (everything the daemon offers).

The battery is set through QEMU's control socket, for example
`qom-set /machine/battery charge 80` and `qom-set /machine/battery connected false`.

## Getting it running

### Install and first start

There are two parts: the app, which is a normal installer, and a **phone folder** with iOS in
it, which you make once on your PC. The app does not ask for a firmware file and you never pick
one by hand: the script that makes the phone folder downloads the right firmware from Apple.
There is no ready-made phone folder to download, because it would contain Apple's iOS, which
this project may not redistribute; see
[Why there is no ready-made phone](https://atomsprout.com/vphone-windows/docs/guide/why-no-phone-image).

**What you need:** Windows 10/11 x64; a Vulkan graphics card with
`VK_EXT_external_memory_host` (tested on NVIDIA only); 16 GB RAM or more; about
75 GiB free while the phone is made (60 for the phone, 14 for the downloads). Windows 10 is unverified.

**1. Install the app.** Download `vphone-windows-<version>-setup.exe` from the
[releases page](https://github.com/atomsprout/vphone-windows/releases/latest) and run it. It is
not code-signed, so SmartScreen warns: choose "More info", then "Run anyway". It installs for
the current user, without administrator rights, to `%LOCALAPPDATA%\Programs\vphone-windows`,
and adds Start-menu shortcuts ("vphone-windows", "Phones", README, Uninstall).

**2. Make the phone folder.** Open the app and click **Make an iPhone 16**, **Make an iPhone Duo** or **Make an iPad mini**.
Nothing else has to be installed. The creation starts in the default folder, `%LOCALAPPDATA%\vphone-windows\phone`, unless
the check of the PC names a problem; a list shows its parts and about how long is left. The app downloads the firmware
from Apple (about 13.5 GB), installs iOS from it on a disk image in the emulator, and changes it so that it runs there.
On the test PC that takes 17 minutes for the download and 15 minutes for the rest (iPhone 16); the first start adds 8 minutes.

**Cancel** stops the work; start again with the same folder to go on. The downloads stay in `vphone-make-files` beside
the phone's folder for the next phone, unless **Delete the downloaded firmware afterwards** is ticked.

**3. Open the phone.** The app selects the new phone and starts it. Keep `Disk.img` (64 GB logical size, 17 to 20 GB
used at first), `nvram.bin`, `ecid`, `config.plist`, `SEPStorage` and the boot ROMs together.

The way in WSL2 that was needed before 0.6.0 is still there, as are the other options: see
[Make a phone folder](docs/guide/phone-folder.md) and [Command line](docs/command-line.md). A second PC, AMD/Intel GPUs,
other CPUs and Windows 10 remain unverified by us.

**4. Start.** Open "vphone-windows" from the Start menu. The first time, a dialog asks for the
phone folder: choose the folder that has
`Disk.img` directly inside. The choice is remembered. The first start on Windows waits for iOS
data preparation, then skips the setup assistant, and unlocks. A new phone locks itself after a
minute; press Ctrl+H to unlock, or choose **Phone > Auto-lock > Never** once.
On the test PC (i9-14900F, NVIDIA, 2026-12-24) the first start of a new iPhone 16 took 7 minutes, of an iPhone Duo 8.
Later starts of the tested phone take about a minute.

**Every day.** Start it from the Start menu. Click and drag with the mouse as a finger, type
with the keyboard. The **Phone** menu has Home, Lock / Wake, volume, Screenshot and Shut down;
**Phone > Auto-lock** offers Never / 2 / 5 minutes and takes effect within about 20 seconds.
**Phone > Background services > Fewer (no Siri, Wallet, Find My, App Store...)** applies the
trimmed service profile, keeping Weather and `com.apple.generativeexperiencesd`; **All** restores
disabled services. Both apply from the next start.
**Phone > Jailbreak > Install Irisin...** puts the Irisin package manager on the phone, after a
question; see [daily use](docs/guide/daily-use.md#jailbreak) for what was and was not checked.
**View** sets the window size. Closing the window asks, then shuts iOS down cleanly. To use
another phone, choose **Phone > Switch phone...** or run "Phones" from the Start menu; with several
phones the app shows the list when it starts. **Phone > Start another phone...** starts one more beside
it ([what that takes](docs/command-line.md#several-phones-at-once)). On an iPhone Duo,
**Phone > Fold / Unfold** (Ctrl+F) opens and closes it. From a terminal:
`vphone.cmd -VM <folder>` and `vphone.cmd -Stop` in the install folder.

**Move your phone.** Choose **Phone > Export phone...** and a new ZIP filename;
the app shuts down before export. On another PC, install the emulator and choose
**Open an exported phone...** on the first-start page, then an empty folder.
For `vphone.cmd -VM FOLDER -Export FILE.zip`, stop the phone first.
Exports contain Apple software and personal data and must not be shared or
published. Opening on a second PC remains unverified. See [Move to another PC](docs/guide/move-to-another-pc.md).

**Install an app.** Choose **Phone > Install app...**, or drag an `.ipa` onto the
window. From a terminal in the install folder, run
`python vphoned.py install APP.ipa`. Only app files that are not encrypted work.
**Phone > Apps...** lists installed apps and lets you remove them. Install progress and plain
failure reasons appear in the status bar. Dropping a file on the phone picture and the Apps
dialog are still untested by hand.

**If it does not start**

| What you see | What to do |
|---|---|
| "VM folder ... has no Disk.img" (or `nvram.bin`, `ecid`, `config.plist`) | The wrong folder was chosen, or the copy was incomplete. Run "Phones" from the Start menu, choose "Add a phone folder..." and pick the folder that contains those files. |
| "Stopped in recovery mode: this phone cannot start iOS" | The phone's disk has no iOS that can start. Make the phone again; see [recovery mode](docs/guide/troubleshooting.md#recovery-mode). |
| "already running" | An earlier phone is still running. Use Phone > Shut down, or `vphone.cmd -Stop`. |
| The phone's picture shows without its window (no frame, menus or bar) | The window's process was closed while the phone kept running. Start vphone-windows again: since 0.5.42 it opens a new window around the running phone. |
| The window stays black for more than a few minutes | Look at `qemu.err.log` and `serial.log` in the phone folder. A graphics card or driver without `VK_EXT_external_memory_host` is the usual cause. |
| `setup.sh` fails building `linux-apfs-rw` with "No targets specified and no makefile found" | Newer WSL can mount `/lib/modules/<release>/build` with only `include/` and no Makefile. Upstream checked only whether the directory exists; nothing was missing or deleted on the machine. Make a phone folder with [this project's copy of vphone-linux](https://github.com/atomsprout/vphone-windows/tree/main/vphone-linux): it builds against Microsoft's kernel source when that Makefile is absent. |
| `create-vm.sh` stops at `prepare` with a GPU driver error ("cannot be extracted with a temporary VM yet" or "is incomplete or invalid") | The vphone-linux checkout is too old, or the extracted driver folder is missing a file. Use this project's copy of vphone-linux and update it; see [Troubleshooting](https://atomsprout.com/vphone-windows/docs/guide/troubleshooting). |
| usbip is missing, or restore hangs with "Unable to send data to ASR" | Update the app and this project's sources. Setup now finds Ubuntu's usbip through the linux-tools symlink. The maker stops leftover USB helpers in all running WSL distributions; they share one network and kernel. See [Troubleshooting](docs/guide/troubleshooting.md). |
| Anything else | Ask on [Discord](https://discord.gg/eGzEaP6TzR) or open an [issue](https://github.com/atomsprout/vphone-windows/issues), with those two log files. |

Once running, the app contacts GitHub once per start to check for a newer version (see
[What works](#what-works)). To update, shut the phone down and run the newer installer over the old
one: the app is replaced, the phone folder is not touched and is not made again (see
[Update](docs/guide/install.md#update)). The source of the emulator and of the two graphics libraries is
attached to each release as `<component>-<version>-source.tar.gz`.

### Build from source

The Windows sources are pinned submodules under `external/`; no patches are needed.
Allow about **7 GB for source plus build** (excluding tools, packaging output and the phone
image), and **some tens of minutes the first time; later builds only redo what changed**.
The release build and installer were verified on Windows 11 on 2026-12-06.
See [docs/build.md](docs/build.md) for the full guide, options and troubleshooting.

**1. Install tools.** Install MSYS2 and Rust through Windows rustup, and install NSIS
if you want an installer. Open **MSYS2 CLANG64** from the Start menu, not Git Bash
or PowerShell. Run `pacman -Syu`, reopening CLANG64 and repeating if requested,
then install the [packages in step 1](docs/build.md#step-1-install-tools). In CLANG64:

```bash
export PATH="$(cygpath -u "$USERPROFILE")/.cargo/bin:$PATH"
```

```bash
rustup toolchain install nightly-2026-11-03 --profile minimal
```

```bash
rustup target add --toolchain nightly-2026-11-03 x86_64-pc-windows-gnullvm
```

The prerequisite list has only been used on a machine that already had everything
installed. If a step fails because a package is missing, open an
[issue](https://github.com/atomsprout/vphone-windows/issues) with the missing package name.

**2. Get the source.** In CLANG64, from the directory where you want the checkout:

```bash
git clone https://github.com/atomsprout/vphone-windows.git
```

```bash
cd vphone-windows
```

```bash
git submodule update --init --depth 1
```

**3. Build.** At the repository root in CLANG64:

```bash
bash build/build.sh
```

The result is `_work\out\qemu-release\qemu-system-aarch64.exe`.
Use `--debug` for assertions, or `--out /d/builds/vphone` for another output directory.
The output path must have no spaces and must be outside `external/`.

**4. Run without installing.** Open **Windows PowerShell**, change to the same repository
root, and replace the example phone folder with yours:

```powershell
.\app\vphone.cmd -VM "C:\vphone\ios27"
```

This uses the freshly built release executable. Building it does not make a phone;
make one with the installed app, or build the maker too ([maker/README.md](maker/README.md)).

**5. Make the installer.** With NSIS installed, in **Windows PowerShell** at the repository
root (set `MSYS2_ROOT` to your MSYS2 installation if it is not `D:\msys64`):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File installer\build.ps1
```

It needs the maker built first (`bash maker/build.sh`, [how](maker/README.md)). The portable folder, installer and source archives go under `dist/`; the version
comes from `app/VERSION`. For custom or debug executables, pass `-Qemu` to the launcher
and installer as described in the [full guide](docs/build.md).

## Repository layout

| Path | Contents |
|---|---|
| `app/` | Windows launcher (`vphone.cmd`, `vphone.ps1`), control tools (`vphone-ctl.ps1`, `vphoned.py`), packaging script (`package.ps1`) |
| `installer/` | NSIS installer script and build script |
| `build/` | Unified build script and build instructions |
| `external/` | Pinned atomsprout forks: QEMU, reims-vgpu and metal2vulkan |
| `maker/` | Makes a phone on Windows without WSL |
| `vphone-linux/` | Copy of vphone-linux (MIT): the other way, in WSL2, and scripts that `maker/` shares |
| `experiments/E-graphics-port` | Graphics port notes |
| `experiments/F-native-build` | Native QEMU build and audio notes |
| `experiments/G-vk-hostptr-probe` | Probe: importing shared-section memory into Vulkan |
| `tools/` | Benchmark (`bench.py`) and per-thread CPU use (`thread-cpu.ps1`) |
| `docs/experiment-log.md` | The experiment log: methods, measurements and conclusions |
| `docs/research-*.md` | Research notes and the early plan |
| `docs/` | Guides, reference, roadmap, licensing notes and images; index in [docs/README.md](docs/README.md) |
| `AGENTS.md` | Working rules for coding agents and contributors |
| `website/` | English Docusaurus site, home-page video, blog and site images; build guide in [docs/site.md](docs/site.md) |

## Roadmap

The plan, with what is realistic and the open tasks, is in [docs/ROADMAP.md](docs/ROADMAP.md). Every release is in the
[changelog](CHANGELOG.md). The main steps so far:

| Versions | What came |
|---|---|
| 0.1 to 0.2 | iOS in a Windows window with GPU rendering, sound and touch; installing unencrypted apps |
| 0.3 to 0.4 | A button that makes the phone, prebuilt tools, moving a phone to another PC |
| 0.5.0 to 0.5.9 | The window no longer freezes, game controls, iPhone Duo with folding, more PCs |
| 0.5.10 to 0.5.31 | Faster making of a phone, iPad mini, Jailbreak menu, crash records, AMD and Intel workarounds |
| 0.5.32 to 0.5.43 | OpenGL ES apps draw, safe mode, SSH and tweaks |
| 0.5.50 to 0.5.63 | iPhone 16 device frame, Flutter colours, stability, a slightly faster emulator |
| 0.5.64 to 0.5.67 | Making a phone: from 56 minutes without the downloads to 23 (iPhone 16), first start from 10 to 7 |
| 0.5.68 to 0.5.71 | iOS is reachable at every start; several phones at once; processors without AVX; a second phone by copying |
| 0.6.0 | Making a phone on Windows alone, without WSL, in about 40 minutes with the downloads |

**Next:** the reports from users' PCs, now that making a phone needs nothing but the app, and an installer that
Windows trusts.

Not planned: Apple ID sign-in, the App Store and iMessage. A virtual phone does not pass
Apple's device check and no workable route is known.

Installing is for app files that are not encrypted. App Store downloads are protected by
FairPlay and this project does not remove that.

## Legal

- No Apple files are distributed. Firmware is downloaded from Apple by the user.
- No App Store and no Apple ID sign-in.
- The code written for this repository is MIT-licensed ([LICENSE](LICENSE)). Changes in the
  forks under `external/` keep those projects' licences; see
  [docs/LICENSING.md](docs/LICENSING.md).

## Credits

This builds directly on [vphone-linux](https://github.com/YahiaAngelo/vphone-linux) and its QEMU
fork, [vphone-cli](https://github.com/Lakr233/vphone-cli),
[reims-vgpu](https://github.com/steelbrain/reims-vgpu) and
[metal2vulkan](https://github.com/steelbrain/metal2vulkan), and on QEMU.

Thanks to weishu ([@weishu1024](https://x.com/weishu1024)) for the many discussions we had early on, and for the insights and ideas that came from our discussions.

Thanks to [CLANKAK-DEV](https://github.com/CLANKAK-DEV) for [pull request 4](https://github.com/atomsprout/vphone-windows/pull/4), and to [reiasu2](https://github.com/reiasu2) for the detailed report in [issue 3](https://github.com/atomsprout/vphone-windows/issues/3) behind it. Together they led to the 0.5.1 fix for processors with fewer than eight usable threads.

Thanks to everyone whose pull requests are in the app: [CLANKAK-DEV](https://github.com/CLANKAK-DEV),
[R316N-BD](https://github.com/R316N-BD), [omgelf](https://github.com/omgelf),
[MarcBlattmann](https://github.com/MarcBlattmann), [aristache-labs](https://github.com/aristache-labs) and
[bboytech](https://github.com/bboytech), and to all who report issues with logs.
