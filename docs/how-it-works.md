---
title: How it works
---

This reference describes the emulator at run time and how a phone is made. A **guest** is the operating system inside the emulated phone; the **host** is the Windows machine running it. The tested guest is iOS 27.0.1, made for iPhone17,3 at 2x display scale. See [Requirements](guide/requirements.md) for hardware and verification limits.

## Runtime stack

QEMU is the machine emulator. The `qemu-vphone` fork emulates Apple's virtual research iPhone, including the devices that this iOS image expects. ARM64 and x86-64 are the guest and host processor instruction sets. TCG, QEMU's Tiny Code Generator, is a just-in-time instruction translator: it translates ARM64 guest instructions into x86-64 host instructions as the phone runs.

```mermaid
flowchart TD
    G[iOS guest] --> Q["Apple virtual research phone"]
    Q --> C["TCG: ARM64 to x86-64"]
    Q --> R[Graphics path]
    C --> W[Windows]
    R --> W
```

The virtual research phone in this diagram is provided by the QEMU fork. This is whole-machine emulation: the guest runs its own iOS system. On x86-64 Windows, the ARM guest cannot execute through hardware virtualization. The CPU translation path is therefore required even though graphics work reaches the host GPU.

The Windows launcher defaults to eight guest CPUs and 8 GB of guest RAM. When QEMU may use fewer than eight host threads (the performance-core threads on a hybrid CPU, otherwise all), the default is that number of guest CPUs instead, never fewer than two, unless `-Smp` is given. More guest CPUs than host threads can stall the start. Guest CPU count is distinct from host affinity, which controls the host threads QEMU can use. The launcher pins QEMU to performance cores on detected hybrid CPUs. When the performance cores have fewer than two threads to spare beside the guest CPUs (for example four threads and four guest CPUs), only the guest CPU threads and QEMU's main thread stay on them, and graphics and disk threads may use every core that shares their last-level cache (`VPHONE_CPUS=tiered`, since 0.5.5). `-AllCores` disables that pinning, and sets `VPHONE_CPUS=all` so that QEMU's own pinning is off too. Non-hybrid CPUs, multiple processor groups and detection failures retain the existing affinity.

### Measured CPU consequences

The [benchmarks](benchmarks.md) profile recorded 2.4 of eight guest CPUs busy during a Calendar launch. The app, SpringBoard (the home-screen process) and backboardd did their work in a chain with waits between steps. Launch latency is limited by serial guest work at the speed of one translated CPU. Adding host cores or changing the guest to six or four CPUs did not solve it.

In a separate host-thread profile, almost all QEMU CPU time went to guest CPU threads. Graphics threads used under 5% of total host CPU. This finding describes the profiled workload; it is not a measurement of GPU utilization.

Paired affinity runs improved scrolling averages from 64.0–68.3 to 71.8–72.0 frames/s and the slowest second from 9–38 to 67–70. Their early launch measurements have the control-call timing caveat recorded in the benchmark page. The optimized build improved repeat launches from about 3.5 to 3.3 seconds; first launches and scrolling showed no difference outside noise.

## Graphics and shared memory

A **paravirtual GPU** is a virtual graphics device with a cooperating host implementation. A GPU is a graphics processing unit. Here the guest's `apple-gfx` device sends graphics work to reims-vgpu, the host implementation. reims-vgpu uses metal2vulkan to translate Metal work into Vulkan. Metal and Vulkan are graphics application programming interfaces (APIs). The Windows Vulkan driver runs that work on the physical GPU.

SDL3 is the window and input library used to present the rendered phone picture. The diagram shows the rendering and presentation route; shared-memory edges describe access to guest RAM.

```mermaid
flowchart TD
    A["apple-gfx device"] --> R["reims-vgpu"]
    R --> M[metal2vulkan]
    M --> V[Vulkan]
    V --> D[Windows driver]
    D --> G[GPU]
    G --> S[SDL3 window]
    Q[Guest RAM] --> P["Pagefile-backed section"]
    P --> R
    P --> E["VK_EXT_external_memory_host"]
    E --> V
```

A Windows **section** is a memory object that can have multiple mapped views. QEMU allocates guest RAM as a pagefile-backed section. The device passes its section handle to the graphics library, which maps views over the same memory. Vulkan's `VK_EXT_external_memory_host` extension imports host pointers so this memory is accessible to the graphics path.

This explains the GPU requirement: Vulkan support alone does not establish that the required import is available. If the window stays black for more than a few minutes, the documented usual cause is a card or driver without that extension. Check `qemu.err.log` and `serial.log` in the phone folder using [Troubleshooting](guide/troubleshooting.md). Only NVIDIA has been tested.

Windows support in the graphics forks includes shared-memory views, the Win32 Vulkan surface, threads and clocks. QEMU statically links reims-vgpu, which includes metal2vulkan. See [Licensing](LICENSING.md) for the resulting source-provision obligations.

OpenGL ES in iOS uses Apple's Metal renderer, AppleMetalGLRenderer. iOS finds it through
`IOGLESBundleName` on the graphics driver's entry. From there it follows the same Metal
path, with shaders in a different dialect; metal2vulkan takes these from 0.5.32. Phones made
before 0.5.32 need **Phone > Turn on OpenGL ES...**, then a shutdown and a new start. See
[Compatibility](compatibility.md#why-opengl-es-fails).

### Graphics compatibility and cost

The two tested Metal apps drew correctly as far as tested. RetroArch used MoltenVK, which translates its Vulkan work to Metal inside the guest. It still reaches this same host graphics path. From 0.5.32 tested OpenGL ES apps draw too: ClassiCube reaches a generated world, while most other checks stopped at first screens. Phira still has text and sliding-panel defects. This pass used only an NVIDIA GPU and iPhone 16 with iOS 27.0.1. See [Compatibility](compatibility.md).

The graphics profile does not show graphics as the launch bottleneck. Shader compilation still has a startup cost: the [roadmap](ROADMAP.md) records first-use compilation of 12–113 ms per shader and proposes keeping shaders and pipelines on disk. Persistent caches are planned work, not a current feature.

## Window, input and lifecycle

The PowerShell shell places the SDL3 picture window inside the visible phone area. On iPhone 16,
an OpenFrames bezel sits over that window, with a floating title pill above and status pill below. The menu button opens a drop-down with Phone, View and Help.
The classic view keeps its menu bar above the picture and status bar below. Shell and emulator
remain separate processes communicating through command-line arguments and sockets.

QEMU provides USB touch and keyboard input. A mouse supplies taps, swipes and long presses as one finger. The input implementation adds Ctrl+drag pinch, three mapped fingers alongside the mouse, physical touch and one SDL-recognised controller. Picture rotation transforms input coordinates but does not change iOS orientation. Pinch, key mapping and rotation were tried on a phone; controller hardware and a PC touch screen were not. See [Game controls](guide/game-controls.md). The shell adds menus, screenshots, install progress, zoom and update checks; see [Daily use](guide/daily-use.md) for exact labels and shortcuts.

The launcher waits for iOS's control service, sets the clock and unlocks. Boot to the lock screen took about a minute. Closing the shell asks before requesting iOS shutdown, which took 9 to 14 seconds with 0.6.2 (up to 21 before; see [Shut down and change phones](guide/daily-use.md#shut-down-and-change-phones)). If the helper is forcibly closed, iOS may keep running without its picture. Use `vphone.cmd -Stop` for clean shutdown.

An emulated Apple virtual-platform power source supplies battery state. QEMU's control socket can change the charge and connection state. A virtio sound device supplies audio; sound was heard; since 0.5.7 it is raised four times on the PC side, and how late it comes has not been measured. Camera opens but has no frame source. These are separate device paths, so a working display does not establish camera or audio completeness.

The launcher selects a free loopback TCP port and passes it to the graphics window and shell. A persistent background client sends profile and rotation requests; the shell drains replies on a timer. Profile discovery and editing run in background runspaces. The shell resizes from the window's rotated picture dimensions. Socket I/O never runs on the shell's UI thread. This local control path is separate from vphoned and has no authentication beyond its loopback restriction.

## Control channel

**vphoned** is a daemon, a service running inside iOS, from vphone-cli. It supplies operations such as unlock, clock sync, screenshots, app installation and shutdown. Windows has PowerShell and Python clients for that service. The PowerShell client needs no additional dependencies; Python commands need Python.

TCP is the host network transport. **vsock** is the guest socket transport. QEMU's `virtio-vsock-user-pci` device relays a local TCP connection to guest vsock ports, making the daemon reachable on Windows.

```mermaid
sequenceDiagram
    participant C as Shell or Python
    participant T as Local TCP bridge
    participant Q as QEMU vsock relay
    participant D as vphoned in iOS
    C->>T: screen.screenshot
    T->>Q: Forward request
    Q->>D: Guest request
    D-->>Q: Screenshot data
    Q-->>T: Relay response
    T-->>C: Save image
```

This screenshot operation asks the guest daemon for the image; it is distinct from the visible SDL3 rendering path. The same control connection supports install operations. The client uploads an unencrypted `.ipa`, then asks the phone to install it. The shell reports upload percentage, signing and installation, success or a failure reason.

The launch watchdog is iOS's timer for killing apps that take too long to show their first screen. The shell sets SpringBoard's `FBLaunchWatchdogScale` to 10 when absent, effective at the next start. osu! and RetroArch then started in the compatibility tests. This changes the permitted wait, not the speed of translated instructions. App Store FairPlay protection remains unsupported.

See [Install apps](guide/install-apps.md) and [Command line](command-line.md) for user operations. App installation succeeded for all ten tested packages, and one game, osu!, was [played through one level](compatibility.md#osu-in-play).

## Phone-folder creation

The Windows installer contains no Apple software. A **phone folder** groups the guest disk, configuration, identity, persistent state and boot files. The app makes one on your PC (since 0.6.0 on
Windows alone; before, and as another way still, [in WSL2](guide/phone-folder.md#make-it-in-wsl) with vphone-linux).

```mermaid
flowchart TD
    A["Firmware from Apple: the phone's and cloudOS"] --> P["Prepare and patch it (vphone-cli)"]
    P --> R["Install iOS: the emulated phone in restore mode (restore.exe)"]
    R --> S["Start a helper system from the firmware's own ramdisk, with SSH"]
    S --> C["Copy iOS's system images in, change the installed system (vphone-cli)"]
    C --> F[Phone folder]
```

`maker/vphone_make.py` runs these parts in order, with the emulator that later runs the phone, but without a window:

- **The firmware** is Apple's restore image for the phone plus cloudOS, which has the boot files of Apple's virtual research
  phone and the driver of its paravirtual graphics card. vphone-cli puts one tree together from both and changes the boot
  files. It is built for Windows from the Swift sources, with a layer that gives the Unix file calls their meaning.
- **Installing iOS** is a real restore. The emulated phone is in DFU mode and speaks USB to a program on the PC over a local
  socket; `maker/usbhost.py` is the USB host, so no driver is needed. `restore.exe`, which is idevicerestore, sends the boot
  stages and then the system, about 10 GB, as iTunes would.
- **The restore ramdisk** gets files added before it is sent: one option, and for the helper system an SSH server and tools.
  It is an APFS volume, which Windows cannot mount; `maker/apfsw.py` changes it by rewriting its trees.
- **Setting iOS up** happens inside the phone. The helper system mounts the installed iOS; the two large system images go
  in over a virtual disk, and vphone-cli changes system files over SFTP, 4 GB of the system cache too on an iPhone Duo.

A creation that stops leaves its state in `.make` in the phone's folder and goes on from the last finished part. Everything
it started ends with it. The trials that led here are in the
[no-WSL research](research-no-wsl.md), the building in
[maker/README.md](https://github.com/atomsprout/vphone-windows/blob/main/maker/README.md).

Keep `Disk.img`, `nvram.bin`, `ecid`, `config.plist`, `SEPStorage` and boot ROMs
together. The launcher checks the first four before booting.

**Phone > Export phone...** shuts down and packs a private phone into a ZIP;
**Open an exported phone...** imports it into an empty folder. Exports contain
Apple software and personal data and must not be shared or published.
Second-PC use remains unverified.

## Source boundaries

The main repository contains the launcher, shell, packaging and build orchestration. Four submodules pin the vphone-linux, QEMU, reims-vgpu and metal2vulkan forks to exact commits. The smaller vphone-cli, linux-apfs-rw and usbmuxd dependencies are pinned by the WSL tools. The sources of the maker's programs come with each release as `vphone-maker-<version>-source.tar.gz`.

The unified Windows build is `build/build.sh`; it keeps output outside the submodules. Packaging uses the pinned commits for source archives. See [Forks and upstreams](forks.md), [Build from source](build.md) and [Licensing](LICENSING.md) for maintenance and distribution details.
