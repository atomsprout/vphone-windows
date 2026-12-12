---
title: Roadmap
---


Three goals, in this order of importance:

1. **Speed.** Today the phone works and is slow.
2. **Install other apps** from `.ipa` files. Done in 0.2 for files that are not encrypted.
3. **Run common games.**

One thing comes before all three now: **getting a phone made at all.** The reports after 0.3.1
were all about the phone-creation step, so the next two versions are about setup. Speed and
games follow, unchanged in content.

Each milestone below is a version with a goal, a way to tell it is done, and a list of open
tasks. Dates are not promised. Tick marks show what is done.

## Where it stands (0.5.31, 2026-12-12)

What there is now, beside the numbers below (which are from 0.5.10 and were not measured again):

- Three devices from the first page: iPhone 16, iPhone Duo and iPad mini (iPadOS 27.0.1, since
  0.5.20). On the iPad mini, 46 of 49 apps that were tried drew their screen
  ([compatibility](compatibility.md#on-the-ipad-mini)).
- **Phone > Jailbreak** installs and removes the Irisin package manager (0.5.25); no package was tried.
- A restart from inside iOS brings the phone back (0.5.26).
- **View > Rotate** turns an iPad mini to real landscape (0.5.28): iOS is told that the device was
  turned. Pressed by hand on an iPad mini on 2026-12-11: the window and iPadOS turned together.
  An iPhone 16 and taps in the turned window are not checked yet.
- A crash of the emulator leaves a record in `qemu.err.log` and a small dump file, and
  **Help > Save logs for a report...** collects both (0.5.29). Tried with a crash made on purpose;
  the first real one came back the same day from a Radeon RX 9070 and showed a fault in AMD's
  driver while it compiles a compute shader. 0.5.30 adds the shader's name to the record.
- Graphics cards: only NVIDIA is tested here. Radeon RX 9000 cards reach the Home Screen with blocks
  of noise in the picture and can hang there; on an RX 9070 the emulator is ended by a fault inside
  AMD's driver about 70 seconds after a start ([issue 12](https://github.com/atomsprout/vphone-windows/issues/12)).
  On an Intel card the graphics
  library works on copies of the phone's memory since 0.5.27, after a report from an Arc A770
  ([issue 40](https://github.com/atomsprout/vphone-windows/issues/40)); not run here on an Intel card.
- Issues: on 2026-12-11 every open issue was answered and ten were closed. Eight are open and wait
  for their reporters: 5, 12, 13, 38, 39, 40, 42 and 43.


Numbers from an iPhone 16 on the one test machine (i9-14900F, NVIDIA, 8 guest CPUs):
`tools/bench.py`, six minutes after boot, trimmed services, QEMU pinned to performance cores.
Launches are timed from the control call, without the tap animation. Earlier figures used a
different method: from a tap, early after boot, default services and no pinning.

| | Today |
|---|---|
| Boot to home screen | about 1 minute |
| App appears after the launch call | about 3.5–5 seconds |
| Launch again, five-app mean | about 3.5 seconds normal; 3.3 optimized |
| Scrolling in an app that is already open | about 70 frames per second |
| Guest CPU use while an app opens (separate profile) | 2.4 of 8 guest CPUs |
| Host CPU used while idle on the home screen | 0.4–0.6 cores with trimmed services (0.58–0.69 before) |
| Making the phone image | Made from nothing on fresh Ubuntu 26.04 through stopped and resumed runs; [conditions and times](guide/phone-folder.md) |
| Apps | All ten tested unencrypted `.ipa` files installed; results and limits in [compatibility.md](compatibility.md) |

The phone is slow compared with a real phone, and slower in the first minutes after boot.
The launch range is approximate: Settings reached 5.53 seconds. Measurements and earlier profiles are in [benchmarks.md](benchmarks.md).

## What is realistic

| Goal | Outlook | What limits it |
|---|---|---|
| Speed | Clearly better is within reach; ten times faster on x86 is not | An app launch is a serial chain that runs at the single-thread speed of instruction translation |
| Install apps | Mostly there already; the work is the interface | Only app files that are not encrypted |
| Games | Metal games are reachable; OpenGL ES games are not until OpenGL ES works | OpenGL ES fails on the paravirtual GPU. osu! ran at about 54 frames/s in play; heavier games are unknown. App Store files are encrypted |

What is known about speed, from this machine and from vphone-linux's own measurements:

- While an app opens, only 2–3 of the 8 guest CPUs are busy. More host cores do not help.
- In every guest process about half of the time is QEMU overhead (finding the next block of
  translated code, refilling the software TLB), not iOS code.
- vphone-linux has already done a lot of work on the translation engine (Settings scrolling
  went from about 37 to over 60 frames per second there). What is left in that layer is
  smaller and harder.
- x86 has no hardware virtualization for an ARM guest. On ARM hosts vphone-linux runs the guest
  natively under KVM, but with a patched Linux kernel for Apple-specific CPU features; whether
  Windows on ARM can do the same is unknown and looks doubtful.

Host settings can help idle and scrolling. Launches remain limited by the guest's serial work;
the new timings and the earlier figures were measured differently and are not a speedup ratio.

## The order of work

0.3.2 showed where people actually get stuck: not in using the phone, but in making it. Three
people sent logs in one day, all from the phone-creation step. So setup now comes before
speed and games.

| Version | Theme | Done when |
|---|---|---|
| 0.3.3 | Setup that is verified | Made from nothing on fresh Ubuntu 26.04 on one machine with stops and resumes |
| 0.4 | Setup that is short | A new user needs no compiler: tools come prebuilt; only Apple's firmware is downloaded and restored locally |
| 0.5.0 | Find the limit, take the easy gains | Done: the profile is published, and the window no longer freezes |
| 0.5.1 | The emulator core | Released: the phone starts on processors with fewer than eight usable threads; the 2.5-second aim was not reached |
| 0.5.2 | Games | Released: one level of osu! finished by script with the mouse, frame rate published; controllers not tested with hardware |
| 0.5.3 | Choose the device; iPhone Duo | Released: an iPhone Duo made with the maker, in a run that was stopped and resumed, starts on Windows, takes touches and folds |
| 0.5.4 | Folded window | Released: a folded iPhone Duo's window is as high as the unfolded one and about half as wide |
| 0.5.5 | More PCs | Released: the start failure on PCs that hand out low memory addresses is fixed; a refused graphics device and a failed WSL installation say what went wrong; AMD graphics still not known to work |
| 0.5.6 | Running speed | Released: apps open about 7% sooner on an iPhone 16 and about 9% on an iPhone Duo; what still costs the time is [written down](research-translation.md#what-the-first-steps-gave) |
| 0.5.7 | More PCs, and everyday faults | Released: AMD's refused call is gone around (not yet confirmed on an AMD card); a failed phone creation writes a report; the iPhone Duo's memory crash and Maps' black screen were not reproduced; Mute, sound level and location are fixed, the sound's delay is not measured |
| 0.5.8 | Faster phone creation | Released: an iPhone Duo was made in 2 h 32 min without downloads (3 h 58 min in 0.5.3) |
| 0.5.9 | Fixes from issues and pull requests | Released: eleven pull requests from a contributor and two fixes from issue 9; nothing about speed |
| 0.5.10 | New WSL tools archive; all system-cache patches on the PC; AMD graphics behind a switch | Released: changing iOS took 81 minutes for an iPhone Duo (126 in 0.5.8), the whole creation about 1 h 53 min, not the 1 h 35 min expected; the AMD change is in and not confirmed on an AMD card |
| 0.5.11 | What 0.5.10 left open | The 17 minutes of the cache step outside the local copy are found and removed; the AMD change is corrected from reporters' answers, if any have come; three checks are made up |
| 0.5.12 | What 0.5.11 left open | The first-start status names the slowness, not the drive; the maker says when it reuses a phone it made before; a false error line leaves the log; the slow laptop report is acted on if its owner answers |
| 0.5.13 | A switch for AMD graphics to test | `VPHONE_PIXEL_INTERLOCK=0` draws without the pixel interlock, after a reporter's trace showed one command buffer hanging the driver right after the first interlock passes. Not known to help until a reporter tries it |
| 0.5.14 | Fixes from a contributor's review | Five pull requests: the launcher checks what it takes from a phone folder, the maker says when a step has gone quiet, and the WSL scripts stop leftovers and report failures |
| 0.5.15 | The picture on AMD graphics | AMD cards reach the Home Screen since 0.5.14, with blocks of noise in the picture. Switches for reporters to try, then the fix as the default on AMD |
| 0.5.16 | A PC check and step progress | Before a phone is made or first started, the PC is checked and the user told plainly whether it will do; making and the first start show the step and the time left |
| 0.5.17 | Radeon RX 9000 cards stay up | The setting that kept two reporters' cards from crashing is the default there; the noise in the picture is not fixed. Two fixes from a contributor |
| 0.5.18 | Change iOS before it is installed | The system cache and the other changes are made on the PC before restore, not through the running phone |
| 0.5.19 | Making a phone without reading a log (released) | After the installer, a new user is led through making an iPhone or an iPhone Duo and ends at the Home Screen without opening a log or a terminal |
| Not released | Running speed: registers stay in x86 registers | Measured on 2026-12-11 before building: at most 4% to 6% of the time of opening an app, under the 10% gate. Not built |
| 0.5.20 | iPad mini (released) | An iPad mini with iPadOS 27.0.1 is made by the maker and reaches its Home Screen on Windows |
| 0.5.21 | Two maker faults from a user's reports (released) | A stop with "Device did not disconnect" over USB/IP (issue 38); `ssh.tar.gz` kept beside the firmware so a PC without GitHub in WSL can supply it (issue 39) |
| 0.5.22 | iPad mini on the first page (released) | A button beside the two iPhones; the iPad measured beside the iPhone 16 |
| 0.5.23 | More apps, first find (released) | DevilutionX draws: the host took SDL2's iOS 9 shader as iOS hands it on |
| 0.5.24 | First page order (released) | The buttons read iPhone 16, iPhone Duo, iPad mini from left to right |
| 0.5.25 | Jailbreak menu (released) | **Phone > Jailbreak** installs and removes the Irisin package manager; no package tried yet |
| 0.5.26 | Restart from inside iOS (released) | The phone comes back after iOS restarts itself |
| 0.5.27 | Intel cards use copies of the phone's memory (released) | A reporter's Arc A770 reached the Home Screen with this setting; not run here on an Intel card |
| 0.5.28 | Real landscape (released) | **View > Rotate** tells iOS that the device was turned; an iPad mini's Home Screen and Safari go to landscape |
| 0.5.29 | A crash record and a minidump (released) | When the emulator crashes, `qemu.err.log` says where and a `.dmp` file is saved for the report; shown with a crash made on purpose |
| 0.5.30 | The crash record names the shader; a new WSL tools archive (released) | A fault in a driver's shader compile names the Metal function in the log; the archive carries pull request 37's fix; iOS installed again with it in 59 minutes |
| 0.5.31 | Translated code stays longer; render shaders in crash records (released) | Block records moved out of the code buffer; the buffer grows with PC memory; no drops in the 8 GiB, 24-launch test on the test PC; graphics pipeline crash line checked on NVIDIA, not AMD |
| Later 0.5.x | More apps | A larger set of unencrypted `.ipa` files is tested and published |
| Later | Apple TV, OpenGL ES | Experiments first; see below |

On 2026-12-08, 0.5.7 was put before faster creation: most recent reports are about phones that
cannot be made or do not start, not about speed. The same day the everyday faults were moved into 0.5.7, before
faster creation: a phone is made once, but these faults come up every day. A test build with the AMD change goes to
issue 12 as soon as it is ready, without waiting for the rest of 0.5.7. A fault that turns out to need much more work
moves to a later version instead of holding the release.

On 2026-12-10 the order after 0.5.9 was set: first the PCs where the phone does not run at all (AMD
graphics), then a shorter creation (0.5.18), then running speed (0.5.20), which is research with an
uncertain result. There is no separate AMD test build: the change ships in 0.5.10 behind a switch, so
there is one download for everyone. The switch is on for AMD cards and off for all others, and can be
set by hand. Other cards keep the path they have today.

On 2026-12-10, after 0.5.10, the order was looked at again. 0.5.10 measured about 1 h 53 min for an
iPhone Duo, and making the phone is the first thing a new user meets. The project cannot hand out a
ready-made phone ([why](guide/why-no-phone-image.md)), so the way to "install and use" is a creation
that is short and needs no attention. So: 0.5.11 finishes what 0.5.10 left open, 0.5.18 changes iOS
before it is installed, 0.5.19 makes creation a guided step, and running speed moves to 0.5.20 (on 2026-12-11 it was measured and not built, and 0.5.20
became the iPad mini). An AMD
fix has no version of its own: it goes into the next version after reporters answer.

On 2026-12-10, after 0.5.11, a small 0.5.12 was put first for what 0.5.11 left open, and the versions
after it moved up by one. 0.5.11 measured an iPhone 16 at 62 minutes without downloads: restore 19,
userland and cryptex installation 22, copying the system cache to the PC 14, everything else 7. The
22 and the 14 go through the running phone, which is what "change iOS before it is installed" removes.

No dates are promised. Each version ships when its "done when" is true and measured.

## 0.3.3 — setup that is verified

On 2026-12-07, the maker made a phone from nothing on one machine (i9-14900F,
NVIDIA, WSL2 kernel 6.18.58.1) with newly installed Ubuntu 26.04 that had never been used.
The run was stopped and resumed several times while problems were found and fixed.
It was not one uninterrupted run. See [Make a phone folder](guide/phone-folder.md) for timings.

- [x] Make a phone from nothing on clean WSL Ubuntu, including packages and tool builds,
      through stopped and resumed runs.
- [x] Find Ubuntu's usbip through linux-tools links and stop setup if it does not work.
- [x] Stop leftover USB helpers in all running WSL distributions before creation and copying.
- [x] Retry downloads and restores; stop an attempt when the device reports failure.
- [x] Always skip the WSL first start with --no-first-boot and leave it to Windows.
- [x] Add Auto-lock Never after data preparation and an optional background-service menu.
- [x] Show elapsed step times in the maker's log.
- [x] Keep Disk.img sparse on Windows; compare small files completely and check the disk
      size plus 256 sampled 1 MB places instead of reading back the whole disk.
- [x] Verify the window completes first start by itself (about 13 minutes) and verify the
      background-service menu.
- [x] Check display scale after the first start on Windows: 2x, no step needed.

## 0.4 — setup that is short

The maker now creates its own `vphone-make` Ubuntu environment and uses prebuilt
tools on Ubuntu 26.04 x86-64. Firmware download, GPU driver extraction, restore
and patching remain local. The [changelog](https://github.com/atomsprout/vphone-windows/blob/main/CHANGELOG.md) is the verification
record for 0.4.0; source changes alone do not establish a successful run.

- [x] Add prebuilt-tool packing in the fork's `setup/prebuilt.sh` and archive metadata
      in `app/wsl-tools.txt`; default to downloading tools instead of compiling.
- [x] Include APFS modules for five WSL kernels; build a module when none matches.
      The four non-current modules were built but not loaded.
- [x] Create a separate Ubuntu 26.04 `vphone-make` environment. The user's own
      distributions need no setup. Offer removal after a successful copy.
- [x] Add **Phone > Export phone...**, **Open an exported phone...** and `-Export`.
- [x] Write [source-only research on creation without WSL](research-no-wsl.md).
- [x] Verify one uninterrupted maker run from start to finish with the new flow: about
      2 hours 11 minutes on the test machine.

No ready-made phone folder will be offered; see
[Why there is no ready-made phone](guide/why-no-phone-image.md).

## Waiting for something outside the project

- Signing the installer needs a code-signing certificate. The installer is not signed.
- Opening an exported phone on a second PC needs another PC and remains unverified.
- AMD/Intel GPUs, other CPUs and Windows 10 need suitable hardware and remain unverified.
- Offer the fork fixes upstream, including kernel Makefile and GPU driver checks;
  acceptance depends on the upstream projects.
- The incomplete GPU driver folder's cause needs a reproducible failure or a report;
  repair on a real incomplete folder remains unverified.

## 0.5.0 — find the limit, take the easy gains

Goal: know where the time of an app launch goes, and ship what helps without changing how the
emulator works. Released on 2026-12-07. Differences of a few hundred milliseconds are within the
noise between starts and cannot be felt, so the series puts what a person notices first.

- [x] Stop the window from freezing while iOS is busy: 48.8 of 75 seconds during a start, now 0.03.
- [x] A baseline of 0.4.1, with the spread between boots.
- [x] A sampling profile of the guest CPU threads: translated code, finding the next block,
      address translation, making translations, lock waits, guest idle.
- [x] Profile-guided optimization (PGO) of QEMU's own code. No gain was established.
- [x] Warm the pipeline records at start for everybody. The graphics library keeps them under
      `HOME`, which Windows does not set for a program started from the Start menu.
- [x] Pause the phone from the menu (Ctrl+P). Closing the window still shuts it down.

Already done upstream and in our builds, so no longer tasks: 256 kept pipeline variants, and
translated shaders kept on disk between runs.

## 0.5.1 — the emulator core

Goal: the one or two changes with the largest gain in the 0.5.0 profile. The aim is 2.5 seconds
for opening an app again (3.3 in 0.2). Released on 2026-12-07; the aim was not reached.

- [x] No more guest CPUs than usable host threads by default, which stalled the start (issue 3).
- [x] SHA-256 with the host's SHA instructions. No difference in opening or installing apps.
- [x] Idle guest CPUs that watch for work before sleeping: tried, no gain, left out.
- [ ] Address translation that survives a context switch. All address translation together is 11%
      of a launch, so this is worth a few tenths of a second at most. Not scheduled.
- [ ] Better generated code. It is 58% of a launch and the only large part, and it is the
      translation engine itself. Gains there are expected from upstream.

## 0.5.2 — games

Goal: at least one Metal game played through with keyboard and mouse, with its frame rate published.
Released on 2026-12-07 with one level of osu!; nobody has yet played it by hand for long.

- [x] Measure frame rate in actual play first. If it is too low, controls do not help.
- [x] Landscape: rotate the window from the menu. It does not follow the game by itself.
- [x] Keyboard-to-touch mapping: bind keys to places on the screen.
- [x] Multi-touch: a second finger (pinch, two-thumb controls).
- [ ] Game controller: the code is in, but no controller was available to test it.
- [x] Touch in RetroArch's menu: it registers in 0.5.2. Why it did not in 0.3.0 is not known.

What to expect: games limited by one CPU thread, which is most 3D engines, will stay slow on
x86. Online games with account sign-in and integrity checks will likely refuse this environment.

## 0.5.3 — choose the device; iPhone Duo

What is known about other devices is in the [feasibility note](research-devices.md).

- [x] Choose the device when making a phone, with one folder per device. Firmware still comes from Apple
      to the user's own machine.
- [x] Make an iPhone Duo (iOS 27.1, at 3x) and start it on Windows.
- [x] **Fold** in the Phone menu, with the window turning when the phone is open.
- [x] Find why a finished phone can end in iBoot's recovery mode (issue 5): a blank or half-changed disk
      does that. The reporter has not confirmed the cause.
- [x] When resuming, check that each earlier step was really completed, and repeat a single step
      where that is possible.
- [x] When the phone is in recovery mode, say so in the window instead of showing a black picture.

## 0.5.5 — more PCs

Goal: the failures other people reported are fixed, or the next report says what is wrong.

- [x] The emulator ended at the start with `display.buffer.null_contents` (reported on an RTX 4060).
      Reproduced on the test PC and fixed.
- [x] When the graphics driver refuses the device, the log names the failed call, the GPU and the driver
      ([issue 6](https://github.com/atomsprout/vphone-windows/issues/6), AMD Radeon 780M). The failure itself is not solved.
- [x] The app says why the emulator stopped instead of only closing the window.
- [x] The maker notices when WSL did not create its environment and says what to do
      ([issue 9](https://github.com/atomsprout/vphone-windows/issues/9)).
- [x] Processors with few performance cores: graphics and disk threads use the efficiency cores
      ([pull request 7](https://github.com/atomsprout/vphone-windows/pull/7)). Not measured by us; the test PC is not such a PC.

What the AMD driver refuses is known from a log since then; the fix is in 0.5.7.

## 0.5.6 — running speed

What the translated code consists of, and what each idea could give, is in
[Can the ARM code run faster on x86?](research-translation.md).

- [x] Publish how long the iPhone Duo takes to open apps. Moved to later: its start, scrolling, and what keeps it busy in
      the first five minutes.
- [x] Take two upstream branches: drop only the oldest translations when the buffer is full (no gain here, off), and
      keep the kernel's address translations between processes (on, not measured separately).
- [x] A prototype with larger translated blocks: apps appear about 7% sooner on an iPhone 16 and about 9% on an
      iPhone Duo ([numbers](benchmarks.md#longer-translated-blocks)). On.

Moved to later, without a version: large memory pages for the translated code, and keeping the phone's registers in x86
registers across memory accesses (find out first how much it could give).

## 0.5.7 — more PCs, and everyday faults

Goal: people who could not make or start a phone can, or the next report says why; and the faults met in
everyday use are fixed or explained.

- [x] AMD graphics. On an RX 9070 the driver answers `vkCreateIndirectCommandsLayoutEXT` with
      `VK_ERROR_UNKNOWN` ([issue 12](https://github.com/atomsprout/vphone-windows/issues/12)). It belongs to an optional
      Vulkan extension: go on without it when that call fails. We have no AMD card, so somebody who has one must
      try it, and other obstacles may follow. Done in 0.5.7: the device is made again without the extension. Tried
      on an RTX 4080 SUPER by failing the call on purpose; not yet on an AMD card.
- [ ] Find why making a phone stopped while the installed system was being changed
      ([issue 13](https://github.com/atomsprout/vphone-windows/issues/13)). Waits for logs from the reporter.
- [x] The maker checks memory before it starts (it already checks disk space), and collects the logs when it fails.
      WSL needs 10 GB; `/dev/shm` is enlarged to 9 GB for the run; a failed run writes `make.report.txt`.
- [x] iPhone Duo: iOS's crash report service crashed twice on invalid memory addresses in the first minutes after a start
      of 0.5.6. Compare 0.5.5 and 0.5.6; if it does not come back, record that and go on. Not reproduced on
      2026-12-08: seven runs of about six minutes of heavy use (0.5.5 three times, 0.5.6 twice, 0.5.6 with
      `VPHONE_ASID_NG=0` twice) had no memory crash.
- [x] **Phone > Mute** reported an error: it now presses the ring/silent switch, which switches Silent Mode.
- [x] Maps is sometimes black on its first opening after a start. Not seen on 2026-12-08: on an iPhone 16 with the
      0.5.7 build, Maps drew within 10 seconds on its first opening after each of five starts. Recorded as not
      reproduced.
- [x] Sound is quiet and late. iOS plays a lock click at about -26 dBFS at full volume (recorded through QEMU's
      `wav` backend); the emulator now raises it four times. How late it comes is not measured: moved to later.
- [x] Location on first boot, so Weather works without manual steps. Done as **Phone > Set location...**, which
      turns Location Services on and sets the position typed; iOS's own default (off) is kept.

## 0.5.8 — faster phone creation

- [x] Make a phone in less time. Each step is timed now. The iPhone Duo's X1 rewrite of the dyld shared cache
      runs on a copy in WSL, and only changed blocks are written back: an iPhone Duo in 2 h 32 min without
      downloads, against 3 h 58 min. The other cache patches and the app and cryptex
      installation still go through the running phone at about 8 MB/s; 0.5.10 and 0.5.18 are meant to remove that.

## Where an iPhone Duo's creation time goes, and what 0.5.10 and 0.5.18 change

Both versions shorten the same step, changing iOS after it is installed ("cfw"). They differ in how
much of it they remove. Times are from the 0.5.8 test run (one machine, firmware already downloaded,
2 h 32 min in all).

```mermaid
flowchart LR
  A[Firmware<br/>5 min] --> B[Prepare and patch<br/>1 min] --> C[Restore<br/>20 min] --> D[Change iOS: cfw<br/>126 min] --> E[Copy to Windows<br/>2 min]
```

How the 126 minutes of cfw are spent, and which version removes each part:

| Part of cfw | 0.5.8 | Way it travels in 0.5.8 | After 0.5.10 | After 0.5.18 |
|---|---|---|---|---|
| Install apps and cryptexes | 24 min | Through the phone, about 8 MB/s | 24 min | Done on the PC |
| Copy the system cache into WSL and write the changed blocks back | 33 min | Through the phone | 33 min | Gone: nothing to copy |
| X1 rewrite of the system cache | 1.5 min | In WSL (new in 0.5.8) | 1.5 min | Done on the PC |
| The other system-cache patches | 55 min | Through the phone, many small reads and writes | about 1.5 min, in WSL | Done on the PC |
| Other guest patches, checks and mounts | 12 min | Through the phone | 12 min | Mostly done on the PC |
| **Whole creation** | **2 h 32 min** | | **about 1 h 35 min expected; about 1 h 53 min measured** | **about 35 to 45 min** |

The 0.5.10 column was an estimate; what 0.5.10 measured is in the last row and in the changelog. The 0.5.18 figures are estimates, not measurements. In 0.5.10 the phone still has to be
running for cfw: the system cache is copied off it and back. In 0.5.18 the changes are made to the
files before restore, so the running phone is not used to change iOS at all.

What 0.5.10 leaves for 0.5.18: the patch code that runs on a local copy of the cache is the same in
both, so it is kept. The copying off and back through the phone (about 33 minutes) is only needed in
0.5.10 and is dropped once 0.5.18 works.

Why not go straight to 0.5.18: whether iOS accepts a system volume changed before restore (its seal
and signatures) is not known. If it does not, 0.5.18 is not possible in that form and 0.5.10 is where
the speed stays. 0.5.10 is small and known to work in part: all patches ran on the copy in 89 s in a
first try.

## 0.5.9 — fixes from issues and pull requests

Released 2026-12-10. Put before the cache work because one of the fixes stops a data loss: a failed
copy to Windows was not noticed, and the maker could then remove the build environment.

- [x] Merge the eleven pull requests from CLANKAK-DEV, with follow-ups (see the changelog).
- [x] The maker asks for WSL 2 when it creates its Ubuntu environment (issue 9).
- [x] The maker's log box grows with the window and stays put when scrolled up (issue 9).

## 0.5.10 — new WSL tools archive; all system-cache patches on the PC; AMD graphics behind a switch

Released 2026-12-10. In 0.5.8 only the iPhone Duo's X1 rewrite runs on the copy of the dyld shared
cache in WSL. A first try at running all the cache patches on that copy failed: the camera patch needs
the cache's `.symbols` file, which was not copied, and a later step, the GLES viewport update, then
failed.

- [x] Build and publish a new WSL tools archive. 0.5.9 reused the 0.5.8 archive, so two merged script
      fixes (a dead download link retried without end, the cloudOS cache name) have not reached users.
- [x] Copy the `.symbols` file with the cache. Every cache patch then succeeded on the copy.
- [x] The GLES viewport failure had the same cause: its patch needs the `.symbols` file too.
- [x] Make one iPhone Duo with this version's WSL scripts, boot it on Windows, and record each step's time
      (in the changelog). Run by the scripts directly, in two runs, not through the maker window.
- [x] About 17 minutes of the cache step are still spent outside the local copy; find where. Done in 0.5.11.
- [ ] Check the maker on a PC whose default WSL architecture is 1: the environment it creates must be
      WSL 2 (the 0.5.9 fix). Not possible on the test machine, where WSL 1 is not available.


### AMD graphics, behind a switch

Decided on 2026-12-10, in place of a separate test build. On these PCs the phone does not run at all.
Reports from RX 9070 and 9070 XT, AMD driver 26.11.2 (issues 12 and 27). 0.5.7's change works there: the
device is made and drawing starts. Two problems are left. Nothing here has been reproduced: there is no
AMD card in the project.

- [x] Placing a texture directly over the phone's memory (`replaceBackingWithRanges:readOnly:`) is
      refused (`HostMemory`), and the emulator stops. Memory the driver refuses is now copied, behind a
      switch (`VPHONE_HOST_MEMORY`): on for AMD cards, off for all others, and settable by hand.
- [x] Start the phone on the test machine's NVIDIA card with every setting. All three start; with `copy`
      the copies are used. The path after a driver's refusal itself cannot be run on NVIDIA.
- [ ] The GPU is lost (`the Vulkan device was lost`) about 13 minutes into the first start, or the
      driver times out. Log what was running before the loss. Not done in 0.5.10: neither the log nor a fix.
- [x] Ask the reporters in issues 12 and 27 to try 0.5.10. Do not ask anyone to turn off the Windows GPU
      timeout: one reporter's PC froze when they did.

## 0.5.11 — what 0.5.10 left open

Released 2026-12-10.

- [x] Find where about 17 minutes of the cache step go outside the local copy, and remove them:
      six trial runs of the patches read the cache through the phone. They now read the local copy;
      the dyld step equals its cache stage (861.6 s, iPhone 16; 2284.5 s, iPhone Duo).
- [x] AMD cards: one reporter answered. The refused import is gone; the device is still lost by a
      driver timeout in both modes, one to two minutes after the start. No fix. The log of what ran
      before a device loss exists already as `REIMS_VGPU_TRACE`; it is now documented and asked for.
- [ ] AMD cards: read the reporter's trace when it comes.
- [x] **Help > Save logs for a report...**: one ZIP with the phone folder's `qemu.err.log` and `serial.log`,
      the version, and the PC's processor, graphics card and memory. Today **Report a problem** only opens
      GitHub, and a user has to be told which files to find. Nothing is sent: the user attaches the ZIP.
- [ ] Make a phone through the maker window's default path, which downloads the tools archive.
- [x] Make an iPhone 16 with the current version and record its times: 62 min 1 s without downloads,
      first start 11 min 24 s.
- [x] From a user's report of a first start that seemed stuck: the drive was slow (writes waited up to
      17 s). The status bar now says so, and `VPHONE_DISK_CACHE=unsafe` is a switch for such a drive.
- [x] Export an iPhone Duo and record the ZIP's size and time: 12.8 GB in 415 s on the test machine (2026-12-10; an iPhone 16 the same day, 15.4 GB in 456 s).

## 0.5.12 — what 0.5.11 left open

Released 2026-12-10.

- [x] The first-start status names what is seen ("iOS is running very slowly on this PC"), not the
      drive. 0.5.11 blamed the drive; the reporting user has an idle NVMe SSD.
- [x] That report (a laptop, first start far slower than the test machine, drive idle): the owner
      sent the logs. An i9-13900H has six performance cores and the phone had eight CPUs. Reproduced
      on the test machine held to six cores, and fixed: no more guest CPUs than performance cores.
- [x] The maker says in its window when it finds a phone of the same model already made in the WSL
      environment and only copies it, and offers to make it again. Today it says so in the log only.
- [x] Remove the line `FAILED open or read` that the log shows before the tools archive is first
      downloaded. It is the check of a file that is not there yet, not an error.
- [x] Click **Help > Save logs for a report...** in the window; 0.5.11 ran only its code. A user did,
      and sent the ZIP. A scripted click on the test machine did not work.
- [ ] Hear from a PC with fewer than eight performance cores that 0.5.12 starts in normal time.
- [x] Record an iPhone Duo's creation time through the maker's own path: 1 h 28 min 25 s to make it
      (restore 19 min 33 s, changing iOS 67 min 53 s) and 2 min 26 s to copy it, with the installed
      0.5.11, which downloaded the tools archive itself (15 s). Firmware was already downloaded.
      0.5.10: about 1 h 53 min. The dyld step equals its cache stage here too (2284.5 s).

## 0.5.13 — a switch for AMD graphics to test

Released 2026-12-10. The versions after it moved up by one again.

A reporter's trace with 0.5.11 (RX 9070 XT, driver 26.11.2, issue 12): command buffer 19 is committed
at 69.09 s and never completes; the driver times out 8.6 s later. Command buffer 20 completes; 21 to
31 do not. Command buffers 17 and 18, just before, hold the first render passes that use the pixel
interlock, and each took longer than any before them (6 ms and 15 ms from kernel start to GPU end).
What 19 itself holds is not in the trace.

- [x] `VPHONE_PIXEL_INTERLOCK=0`: the device is made without `VK_EXT_fragment_shader_interlock`, and
      framebuffer fetch goes through input attachments, the graphics library's existing path for a
      device without the interlock. Run on the NVIDIA test machine: lock screen, Home Screen and Maps
      drew, no `fatal` line.
- [ ] Hear from an AMD reporter whether the device is still lost with it. If not, make it the
      default on AMD cards. If so, the interlock is ruled out and the next step is to record what a
      command buffer holds.

## 0.5.14 — fixes from a contributor's review

Released 2026-12-10. The versions after it moved up by one again.

- [x] Pull requests 29 to 33 merged: see the changelog. The app tests (14 files) and the script
      tests (38) pass.
- [x] Issue 28 (a creation that hangs with the guest's processors busy and no disk activity): the
      reporter's Core Ultra 7 255H has six performance cores, and the maker's QEMU in WSL gave the
      phone eight CPUs, which is what 0.5.12 fixed for a start on Windows. The maker now limits the
      CPUs the same way, says when a step has gone quiet, and saves a report.
- [x] Hear from the reporter whether the creation gets through: with six CPUs the step that had
      hung four times finished in 81 minutes (issue 28, closed 2026-12-11).
- [ ] Apple Watch (issue 11): tried once, then set aside on 2026-12-10 to stay with the iPhone on
      Windows. What was found and what is left is under "Apple Watch, set aside" below.

## 0.5.15 — the picture on AMD graphics

Decided on 2026-12-10, and put first: two reporters with AMD cards are answering now, and it decides
whether a whole kind of graphics card can be used. The versions after it moved up by two.

With the pixel interlock off, an RX 9060 XT (driver 26.11.2) reached the Home Screen. The picture has
blocks of red and cyan noise over the wallpaper and the glass, and shifted colours in the icons that
were drawn; text, the clock and the widgets' contents are right. The log has no error for it, and the
same settings (no interlock, memory copied) draw a correct Home Screen on the NVIDIA test machine,
so it is something the AMD driver does differently. Nothing here can be seen on our machine: each
step is a switch that is checked on NVIDIA and tried by a reporter.

- [x] What the logs say (2026-12-10). The reporter's log has no ASTC texture in it, so the decode of
      compressed textures is not the cause. Run on NVIDIA with the reporter's settings (no interlock,
      memory in `fallback` mode), the log has the same notes as the reporter's (a tile dispatch
      through scratch images, a render pass split in two, a memoryless texture backed by a scratch
      image, raster order groups without order) and the Home Screen is right. So the same paths
      are taken and the AMD driver answers one of them differently.
- [x] One switch for all of them: the log lists what the device enables, and `VPHONE_VK_WITHHOLD`
      leaves named features and extensions out, so the library draws the other way where it has
      one. Run on NVIDIA: the list is written, a feature left out, the Home Screen reached.
- [x] Released as 0.5.15 on 2026-12-10, so that reporters have it. The fix, when found, is a patch
      release of its own; the versions below keep their numbers.
- [x] First answers (2026-12-11, all on AMD's driver 26.11.2). Without any variable an RX 9060 XT
      and an RX 9070 reach the Home Screen and crash soon after. Without `DynamicRenderingLocalRead`
      the RX 9060 XT stays up and opens apps, and an RX 6700 XT draws black. On NVIDIA, leaving out
      everything the RX 6700 XT does not have still draws a right Home Screen, so the paths only AMD
      takes are not the cause.
- [x] Radeon RX 9000 cards are made without that feature by default: released as 0.5.17 on
      2026-12-11, after the RX 9070's owner tried the variable too. It stayed up and opened apps
      (it still stopped on some of several starts, and Messages closed when opened), and the
      screenshots show the same blocks of noise as before. So the feature is about the crash, not
      about the noise. The log of that run has no error line.
- [ ] Reporters try them and send screenshots. The one that clears the picture becomes the default
      on AMD cards.
- [ ] If none does: a way to save what a frame is made of, for a reporter to send.

## 0.5.16 — a PC check and step progress

Decided on 2026-12-10. Two reports that day (a first start that took far too long on six performance
cores, and a user who could not tell why) were about the first use, and were only understood from
the logs. These two parts of the guided creation are small and come before the rest of it (0.5.19).

- [x] Before making a phone, check the PC and say plainly what it has: performance cores (and how
      many processors the phone gets), memory, graphics card, free space on the drive, WSL. The
      creation window shows it before Start and the maker writes it to its log (2026-12-10). It
      informs; the maker's own rules still decide what stops a creation.
- [x] While making a phone, show which step and part it is and about how long is left. The time
      is the test machine's (two iPhone 16 creations), not fitted to the PC: in those two, a slow
      install did not mean a slow setup, so fitting would have been wrong by more than it helped.
- [x] During the first start, the status says how long it has been, against the test machine's time.
- [ ] Not done: the check before a first start of a phone that was not made on this PC (moved or
      imported); the window then says nothing about the PC.
- [x] An iPhone 16 made from nothing through the window (1 h 12 min). It found two faults in the
      progress line, fixed before release; see the changelog for what was and was not run after.
- [x] Released as 0.5.16 on 2026-12-10.
- [ ] Not checked: any other PC.

## 0.5.17 — Radeon RX 9000 cards stay up

- [x] The default described under 0.5.15, and two fixes from a contributor: a comma in the phone
      folder's path, and a line for the system drive in the check of the PC. Released on 2026-12-11.
      Not checked on an AMD card by us: the rule was run only on the NVIDIA test machine, where it
      must not fire and does not.
- [ ] The noise on AMD cards is still there. What is ruled out so far: texture decoding, the paths
      taken only where a feature is missing, and `DynamicRenderingLocalRead`.

## 0.5.18 — change iOS before it is installed

Decided on 2026-12-09. Not started until 0.5.10 is out.

- [x] First measure or estimate what it saves beyond 0.5.10. If that is only a few minutes, stop here.
      Done on 2026-12-11 from the logs of three iPhone 16 creations on the test machine (0.5.14 and
      0.5.16; 8, 6 and 8 processors). Of the 72 minutes of the last one, setting iOS up took 49:

      | Part of setting up | Time | What it is |
      |---|---|---|
      | Copying the system's files in | 26 min (20 and 25 in the other two) | About 11 GB from Apple's two images on the PC into the running phone, at about 7 MB a second |
      | Reading the dyld shared cache back | 16 min (13 and 15) | 6 GB out of the running phone, at about 6 MB a second, to patch it on the PC |
      | Everything else | 7 min | Building and starting the small system, patching (under a minute), shutting down |

      Both long parts are the same bytes moving through the running phone, whose link to the PC
      carries 6 to 7 MB a second. So there are two savings, of different certainty:

      1. The cache that is read back is the one that was copied in minutes before, from an image
         that is still on the PC. Taking it from there saves the 16 minutes (13 to 16 measured),
         about a fifth of a creation, with nothing new to find out.
      2. Not copying through the running phone at all would save most of the 26. Tried on
         2026-12-11: the Linux APFS driver that the tools already carry reads the installed system
         volume straight from `Disk.img` (the cache at 1.6 GB a second), and refuses to write to
         it ("writes to sealed volumes are not yet supported"). The Preboot volume, where iOS
         itself keeps these files and to which the system volume has links, is not sealed; whether
         the driver writes it safely and iOS starts from files put there was not tried.
- [x] Take the cache from the image on the PC instead of reading it back (saving 1). Released as
      0.5.18 on 2026-12-11. In an iPhone 16 creation on the test machine the cache step took 33
      seconds (15 of them for what was 13 to 16 minutes), setting iOS up 30 minutes, the whole
      creation 52.
- [x] What limits the copy into the running phone (saving 2), measured during that creation. The
      link is SSH through the phone's emulated USB. Cipher and MAC make no difference (2.4 to 2.8
      MB a second for one more stream beside the copy with each of seven pairs the phone's SSH
      server offers), and no processor is full. Streams at once carry more, but less each: 2.7,
      4.2, 5.5 and 7.8 MB a second in all for 1, 2, 4 and 8 beside the copy. So the limit is the
      emulated USB link, not the encryption, and copying in parallel would gain little.
- [ ] Saving 2 needs a way around that link: the files written to the disk image from Linux
      (the Preboot volume, see above), or the image given to the small system as a second disk and
      copied inside the phone. Neither was tried. Each needs changes to how the cache is found
      afterwards and several creations to check, so it is not part of 0.5.18.
- [ ] Find where the system volume and the dyld shared cache come from in the firmware, and whether
      they can be changed there, before restore, with the seal and signatures still accepted. If they
      cannot, write down why and stop here.
- [ ] Make the cache patches, and the app and cryptex installation, on the PC; then restore.
- [ ] Measure a whole iPhone Duo and iPhone 16 creation, and boot both on Windows.

## 0.5.19 — making a phone without reading a log

Decided on 2026-12-10. A ready-made phone cannot be given out, so the user's own PC has to make it. The
aim is that this needs no knowledge and no attention. Released on 2026-12-11.

- [x] After the installer, the first window offers **Make an iPhone 16** and **Make an iPhone Duo** and
      starts the creation with one click, unless the check of the PC names a problem.
- [x] Progress as a list of steps with times and a bar, from the step times the maker already
      records, instead of a log. The log stays available behind **Show log**.
- [x] A stopped or failed creation is offered again when the app is opened (**Continue making it**),
      and the window says so. Tested by ending the maker and WSL in the middle of installing iOS, which
      is what a restart of Windows leaves; Windows itself was not restarted.
- [x] When it is done, the phone starts by itself and the window shows the first start's progress
      (this was so already from the first page).
- [ ] Try it on a PC that has never had WSL. Not done: we have no such PC.
- [x] The installed app's first page, with an empty list of phones: one click made (copied) the
      phone into the default folder and the app started it.

## Running speed (planned as 0.5.20; measured, not built)

Decided on 2026-12-09, after 0.5.18. The prototype is time-boxed, and a change is released only if a
clear gain is measured; otherwise only the result is written down. Only the speed of the running phone counts here, not the time to
make it. Opening an app is a chain of steps that wait for each other: 2.4 of the 8 guest CPUs were busy,
and graphics used under 5% of the host CPU. So the speed is that of one translated CPU. Of the busy time
while opening an app, translated iOS code was 58%, address translation 11%, locks and waking 6%, and
translating 2.6% ([benchmarks](benchmarks.md#where-the-guest-cpus-time-goes-while-opening-an-app)). In the
translated code, writing the phone's registers back to memory was 23%, TLB checks 17%, and interrupt
checks and finding the next block 16% ([translation research](research-translation.md#what-the-translated-code-consists-of)).

What could still be done, largest possible gain first. The limits are arithmetic on those profiles; real
gains are smaller.

| Idea | Removes | At most | Effort | Plan |
|---|---|---|---|---|
| Registers stay in x86 registers across memory accesses and blocks | Most of the register traffic and some checks between blocks | Measured on 2026-12-11: at most 4–6% for four to eight registers (10–30% was a guess) | Large, step by step | Not built |
| Large pages for the translated-code buffer | Address lookups for code | Unknown | Small; Windows needs a special right | Not tried: ordinary accounts do not have the right |
| The processor's own page tables, inside a virtual machine | TLB checks and page walks | About a quarter | Very large: a new execution engine | Only if the prototype shows a clear gain |
| A compiler such as LLVM for often-used code, or iOS's shared cache compiled once on the user's PC | Better integer code, less register traffic | Unknown | Very large; needs the first row | Only if the prototype shows a clear gain |
| One TLB check for neighbouring memory accesses | Part of the TLB checks | About 3% | Medium | Not planned |
| Keep translations between starts | Translating (2.6%) | A few percent; a better first start | Medium | Not planned |
| iOS does less while opening an app (more services trimmed) | Steps in the chain | Depends on the app | Small | Only as a menu choice, keeping iOS's own defaults |
| Upstream's translation-engine changes | — | A few percent each time | Ongoing | Merged regularly |

Already done or tried (0.5.6): longer blocks are on (7–9% sooner); the return-address prefetch is off
(about 2%); dropping unread condition flags and dropping only the oldest translations showed no clear gain.

- [x] Before building the prototype, what it could remove at most was measured (2026-12-11,
      [benchmarks](benchmarks.md#which-of-the-phones-registers-the-translated-code-moves-through-memory)).
      All reads and writes of the 31 general registers in memory are 15% of the translated code; the
      four most used are 7.5%, the eight most used 10%. An x86-64 processor has 16 registers, of which
      the translator needs most for its own work, so four to eight is what could be kept. With
      translated code at 58% of the busy time, that is at most 4% to 6% of the time of opening an app,
      before what it costs (fewer registers for the translator, and writing them back around every
      call into the emulator's own code). Within a block the translator already keeps registers in
      x86 registers; the writes are those a block's end and a possible fault need. The four most
      written, x8, x9, x16 and x17, are scratch registers whose values are often not read again, but
      a block cannot know that about the next one.
- [x] So the prototype was not built: its limit is under the 10% that was set as the gate, and the
      guess of 10–30% was wrong. Nothing is released as 0.5.20 for speed.
- [x] Large pages for the translated-code buffer were not tried: Windows gives them only to an account
      with the "Lock pages in memory" right, which the test account and ordinary accounts do not have.
      A user would have to change a security policy and sign in again, which the app will not ask for.
- [x] Decision on the larger plans: by the rule above, steps 2 and 3 below are not started. What is
      left in the translated code is spread over the TLB checks (about 14% reads and 4% compares,
      with the interrupt check), register writes (13%), and the work itself; none of it has a cheap
      remedy. Speed gains are expected from upstream's translator changes, merged as they come.

### The route to a large gain on x86-64

Looked at again on 2026-12-10. The project stays on x86-64 PCs: an ARM PC with hardware virtualization
could run the code without translating it, but it is not what users have, and it was not investigated.

On x86-64 a large gain means a new way of running the translated code. From the shares above, the limit is
about twice the speed: if the translated code (58% of the busy time) ran twice as fast, 29% of the time
would go; if the processor did address translation and the TLB checks (together about 20%), that would go
too. This is arithmetic on one profile, not a measurement, and a real result would be lower. Three steps,
each depending on the one before:

| Step | What | Expected | Effort |
|---|---|---|---|
| 1 | Registers stay in x86 registers (the prototype of this version) | 10–30%, a guess | Weeks |
| 2 | Run the translated code inside a hardware virtual machine, so the processor translates addresses | About 20% of the time, at most | Months: a new execution engine |
| 3 | Compile iOS's shared cache once on the user's PC with an optimizing compiler | The translated code up to twice as fast, at most | Months; needs step 1 |

- Step 1 was measured on 2026-12-11 and does not pass the gate (at most 4–6%; see above), so
  this route is not taken. What follows is kept as it was reasoned then.
- Step 1 is the gate. It aims at the largest single share (register traffic, 23% of the translated code).
  If the prototype gives under 10%, the picture of where the time goes is wrong, and steps 2 and 3 are
  not started.
- Step 2 has a risk of its own: it needs hardware virtualization on the user's PC, next to WSL 2 and
  Hyper-V, through the interface Windows offers. Whether that interface is fast enough is not measured.
- Pointer authentication is not headroom: the fork already translates it as no-ops
  ([experiment log](https://github.com/atomsprout/vphone-windows/blob/main/docs/experiment-log.md)).
- With all three steps done, opening an app would take about 2 seconds, down from 3.5 to 5.

Two things that do not need a faster translator, both untested: a saved state to start from, which would
remove the minute of booting but not make apps open sooner; and more memory for the phone, so that apps
stay in the background and are not started again.

A phone that feels like a real one is not within reach on x86. Even if the prototype works well, opening an
app (3 to 6 s now) gets shorter, not close to a second.

## 0.5.20 — iPad mini (released 2026-12-11), and later more apps

- [x] iPad mini: its screen size (1488 x 2266 at 2x) and the address of its firmware in the maker,
      then a first run. One was made on 2026-12-11 and reached its Home Screen in the iPad's layout;
      Settings and osu! open. It is the third model in **Make a phone...**.
- [ ] iPad mini by hand in the window: mouse, the Rotate items, apps in landscape, frame rates.
      Since 0.5.28 the Rotate items turn iPadOS itself; see the section on 0.5.28 below.
- [x] The ten apps of the compatibility page were tried on the iPad mini (2026-12-11): the same
      result as on the iPhone 16 for each. See [compatibility](compatibility.md#on-the-ipad-mini).
- [ ] The first try of that creation stopped making progress while waiting for the helper system's
      USB device (the device never appeared; QEMU used two cores). Started again, it went through.
      Seen once; if it comes back, the maker should start that step again by itself.
- [ ] Try more unencrypted `.ipa` files from their own projects and publish the results, including failures.

## 0.5.25 to 0.5.27 — jailbreak menu, restart, Intel cards; what they left open

- [x] **Phone > Jailbreak**: install and remove Irisin on an iPhone 16 (0.5.25).
- [ ] Jailbreak: install a package from Irisin, SSH and a tweak; the iPhone Duo and the iPad mini.
- [x] A restart from inside iOS brings the phone back (0.5.26, iPhone 16).
- [ ] The restart on an iPhone Duo and an iPad mini, and during a restore or an update.
- [x] The iPad mini's own apps (0.5.26, 2026-12-11): 39 Apple apps drew their screen, seven were
      tapped inside, and seven of the ten test apps showed theirs.
- [ ] PPSSPP ends at its start, Delta does not come to the front, and VCMI stays black (without its
      game data), on the iPad mini as on the iPhone 16.
- [x] Intel cards work on copies of the phone's memory by default (0.5.27, issue 40).
- [ ] Hear from the Arc A770 and Arc 140T reporters whether 0.5.27 starts without a variable set.
- [x] 0.5.30: A new WSL tools archive: the fix from pull request 37 (the maker's USB attachment waited on
      any imported USB device) is in the scripts but not in the archive that 0.5.21 to 0.5.27 fetch.
      It may be what stops issue 5.
- [ ] Radeon RX 9070 XT on 0.5.23: the picture hangs after the Home Screen with no error line in
      the log (issue 12). Waiting for `serial.log` and whether the window still answers.
- [ ] A phone frame around the picture, as in a reporter's mockups (issue 43): not scheduled; first
      the question of who made the artwork and under which licence it can be shipped.

## 0.5.28 — real landscape (released 2026-12-11)

- [x] **View > Rotate left / Rotate right** tell iOS that the device was turned
      (`display.rotation` of the phone's control service), beside turning the window. On an iPad
      mini the Home Screen and Safari went to landscape, both ways, asked through the control
      service.
- [x] After a start the app brings iOS to the window's side, because iOS keeps the last side
      across a shutdown and the window starts upright.
- [x] Press Ctrl+Right in the window by hand on an iPad mini: the window and iPadOS turned
      together (2026-12-11, installed 0.5.28, while a video was recorded).
- [ ] Taps in the turned window, looked at one by one.
- [ ] The same on an iPhone 16: apps that support landscape should turn, the Home Screen should not.
- [ ] The iPhone Duo is left out: open, its inner display is already drawn sideways. Find out
      what turning it should mean.
- [ ] The upside-down position.

## 0.5.29 — a crash record and a minidump (released 2026-12-11)

Why: on a Radeon RX 9070 the emulator is ended by Windows about 70 seconds after a start. A
reporter's event log names an access violation inside AMD's driver (`amdvlk64.dll`, a read of
address 0), with every switch we have ([issue 12](https://github.com/atomsprout/vphone-windows/issues/12)).
Our log has no line about it, so we do not know which of our calls the driver was in.

- [x] The emulator catches a crash on any of its threads (Windows' unhandled exception filter) and
      does two things: it adds a record to `qemu.err.log` (exception code, the module and offset
      where it happened, the thread's name, the call stack as module and offset), and it writes
      `crash-<date>-<time>.dmp` into the phone folder with Windows' own `dbghelp.dll`. A small
      dump: thread stacks and the list of modules. The three newest are kept.
- [x] The window says that a crash file was saved, and **Help > Save logs for a report...** puts
      the newest one into its ZIP, with a note that it holds folder names and a little of the
      emulator's memory. Nothing is sent by itself.
- [x] A script in `tools/` (`crash-report.py`) that turns the frames in our own code into function names and lines,
      from the record or the `.dmp`. The released emulator keeps its debug information, so every
      release can be read. Frames inside a driver stay offsets.
- [x] A switch for testing that crashes one thread on purpose (`VPHONE_TEST_CRASH`). Check the record, the file, the
      script, the window's message and the ZIP; then one normal start.
- [x] Release.
- [x] Ask the RX 9070 reporter for one run and the ZIP (issue 12, 2026-12-11).
- [x] Read what came back (2026-12-11, the same day, from the RX 9070 with 0.5.29): the stack
      went through AMD's driver. The fault is a read of address 0 at `amdvlk64.dll+0x2295cb4`,
      17 frames deep in the driver, under our `vkCreateComputePipelines` on a
      `metal2vulkan-pipelines` thread: the driver's compile of one compute shader. The record
      did not say which shader.
- [x] 0.5.30: a line in the log names the Metal function of the compute shader the driver was
      compiling when its thread faulted. Tried with a fault made on purpose.
- [x] The name came back the same day with 0.5.30: `compute_simd_blur_23`, one of iOS's blur
      shaders, compiled with a required subgroup size of 32 and full subgroups. The fault is at
      the same place in AMD's driver.
- [ ] The reporter was asked (2026-12-11) to start with
      `VPHONE_VK_WITHHOLD=DynamicRenderingLocalRead,SubgroupSizeControl,ComputeFullSubgroups`,
      which makes such shaders another way. On the NVIDIA test machine an iPhone 16 started and
      opened Settings with the two subgroup features left out. If the RX 9070 stays up, make it
      the default for Radeon RX 9000 cards.
- [ ] Later, not in 0.5.29: a menu item that saves a dump of an emulator that hangs without
      crashing (an RX 9070 XT stops drawing after the Home Screen with no error line).

Cannot be checked here: a real crash inside AMD's driver.

## Next — use in practice: games, speed, a start in seconds (planned 2026-12-11)

2026-12-12: the translated-code buffer work is in 0.5.31. Measured on 2026-12-11 with installed
0.5.30, an iPhone 16, eight guest CPUs, an i9-14900F, RTX 4080 SUPER and 32 GB: generated code
is about 15 times the ARM code in bytes, about 36 bytes per ARM instruction plus a fixed part
per block. The buffer filled every three or four app launches. 0.5.31 moved block records out
and lets the buffer grow; with 8 GiB it did not fill during boot or 24 launches (eight apps,
three rounds). See [benchmarks](benchmarks.md#the-translated-code-buffer) for the comparison,
memory cost and limits.

Still open: make the generated code itself smaller. In that measurement, per block,
memory-access slow paths were 15.5% of code bytes, memory-access fast paths about 22%, `add`
13.5%, loads of guest registers 8.7%, and conditional branches 7.9%. Also open: drop only old
translations when the buffer fills, instead of all of them.

The direction from here: what the phone is good for once it is made. Making a phone is set aside
for now. The use that counts is playing iOS games on a Windows PC; stability and speed in use come
first.

- [ ] A games table. Fifteen to twenty unencrypted game `.ipa` files (2D, casual, older 3D, small
      Unity games) through `tools/try-app.py`: installs, draws, frame rate, guest CPUs used, touch,
      sound, and ten to fifteen minutes of play each for crashes, hangs and memory. Only osu! was
      played so far. Which files, and from where, is to be agreed first.
- [ ] Profile the three games that are closest to playable and work only on what moves their
      frame rate. Measured on 0.4.1 while opening an app: 57.6% of the CPU time is the
      translated iOS code itself, which work on QEMU's C code cannot reach; address translation
      (11.0%), locks and waking (6.0%) and block lookup (3.9%) can be worked on. No doubling is
      to be expected on an x86-64 PC.
- [ ] Opening an app feels slow. Measured on 2026-12-12 with 0.5.31
      ([benchmarks](benchmarks.md#opening-an-app-by-a-tap)): 1.2 to 1.3 s from a tap until the
      app shows on a settled phone, 1.7 s right after the start, with 0.7 to 0.8 s without a
      new frame in it. SpringBoard and then the app compute through that time; the host's
      profile is flat. Core placement, larger soft TLBs and code density were tried and
      changed nothing; neither did keeping the EL0 TLB per address space or 64 victim
      entries, which halved the TLB fills. What is left is a different way to translate
      memory access, which is months of work, or a start from a saved state (below), which
      would at least skip the busy first minutes. Nothing here is decided.
- [ ] What playing needs beside speed: a game controller (the code is in, never tried), full
      screen, key-mapping presets, sound delay, even frame times.
- [ ] A start in seconds: save the phone's state when the window is closed and go on from it at
      the next start, in place of a cold start of 90 to 120 seconds. Another project that runs
      iOS in QEMU on Windows describes this for its systems. First find out whether the state of
      the paravirtual GPU (reims-vgpu, metal2vulkan and the driver's objects) can be saved and
      made again, or whether the graphics side has to be started fresh under a restored iOS.
      Asked once, on 2026-12-12: QEMU refuses to save this machine's state because of four
      devices: the paravirtual GPU's display device, the virtio socket device, the virtio
      sound device and the research phone's power source device. With those four left out
      of the state in a test build (and three small fixes: the state file opened in binary
      mode on Windows, a file accepted as a channel there, and the length of the CPU's
      register list), the state of the 8 GB phone was saved in 67 to 84 s as 9 to 11 GB, and
      a new QEMU loaded it in about 10 s: the kernel ran on (all guest CPUs in the idle loop,
      new code being translated). With the socket device's virtio state saved as well, the
      control service answered on the restored phone (`top` listed its processes), so iOS
      itself comes back whole. Nothing is drawn: no frame reached the window in eight
      minutes, and requests that touch the screen (unlock, open an app) did not return.
      Saving the sound device's state made the load fail at the disk device; not looked
      into. So the CPU, memory, disk and control channel are not the obstacle. What is: the
      state the GPU keeps on the Windows side, which a restored iOS still counts on, and the
      size and time of a plain save (111 s in a third run). Ending iOS's display server on
      the restored phone made iOS start it and SpringBoard again, and still no frame came:
      what is missing is not only what the display server made, but what the kernel's
      driver set up with the device at the start (its registers, its command ring, its
      memory mappings), all of which is held by reims-vgpu on the Windows side. reims-vgpu
      can already hand out that state and take it back (`rvg_device_will_suspend` and the
      calls after it), which QEMU never calls. In a last test QEMU called them: suspend
      before the save (428 bytes of state), resume after the load. The device accepted the
      state, and the restored iOS made textures, pipelines and render passes on the GPU
      again. Still no frame reached the window, with or without a restart of the display
      server. The part left is the second device, the one that maps the guest's IOSurfaces:
      it has no suspend state, and writing its ring registers again was not enough. Next:
      give that device a state of its own (its registers, counters and the mapped ids), then
      shorten the save.
- Not planned: iOS 16. It has no driver for the paravirtual GPU, only for a real iPhone's GPU,
  so it would be drawn by the CPU, which is no use for games (asked on 2026-12-11).

## After that

- [ ] Apple TV HD, as an experiment.

### Apple Watch, set aside

Set aside on 2026-12-10: the iPhone on Windows comes first. Asked for in issue 11. Nothing in the
repository was changed for it; this is what the try found, so that it need not be found again.

What is known:

- No watch chip has to be emulated. Upstream (vphone-cli 2.17.1) restores Watch7,18 with watchOS
  26.4 on the same research board, with the board's kernel rebuilt with the watch's kexts, and
  records it starting and pairing with a virtual iPhone, on a Mac. Our list
  (`vphone-linux/setup/data/compatibility.json`) has the pairing, marked as tested on macOS only.
- The kernel is the blocker without a Mac. The mix is linked by Apple's `kmutil` (macOS 26.4 or
  later for this one); the tools have no linker of their own. The result is Apple software, so it
  cannot be linked once and handed out: each user would need a Mac.
- The watch's kernel has five kexts the iPhone's mix has not (Bluetooth, IO80211Family, corecapture,
  AppleIDV, OpticalMultisensor); everything else in it is in the iPhone's.
- The `watchos` preset is upstream's `minimal` for a watch: it changes the system before it is
  installed, with macOS tools (hdiutil, aea, codesign). Our Linux path changes the system after
  installation and has none of the watch's changes.

What the first try in WSL showed (2026-12-10):

- `create-vm.sh --device Watch7,18 --ios 26.4` stopped in `fw prepare` with "File not found: the
  kernelcache recipes": the Linux build does not carry `kernelcache_recipes`, and behind that is the
  `kmutil` link.
- It had downloaded the iPhone's restore, not the watch's: `setup/lib/get-firmware.py` resolves
  every device from the iPhone's list. `IPSW_URL=` with the watch's address gets round it; the
  address is in vphone-cli's `VPhoneFirmwareCatalog.swift`.
- A second try with `--cloudos 26.4-23E5207q` (the cloudOS our iPhones use, which has a ready
  iPhone kernel, so no mix) was started and stopped before it got anywhere.

If it is taken up again:

- [ ] Way A, to learn whether watchOS runs under QEMU's TCG at all: link the kernel on a Mac over
      ssh (`VPHONE_KMUTIL_SSH`), restore, start. Works only for someone with a Mac.
- [ ] Way B, the only one that would serve users: watchOS on the iPhone's ready kernel, without the
      five kexts. Not tried; it may not start, or start without Bluetooth and pairing.
- [ ] Either way: the watch's changes to the system without macOS tools (the same question as
      "change iOS before it is installed"), the first start, a 416x496 window, and, for pairing, an
      iPhone and a watch running together.
- [ ] OpenGL ES: investigate whether it can work on the paravirtual GPU, or document it as a hard
      limit. Three of the ten tested apps fail because of it, and two more probably do. Injecting
      ANGLE's Metal backend or building it into apps is not possible for third-party binaries.

## Alongside these versions

Launch speed has its own version, 0.5.20, and between versions gains are expected from upstream's
translation engine; we merge it regularly. Needed from people with other
hardware: AMD graphics, Windows 10, a second PC, a real game controller, and osu! played by hand.

Version 0.6.0 waits until several other people's PCs have made a phone from nothing and use it.

## Not scheduled

- Motion sensors (tilt) from the keyboard or a controller.
- A display width that is a multiple of 32 pixels, which avoids full-screen copies on NVIDIA.
- Graphics-card power mode: upstream, locking the GPU clocks on Linux cut guest GPU time to a
  third; the Windows equivalent is untested.

## Not planned

- **Apple ID, App Store, iCloud, iMessage.** The most asked-for thing. Signing in needs Apple
  to trust the device, and a virtual research phone is not trusted. No workable route is
  known, so no version promises it.
- **Apps downloaded from the App Store.** They are encrypted with Apple's FairPlay and tied to
  an account; they install but do not run. This project does not include a tool to remove
  that protection. See [research-legal-and-drm.md](https://github.com/atomsprout/vphone-windows/blob/main/docs/research-legal-and-drm.md).
- **macOS as the guest.** The whole stack is built around the virtual research iPhone.

## Keeping up with upstream

- [ ] Rebase onto newer `qemu-vphone`, reims-vgpu and metal2vulkan regularly; most gains in the
      translation engine and the graphics stack will come from there.
- [ ] Send the Windows build changes upstream so the forks stay small.

## Smaller things, between versions

- [ ] Try dropping a file on the phone picture and the Apps dialog by hand.
- [x] Click the Auto-lock menu.
- [ ] If the window's helper process is killed, the picture is lost while iOS keeps running:
      let the app find and re-attach to a running phone.
- [x] A jailbreak variant was asked for (issue #2). Done another way in 0.5.25: **Phone >
      Jailbreak** installs the bootstrap that the phone's control service carries.

## Later

- Camera fed from a picture, a video file or a webcam.
- Microphone, shared clipboard.
- Windows on ARM.
- Move part of the CPU work to the GPU (an idea, not started).

## Done

### 0.3.2 — 2026-12-06

- [x] The phone-folder script always uses and updates this project's vphone-linux fork.
- [x] Fork: an incomplete GPU driver folder is detected and extracted again.
- [x] A phone whose first start did not finish in WSL finishes it on Windows.
- [x] Built a new phone with the fork's `create-vm.sh` through `cfw` (about 1 hour 50 minutes
      with the firmware cached), copied it to Windows, finished its first start there (about
      45 minutes) and reached the home screen. The first start inside WSL failed twice.
- [x] Documentation site, two blog posts, website build guide, `AGENTS.md`.
- The new first-start handling and the changed script were not run end to end; that is 0.3.3.

### 0.3.1 — 2026-12-06

- [x] Pinned the Windows sources as submodules and replaced patch-based builds with
      `build/build.sh`; updated packaging, launcher defaults and source archives.
- [x] Documented the build and fork layout.

### Verified after 0.3.1 — 2026-12-06

- [x] Ran the fork's fixed `setup.sh` end to end from a fresh clone in WSL2
      (kernel 6.18.58.1, Ubuntu 26.04): 21 minutes with system packages and Swift
      already installed. The APFS module built against Microsoft's kernel source
      and loaded; both boot ROMs were present.
- A first run on clean Ubuntu and `create-vm.sh` from the fork were unverified at that release.
  The test phone came from the original vphone-linux; the fork leaves that script unchanged.
  See [Make a phone folder](guide/phone-folder.md) for commands and limits.

### 0.3.0 — 2026-12-06

- [x] Tried ten open-source projects' own unencrypted `.ipa` files; recorded installs,
      starts, drawing and first blockers in [compatibility.md](compatibility.md).
- [x] Added `tools/try-app.py` and `tools/crash-summary.py` for app attempts and crash reports.
- [x] Rewrote the 0.4 and 0.5 plans from the results. Both Metal apps drew correctly as far as
      tested; OpenGL ES apps failed. The SDL2 black screens likely share that cause, unconfirmed.
- [x] Set SpringBoard's `FBLaunchWatchdogScale` to 10 automatically, from the phone's next
      start; osu! and RetroArch then start instead of being killed by the launch watchdog.
- [x] First-start **Make a phone folder...** button drives WSL2, resumes completed steps and
      shows a log. It grants the Linux user password-free sudo for the run and removes it after.
- [x] Install progress and plain failure reasons in the status bar.
- [x] **Phone > Auto-lock**: Never / 2 / 5 minutes, from the phone's next start.

Not done:

- Actual play and its frame rate: no osu! song or RetroArch core was run. RetroArch menu taps
  did not register. Menus were not limited by speed; no missing Metal feature was found in
  the two Metal apps tested.
- The button was exercised only through steps 1–4 on the test machine; the multi-hour build
  and the copy were not run through it.
- Other-machine testing (AMD graphics, CPU without efficiency cores): no hardware available.
  Dropping a file on the picture and the Apps dialog are still untested by hand. Both remain
  under “Alongside: easier setup”.
- Making a new phone folder hit an upstream `setup.sh` check that accepted a WSL
  `/lib/modules/<release>/build` directory containing only `include/` and no Makefile.
  The build failed with "No targets specified and no makefile found"; nothing was
  missing or deleted on the machine. This project's vphone-linux fork checks for
  the Makefile and builds against Microsoft's kernel source if it is absent.
  Making a phone folder with that fork avoids this failure.

### 0.2.0 — 2026-12-06

- [x] Install an unencrypted `.ipa` by dropping it on the window or from Phone > Install app...;
      Phone > Apps... lists, opens and removes apps.
- [x] `tools/bench.py`: idle CPU, app launches, scroll frame rate; results in
      [benchmarks.md](benchmarks.md).
- [x] QEMU pinned to performance cores on hybrid Intel CPUs; steadier scrolling.
- [x] Packaged build optimized (`-O3`, assertions off); repeat launches about 7% faster.
- [x] Trimmed background services offered as `vphoned.py services trimmed`.
- [x] QEMU's threads named on Windows; `tools/thread-cpu.ps1`.
- Found: launches are a serial chain in the guest (2.4 of 8 guest CPUs busy) and do not
  respond to host settings; graphics threads use under 5% of the host CPU.

### 0.1.1 — 2026-12-05

- [x] First-start page that explains the phone folder, with links to the guide and the firmware.
- [x] A folder that is not a phone folder is refused with what is missing.
- [x] Step-by-step setup guide in the README (English and Chinese) and on the site.

### 0.1.0 — 2026-12-05

- [x] One resizable window: menu bar (Phone, View, Help), the iPhone picture, status bar.
- [x] Home, Lock / Wake, Volume, Mute, Screenshot, Shut down, with keyboard shortcuts.
- [x] Clean shutdown when the window is closed; `vphone.cmd -Stop`.
- [x] New-version check.
- [x] GPU rendering through Vulkan; Weather and widgets with live data; video.
- [x] Mouse as touch, keyboard, networking.
- [x] Sound output (quiet).
- [x] Emulated battery, clock sync, unlock after boot.
- [x] Control channel to the daemon inside iOS, with PowerShell and Python clients.
- [x] Installer with Start-menu shortcuts; self-contained folder.
