---
title: Daily use
---

Start **vphone-windows** from the Start menu. Click to tap, drag to swipe, and hold the mouse button for a long press. Type with the keyboard. The mouse supplies one finger. Hold Ctrl and drag to pinch. Keys and a controller can be bound to places on the screen; see [Game controls](game-controls.md).

![Settings in the Windows window](../images/window-settings.png)

For iPhone 16, the window starts with a Black device frame around the live screen. A rounded
title bar sits above the phone and a status bar sits below it. The title bar shows the iOS
version on the left and **iPhone 16** in the center. Drag the title bar to move the
window. Drag the edges of the window or the phone frame to resize it; the picture keeps its
shape. Click its menu button to open a drop-down with **Phone**, **View** and **Help**. Use **View > Frame color** to choose Black, Red,
Pink, Teal, Ultramarine or White. **View > Classic window** returns to the previous layout;
**View > iPhone 16 frame** switches back. The view and color are remembered between starts.
Other phone models keep the classic window. The frame artwork comes from
[OpenFrames](https://github.com/ethylene-glycol/openframes) under CC0.
The size, view and color are remembered per model in `%APPDATA%\vphone-windows\window.json`.
The frame was checked on 2026-12-20 with an iPhone 16 (iOS 27.0.1) on an NVIDIA PC: rotation,
the classic window and back, a frame color, resizing from the frame's edge and Game controls
all worked; see the [changelog](https://github.com/atomsprout/vphone-windows/blob/main/CHANGELOG.md)
for what was and was not checked.

## Phone menu

**Open** in **Phone > Apps...** can take longer to answer than the app takes to appear, especially just
after boot. If the launch reply is late or does not confirm the foreground app, the dialog
can check again without opening the app a second time. **In front on recheck** means that
iOS verified the selected app later. If you see **Foreground unconfirmed**, look at the
phone before you try again. The app may already be open.

| Item | Shortcut | Action |
|---|---|---|
| Install app... | Ctrl+I | Choose an unencrypted `.ipa`; see [Install apps](install-apps.md) |
| Game controls > Off / profile name | | Disable mappings or load a profile |
| Game controls > Edit... | | Edit a phone-folder profile in Notepad |
| Game controls > Reload | Ctrl+G | Load the edited file or reload the active profile |
| Game controls > Show mouse position | | Toggle picture coordinates in the status bar |
| Apps... | | List, open or remove installed apps. You can browse while a request runs. Wait for it to finish before opening or removing another app. |
| Home | Ctrl+H | Go Home, or unlock if locked |
| Previous app | | On an unlocked iPad, send Command-Tab to switch back to the previous app. **Sent Command-Tab** confirms the key press. If the service does not acknowledge it, the status bar reports **No confirmation for Command-Tab**. The iPad decides which app comes forward. |
| Lock / Wake | Ctrl+L | Lock the phone or wake a blanked screen |
| Fold / Unfold | Ctrl+F | Open or close an iPhone Duo; other phones do not have this item |
| Auto-lock > Never | | Disable automatic locking |
| Auto-lock > After 2 minutes | | Set the delay |
| Auto-lock > After 5 minutes | | Set the delay |
| Background services > Fewer (no Siri, Wallet, Find My, App Store...) | | Apply the trimmed service profile from the next start |
| Background services > All | | Restore disabled services from the next start |
| Jailbreak > Install Irisin... | | After a question, install the Irisin package manager and a root folder for packages, then open Irisin |
| Jailbreak > Remove... | | After a question, remove Irisin and that folder with every package in it |
| Turn on OpenGL ES... | | For a phone made before 0.5.32, answer Yes in the OpenGL ES box while it is running, then shut it down and start it again; see [Compatibility](../compatibility.md#why-opengl-es-fails) |
| Fix OpenGL ES mipmaps... | | Make the OpenGL ES mipmap fix again (from 0.5.59 it is made by itself once per phone), after a Yes in the OpenGL ES mipmaps box: shut the phone down, change 8 bytes of iOS's OpenGL ES renderer in its disk (about a minute), and start it again; see [Compatibility](../compatibility.md#phiras-crash-fixed-in-0558) |
| Set location... | | Turn Location Services on and set the phone's position to the latitude and longitude you type |
| Use this PC's location | | Turn Location Services on and set the phone's position once to where Windows says this PC is (from 0.5.51). Windows works the position out itself, usually from nearby Wi-Fi networks with Microsoft's location service; the app sends nothing anywhere. Needs Location and "Let desktop apps access your location" on in Windows Settings > Privacy & security > Location; otherwise the status bar says so. The phone keeps the position until you set another |
| Share clipboard with Windows | | On by default (from 0.6.2): share copied text between the PC and iOS; see [Clipboard](#clipboard) below |
| Volume up | Ctrl+Up | Raise volume |
| Volume down | Ctrl+Down | Lower volume |
| Mute | Ctrl+M | Switch Silent Mode on or off, as the ring/silent switch does; iOS ignores a second press within about a second |
| Screenshot | Ctrl+S | Save a JPEG screenshot |
| Open screenshot folder | | Open the screenshot directory in Explorer |
| Pause | Ctrl+P | Stop the whole phone, or let it go on; see below |
| Export phone... | | Shut down, then export to a new ZIP file |
| Switch phone... | | Shut down, then show the list of phones |
| Start another phone... | | Show the list of phones and start one more; this one keeps running |
| Shut down | | Close through the shutdown confirmation |

**Pause** stops the virtual phone's processors and keeps everything as it is. Paused, the emulator used 0.02 processor cores instead of several, but it keeps its memory (9 to 10 GB here). Press Ctrl+P again and iOS goes on from the same picture; the clock is set again. Measured on 2026-12-07 with one phone, paused for up to three minutes; longer pauses have not been tested. A paused phone is woken to shut down when Windows shuts down (next section).

Auto-lock writes the phone setting and takes effect within about 20 seconds. Sound is raised four times on the PC side, because iOS plays to the emulated sound device at about a twentieth of full scale; `VPHONE_SOUND_GAIN` (1 to 16) changes that before the phone starts. How late it comes has not been measured.

Screenshots go into `vphone` inside your Windows Pictures folder. Names use `vphone-yyyyMMdd-HHmmss.jpg`. The status bar reports **Saved NAME (Phone > Open screenshot folder)**. Use **Open screenshot folder** to find the actual directory, including when Windows redirects Pictures.

**Phone > Turn on OpenGL ES...** changes nothing unless you choose it. (A phone made with the
0.5.36 tools archive or later gets the same change once, by itself, at its first start.) It keeps the original
kernel on the phone as `kernelcache.before-opengles`; there is no undo menu. The command-line
form was verified on 2026-12-12 on an iPhone 16 with iOS 27.0.1; the menu itself was not clicked.

The OpenGL ES mipmap fix is made by the launcher by itself, once per phone: a new phone gets it
at its first start, and from 0.5.59 a phone made earlier gets it at its first start with 0.5.59 or
later (a window shows `Making the OpenGL ES mipmap fix in this phone` for about a minute). The
outcome is kept in `.gles-mipmap-checked` in the phone folder, and the disk is not searched again.
**Phone > Fix OpenGL ES mipmaps...** makes the fix again, for example after it failed. It has no
undo. If the fix cannot be
made, nothing is changed, the reason is shown and kept in `.gles-mipmap-failed` in the phone
folder. The menu item was not clicked in testing; the launcher step it asks for, with its
progress window, was run on 2026-12-21 on an iPhone 16 with iOS 27.0.1, and the automatic fix of
0.5.59 on an iPhone Duo with iOS 27.1.
See [Compatibility](../compatibility.md#why-opengl-es-fails) for the operation and testing limits.

## Clipboard

From 0.6.2 the PC and iOS share copied text, while **Phone > Share clipboard with Windows** is ticked (it is by default; the choice is kept in `window.json`).

- Text copied in iOS reaches Windows' clipboard when you leave the phone's window, for example by clicking another program. Paste it there with Ctrl+V.
- Text copied on the PC reaches iOS when you come back to the phone's window. Paste it in iOS with its own Paste, from a long press in a text field.

Ctrl+C and Ctrl+V in the phone's window are not used for this: the picture sends every key to iOS, and iOS copies and pastes with Command, not Ctrl. Only text is shared, up to a million characters; pictures and files are not. When the phone starts, neither side's clipboard is changed. It works through the phone's control service, vphoned; if a phone's vphoned has no clipboard, the status bar says so and nothing is shared.

## Jailbreak

The [Jailbreak](jailbreak.md) page has the whole story: what is installed, the steps, root,
what was checked and what does not work. In short:

- **Phone > Jailbreak > Install Irisin...** installs the Irisin package manager in a folder of
  its own (the "roothide" layout). No exploit is involved: the phone is Apple's research phone
  with its checks already relaxed.
- **Phone > Jailbreak > Remove...** takes that folder and every package in it away again, in
  about 10 seconds and without a restart.
- On a phone made before 0.5.43, tweaks need **Phone > Jailbreak > Fix tweak signatures**
  (from 0.5.40) after each install; a phone made with 0.5.43 or later does it itself. Without it, ElleKit, the injector they need, makes iOS kill Settings and the shell.
  **Remove...** undoes it either way.

Packages are other people's software and can stop the phone from starting. Use
**Phone > Export phone...** first if you want a way back. A restart from inside iOS works from
release 0.5.26. It does not change which apps run: only unencrypted `.ipa` files are supported.

### Packages and SSH

In Irisin, add both OwnGoal sources (**Add All** on its first pages), then install **OwnGoal
Bootstrap for vphone** and answer **Bootstrap Install**: that brings apt, dpkg, a shell and an
SSH server, in 4 to 7 minutes on the test PC. **Phone > Jailbreak > Open SSH** (from 0.5.38) then
opens a window with `ssh` logged in as `mobile`. It needs Windows' OpenSSH client. See
[Install the base system](jailbreak.md#install-the-base-system) and [SSH](jailbreak.md#ssh) for
the steps, root, and why 0.5.38's window can close at once after a new install (fixed in 0.5.39).

## Fold and unfold an iPhone Duo

![An unfolded iPhone Duo in the Windows window](../images/window-duo.png)

**Phone > Fold / Unfold** (Ctrl+F) opens or closes the phone. Open, iOS shows its wide inner display and the
window turns with it; apps such as Settings change to two columns. Folding locks the phone, so press
Ctrl+H to go on. A phone that was shut down open starts open. Since 0.5.4 the
folded window is as high as the unfolded one and about half as wide.

After a start, give an iPhone Duo about five minutes. Until then its Home Screen can stand still, a tap
can be carried out late, and iOS can close an app that does not answer in time, also when you unfold
the phone with an app open.

## View menu

| Item | Shortcut |
|---|---|
| Actual size | Ctrl+1 |
| 75% | Ctrl+2 |
| 50% | Ctrl+3 |
| Fit to screen | Ctrl+0 |
| Rotate left | Ctrl+Left |
| Rotate right | Ctrl+Right |

The Rotate items turn the window and, since 0.5.28, tell iOS that the device was turned: an iPad
mini goes to landscape. See [Rotation and pinch](game-controls.md#rotation-and-pinch).

Rotation turns the picture only; iOS is not told to turn. Use it for games that draw in landscape.

The shell limits the size to the current monitor's working area. **Fit to screen** and **Actual size**
each set a 100% reference. Actual size uses the guest's pixel dimensions when they fit. **75%**
and **50%** resize the picture relative to the last reference you selected. The status bar updates
when you drag a window edge.

## Help menu

| Item | Action |
|---|---|
| Website | Open the project site |
| Discord | Open the project Discord |
| Telegram | Open the project Telegram |
| Follow on X | Open the linked X page |
| The phone does not start | Open [what to do](troubleshooting.md#recovery-mode) about a phone that stops in recovery mode |
| Report a problem | Open GitHub issues |
| Save logs for a report... | Write one ZIP with the phone folder's `qemu.err.log`, `serial.log`, `qemu.out.log`, `restore-info.json` and `gfx-res` (the last 8 MB of each), after a crash of the emulator also `qemu.err.crash.log` and the newest `crash-*.dmp` (since 0.5.29), and an `info.txt` with the app version, the status-bar text, Windows, processor, graphics card and driver, and memory. With `REIMS_VGPU_TRACE` set ([Command line](../command-line.md)), the graphics trace too. Nothing is sent; attach the file to your report. It works while the phone is running or stuck. The logs can contain folder names from your PC |
| Check for updates | Check GitHub's public release list now |
| About | Show the app version and project information |

The current source includes **Follow on X**. At startup the app checks GitHub's public release list once. If a newer version exists, the status bar offers **Version X is available**. Nothing is sent except that request. Download and run the new installer yourself; see [Install](install.md#update).

## Shut down and change phones

Close the window or choose **Phone > Shut down**, then confirm. This requests a clean iOS shutdown. With 0.6.2 it took 9 to 14 seconds on the test PC; before, up to 21. Where the time goes, measured on 2026-12-31 on an iPhone 16 made with the 0.6.1 maker: iOS stopping its services took 4 to 5 seconds, unmounting its volumes and the SEP about 3, and the emulator's exit about 2. The 21-second shutdowns were iOS's cellular service, CommCenter, which has no modem in the virtual phone and sometimes did not stop when asked, so iOS waited 14 seconds before killing it; from 0.6.2 the app ends CommCenter just before it asks for the shutdown. Let it finish before starting again, copying the phone folder or replacing the emulator. If iOS seems stuck while shutting down, closing the window again asks "iOS is still shutting down. Stop it now?"; stopping it is like pulling the power, so use it only when the shutdown does not finish.

Shutting down, restarting or signing out of Windows while a phone runs (since 0.5.60): the window
holds Windows back with "Shutting down iOS so that the phone is not damaged", shuts iOS down
without asking and closes when the emulator has gone; Windows then goes on. iOS that has not shut
down after 90 seconds is stopped, and so is an iOS that has not finished starting. Choosing **Shut down anyway** on Windows' screen ends iOS like a
power cut. A forced restart, such as one by Windows Update at a set time, may not wait either, so
shut the phone down first when you can.

The window helper and iOS are separate processes. Forcibly closing the helper can leave iOS running without a picture. From the install folder, request shutdown with:

```powershell
.\vphone.cmd -Stop
```

Every phone is a folder of its own, with its own iOS, apps and data. With one phone the app starts it
directly. With two or more it first shows the list, with the one used last selected: press Enter or
double-click one to start it. **Phones** in the Start menu always shows the list.

| Button | What it does |
|---|---|
| Start | Start the selected phone |
| Make a phone... | [Make](phone-folder.md) an iPhone 16, an iPhone Duo or an iPad mini |
| Copy this phone... | Make a [second phone](#a-second-phone-from-one-you-have) from the selected one, which must be shut down (from 0.5.71) |
| Add a phone folder... | Add a phone folder that is already on this PC |
| Open an exported phone... | Unpack a phone from [another PC](move-to-another-pc.md) and add it |
| Remove from list | Forget the phone; its files stay where they are |
| Two phones at once | Give each phone half of the fast processor cores from its next start, for running two of them (from 0.5.69) |

**Phone > Switch phone...** shuts the running phone down and shows the list. **Phone > Start another
phone...** shows it with this phone left running; phones that run are marked **(running)**. See
[Several phones at once](../command-line.md#several-phones-at-once) for what each one takes.
A phone whose folder or drive is missing is shown as **(not found)**.

From the install folder, this starts a phone and adds it to the list:

```powershell
.\vphone.cmd -VM "C:\vphone\ios27"
```

## A second phone from one you have

From 0.5.71, **Copy this phone...** in the list of phones makes a second phone without installing iOS again.
Shut the phone down, select it, click **Copy this phone...** and choose a new folder on an NTFS drive. On the test PC this
took 14 seconds for a phone of 20 GB on an NVMe drive; a hard disk takes minutes. The copy is then in the list.

- The copy has everything the phone has: apps, data, settings, signed-in accounts, and the keys that protect its data.
  Treat it as private as the phone itself.
- It gets a device identity of its own (ECID), so iOS and tools on the PC take it for another device. The serial number is
  `vphone-1337` on every phone.
- To have a clean phone to copy from, copy a phone right after its first start, before you add anything, and leave
  that copy alone.
- Two phones signed in to one Apple Account were not tried.

From a command line:

```powershell
.\vphone.cmd -VM "C:\vphone\ios27" -CopyTo "C:\vphone\second"
```

## Move a phone to another PC

**Phone > Export phone...** writes the phone to one ZIP file, and **Open an exported phone...** opens
it on the other PC. The steps are in [Move to another PC](move-to-another-pc.md).

## Performance options

Wait through the first few minutes of iOS background work before judging performance. QEMU uses performance cores by default on detected hybrid CPUs; where there are few of them, graphics and disk work moves to the efficiency cores. To compare all host cores, use:

```powershell
.\vphone.cmd -AllCores
```

The paired tests found steadier scrolling with performance-core pinning. Non-hybrid CPUs, multiple processor groups and detection failures retain the existing affinity. More host or guest CPUs did not solve the serial launch bottleneck.

Trimming services is optional, not automatic. Choose
**Phone > Background services > Fewer (no Siri, Wallet, Find My, App Store...)** to disable
background services for those features. Weather and `com.apple.generativeexperiencesd`
remain enabled. **Phone > Background services > All** restores disabled services.
Restart the phone for either choice to take effect.

With Python available, the command-line option from the install folder is:

```powershell
python vphoned.py services trimmed
```

Reboot the phone for it to take effect. It keeps Weather by default. In the recorded comparison it reduced idle use from 0.58 to 0.41 host cores; scrolling was within noise. Restore disabled services on the next boot with:

```powershell
python vphoned.py services none
```

See [Benchmarks](../benchmarks.md) for conditions and caveats and [Command line](../command-line.md) for more controls.
