# Changelog

## Unreleased

### Changed

- On hybrid CPUs with fewer than `Smp + 2` performance-core threads (for example 4P + E/LP-E chips),
  the launcher now uses tiered placement instead of pinning the whole QEMU process to the
  performance cores: guest AP vCPU threads (`CPU 0..N-1/TCG`) and the QEMU main thread are given
  performance-core CPU Sets, while graphics (`reims-vgpu`/`metal2vulkan`), I/O and SEP threads stay
  unpinned on cores sharing the performance-core last-level cache. Whole-process pinning is kept
  when performance cores have room (`>= Smp + 2`) or when `-Extra` overrides machine/CPU/thread
  naming options. `-AllCores` still disables pinning.

## 0.5.2 — 2026-12-07

### Added

- **Phone > Game controls** turns keys and a game controller into touches. A profile is a small text
  file that says which key presses which place on the screen; two examples are included, and
  **Show mouse position** gives the coordinates. See the
  [guide](docs/guide/game-controls.md).
- **View > Rotate left / Rotate right** (Ctrl+Left, Ctrl+Right) turns the picture for a game that
  draws in landscape, and the window takes the new shape. iOS itself is not told to turn.
- More than one finger: hold Ctrl and drag to pinch. Keys, controller and mouse together can hold up
  to four fingers.

### Measured

- osu! 2026.1204.0, a Metal game, in landscape: its 2:05 tutorial level was finished with an accuracy
  of 97.65% and a longest combo of 72. A script moved the real Windows mouse after the level's note
  file, so this shows that touches arrive in time, not how it feels to play. 54 frames per second in
  the median second, 49.7 on average, 25 in the slowest. Left alone, the same level ran at about 60.
  See [compatibility](docs/compatibility.md).

### Verified (one machine, i9-14900F, NVIDIA, Windows 11)

- On a running phone, before packaging, with the same source: rotation both ways, clicks in landscape,
  pinch zoom and a WASD stick in Maps, a mapped key that pressed osu!'s retry button, Reload, Edit and
  Show mouse position.
- The installer replaced 0.5.1, brought the example profiles and started an existing phone. Both
  examples loaded, Edit copied one into the phone folder, and the rotation menu was accepted.
- RetroArch 1.21.0: its menu answers to taps. Four taps, sent through QEMU, each opened what they should.
  0.3.0 had recorded that taps did not register; the cause of the difference was not looked for. No
  core was run.
- Automatic checks: the five unit tests of the key mapping and the two scripts in `app/tests`. The
  other tests of the graphics library do not compile on Windows.
- Not verified: a real game controller (none was available), a touch screen on the PC, and any game
  other than osu!. Not repeated for this release: making a phone, export and import.

Known: on its first start after installing, osu! still showed a black screen after about 45 seconds and
drew later. A few white specks appear in its artwork.

Known: Maps, reported for 0.5.0 as black on its first opening after a start, drew at once in one new
try. It does not happen every time.

## 0.5.1 — 2026-12-07

### Fixed

- The phone starts on processors with fewer than eight usable threads. The launcher gave it eight
  guest CPUs in every case; with fewer host threads than that, iOS stood on a black screen for ten
  minutes and more ([issue 3](https://github.com/atomsprout/vphone-windows/issues/3), an Intel Core
  Ultra with four performance cores). Without `-Smp`, the default is now the number of threads QEMU
  may use when that is lower than eight, and never fewer than two: performance-core threads on a
  hybrid processor (contributed in
  [pull request 4](https://github.com/atomsprout/vphone-windows/pull/4) by CLANKAK-DEV, with thanks),
  otherwise all threads.
- `-AllCores` now also turns off QEMU's own placement on performance cores (`VPHONE_CPUS=all`).

Reproduced on the i9-14900F by holding QEMU to four performance cores without their second threads:
with four guest CPUs the phone was unlocked after 35 and 33 seconds in two starts; with eight, in one
start, it was not up after 20 minutes, and answered 19 seconds after the limit was lifted.

### Changed

- The emulator computes SHA-256, which iOS uses to check signatures and data, with the host
  processor's SHA instructions where it has them. One round instruction took 4.8 ns instead of
  8.7 ns, and the results matched QEMU's C code for one million random inputs. Nothing a person
  notices became faster: installing osu! over itself took 21.3 and 18.5 seconds, and 20.5 and 17.2
  with 0.5.0.

### Tried and left out

- Letting an idle guest CPU watch for work for 50 microseconds before it sleeps. Opening apps was
  not faster and the idle phone used more of the host processor.

Opening an app is not faster on the test machine. In the 0.5.0 profile the emulator's own code has no
single large item left: address translation is 11%, spread over many functions, and the translated
iOS code itself is 58%. The aim of 2.5 seconds for opening an app again was not reached.

### Verified (one machine, i9-14900F, NVIDIA, Windows 11)

- The installer replaced 0.5.0 and started an existing phone with eight guest CPUs as before; the
  control service answered after 28 seconds.
- Settings, Safari and Calendar opened and drew. Chosen in the menu: screenshot, pause and continue,
  Home. During 10 seconds after the start the window answered within 33 ms.
- With four guest CPUs on four cores, Settings, Safari and Calendar opened and drew too.
- Not repeated for this release: making a phone, export and import.
- Not verified: a machine that really has fewer than eight usable threads, and the start with fewer
  than four guest CPUs.

## 0.5.0 — 2026-12-07

### Fixed

- The window no longer freezes. It asked iOS questions on its own thread and waited for the
  answers, so the menu was dead while the phone was busy, most of all just after a start. All
  requests, including the menu actions, now run in the background. Measured by sending the
  window a message every 10 ms during a start: 0.4.1 was frozen for 48.8 of 75 seconds, up to
  5 seconds at a time; this version for 0.03 of 80 seconds.

### Added

- **Phone > Pause** (Ctrl+P) stops the whole phone and continues it later from the same picture.
  Paused, the emulator used 0.02 processor cores and kept its memory. Longer pauses than three
  minutes have not been tested.
- Developer tools: repeated launches in `tools/bench.py`, `tools/ab.py` to compare builds over
  several starts, and `tools/profile-cpu.py`, a sampling profiler that needs no administrator.

### Changed

- QEMU is built with a profile of its own use (PGO). Functions that run often are laid out and
  inlined accordingly. The difference in opening apps was within the noise between starts; see
  [benchmarks](docs/benchmarks.md#opening-apps-with-041-and-with-the-profiled-build).
- Graphics pipelines used before are prepared at the next start. This existed but never ran for a
  phone started from the Start menu. No difference in speed was measured.

### Measured

- Where the time goes while an app is opened again and again: 58% in translated iOS code, 11% in
  address translation, 6% in locks and waking threads. Details in
  [benchmarks](docs/benchmarks.md#where-the-guest-cpus-time-goes-while-opening-an-app).

### Verified (one machine, i9-14900F, NVIDIA, Windows 11)

- The installer replaced 0.4.1 and started an existing phone. During the 70 seconds from 12 seconds
  after the start, the window always answered within 30 ms.
- Chosen in the menu: volume, screenshot, lock and Home, pause and continue, shut down. The Apps
  list, opening an app from it, and shutting down a paused phone were checked with the same
  window code before packaging. Settings, Calendar and Safari opened and drew.
- Not repeated for this release: making a phone, export and import, installing an `.ipa`.

Known: **Phone > Mute** reports an error on the test phone; the same request sent without the
window fails in the same way.

Known: Maps stayed black the first time it was opened after a start, and drew normally after it was
ended and opened again. The emulator of 0.4.1 did the same with the same phone.

## 0.4.1 — 2026-12-07

### Changed

- Auto-lock is left as iOS has it. A new phone locks itself after a minute, like a real one.
  0.3.3 and 0.4.0 tried to set it to Never at the end of the first start, but iOS could discard
  that, and 0.4.0 kept unlocking the phone during the first session. Both are removed.
- When the phone is locked, the status bar says **Locked: press Ctrl+H to unlock**.
- To keep the screen on, choose **Phone > Auto-lock > Never** once. It stays after a restart.

The WSL tools archive is unchanged; the maker downloads it from the 0.4.0 release.

### Verified (one machine, i9-14900F, NVIDIA, Windows 11)

- A new phone finished its first start in about 13 minutes, locked itself about two minutes
  later, and the status bar said so. **Phone > Home** (Ctrl+H) in the menu unlocked it.
- Settings > Display & Brightness > Auto-Lock > Never, chosen in iOS on that phone: it took effect
  after going back one page, the phone was not locked two minutes later, and the setting was
  still there after a restart.
- **Phone > Auto-lock > After 5 minutes**, chosen in the menu, was still set after a restart
  (tested with an earlier build of 0.4.1 that has the same menu code).

### Not verified

- The other limits listed for 0.4.0 still apply.

## 0.4.0 — 2026-12-07

### Added

- The maker creates its own Ubuntu 26.04 WSL2 environment, named `vphone-make`.
  No setup of the user's own Linux distributions is needed.
- Prebuilt tools for Ubuntu 26.04 x86-64, made by `setup/prebuilt.sh` in the
  vphone-linux fork. The archive contains no Apple software.
- APFS modules for WSL kernels 6.18.58.1, 6.18.54.1, 6.18.33.2, 6.6.114.1 and
  6.6.87.2. Setup builds a module when no matching module is available.
- **Phone > Export phone...**, **Open an exported phone...** and `-Export` for
  moving a phone to another PC. An exported phone contains Apple software and
  personal data; it must not be shared or published.
- [Source-only research on making a phone without WSL](docs/research-no-wsl.md).

### Changed

- The default maker downloads tools instead of compiling them on Ubuntu 26.04
  x86-64 with a matching module. `-Build` compiles instead; `-Tools` selects a
  local archive. `-Distro` explicitly selects an existing distribution.
- Allow 150 GiB free when making the phone and environment on one drive:
  80 GiB for the environment and 70 GiB for the Windows phone destination.
- **Phone > Auto-lock** now takes effect within about 20 seconds instead of from the next start.
- After a new phone's first start, the window unlocks the phone again when it locks itself.
  Before, it went dark after a minute and stayed dark. Auto-lock Never still counts from the
  next start, so in that first session the screen goes dark about once a minute for some
  seconds, and **Lock** does not hold.
- The maker makes WSL give back its memory before it reports that the phone is ready. Without
  this, a phone started right after the copy failed once with "Insufficient system resources".
- **Remove the build environment afterwards (frees about 60 GB)** or
  `-RemoveDistro` removes `vphone-make` after a successful copy. The user's own
  distributions are not removed. See the [guide](docs/guide/phone-folder.md).

### Verified (one machine, i9-14900F, NVIDIA, Windows 11, WSL2 kernel 6.18.58.1)

- The maker made a phone from nothing in its own new `vphone-make` environment, with the
  prebuilt tools from a local file, in one uninterrupted run of about 2 hours 11 minutes:
  tools and packages 47 seconds (about 20 minutes when compiling), firmware download,
  restore and patching 2 h 06 min 52 s, copy and check 2 min 53 s.
- The installed 0.4.0 started that phone; it finished the first start by itself in about
  13 minutes.
- Export of a set-up phone: 7 minutes, a 13 GB file. Import: 3 min 40 s. The imported phone
  started to the home screen on the same machine. This used the command-line script.
- **Phone > Auto-lock**: 2 minutes, 5 minutes and Never, chosen in the menu; the phone
  reported each new value within about 20 seconds.
- The installed maker downloaded the tools from this release, checked them and prepared a new
  environment: 1 min 46 s for the download, 45 seconds for the packages. That run was cancelled
  when the firmware download began.
- `-RemoveDistro` removed `vphone-make` after the copy and left the other distributions alone.
- The two fixes above, with another new phone made in an existing distribution: the maker waited
  for the memory, the phone started at once, finished its first start in about 13 minutes and
  still answered ten minutes later. In 30 screenshots taken over those ten minutes, 5 were
  dark and 2 could not be taken.

### Not verified

- Moving and opening a phone on a second PC.
- AMD/Intel GPUs, other CPUs and Windows 10.
- The four non-current kernel modules were built but not loaded.
- The installer is not signed.
- The export and import dialogs were not clicked by hand.

## 0.3.3 — 2026-12-07

### Fixed

- Fork: setup now finds Ubuntu's usbip through the linux-tools directory symlink.
  The old search missed it on every clean Ubuntu install, preventing restore for new users.
  Setup stops with a clear message if there is no working usbip.
- The maker stops leftover usbip-autoattach.sh and usbmuxd-32k helpers in every running
  WSL distribution before making the phone and before copying it. All WSL2 distributions
  share one network and kernel; helpers in another distribution could take the phone's USB
  device and break the restore.
- Fork: downloads of Swift, rustup, the SSH ramdisk and the release bundle are retried
  and resumed. Restore is tried up to three times. A failure
  reported by the device stops the restore attempt instead of leaving it waiting indefinitely.

### Changed

- The first start is always left to Windows with `create-vm.sh --no-first-boot`.
  The window waits for iOS data preparation, skips the setup assistant, unlocks, and sets
  Auto-lock to Never from the next start.
- The maker copies Disk.img as a sparse file: 64 GB logical size, but only the used part
  takes space. It compares nvram.bin, ecid and config.plist completely, checks the disk
  size and compares 256 sampled 1 MB places in the disk image, rather than the whole disk.
- The maker shows elapsed times for steps. `app\vphone-make.ps1 -Distro NAME` selects a WSL
  distribution; without it, the default distribution is used.
- **Phone > Background services > Fewer (no Siri, Wallet, Find My, App Store...)** applies
  the trimmed service profile, keeping Weather and `com.apple.generativeexperiencesd`.
  **All** restores disabled services. Both take effect from the next start.

### Verified (one machine, i9-14900F, NVIDIA, WSL2 kernel 6.18.58.1, fresh Ubuntu 26.04)

- On 2026-12-07, the maker made a phone from nothing on newly installed Ubuntu 26.04 that
  had never been used. It was stopped and resumed several times while the problems above
  were found and fixed. This was not one uninterrupted run.
- Installing packages and building tools took about 20 minutes. Final resumed run:
  setup check 2 min 24 s; restore plus firmware install 1 h 43 min 52 s;
  copy and check 4 min 21 s.
- The window finished the new phone's first start by itself: iOS prepared its data, the setup
  assistant was skipped and the home screen appeared about 13 minutes after the start (it took
  about 45 minutes for the 0.3.2 test phone). Most app icons appeared as grey squares for
  the first minutes. Auto-lock Never was stored and applies from the next start.
- **Background services > Fewer**, chosen in the menu: 5 disabled services became 141, and the
  phone started normally with them; **All** was chosen afterwards.
- The 0.3.3 installer was installed and started the new phone: home screen with all icons,
  Auto-lock Never in effect. QEMU and the graphics libraries are the 0.3.2 builds; their
  pinned sources did not change.

### Not verified

- One uninterrupted run from start to finish.
- The copied folder on a second PC; AMD/Intel GPUs and other CPUs.

## 0.3.2 — 2026-12-06

### Fixed

- **Make a phone folder...** now always uses this project's vphone-linux fork and updates it
  before each run. An original checkout in `~/vphone-linux` is left alone; the fork then lives
  in `~/vphone-linux-atomsprout`. Before, an existing old checkout was used as it was and failed.
- Fork: `create-vm.sh` detects an incomplete GPU driver folder and extracts it again
  ("The GPU driver ... is incomplete or invalid").
- A phone whose first start did not finish in WSL now finishes it on Windows: the window waits
  for iOS to prepare its data, then skips the setup assistant. The phone-folder script
  continues to the copy when only that WSL first start fails.
- The first-start page links to the install guide on the new site.

### Verified (one machine, WSL2 kernel 6.18.58.1, Ubuntu 26.04)

- The fork's `setup.sh` ran end to end from a fresh clone in 21 minutes, with system packages
  and the Swift toolchain already installed; the APFS module loaded.
- The fork's `create-vm.sh` built a new phone from `sanity` through `cfw` (restore and
  firmware install) in about 1 hour 50 minutes with the firmware already downloaded. Its last
  step, the first start inside WSL, stopped in the graphics library with WSL's software Vulkan
  driver (llvmpipe). The folder was copied to Windows, where the first start completed
  (about 45 minutes) and the phone reached the home screen after the setup assistant was
  skipped through the control channel.

### Not verified

- The new first-start handling in the window and the changed phone-folder script were not run
  end to end; the steps they automate were done by hand as described above.
- A first run on a clean Ubuntu, and the repair of an incomplete GPU driver on a real case.

### Documentation and site

- Docusaurus site under `website/`, English only: a fuller Getting started (requirements,
  install, why there is no ready-made phone, make a phone folder, first start, daily use,
  install apps, troubleshooting, FAQ), how it works with diagrams, a website build guide, two
  blog posts, and a home page with a video. `AGENTS.md` for contributors and coding agents.

## 0.3.1 — 2026-12-06

- Build from the pinned atomsprout forks under `external/` with `build/build.sh`;
  optimized and assertions-enabled builds keep output outside the submodules.
- Packaging and the launcher default to `_work/out`, with legacy executable fallbacks.
  Source archives use submodule commits. Old patches and build scripts are removed.
- New phone folders use atomsprout/vphone-linux branch `vphone-windows`, with pinned
  smaller forks and the WSL Makefile detection fix. Existing checkouts stay as is.
- Build instructions, licensing notes and both READMEs describe the fork layout and
  correct the earlier explanation of the linux-apfs-rw setup failure.

## 0.3.0 — 2026-12-06

### Added

- First-start **Make a phone folder...** button: drives WSL2, resumes completed steps and
  shows a live log. It grants the Linux user password-free sudo for the run and removes it after.
- **Phone > Auto-lock**: Never / 2 / 5 minutes; applies from the phone's next start.
- `tools/try-app.py`, `tools/crash-summary.py` and [app/game compatibility results](docs/compatibility.md).

### Changed

- Install progress and plain failure reasons appear in the status bar.
- SpringBoard's `FBLaunchWatchdogScale` is set to 10 automatically, from the phone's next
  start, so the launch watchdog gives slow-starting apps more time.
- The 0.4 and 0.5 plans follow the compatibility results: measure actual play, investigate
  system OpenGL ES, then RetroArch touch and the remaining input and sound work.

### Found

- All ten tested unencrypted apps installed. Metal apps drew correctly as far as tested,
  including RetroArch through MoltenVK. OpenGL ES apps failed; the two SDL2 black screens
  likely have the same cause, but that is unconfirmed. No missing Metal feature was found
  in the two Metal apps tested.
- The watchdog killed RetroArch and osu! before the scale change; both then started.
- Menus ran at 40–100 frames/s; speed was not the first blocker. RetroArch menu taps did not
  register. Gameplay speed remains unknown.
- Upstream `setup.sh` checked only whether `/lib/modules/<release>/build` exists.
  Newer WSL can mount it with only `include/` and no Makefile, causing linux-apfs-rw
  to fail with "No targets specified and no makefile found". Nothing was missing or
  deleted on the machine. Making a phone folder with this project's vphone-linux
  fork avoids this: it builds against Microsoft's kernel source when the Makefile
  is absent.

### Not done

- No osu! song or RetroArch core was run; none of the tested apps was played through.
- Only steps 1–4 of the phone-folder button were exercised on the test machine. The
  multi-hour build and the copy were not run through the button.
- Testing with an AMD graphics card or a CPU without efficiency cores: no such hardware
  was available. Dropping a file on the phone picture and the Apps dialog remain untested by hand.

## 0.2.0 — 2026-12-06

### Added

- Install apps from **Phone > Install app...** or by dropping an `.ipa` onto the window,
  the phone picture included. Only app files that are not encrypted work.
- **Phone > Apps...** lists installed apps, opens them and asks before removing them.
- Performance-core pinning by default; `-AllCores` uses all host cores.
- `vphoned.py services`, `install`, `apps`, `uninstall`, `put` and `get` commands.
- `tools/bench.py` measures idle CPU, app launches and scrolling; `docs/benchmarks.md`
  records results and comparisons.
- The QEMU patch names its threads on Windows; `tools/thread-cpu.ps1`
  reports CPU time by thread name.

### Changed

- The packaged QEMU uses the original optimized build script (now replaced by `build/build.sh`), a separate `build-opt`
  directory with `-O3 -DNDEBUG -DG_DISABLE_ASSERT`. Use the normal build when chasing a bug:
  assertions are off in the packaged build.

### Measured

- With `tools/bench.py`, from the launch call six minutes after boot, trimmed services and performance-core pinning: apps appear in about 3.5–5 s, scrolling is about 70 frames/s, idle is 0.4–0.6 host cores (0.58–0.69 before). Earlier figures used a different method: from a tap, early after boot, default services, no pinning. It remains slow compared with a real phone and slower in the first minutes after boot.
- Repeat launches are about 7% faster with the optimized build (3.3 versus 3.5 s); first launches and scrolling show no difference outside noise.
- Launches are a serial chain in the guest (2.4 of 8 guest CPUs busy) and do not respond to host settings; graphics threads use under 5% of host CPU.

## 0.1.1 — 2026-12-05

Makes the first start understandable. No change to the emulator.

### Added

- First start shows a page that says what a phone folder is, links to the step-by-step guide and
  to Apple's firmware file, and has the button to choose the folder. Before, only a bare folder
  picker appeared.
- A folder without `Disk.img`, `nvram.bin`, `ecid` or `config.plist` is refused with a message
  that says what is missing, instead of failing later.
- README (English and Chinese) and the site have a step-by-step setup guide with the firmware
  addresses, daily use and a troubleshooting table.

## 0.1.0 — 2026-12-05

First release. iOS 27.0.1 boots to the home screen on native x86-64 Windows with GPU rendering,
in one window with a menu bar and a status bar. There is an installer for the emulator; the phone
image is still made by the user.

### Added

Emulator and graphics:

- Native Windows build of the `qemu-vphone` fork (patch against `be35519`):
  - Linux-only code paths made portable.
  - Guest RAM allocated as a pagefile-backed section so the graphics library can map it again.
  - Automatic placement on performance cores and opt-out of power throttling.
  - `apple-gfx` passes the RAM section handle to the graphics library on Windows.
- Windows host support for the reims-vgpu and metal2vulkan forks (patches): memory views over the
  guest RAM section, Win32 Vulkan surface, threads, clocks. Builds for
  `x86_64-pc-windows-gnullvm`.
- QEMU device `virtio-vsock-user-pci`: relays a local TCP port to guest vsock ports, so the
  control daemon inside iOS (vphoned) is reachable on Windows.
- QEMU device for the Apple virtual-platform power source (PCI 106b:1a07). iOS shows a battery
  level; charge and connection can be changed at run time (`/machine/battery`).
- A virtio sound device on the machine; iOS plays sound through it. Machine options `sound=off`
  and `audiodev=<id>`.

The phone window:

- One window: a menu bar on top, the iPhone picture, and a status bar at the bottom. It appears
  as soon as the phone starts.
- Phone menu: Home (Ctrl+H), Lock / Wake (Ctrl+L), Volume up (Ctrl+Up), Volume down (Ctrl+Down),
  Mute (Ctrl+M), Screenshot (Ctrl+S), Open screenshot folder, Shut down.
- View menu: Actual size, 75%, 50%, Fit to screen. The window can be resized and the picture
  scales with it. It opens at a size that leaves part of the screen free.
- Help menu: Website, Discord, Telegram, Report a problem, Check for updates, About.
- The status bar shows what iOS is doing ("iOS is starting", "Ready"), the result of an action
  (the volume level, the path of a saved screenshot) and the current zoom.
- Closing the window asks, then shuts iOS down cleanly.
- New-version check: when the window opens it asks GitHub's public release list once whether a
  newer version exists and, if so, shows "Version X is available" as a link in the status bar.
  Help > Check for updates does the same on demand. Nothing is sent except that request.
- An icon (`app/vphone.ico`, drawn by `installer/make-icon.ps1`) for the window, the taskbar, the
  shortcuts and the installer.

Launcher, tools and packaging:

- Launcher `app/vphone.cmd` / `app/vphone.ps1`. It waits for iOS, sets the clock and unlocks.
  `vphone.cmd -Stop` shuts iOS down cleanly. Switches `-Gui` and `-ChooseVM`; the chosen VM
  folder is remembered in `%APPDATA%\vphone-windows\vm-folder.txt`.
- `app/vphone-ctl.ps1` and `app/vphoned.py`: buttons, unlock, clock sync, screenshot, location,
  process list, shutdown. `vphone-ctl.ps1 -Attend` / `-Bar` opens the phone window.
- `app/package.ps1`: makes a self-contained portable folder (the QEMU build, its DLLs and the
  launcher) that runs without MSYS2.
- A Windows installer, `vphone-windows-<version>-setup.exe`, built by `installer/build.ps1` from
  the NSIS script `installer/vphone-windows.nsi`. The version comes from `app/VERSION`. It
  installs per user without administrator rights to `%LOCALAPPDATA%\Programs\vphone-windows` and
  adds Start-menu shortcuts. It contains the emulator, not iOS.
- Boot script and QMP helpers under `experiments/H-native-boot` (tap, swipe, screenshot,
  frame-rate sampling), and benchmark and profiling helpers (`bench.sh`, `abtest.sh`,
  `sampler.py`, `stacks2.py`).
- Experiments: TCG benchmark on Windows, Vulkan host-pointer import probe.
- English and Simplified Chinese READMEs; experiment log.
- The project site, <https://atomsprout.com/vphone-windows/>.

### Verified on one machine (RTX 4080 SUPER, Windows 11)

- Boot to the lock screen in about a minute; unlock; Settings; Safari loading real pages.
- Mouse input on the phone window, verified by a person; keyboard input.
- Clean shutdown in about 20 seconds; lock and wake; volume buttons.
- Weather app and widget with live data (after turning Location Services on and setting a
  location); Calendar widget; video playback in Safari; Camera opens (no picture).
- Sound heard by a person.
- Scrolling Settings averages about 59 frames per second once the phone is idle after boot,
  measured with the graphics library's own frame counter. Cold app launches take 10–15 seconds
  at 12–19 frames per second.

### Known limits

- Sound is quiet; the volume is not tuned yet.
- Camera shows no picture.
- The installer has no phone image. VM images are still made in WSL2.
- The window is drawn by a helper process. If that helper is closed forcibly, the picture goes
  away while iOS keeps running; `vphone.cmd -Stop` still shuts it down cleanly.
- Tested on one machine only; no long-run stability testing.
