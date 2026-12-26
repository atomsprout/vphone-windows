# vphone-windows

[English](README.md) | **简体中文**

**[网站](https://atomsprout.com/vphone-windows/)** · **[文档](https://atomsprout.com/vphone-windows/docs/guide/overview)** · **[工作原理](https://atomsprout.com/vphone-windows/blog/2026/12/06/how-it-works)** · **[常见问题](https://atomsprout.com/vphone-windows/docs/guide/faq)** · **演示视频:[iPhone Duo](https://www.youtube.com/shorts/Vtjr6on3_A0)、[iPhone 16](https://www.youtube.com/shorts/Ipp85Rp3m1o)**（网站和文档为英文）

在 x86-64 的 Windows 上,以一个普通窗口应用的形式运行完整的 iOS 27 虚拟 iPhone,画面由本机显卡渲染。

<p>
  <img src="docs/images/window-home.png" width="260" alt="vphone-windows 窗口里的 iOS 27 主屏幕">
  <img src="docs/images/window-settings.png" width="260" alt="vphone-windows 窗口里的设置">
  <img src="docs/images/window-safari.png" width="260" alt="vphone-windows 窗口里的 Safari 打开维基百科">
  <br>
  <img src="docs/images/window-duo-folded.png" width="242" alt="vphone-windows 窗口里折叠的 iPhone Duo">
  <img src="docs/images/window-duo.png" width="500" alt="vphone-windows 窗口里展开的 iPhone Duo">
  <br>
  <sub>上:iPhone 16;下:iPhone Duo,折叠和展开。<a href="https://atomsprout.com/vphone-windows/">网站上有更多截图</a>。</sub>
</p>

> **状态:0.6.0 (2026-12-25)。** iPhone 16、iPhone Duo 和 iPad mini 都能在窗口里启动和使用;滚动流畅,打开应用要几秒。模拟器有安装包,手机要自己做,点一下按钮即可:在测试机上连下载约 40 分钟。从 0.6.0 起不需要安装别的东西,也不需要 WSL。只在一台装 NVIDIA 显卡的电脑上开发和测试。使用前请先看[能做什么](#能做什么)和[已知限制](#已知限制)。

## 这是什么

vphone-windows 是 [vphone-linux](https://github.com/YahiaAngelo/vphone-linux) 这套方案的原生 Windows 移植。运行时不经过 WSL,也不经过 Linux 虚拟机。

| 层 | 谁来做 | 本仓库做的 Windows 工作 |
|---|---|---|
| CPU | QEMU 的 TCG 把 arm64 指令翻译成 x86-64 执行(`qemu-vphone` 分叉) | 用 MSYS2/Clang 原生构建;客户机内存改成可共享的内存段;在大小核 CPU 上自动选性能核 |
| 显卡 | `apple-gfx` 设备 → reims-vgpu → metal2vulkan → Windows 的 Vulkan 驱动 | 给两个库加 Windows 支持(内存视图、Win32 窗口表面、线程、时钟) |
| 窗口和输入 | 图形库打开的 SDL3 窗口;USB 触摸和键盘 | 启动器、QMP 辅助脚本 |
| 虚拟机镜像 | `maker/`(固件恢复和修补),步骤来自 vphone-linux 的 `create-vm.sh` | 在 Windows 上编译的 vphone-cli 和 idevicerestore,自己写的 USB 主机端和 APFS 写入程序 |

本项目与 vphone-cli、vphone-linux 没有隶属关系,名字相近是因为目标相同。

## 能做什么

只在一台机器上测过:Windows 11,Intel 大小核 CPU(用 16 个性能核线程),32 GB 内存,RTX 4080 SUPER,iPhone 16 用 iOS 27.0.1(iPhone17,3,2 倍缩放)。iPhone Duo(iOS 27.1)能启动、触摸和折叠;它更慢,下面的速度数字不是它的。也能做 iPad mini(iPadOS 27.0.1);在它上面试过的 49 个应用里,46 个画出了界面。

- 约 1 分钟到锁屏;启动器随后自动对时并解锁。
- 可以同时运行多部手机,各有自己的窗口(0.5.69)。两部约需要 32 GB 内存。第二部可以直接从第一部复制,不用重新安装 iOS(0.5.71)。
- 主屏幕、设置、Safari(真实网页)、天气(真实数据)、主屏幕小组件、Safari 里播放视频。
- 声音:iOS 通过 virtio 声卡出声。从 0.5.7 起在电脑这边放大 4 倍。
- 用鼠标在窗口上触摸(点按、滑动、长按),以及键盘输入。
- 状态栏电池电量:来自模拟的电池,运行中可以改电量和是否接电。
- 一个带图标的窗口:iPhone 16 默认在实时画面周围显示悬浮的 OpenFrames 手机边框,上方是圆角标题和菜单栏,下方是圆角状态栏。点击菜单按钮会打开含 Phone、View 和 Help 的下拉菜单。其他机型仍使用经典窗口。
  - **Phone** 菜单:Home(Ctrl+H)、Lock / Wake(锁屏/唤醒,Ctrl+L)、Volume up(音量加,Ctrl+Up)、Set location...(设置位置)、Use this PC's location(使用这台电脑的位置)、Volume down(音量减,Ctrl+Down)、Mute(静音模式,Ctrl+M)、Screenshot(截图,Ctrl+S)、Open screenshot folder(打开截图目录)、Pause(暂停/继续,Ctrl+P)、Shut down(关机)。
    **Phone > Auto-lock** 可选 Never(从不)、2 分钟、5 分钟。
  - **View** 菜单:Actual size(原始大小)、75%、50%、Fit to screen(适应屏幕)。窗口也可以拖动边框调整大小,画面跟着缩放。窗口打开时的大小会给屏幕留出一部分空间。
    iPhone 16 的 View 菜单可选择六种边框颜色,也可切换到经典窗口。应用会记住视图和颜色;首次启动默认黑色边框。
  - **Help** 菜单:Website、Discord、Telegram、Report a problem(报告问题)、Save logs for a report(保存日志,用于报告问题)、Check for updates(检查更新)、About。
  - 状态栏显示 iOS 当前的状态("iOS is starting"、"Ready")、操作的结果(音量大小、截图保存到哪里)、安装进度、直白的失败原因和当前缩放比例。
- 新版本检查:窗口打开时会向 GitHub 的公开发布列表查询一次有没有新版本,有的话在状态栏里显示一个 "Version X is available" 链接。Help > Check for updates 可以随时再查一次。除了这一次请求,不发送任何别的东西。
- 正常关机:关窗口时会先询问,然后正常关闭 iOS;Phone > Shut down 和 `app\vphone.cmd -Stop` 也一样(约 20 秒)。
- **速度:滚动流畅,打开应用慢**,整体比真手机慢:

| 测试机上的 iPhone 16 | 实测 |
|---|---|
| 启动到窗口连上 iOS | 40 次启动为 61 到 83 秒(2026-12-24);新手机的第一次启动用了 7 分钟 |
| 启动调用后应用出现 | 约 3.5–5 秒(设置曾到 5.53 秒) |
| 已打开的应用里滚动 | 约 70 帧/秒 |
| osu! 教程关,由脚本操作 | 每秒帧数中位数 54,最慢的一秒 25 |
| 主屏幕空闲 | 占 0.4–0.6 个主机核 |

应用、滚动和空闲的数字:开机 6 分钟后、精简后台服务、QEMU 绑定性能核。开机后的前几分钟更慢。这些数字来自不同的 0.x 版本;测法见 [docs/benchmarks.md](docs/benchmarks.md)。iPhone Duo 更慢,启动后约五分钟才稳定下来;它的帧率还没有测过。

<p>
  <img src="docs/images/home-weather.jpg" width="200" alt="主屏幕:电池和天气小组件">
  <img src="docs/images/weather.jpg" width="200" alt="天气">
  <img src="docs/images/video.jpg" width="200" alt="Safari 里的视频">
</p>

当前测量见 [docs/benchmarks.md](docs/benchmarks.md),早期记录见 [docs/experiment-log.md](docs/experiment-log.md)(英文)。

## 游戏和应用

结果见[应用和游戏兼容性](docs/compatibility.md)(英文)。七个免费游戏各由脚本玩了十分钟:Foxwick 和 DevilutionX 约 59 帧/秒,Grimoji 约 45。最早试的十个应用也列在那里,它们都安装成功。
Metal 应用在已测试的范围内可以工作,包括通过 MoltenVK 使用 Metal 的 RetroArch。从 0.5.32 起,已测试的 OpenGL ES 应用也能绘制:ClassiCube 能进入生成的世界;PPSSPP 不用改设置就能显示 OpenGL ES 主菜单;VCMI 显示语言页,Delta 显示空的 Games 页面,iDOS 显示 DOS 提示符。Phira 能绘制并响应触摸,但有字母缺失或错误、面板滑动时留下拖影的问题。0.5.32 之前做好的手机需用一次 **Phone > Turn on OpenGL ES...**,然后关机再启动;新手机不需要操作。这次只在 NVIDIA 显卡、iPhone 16 和 iOS 27.0.1 上测试,每个应用看了 30 秒到几分钟,只试到[记录的范围](docs/compatibility.md#why-opengl-es-fails)(英文)。DevilutionX 从 0.5.23 起可以绘制(能开始新游戏,人物能在城镇里走动)。从 0.3.0 起,窗口自动将启动看门狗的倍率设为 10,
从手机下次启动起生效;调整后 osu! 和 RetroArch 都能启动。osu! 的一个关卡已打通,约 54 帧/秒,
由脚本移动鼠标完成。键盘和手柄可以绑定到屏幕上的位置(见[游戏操作](docs/guide/game-controls.md),英文);手柄没有实测。

## 已知限制

- **声音可能有延迟。** 从 0.5.7 起声音放大 4 倍(`VPHONE_SOUND_GAIN`,1 到 16),因为 iOS 输出的音量只有满幅的约二十分之一;延迟还没测过。机器选项 `sound=off` 可以关掉声卡,`audiodev=<id>` 指定 QEMU 的音频后端。
- **相机能打开,但没有画面。** 还没有给它送图像。
- **开机后头几分钟偏慢。** iOS 的后台服务会占用好几个核,这段时间帧率大约低三分之一。
- **新镜像里定位服务是关的。** 手机没有 GPS。**Phone > Set location...**(设置位置)会打开定位服务并设一个位置;**Phone > Use this PC's location** 会设成 Windows 给这台电脑的位置。之后天气会弹一次授权。
- **安装包里没有手机镜像。** 里面是模拟器,不含 iOS。做手机要下载 13.5 GB、需要约 75 GiB 空间,在测试机上约 40 分钟,电脑或网络慢会更久([时间花在哪里](docs/guide/phone-folder.md#how-long-it-takes),英文)。
- **我们只在一台装 NVIDIA 显卡的电脑上测过。** AMD 和 Intel 显卡的情况只来自用户报告,见 [FAQ](docs/guide/faq.md#does-it-work-on-amd-or-intel-gpus)(英文)。没有 AVX 的处理器(2011 年以前)从 0.5.70 起可用,但这里只做过模拟测试([issue 58](https://github.com/atomsprout/vphone-windows/issues/58))。
- **有一位用户的 Microsoft Defender 把 0.5.66 安装包当成 `Trojan:Win32/Wacatac.B!ml` 删掉了**([issue 64](https://github.com/atomsprout/vphone-windows/issues/64)),0.5.71 已不再报毒。安装包没有代码签名，所以 SmartScreen 会提示;见[排错](docs/guide/troubleshooting.md#defender-removes-the-installer)(英文)。
- **窗口由一个辅助进程绘制。** 如果这个辅助进程被强行关掉,画面会消失,但 iOS 还在运行。这时 `vphone.cmd -Stop` 仍然可以正常关机。
- **长时间测试很少。** 两个游戏由脚本连续玩两小时没有崩溃(0.5.59,2026-12-21);更长的没有试过。
- 图形库里的 Windows 代码是新写的,只审过一部分。

## 用脚本控制手机

镜像里的 iOS 运行着一个控制守护进程(vphoned,来自 vphone-cli)。QEMU 把它暴露在本机的一个 TCP 端口上,有两个小客户端:

- `app\vphone-ctl.ps1`(无依赖):`-Button home`、`-Unlock`、`-Clock`、`-Screenshot f.jpg`、`-Stop`、`-Rpc <方法> -Params '<json>'`。`-Attend` 和 `-Bar` 打开手机的窗口(菜单栏、画面、状态栏),启动器用的就是它们。
- `app/vphoned.py`(Python):以上功能,另有 `location <纬度> <经度>`、`top`(iOS 里最忙的进程)、`methods`(守护进程支持的全部方法)。

电池通过 QEMU 的控制接口设置,例如 `qom-set /machine/battery charge 80`、`qom-set /machine/battery connected false`。

## 怎么跑起来

### 安装和第一次启动

分两部分:程序本身,是一个普通安装包;还有一个装着 iOS 的**手机目录**,需要你自己做一次。程序不会让你选固件文件,你也不用手动挑固件:制作手机目录的脚本会自己从 Apple 下载对应的固件。

**需要:** Windows 10/11 x64;支持 Vulkan 和 `VK_EXT_external_memory_host` 的显卡(只在 NVIDIA 上测过);内存至少 16 GB;制作手机时约需 75 GiB 空间（手机 60 GiB，下载 14 GiB）。Windows 10 尚未验证。

**1. 安装程序。** 从[发布页](https://github.com/atomsprout/vphone-windows/releases/latest)下载 `vphone-windows-<版本>-setup.exe` 并运行。安装包没有代码签名,SmartScreen 会警告:点"更多信息",再点"仍要运行"。它只为当前用户安装,不需要管理员权限,装到 `%LOCALAPPDATA%\Programs\vphone-windows`,并在开始菜单里加快捷方式("vphone-windows"、"Phones"、README、Uninstall)。

没有现成的手机目录可下载：里面会包含苹果的 iOS，本项目无权分发，原因见[为什么没有现成的手机](https://atomsprout.com/vphone-windows/docs/guide/why-no-phone-image)（英文）。

**2. 制作手机目录。** 打开程序，点击 **Make an iPhone 16**、**Make an iPhone Duo** 或 **Make an iPad mini**。不需要安装别的东西。
只要电脑检查没有报告问题，制作就在默认目录 `%LOCALAPPDATA%\vphone-windows\phone` 里开始；窗口里的列表显示各个部分和大约还要多久。
程序从 Apple 下载固件（约 13.5 GB），在模拟器里把 iOS 安装到磁盘镜像上，再修改它，让它能在模拟器里运行。
在测试机上，下载用 17 分钟，其余部分 iPhone 16 用 15 分钟；第一次启动另需 8 分钟。

**Cancel** 停止制作；再次选择相同目录可接着做。下载的文件留在手机目录旁边的 `vphone-make-files` 里，供下一部手机使用；
勾选 **Delete the downloaded firmware afterwards** 则在做好后删除。

**3. 打开手机。** 程序自动选中并启动新手机。请将 `Disk.img`（逻辑大小 64 GB，开始时约占 17 to 20 GB）、`nvram.bin`、`ecid`、
`config.plist`、`SEPStorage` 和启动 ROM 放在一起。

0.6.0 之前必需的 WSL2 制作方式仍然保留；其他选项见[手机目录指南](docs/guide/phone-folder.md)和[命令行](docs/command-line.md)（英文）。
第二台电脑、AMD/Intel 显卡、其他 CPU 和 Windows 10 我们仍未验证。

**4. 启动。** 从开始菜单打开 "vphone-windows"。第一次会弹出对话框让你选手机目录:选择直接包含 `Disk.img` 的那一层目录。选过之后会记住。首次在 Windows 启动时，窗口等待 iOS 准备数据，然后跳过设置助理并解锁。新手机一分钟无操作会锁屏：按 Ctrl+H 解锁，或在 **Phone > Auto-lock** 选一次 Never。测试机（i9-14900F、NVIDIA、2026-12-24）上，新 iPhone 16 首次启动用了 7 分钟，iPhone Duo 用了 8 分钟。已测试手机的后续启动约需一分钟。

**日常使用。** 从开始菜单启动。鼠标点击和拖动相当于手指,键盘可以直接打字。**Phone** 菜单里有 Home、Lock / Wake、音量、Screenshot 和 Shut down;**Phone > Auto-lock** 可选 Never(从不)、2 分钟、5 分钟,约 20 秒内生效。**Phone > Background services > Fewer (no Siri, Wallet, Find My, App Store...)** 应用精简服务配置，保留 Weather 和 `com.apple.generativeexperiencesd`；**All** 恢复已禁用的服务。两者从下次启动起生效。**Phone > Jailbreak > Install Irisin...** 在询问之后给手机装上 Irisin 包管理器;已验证和未验证的内容见[日常使用](docs/guide/daily-use.md#jailbreak)(英文)。**View** 菜单调窗口大小。关窗口时会先询问,然后让 iOS 正常关机。要换另一台手机,选 **Phone > Switch phone...**,或运行开始菜单里的 "Phones";有多台手机时,程序启动会先显示列表。**Phone > Start another phone...** 让这台继续运行,再启动一台([说明](docs/command-line.md#several-phones-at-once),英文)。在 iPhone Duo 上,**Phone > Fold / Unfold**(Ctrl+F)展开或合上手机。命令行用法:在安装目录里运行 `vphone.cmd -VM <目录>` 和 `vphone.cmd -Stop`。

**搬移手机。** 选择 **Phone > Export phone...** 并指定新的 ZIP 文件名；程序先关机再导出。
在另一台电脑安装模拟器，首次启动页面选择 **Open an exported phone...**，再选择空目录。
使用 `vphone.cmd -VM FOLDER -Export FILE.zip` 前须先停止手机。
导出文件包含 Apple 软件和个人数据，不得分享或发布。在第二台电脑打开仍未验证。
详见[迁移到另一台电脑](docs/guide/move-to-another-pc.md)（英文）。

**安装应用。** 选 **Phone > Install app...**,或把 `.ipa` 拖到窗口上。也可以在安装目录里运行 `python vphoned.py install APP.ipa`。只有未加密的应用文件能用。**Phone > Apps...** 可以查看已安装的应用并移除它们。
状态栏会显示安装进度和直白的失败原因。把文件拖到手机画面上和 Apps 对话框仍未手动测试。

**启动不了时**

| 现象 | 处理 |
|---|---|
| 提示 "VM folder ... has no Disk.img"(或 `nvram.bin`、`ecid`、`config.plist`) | 选错了目录,或者拷贝不完整。运行开始菜单里的 "Phones",点 "Add a phone folder...",选包含这些文件的那一层目录。 |
| 提示 "Stopped in recovery mode: this phone cannot start iOS" | 手机磁盘里没有能启动的 iOS。重新制作手机;见[恢复模式](docs/guide/troubleshooting.md#recovery-mode)(英文)。 |
| 提示 "already running" | 上一台手机还在运行。用 Phone > Shut down,或 `vphone.cmd -Stop`。 |
| 手机画面在,但没有窗口(没有边框、菜单和底栏) | 手机还在运行时窗口进程被关掉了。再启动一次 vphone-windows:从 0.5.42 起它会给运行中的手机打开一个新窗口。 |
| 窗口黑屏超过几分钟 | 看手机目录里的 `qemu.err.log` 和 `serial.log`。最常见的原因是显卡或驱动不支持 `VK_EXT_external_memory_host`。 |
| `setup.sh` 构建 `linux-apfs-rw` 失败，提示 "No targets specified and no makefile found" | 新版 WSL 可能把 `/lib/modules/<release>/build` 挂载为只有 `include/`、没有 Makefile 的目录。上游只检查目录是否存在；机器上没有丢失或删除文件。用[本项目里的 vphone-linux](https://github.com/atomsprout/vphone-windows/tree/main/vphone-linux)制作手机目录可避免此问题：没有该 Makefile 时，它会改用 Microsoft 的内核源码构建。 |
| `create-vm.sh` 在 `prepare` 步骤因 GPU 驱动报错（"cannot be extracted with a temporary VM yet" 或 "is incomplete or invalid"） | vphone-linux 的检出太旧，或提取出的驱动文件夹缺文件。改用本项目里的 vphone-linux 并更新到最新，见[排错页](https://atomsprout.com/vphone-windows/docs/guide/troubleshooting)（英文）。 |
| 找不到 usbip，或恢复卡住并提示 "Unable to send data to ASR" | 更新程序和本项目的源码。设置脚本现在会沿 linux-tools 符号链接找到 Ubuntu 的 usbip。制作工具会停止所有运行中的 WSL 发行版内残留的 USB 辅助进程；它们共享网络和内核。见[排错页](docs/guide/troubleshooting.md)（英文）。 |
| 其他情况 | 带上这两个日志,到 [Discord](https://discord.gg/eGzEaP6TzR) 问,或者开一个 [issue](https://github.com/atomsprout/vphone-windows/issues)。 |

运行后,程序每次启动会联系 GitHub 一次,检查有没有新版本(见[能做什么](#能做什么))。升级时先关掉手机,再直接运行新的安装包覆盖旧版本:程序会被替换,手机文件夹不会被改动,也不用重做(见 [Update](docs/guide/install.md#update))。模拟器和两个图形库的源码以 `<组件>-<版本>-source.tar.gz` 的形式附在每个发布里。

### 从源码构建

Windows 源码由 `external/` 下的子模块固定版本，无需应用补丁。
源码和构建产物合计预留约 **7 GB**（不含工具、打包输出和手机镜像）。
**首次构建需要几十分钟；以后只重新构建有变化的部分**。
2026-12-06 已在 Windows 11 上验证 release 构建和安装包。
完整步骤、选项和故障排查见 [docs/build.md](docs/build.md)（英文）。

**1. 安装工具。** 安装 MSYS2，通过 Windows rustup 安装 Rust；需要制作安装包时，
还要安装 NSIS。从开始菜单打开 **MSYS2 CLANG64**，不要用 Git Bash 或 PowerShell。
运行 `pacman -Syu`，按提示重新打开 CLANG64 并再次运行，然后安装
[第 1 步中的软件包](docs/build.md#step-1-install-tools)。在 CLANG64 中运行：

```bash
export PATH="$(cygpath -u "$USERPROFILE")/.cargo/bin:$PATH"
```

```bash
rustup toolchain install nightly-2026-11-03 --profile minimal
```

```bash
rustup target add --toolchain nightly-2026-11-03 x86_64-pc-windows-gnullvm
```

依赖清单只在已经装齐工具的机器上使用过，尚未验证全新机器的安装流程。
如果某一步因缺少软件包而失败，请开一个
[issue](https://github.com/atomsprout/vphone-windows/issues)，注明缺少的软件包名称。

**2. 获取源码。** 在 CLANG64 中，先进入打算存放仓库的目录，再运行：

```bash
git clone https://github.com/atomsprout/vphone-windows.git
```

```bash
cd vphone-windows
```

```bash
git submodule update --init --depth 1
```

**3. 构建。** 在 CLANG64 中的仓库根目录运行：

```bash
bash build/build.sh
```

产物是 `_work\out\qemu-release\qemu-system-aarch64.exe`。
用 `--debug` 保留断言，用 `--out /d/builds/vphone` 指定其他输出目录。
输出路径不能有空格，也不能位于 `external/` 中。

**4. 不安装直接运行。** 打开 **Windows PowerShell**，进入同一个仓库根目录，
把示例手机目录替换成你自己的：

```powershell
.\app\vphone.cmd -VM "C:\vphone\ios27"
```

这会使用刚构建的 release 可执行文件。构建不会生成手机；
用安装好的程序制作，或者把制作程序也构建出来（[maker/README.md](maker/README.md)，英文）。

**5. 制作安装包。** 安装 NSIS 后，在 **Windows PowerShell** 中的仓库根目录运行
（如果 MSYS2 不在 `D:\msys64`，先将 `MSYS2_ROOT` 设为实际安装目录）：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File installer\build.ps1
```

要先构建制作程序（`bash maker/build.sh`，[说明](maker/README.md)，英文）。便携目录、安装包和源码归档生成在 `dist/` 下，版本号取自 `app/VERSION`。
使用自定义输出或 debug 可执行文件时，要向启动器和安装包脚本传入 `-Qemu`，
用法见[完整指南](docs/build.md)。

## 目录结构

| 路径 | 内容 |
|---|---|
| `app/` | Windows 启动器(`vphone.cmd`、`vphone.ps1`)、控制工具(`vphone-ctl.ps1`、`vphoned.py`)、打包脚本(`package.ps1`) |
| `installer/` | NSIS 安装包脚本和构建脚本 |
| `build/` | 统一构建脚本和构建说明 |
| `external/` | 固定版本的 atomsprout 分叉：QEMU、reims-vgpu、metal2vulkan |
| `maker/` | 在 Windows 上制作手机，不用 WSL |
| `vphone-linux/` | vphone-linux 的副本（MIT）：在 WSL2 里制作的另一条路，以及 `maker/` 共用的脚本 |
| `experiments/E-graphics-port` | 图形移植笔记 |
| `experiments/F-native-build` | QEMU 原生构建和音频笔记 |
| `experiments/G-vk-hostptr-probe` | 探针:把共享内存段导入 Vulkan |
| `tools/` | 基准测试(`bench.py`)和按线程统计 CPU(`thread-cpu.ps1`) |
| `docs/experiment-log.md` | 实验记录:做法、数据和结论(英文) |
| `docs/research-*.md` | 调研笔记和早期方案(英文) |
| `docs/` | 指南、参考文档、路线图、许可证说明和图片；索引见 [docs/README.md](docs/README.md) |
| `AGENTS.md` | 给编码代理和贡献者的工作规则 |
| `website/` | Docusaurus 英文站点、首页视频、博客和网站图片；构建方法见 [docs/site.md](docs/site.md) |

## 路线图

规划、现实预期和待办事项见 [docs/ROADMAP.md](docs/ROADMAP.md)(英文),每个版本的内容见 [CHANGELOG.md](CHANGELOG.md)(英文)。到目前为止的主要进展:

| 版本 | 内容 |
|---|---|
| 0.1 到 0.2 | iOS 在 Windows 窗口里运行,显卡渲染,有声音和触摸;可以安装未加密的应用 |
| 0.3 到 0.4 | 一键制作手机,预编译工具,把手机搬到另一台电脑 |
| 0.5.0 到 0.5.9 | 窗口不再卡住,游戏操作,可折叠的 iPhone Duo,支持更多电脑 |
| 0.5.10 到 0.5.31 | 做手机更快,iPad mini,越狱菜单,崩溃记录,AMD 和 Intel 显卡的规避办法 |
| 0.5.32 到 0.5.43 | OpenGL ES 应用能画出画面,安全模式,SSH 和 tweak |
| 0.5.50 到 0.5.63 | iPhone 16 外框,Flutter 颜色,稳定性,模拟器稍快 |
| 0.5.64 到 0.5.67 | 做手机:不含下载从 56 分钟降到 23 分钟(iPhone 16),首次启动从 10 分钟降到 7 分钟 |
| 0.5.68 到 0.5.71 | 每次启动都能连上 iOS;同时运行多部手机;支持没有 AVX 的处理器;复制出第二部手机 |
| 0.6.0 | 只用 Windows 就能做手机,不需要 WSL,连下载约 40 分钟 |

**接下来:** 处理用户电脑上的问题(现在做手机只需要这个程序),以及让 Windows 信任安装包。

不在计划内:登录 Apple ID、App Store、iMessage。虚拟手机过不了苹果的设备验证,目前没有可行的办法。

安装指的是未加密的应用文件。App Store 下载的应用受 FairPlay 保护,本项目不做解除。

## 法律

- 不分发任何 Apple 的文件。固件由使用者自己从 Apple 下载。
- 没有 App Store,也没有 Apple ID 登录。
- 本仓库自己写的代码用 MIT 许可证([LICENSE](LICENSE))。`external/` 下各分叉的改动沿用各自项目的许可证,见 [docs/LICENSING.md](docs/LICENSING.md)。

## 致谢

本项目直接建立在 [vphone-linux](https://github.com/YahiaAngelo/vphone-linux) 及其 QEMU 分叉、[vphone-cli](https://github.com/Lakr233/vphone-cli)、[reims-vgpu](https://github.com/steelbrain/reims-vgpu)、[metal2vulkan](https://github.com/steelbrain/metal2vulkan) 和 QEMU 之上。

感谢 weishu（[@weishu1024](https://x.com/weishu1024)）在项目前期与我们的大量讨论，以及我们的讨论带来的见解和想法。

感谢 [CLANKAK-DEV](https://github.com/CLANKAK-DEV) 提交的 [PR 4](https://github.com/atomsprout/vphone-windows/pull/4),以及 [reiasu2](https://github.com/reiasu2) 在 [issue 3](https://github.com/atomsprout/vphone-windows/issues/3) 里的详细报告。0.5.1 对可用线程少于 8 个的处理器的修复由此而来。

感谢每一位代码已进入本项目的贡献者:[CLANKAK-DEV](https://github.com/CLANKAK-DEV)、[R316N-BD](https://github.com/R316N-BD)、[omgelf](https://github.com/omgelf)、[MarcBlattmann](https://github.com/MarcBlattmann)、[aristache-labs](https://github.com/aristache-labs) 和 [bboytech](https://github.com/bboytech),也感谢所有带着日志报告问题的人。
