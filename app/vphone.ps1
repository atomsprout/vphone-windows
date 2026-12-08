# vphone-windows launcher: boots a vphone VM folder with the native Windows QEMU and shows the
# iPhone screen in a window. Double-click vphone.cmd, or:
#   powershell -ExecutionPolicy Bypass -File app\vphone.ps1 [-VM <folder>] [-Qmp 4455]
# Hybrid processors pin QEMU or its guest vCPUs to performance cores; -AllCores disables pinning.
# -Smp defaults to 8, or to the number of host threads QEMU may use when that is lower.
param(
    [string]$VM   = (Join-Path $PSScriptRoot '..\_work\vm-ios27'),
    [string]$Qemu = (Join-Path $PSScriptRoot '..\_work\out\qemu-release\qemu-system-aarch64.exe'),
    [string]$Dlls = 'D:\msys64\clang64\bin',
    [int]$Smp = 8, [string]$Mem = '8G', [int]$Qmp = 4455, [switch]$Console,
    [string]$BiosDir = (Join-Path $PSScriptRoot "../external/qemu-vphone/pc-bios"),
    [int]$Vsock = 4456, [switch]$Stop, [switch]$NoBar, [string[]]$Extra = @(),
    # -Gui: started from a shortcut, so report through dialogs instead of a console.
    # -ChooseVM: ask for the VM folder again (installed copy only).
    [switch]$Gui, [switch]$ChooseVM, [switch]$AllCores, [string]$Export
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'vphone-transfer-ui.ps1')
# Resolve development defaults only; explicit paths retain their existing meaning.
if (-not $PSBoundParameters.ContainsKey('Qemu') -and -not (Test-Path -LiteralPath $Qemu -PathType Leaf)) {
    foreach ($relative in '..\_work\qemu-vphone\build-opt\qemu-system-aarch64.exe', '..\_work\qemu-vphone\build\qemu-system-aarch64.exe') {
        $candidate = Join-Path $PSScriptRoot $relative
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { $Qemu = $candidate; break }
    }
}

function Show-Note([string]$Text, [string]$Icon = 'Information') {
    Add-Type -AssemblyName System.Windows.Forms
    [void][Windows.Forms.MessageBox]::Show($Text, 'vphone-windows', 'OK', $Icon)
}
function Show-MakePhone($Owner) {
    $f = New-Object Windows.Forms.Form
    $f.Text = 'Make a phone folder'; $f.StartPosition = 'CenterParent'
    $f.ClientSize = New-Object Drawing.Size(660, 440); $f.AutoScaleMode = 'Dpi'
    $f.Font = New-Object Drawing.Font('Segoe UI', 10)
    $intro = New-Object Windows.Forms.Label
    $intro.SetBounds(12, 12, 636, 48)
    $intro.Text = 'Needs WSL2; no Ubuntu setup needed. Needs 150 GiB free on one drive while it is made. Takes a few hours; about 13.5 GB of firmware plus tools.'
    $destination = New-Object Windows.Forms.TextBox
    $destination.SetBounds(12, 66, 530, 28); $destination.Text = Join-Path $env:LOCALAPPDATA 'vphone-windows\phone'
    $browse = New-Object Windows.Forms.Button; $browse.Text = 'Browse...'; $browse.SetBounds(550, 64, 98, 30)
    $browse.Add_Click({
        $picker = New-Object Windows.Forms.FolderBrowserDialog
        try { if ($picker.ShowDialog($f) -eq 'OK') { $destination.Text = $picker.SelectedPath } }
        finally { $picker.Dispose() }
    })
    $remove = New-Object Windows.Forms.CheckBox; $remove.SetBounds(12, 100, 636, 26)
    $remove.Text = 'Remove the build environment afterwards (frees about 60 GB)'
    $progress = New-Object Windows.Forms.Label; $progress.SetBounds(12, 130, 636, 42)
    $progress.Text = 'Choose an empty Windows folder. Start again with the same folder to resume.'
    $tail = New-Object Windows.Forms.TextBox; $tail.SetBounds(12, 176, 636, 204)
    $tail.Multiline = $true; $tail.ReadOnly = $true; $tail.ScrollBars = 'Both'; $tail.WordWrap = $false
    $start = New-Object Windows.Forms.Button; $start.Text = 'Start'; $start.SetBounds(440, 394, 100, 32)
    $cancel = New-Object Windows.Forms.Button; $cancel.Text = 'Cancel'; $cancel.SetBounds(548, 394, 100, 32)
    $job = @{ process = $null; folder = $null; log = $null; cancel = $false; killer = $null }
    $maker = Join-Path $PSScriptRoot 'vphone-make.ps1'
    $start.Add_Click({
        try {
            $job.folder = [IO.Path]::GetFullPath($destination.Text)
            $job.log = Join-Path $env:TEMP ('vphone-make-' + [guid]::NewGuid().ToString('N') + '.log')
            $args = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$maker`"", '-Destination', ('"' + $job.folder.TrimEnd('\') + '"'), '-Log', "`"$($job.log)`"")
            if ($remove.Checked) { $args += '-RemoveDistro' }
            $job.process = Start-Process powershell.exe -WindowStyle Hidden -ArgumentList $args -PassThru
            [void]$job.process.Handle
            $start.Enabled = $false; $browse.Enabled = $false; $destination.Enabled = $false; $remove.Enabled = $false
            $progress.Text = 'Checking WSL prerequisites...'
        } catch { $progress.Text = $_.Exception.Message; $job.process = $null }
    })
    $stop = {
        if ($job.process -and -not $job.process.HasExited) {
            if (-not $job.cancel) {
                $job.cancel = $true
                Set-Content -LiteralPath ($job.log + '.cancel') -Value 'cancel' -Encoding ASCII
                $progress.Text = 'Stopping the build process tree...'
                $job.killer = [Diagnostics.Stopwatch]::StartNew()
            }
            return
        }
        $job.folder = $null; $f.Close()
    }
    $cancel.Add_Click($stop)
    $f.Add_FormClosing({
        param($sender, $e)
        if ($job.process -and -not $job.process.HasExited) { $e.Cancel = $true; & $stop }
    })
    $timer = New-Object Windows.Forms.Timer; $timer.Interval = 500
    $timer.Add_Tick({
        if (-not $job.process) { return }
        try {
            if (Test-Path -LiteralPath $job.log) {
                $lines = @(Get-Content -LiteralPath $job.log -Tail 120 -Encoding UTF8)
                $tail.Text = $lines -join "`r`n"; $tail.SelectionStart = $tail.TextLength; $tail.ScrollToCaret()
                $status = @($lines | Where-Object { $_ -match '^(STEP |PROGRESS |DONE |FAILED )' })
                if ($status.Count -and -not $job.cancel) { $progress.Text = $status[-1] }
            }
            if ($job.cancel -and -not $job.process.HasExited -and $job.killer.Elapsed.TotalSeconds -gt 10) {
                [void](Start-Process taskkill.exe -WindowStyle Hidden -ArgumentList @('/PID', $job.process.Id, '/T', '/F') -PassThru)
                $job.killer.Restart()
            }
            if (-not $job.process.HasExited) { return }
            $success = $job.process.ExitCode -eq 0 -and -not $job.cancel
            $job.process.Dispose(); $job.process = $null
            if ($success) {
                foreach ($name in 'Disk.img', 'nvram.bin', 'ecid', 'config.plist') {
                    if (-not (Test-Path -LiteralPath (Join-Path $job.folder $name) -PathType Leaf)) { $success = $false }
                }
            }
            if ($success) { $f.DialogResult = 'OK'; $f.Close(); return }
            $progress.Text = "Stopped. See the log below and $($job.log). Start again to resume."
            $job.folder = $null; $job.cancel = $false
            $start.Enabled = $true; $browse.Enabled = $true; $destination.Enabled = $true; $remove.Enabled = $true
        } catch { $progress.Text = $_.Exception.Message }
    })
    $f.Controls.AddRange(@($intro, $destination, $browse, $remove, $progress, $tail, $start, $cancel))
    $timer.Start()
    $f.Show(); $f.Hide()
    try { if ($f.ShowDialog($Owner) -eq 'OK') { return $job.folder } }
    finally { $timer.Stop(); $timer.Dispose(); $f.Dispose() }
}
# First start of the installed copy: say what a phone folder is, where to get one, and let the
# user choose it. Returns the folder, or nothing if the user closed the window.
function Show-FirstStart {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    [Windows.Forms.Application]::EnableVisualStyles()
    $guide = 'https://atomsprout.com/vphone-windows/docs/guide/install'
    $ipsw  = 'https://updates.cdn-apple.com/2026FallFCS/38dca0ee-bb5d-4132-ad13-62d57bcd6d32/iPhone17,3_27.0.1_24A446_Restore.ipsw'
    $f = New-Object Windows.Forms.Form
    $f.Text = 'vphone-windows: choose your phone folder'; $f.StartPosition = 'CenterScreen'
    $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
    $f.Font = New-Object Drawing.Font('Segoe UI', 10); $f.AutoScaleMode = 'Dpi'
    $f.ClientSize = New-Object Drawing.Size(560, 460); $f.Padding = New-Object Windows.Forms.Padding(18)
    $ico = Join-Path $PSScriptRoot 'vphone.ico'
    if (Test-Path -LiteralPath $ico) { $f.Icon = New-Object Drawing.Icon($ico) }
    $p = New-Object Windows.Forms.FlowLayoutPanel
    $p.Dock = 'Fill'; $p.FlowDirection = 'TopDown'; $p.WrapContents = $false
    $add = {
        param($text, $bold, $url)
        $l = if ($url) { New-Object Windows.Forms.LinkLabel } else { New-Object Windows.Forms.Label }
        $l.Text = $text; $l.AutoSize = $true; $l.MaximumSize = New-Object Drawing.Size(520, 0)
        $l.Margin = New-Object Windows.Forms.Padding(0, 0, 0, 10)
        if ($bold) { $l.Font = New-Object Drawing.Font('Segoe UI', 12, [Drawing.FontStyle]::Bold) }
        if ($url) { $l.Tag = $url; $l.Add_LinkClicked({ Start-Process $this.Tag }) }
        $p.Controls.Add($l)
    }
    & $add 'One more thing before iOS can start' $true
    & $add 'This app is the emulator. iOS itself is not included: it runs from a phone folder that you make once on your own PC, from firmware that Apple publishes.'
    & $add 'If you already have a phone folder, choose it below. It is the folder that has Disk.img, nvram.bin, ecid and config.plist directly inside.'
    & $add 'If you do not have one yet, use Make a phone folder below (WSL2, a few hours, about 13.5 GB of firmware). The guide also has manual steps.'
    & $add 'Open the step-by-step guide' $false $guide
    & $add "Apple's firmware file this project is tested with (iPhone17,3, iOS 27.0.1, about 12 GB)" $false $ipsw
    $bar = New-Object Windows.Forms.FlowLayoutPanel
    $bar.Dock = 'Bottom'; $bar.FlowDirection = 'RightToLeft'; $bar.AutoSize = $true
    $bar.WrapContents = $true
    $state = @{ folder = $null }
    $close = New-Object Windows.Forms.Button; $close.Text = 'Close'; $close.AutoSize = $true
    $close.Add_Click({ $f.Close() })
    $pick = New-Object Windows.Forms.Button; $pick.Text = 'Choose phone folder...'; $pick.AutoSize = $true
    $pick.Add_Click({
        $dlg = New-Object Windows.Forms.FolderBrowserDialog
        $dlg.Description = 'Choose the phone folder: the one with Disk.img directly inside.'
        $dlg.ShowNewFolderButton = $false
        if ($dlg.ShowDialog($f) -ne 'OK') { return }
        $missing = @('Disk.img', 'nvram.bin', 'ecid', 'config.plist' | Where-Object { -not (Test-Path -LiteralPath (Join-Path $dlg.SelectedPath $_)) })
        if ($missing) {
            [void][Windows.Forms.MessageBox]::Show($f, "That folder is not a phone folder: it has no $($missing -join ', ').`n`nChoose the folder that contains Disk.img itself, not the one above it.", 'vphone-windows', 'OK', 'Warning')
            return
        }
        $state.folder = $dlg.SelectedPath; $f.Close()
    })
    $make = New-Object Windows.Forms.Button; $make.Text = 'Make a phone folder...'; $make.AutoSize = $true
    $make.Add_Click({
        $folder = Show-MakePhone $f
        if ($folder) { $state.folder = $folder; $f.Close() }
    })
    $open = New-Object Windows.Forms.Button; $open.Text = 'Open an exported phone...'; $open.AutoSize = $true
    $open.Add_Click({
        $zip = New-Object Windows.Forms.OpenFileDialog; $zip.Filter = 'Exported phone (*.zip)|*.zip'
        $target = New-Object Windows.Forms.FolderBrowserDialog; $target.Description = 'Choose a new empty folder for the imported phone.'
        try {
            if ($zip.ShowDialog($f) -ne 'OK' -or $target.ShowDialog($f) -ne 'OK') { return }
            if (Show-PhoneTransfer $f 'Import' $target.SelectedPath $zip.FileName) { $state.folder = $target.SelectedPath; $f.Close() }
        } finally { $zip.Dispose(); $target.Dispose() }
    })
    $bar.Controls.AddRange(@($close, $make, $pick, $open))
    $f.Controls.Add($p); $f.Controls.Add($bar); $f.AcceptButton = $pick
    # Started hidden from a shortcut, the first show of a window is swallowed; spend it here.
    $f.Show(); $f.Hide()
    [void]$f.ShowDialog()
    $state.folder
}
trap { if ($Gui){ Show-Note "$_" 'Error' }; break }
$ctl = Join-Path $PSScriptRoot 'vphone-ctl.ps1'
if ($Stop) { & $ctl -Port $Vsock -Stop; exit $LASTEXITCODE }
$packagedQemu = Join-Path $PSScriptRoot 'bin\qemu-system-aarch64.exe'
if (Test-Path -LiteralPath $packagedQemu -PathType Leaf) {
    if (-not $PSBoundParameters.ContainsKey('Qemu')) { $Qemu = $packagedQemu }
    if (-not $PSBoundParameters.ContainsKey('Dlls')) { $Dlls = Join-Path $PSScriptRoot 'bin' }
    if (-not $PSBoundParameters.ContainsKey('BiosDir')) { $BiosDir = Join-Path $PSScriptRoot 'share' }
    # The installed copy remembers the VM folder; -VM overrides and replaces it.
    $saved = Join-Path $env:APPDATA 'vphone-windows\vm-folder.txt'
    if ($PSBoundParameters.ContainsKey('VM')) {
        $VM = (Resolve-Path -LiteralPath $VM).Path
    } else {
        $VM = if (Test-Path -LiteralPath $saved) { (Get-Content -LiteralPath $saved -Raw).Trim() } else { '' }
        if ($ChooseVM -or -not $VM -or -not (Test-Path -LiteralPath (Join-Path $VM 'Disk.img'))) {
            if (-not $Gui) {
                throw 'A VM folder is required. Run: vphone.cmd -VM "C:\path\to\your VM folder" (containing Disk.img, nvram.bin, ecid, config.plist and the Apple boot ROMs).'
            }
            $VM = Show-FirstStart
            if (-not $VM) { exit 1 }
        }
    }
    [void](New-Item -ItemType Directory -Force -Path (Split-Path $saved -Parent))
    Set-Content -LiteralPath $saved -Value $VM -Encoding UTF8
    if ($ChooseVM) { exit 0 }
}
if ($Export) {
    if (Show-PhoneTransfer $null 'Export' $VM $Export) { exit 0 }
    exit 1
}
if (Get-Process qemu-system-aarch64 -ErrorAction SilentlyContinue) {
    $msg = 'vphone-windows is already running. Stop it with the Shut down button, or: vphone.cmd -Stop'
    if ($Gui) { Show-Note $msg 'Warning' } else { $msg }
    exit 1
}
$VM = (Resolve-Path -LiteralPath $VM).Path.Replace([char]92, [char]47)
$Qemu = (Resolve-Path -LiteralPath $Qemu).Path
foreach ($f in 'Disk.img', 'nvram.bin', 'ecid', 'config.plist') {
    if (-not (Test-Path "$VM/$f")) { throw "VM folder $VM has no $f" }
}
$ecid = (Get-Content "$VM/ecid" -Raw).Trim()
[xml]$plist = Get-Content "$VM/config.plist"
$rom = 'AVPBooter.vresearch1.bin'; $seprom = 'AVPSEPBooter.vresearch1.bin'
$keys = $plist.plist.dict.ChildNodes
for ($i = 0; $i -lt $keys.Count; $i++) {
    if ($keys[$i].Name -eq 'key' -and $keys[$i].InnerText -eq 'romImages') {
        $d = $keys[$i + 1].ChildNodes
        for ($j = 0; $j -lt $d.Count; $j++) {
            if ($d[$j].InnerText -eq 'avpBooter') { $rom = $d[$j + 1].InnerText }
            if ($d[$j].InnerText -eq 'avpSEPBooter') { $seprom = $d[$j + 1].InnerText }
        }
    }
}
$res = if (Test-Path "$VM/gfx-res") { (Get-Content "$VM/gfx-res" -Raw).Trim() } else { '860x1864' }

# The translation-engine switches vphone-linux's run-vphone.sh sets.
$env:VPHONE_TARGET_PAGE_BITS = '14'; $env:VPHONE_TLB_RANGE_PAGES = '1'
$env:VPHONE_XPAGE_LINKS = '1'; $env:VPHONE_RET_PREFETCH = '2'; $env:QEMU_TLB_UNSYNCED = '2'
$env:VPHONE_XHCI_NONREMOVABLE = '0x1fe'
# The graphics library keeps its record of used pipelines below HOME and prepares them at the next
# start. Windows does not set HOME for a program started from the Start menu.
if (-not $env:HOME) { $env:HOME = $env:USERPROFILE }
$env:REIMS_VGPU_WINDOW = '1'; $env:REIMS_VGPU_WINDOW_TITLE = 'vphone-windows'
# Ask Windows for an unused loopback port. Release it for the window's listener.
$controlListener = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 0)
try {
    $controlListener.Start()
    $controlPort = $controlListener.LocalEndpoint.Port
} finally { $controlListener.Stop() }
$env:REIMS_VGPU_WINDOW_CONTROL = "tcp:127.0.0.1:$controlPort"
$dropFile = Join-Path $env:TEMP ("vphone-drop-{0}.txt" -f [guid]::NewGuid())
$env:VPHONE_DROP_FILE = $dropFile
$env:Path = "$Dlls;$env:Path"

# The performance-core threads of a hybrid CPU as an affinity mask, 0 where pinning does not
# apply: -AllCores, a non-hybrid CPU, several processor groups, or any detection failure.
$perfMask = [long]0
if (-not $AllCores) {
    # Optional optimization: unsupported topology or any failure leaves affinity alone.
    try {
        if (-not ('VPhoneCorePlacement' -as [type])) {
            Add-Type @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Threading;

public static class VPhoneCorePlacement {
    const uint ProcessSetInformation = 0x0200;
    const uint ProcessQueryLimitedInformation = 0x1000;
    const uint Synchronize = 0x00100000;
    const uint ThreadQueryLimitedInformation = 0x0800;
    const uint ThreadSetAndQueryLimitedInformation = 0x0C00;
    const uint SnapThread = 0x00000004;
    const uint WaitObject0 = 0;
    const byte CpuSetAllocated = 0x02;
    const byte CpuSetAllocatedToTargetProcess = 0x04;
    static readonly IntPtr InvalidHandle = new IntPtr(-1);
    static readonly Regex TcgThread = new Regex(@"\ACPU (0|[1-9][0-9]*)/TCG\z");

    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    delegate int GetThreadDescriptionFn(IntPtr thread, out IntPtr description);
    static readonly GetThreadDescriptionFn GetThreadDescription = ResolveThreadDescription();

    [StructLayout(LayoutKind.Sequential)]
    struct ThreadEntry {
        public uint Size, Usage, ThreadId, OwnerProcessId;
        public int BasePriority, DeltaPriority;
        public uint Flags;
    }

    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool GetLogicalProcessorInformationEx(int rel, IntPtr buf, ref int len);
    [DllImport("kernel32.dll")]
    static extern ushort GetActiveProcessorGroupCount();
    [DllImport("kernel32.dll")]
    static extern bool GetSystemCpuSetInformation(IntPtr buffer, int length, out int returnedLength,
                                                  IntPtr process, uint flags);
    [DllImport("kernel32.dll")]
    static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
    [DllImport("kernel32.dll")]
    static extern bool GetProcessAffinityMask(IntPtr process, out UIntPtr processMask, out UIntPtr systemMask);
    [DllImport("kernel32.dll")]
    static extern bool SetProcessAffinityMask(IntPtr process, UIntPtr mask);
    [DllImport("kernel32.dll")]
    static extern bool GetThreadTimes(IntPtr thread, out long creation, out long exit, out long kernel, out long user);
    [DllImport("kernel32.dll")]
    static extern uint WaitForSingleObject(IntPtr handle, uint milliseconds);
    [DllImport("kernel32.dll")]
    static extern IntPtr CreateToolhelp32Snapshot(uint flags, uint pid);
    [DllImport("kernel32.dll")]
    static extern bool Thread32First(IntPtr snapshot, ref ThreadEntry entry);
    [DllImport("kernel32.dll")]
    static extern bool Thread32Next(IntPtr snapshot, ref ThreadEntry entry);
    [DllImport("kernel32.dll")]
    static extern IntPtr OpenThread(uint access, bool inherit, uint tid);
    [DllImport("kernel32.dll")]
    static extern uint GetProcessIdOfThread(IntPtr thread);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, ExactSpelling=true)]
    static extern IntPtr GetModuleHandleW(string module);
    [DllImport("kernel32.dll", CharSet=CharSet.Ansi, ExactSpelling=true)]
    static extern IntPtr GetProcAddress(IntPtr module, string name);
    [DllImport("kernel32.dll")]
    static extern bool SetThreadSelectedCpuSets(IntPtr thread, uint[] ids, uint count);
    [DllImport("kernel32.dll")]
    static extern UIntPtr SetThreadAffinityMask(IntPtr thread, UIntPtr mask);
    [DllImport("kernel32.dll")]
    static extern bool CloseHandle(IntPtr handle);
    [DllImport("kernel32.dll")]
    static extern IntPtr LocalFree(IntPtr memory);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, ExactSpelling=true)]
    public static extern bool SetEnvironmentVariableW(string name, string value);

    static GetThreadDescriptionFn ResolveThreadDescription() {
        // Windows 10 1607 only exports this entry point from KernelBase.dll.
        foreach (string module in new[] { "KernelBase.dll", "kernel32.dll" }) {
            IntPtr handle = GetModuleHandleW(module);
            if (handle == IntPtr.Zero) continue;
            IntPtr address = GetProcAddress(handle, "GetThreadDescription");
            if (address != IntPtr.Zero) {
                return (GetThreadDescriptionFn)Marshal.GetDelegateForFunctionPointer(address, typeof(GetThreadDescriptionFn));
            }
        }
        return null;
    }

    public static bool CanReadThreadDescription() { return GetThreadDescription != null; }

    public static long Performance() {
        if (IntPtr.Size != 8 || GetActiveProcessorGroupCount() != 1) return 0;
        int len = 0;
        GetLogicalProcessorInformationEx(0, IntPtr.Zero, ref len);
        if (len <= 0) return 0;
        IntPtr buf = Marshal.AllocHGlobal(len);
        try {
            if (!GetLogicalProcessorInformationEx(0, buf, ref len)) return 0;
            long best = 0; int top = -1, off = 0; bool mixed = false;
            while (off < len) {
                if (len - off < 48) return 0;
                int size = Marshal.ReadInt32(buf, off + 4);
                if (size < 48 || size > len - off || Marshal.ReadInt32(buf, off) != 0) return 0;
                byte cls = Marshal.ReadByte(buf, off + 9);
                short groups = Marshal.ReadInt16(buf, off + 30);
                long mask = Marshal.ReadInt64(buf, off + 32);
                short group = Marshal.ReadInt16(buf, off + 40);
                if (groups != 1 || group != 0) return 0;
                if (top >= 0 && cls != top) mixed = true;
                if (cls > top) { top = cls; best = mask; }
                else if (cls == top) best |= mask;
                off += size;
            }
            return mixed ? best : 0;
        } finally { Marshal.FreeHGlobal(buf); }
    }

    static long SameLlcMask(IntPtr process, long processMask, long effectivePerfMask) {
        int length;
        GetSystemCpuSetInformation(IntPtr.Zero, 0, out length, process, 0);
        if (length <= 0) return 0;
        IntPtr buffer = Marshal.AllocHGlobal(length);
        try {
            if (!GetSystemCpuSetInformation(buffer, length, out length, process, 0)) return 0;
            var entries = new List<KeyValuePair<int, byte>>();
            var perfLlcs = new HashSet<byte>();
            for (int offset = 0; offset < length;) {
                if (length - offset < 8) return 0;
                int size = Marshal.ReadInt32(buffer, offset);
                if (size < 8 || size > length - offset) return 0;
                if (Marshal.ReadInt32(buffer, offset + 4) == 0) {
                    if (size < 20 || Marshal.ReadInt16(buffer, offset + 12) != 0) return 0;
                    int logicalProcessor = Marshal.ReadByte(buffer, offset + 14);
                    if (logicalProcessor >= 64) return 0;
                    byte llc = Marshal.ReadByte(buffer, offset + 16);
                    byte flags = Marshal.ReadByte(buffer, offset + 19);
                    bool reservedForOtherProcess = (flags & CpuSetAllocated) != 0 &&
                                                   (flags & CpuSetAllocatedToTargetProcess) == 0;
                    long bit = 1L << logicalProcessor;
                    if (!reservedForOtherProcess && (processMask & bit) != 0) {
                        entries.Add(new KeyValuePair<int, byte>(logicalProcessor, llc));
                        if ((effectivePerfMask & bit) != 0) perfLlcs.Add(llc);
                    }
                }
                offset += size;
            }
            if (perfLlcs.Count == 0) return 0;
            long mask = 0;
            foreach (var item in entries) {
                if (perfLlcs.Contains(item.Value)) mask |= 1L << item.Key;
            }
            return mask;
        } finally { Marshal.FreeHGlobal(buffer); }
    }

    static uint[] PerformanceCpuSetIds(IntPtr process, long effectivePerfMask) {
        int length;
        GetSystemCpuSetInformation(IntPtr.Zero, 0, out length, process, 0);
        if (length <= 0) return new uint[0];
        IntPtr buffer = Marshal.AllocHGlobal(length);
        try {
            if (!GetSystemCpuSetInformation(buffer, length, out length, process, 0)) return new uint[0];
            var ids = new List<uint>();
            for (int offset = 0; offset < length;) {
                if (length - offset < 8) return new uint[0];
                int size = Marshal.ReadInt32(buffer, offset);
                if (size < 8 || size > length - offset) return new uint[0];
                // SYSTEM_CPU_SET_INFORMATION has a Size/Type header followed by the CpuSet record.
                if (Marshal.ReadInt32(buffer, offset + 4) == 0) {
                    if (size < 20 || Marshal.ReadInt16(buffer, offset + 12) != 0) return new uint[0];
                    int logicalProcessor = Marshal.ReadByte(buffer, offset + 14);
                    if (logicalProcessor >= 64) return new uint[0];
                    byte flags = Marshal.ReadByte(buffer, offset + 19);
                    bool reservedForOtherProcess = (flags & CpuSetAllocated) != 0 &&
                                                   (flags & CpuSetAllocatedToTargetProcess) == 0;
                    if ((effectivePerfMask & (1L << logicalProcessor)) != 0 && !reservedForOtherProcess) {
                        ids.Add(unchecked((uint)Marshal.ReadInt32(buffer, offset + 8)));
                    }
                }
                offset += size;
            }
            return ids.ToArray();
        } finally { Marshal.FreeHGlobal(buffer); }
    }

    static string ReadThreadDescription(IntPtr thread) {
        IntPtr description;
        if (GetThreadDescription(thread, out description) < 0) return null;
        try { return Marshal.PtrToStringUni(description); }
        finally { LocalFree(description); }
    }

    static int PopCount(long mask) {
        int count = 0;
        ulong value = unchecked((ulong)mask);
        while (value != 0) {
            value &= value - 1;
            count++;
        }
        return count;
    }

    static bool PinThread(IntPtr thread, uint[] ids, long effectivePerfMask) {
        if (ids.Length != 0 && SetThreadSelectedCpuSets(thread, ids, (uint)ids.Length)) return true;
        return SetThreadAffinityMask(thread, new UIntPtr(unchecked((ulong)effectivePerfMask))) != UIntPtr.Zero;
    }

    static uint FindEarliestThreadId(int pid) {
        IntPtr snapshot = CreateToolhelp32Snapshot(SnapThread, 0);
        if (snapshot == InvalidHandle) return 0;
        uint earliestTid = 0;
        long earliestCreation = long.MaxValue;
        try {
            var entry = new ThreadEntry { Size = (uint)Marshal.SizeOf(typeof(ThreadEntry)) };
            for (bool found = Thread32First(snapshot, ref entry); found; found = Thread32Next(snapshot, ref entry)) {
                if (entry.OwnerProcessId != pid) continue;
                IntPtr thread = OpenThread(ThreadQueryLimitedInformation, false, entry.ThreadId);
                if (thread == IntPtr.Zero) continue;
                try {
                    long creation, exitTime, kernel, user;
                    if (GetProcessIdOfThread(thread) == pid &&
                        GetThreadTimes(thread, out creation, out exitTime, out kernel, out user) &&
                        creation < earliestCreation) {
                        earliestCreation = creation;
                        earliestTid = entry.ThreadId;
                    }
                } finally { CloseHandle(thread); }
            }
            return earliestTid;
        } finally { CloseHandle(snapshot); }
    }

    static bool TryPinMainThread(int pid, uint[] ids, long effectivePerfMask) {
        uint mainTid = FindEarliestThreadId(pid);
        if (mainTid == 0) return false;
        IntPtr thread = OpenThread(ThreadSetAndQueryLimitedInformation, false, mainTid);
        if (thread == IntPtr.Zero) return true;
        try {
            if (GetProcessIdOfThread(thread) != pid) return false;
            string name = ReadThreadDescription(thread);
            if (!String.IsNullOrEmpty(name) && TcgThread.IsMatch(name)) return true;
            PinThread(thread, ids, effectivePerfMask);
            return true;
        } finally { CloseHandle(thread); }
    }

    public static int PinGuestVcpus(int pid, int smpCount, long perfMask, int timeoutMs) {
        if (smpCount <= 0) return 0;
        bool canSetProcess = true;
        IntPtr process = OpenProcess(ProcessSetInformation | ProcessQueryLimitedInformation | Synchronize, false, pid);
        if (process == IntPtr.Zero) {
            canSetProcess = false;
            process = OpenProcess(ProcessQueryLimitedInformation | Synchronize, false, pid);
        }
        if (process == IntPtr.Zero) return 0;
        try {
            UIntPtr processMaskRaw, systemMaskRaw;
            if (!GetProcessAffinityMask(process, out processMaskRaw, out systemMaskRaw)) return 0;
            long processMask = unchecked((long)processMaskRaw.ToUInt64());
            long effectivePerfMask = perfMask & processMask;
            if (effectivePerfMask == 0) return 0;
            if (canSetProcess) {
                // Keep QEMU off separate-LLC LP-E islands when the P-core LLC still leaves room for vCPUs and helpers.
                long llcMask = SameLlcMask(process, processMask, effectivePerfMask);
                if (llcMask != 0 && llcMask != processMask &&
                    (llcMask & effectivePerfMask) == effectivePerfMask &&
                    (llcMask & ~effectivePerfMask) != 0 &&
                    PopCount(llcMask) >= smpCount + 2) {
                    SetProcessAffinityMask(process, new UIntPtr(unchecked((ulong)llcMask)));
                }
            }
            uint[] ids = PerformanceCpuSetIds(process, effectivePerfMask);
            if (ids.Length == 0 && PopCount(effectivePerfMask) < smpCount) return 0;
            var processed = new HashSet<uint>();
            bool mainHandled = TryPinMainThread(pid, ids, effectivePerfMask);
            var pinned = new HashSet<int>();
            var elapsed = Stopwatch.StartNew();
            uint entrySize = (uint)Marshal.SizeOf(typeof(ThreadEntry));
            while (pinned.Count < smpCount && elapsed.ElapsedMilliseconds < timeoutMs) {
                if (WaitForSingleObject(process, 0) == WaitObject0) return pinned.Count;
                if (!mainHandled) mainHandled = TryPinMainThread(pid, ids, effectivePerfMask);
                IntPtr snapshot = CreateToolhelp32Snapshot(SnapThread, 0);
                if (snapshot != InvalidHandle) {
                    try {
                        var entry = new ThreadEntry { Size = entrySize };
                        for (bool found = Thread32First(snapshot, ref entry); found; found = Thread32Next(snapshot, ref entry)) {
                            if (entry.OwnerProcessId != pid || processed.Contains(entry.ThreadId)) continue;
                            IntPtr thread = OpenThread(ThreadSetAndQueryLimitedInformation, false, entry.ThreadId);
                            if (thread == IntPtr.Zero) continue;
                            try {
                                if (GetProcessIdOfThread(thread) != pid) continue;
                                string name = ReadThreadDescription(thread);
                                // QEMU sets the name after the thread has started.
                                if (String.IsNullOrEmpty(name)) continue;
                                processed.Add(entry.ThreadId);
                                Match match = TcgThread.Match(name);
                                int index;
                                if (!match.Success || !Int32.TryParse(match.Groups[1].Value, out index) || index >= smpCount) continue;
                                if (PinThread(thread, ids, effectivePerfMask)) {
                                    pinned.Add(index);
                                    if (pinned.Count == smpCount) return pinned.Count;
                                }
                            } finally { CloseHandle(thread); }
                        }
                    } finally { CloseHandle(snapshot); }
                }
                long remaining = timeoutMs - elapsed.ElapsedMilliseconds;
                if (remaining > 0) Thread.Sleep((int)Math.Min(50, remaining));
            }
            return pinned.Count;
        } finally { CloseHandle(process); }
    }
}
'@ -ErrorAction Stop
        }
        $perfMask = [VPhoneCorePlacement]::Performance()
    } catch { }
}
# More guest CPUs than host threads stall the start: iOS spins on locks whose holders are not
# running (issue 3; with eight guest CPUs held to four host threads the phone was not up after
# 20 minutes, and answered 19 seconds after the limit was lifted).
# Without an explicit -Smp the default is the number of threads QEMU may use when that is lower
# than eight, and never fewer than two. An explicit -Smp is used as given.
$totalThreads = [Environment]::ProcessorCount
$perfThreads = 0
if ($perfMask) {
    for ($bit = 0; $bit -lt 64; $bit++) { if (($perfMask -shr $bit) -band 1) { $perfThreads++ } }
}
if (-not $PSBoundParameters.ContainsKey('Smp')) {
    $threads = if ($perfMask) { $perfThreads } else { $totalThreads }
    if ($threads -lt $Smp) { $Smp = [Math]::Max(2, $threads) }
}

function Test-ExtraDisablesTieredPlacement([string[]]$Extra) {
    for ($i = 0; $i -lt $Extra.Count; $i++) {
        $arg = $Extra[$i]
        if ($arg -cmatch '^--?(smp|M|machine|readconfig)$') { return $true }
        if ($arg -cmatch '^--?icount$') {
            if ($i + 1 -ge $Extra.Count) { return $true }
            $icountOptions = $Extra[$i + 1] -replace ',,', '_'
            $i++
            if ($icountOptions -cmatch '(^|,)(shift|align)=' -or $icountOptions -cnotmatch '^[^,]*=') { return $true }
            continue
        }
        if ($arg -cmatch '^--?name$' -and $i + 1 -lt $Extra.Count) {
            # QEMU escapes literal commas inside option values by doubling them.
            $nameOptions = $Extra[$i + 1] -replace ',,', '_'
            $i++
            if ($nameOptions -cmatch '(^|,)debug-threads=(off|no|false|n)(,|$)' -or
                $nameOptions -cmatch ',nodebug-threads(,|$)') { return $true }
            continue
        }
    }
    return $false
}

function Get-PlacementMode([bool]$AllCores, [long]$PerfMask, [int]$PerfThreads, [int]$TotalThreads, [int]$Smp,
                           [bool]$CanReadThreadDescription, [string[]]$Extra) {
    if ($AllCores -or $PerfMask -eq 0) { return 'None' }
    if ($PerfThreads -ge ($Smp + 2) -or $TotalThreads -le $PerfThreads -or
        -not $CanReadThreadDescription -or (Test-ExtraDisablesTieredPlacement $Extra)) { return 'WholeProcess' }
    return 'Tiered'
}
$canReadThreadDescription = $perfMask -ne 0 -and [VPhoneCorePlacement]::CanReadThreadDescription()
$placement = Get-PlacementMode $AllCores.IsPresent $perfMask $perfThreads $totalThreads $Smp $canReadThreadDescription $Extra

$machine = "vresearch101,ecid=$ecid,sep-rom=$VM/$seprom," +
           "gfx-device=apple-gfx-mmio,memory-backend=ram0,gfx-modes=$res@60"
$a = @(
    '-M', $machine, '-accel', 'tcg,tb-size=2048',
    '-smp', "$Smp,maxcpus=$($Smp + 1)", '-m', $Mem, '-bios', "$VM/$rom",
    '-drive', "file=$VM/nvram.bin,if=pflash,format=raw,offset=16384,file.locking=off",
    '-drive', "file=$VM/Disk.img,if=pflash,format=raw,file.locking=off",
    '-drive', "file=$VM/Disk.img,if=none,id=root-pci,format=raw,file.locking=off",
    '-drive', "file=$VM/nvram.bin,if=none,id=aux-pci,format=raw,offset=16384,file.locking=off",
    '-object', "memory-backend-ram,id=ram0,size=$Mem,share=on",
    '-global', "apple-gfx-mmio.resolution=$res",
    '-serial', "file:$VM/serial.log", '-monitor', 'none', '-display', 'none',
    '-qmp', "tcp:127.0.0.1:$Qmp,server=on,wait=off"
)
if (Test-Path "$VM/SEPStorage") {
    $a += @('-drive', "file=$VM/SEPStorage,if=none,id=sep-storage,format=raw,file.locking=off")
}
if (Test-Path -LiteralPath $BiosDir) { $a += @('-L', (Resolve-Path -LiteralPath $BiosDir).Path.Replace([char]92, [char]47)) }
if ($Vsock -gt 0) { $a += @("-device", "virtio-vsock-user-pci,guest-cid=3,host-port=$Vsock") }
$a += $Extra
$style = if ($Console) { 'Normal' } else { 'Hidden' }
# Start-Process joins ArgumentList with spaces. Quote each argument using the
# Windows CRT rules so VM/firmware paths (and -Extra values) survive that join.
$quotedArgs = foreach ($arg in $a) {
    '"' + ([regex]::Replace([regex]::Replace([string]$arg, '(\\*)"', '$1$1\"'), '(\\+)$', '$1$1')) + '"'
}
# QEMU also pins itself in os-win32.c. Disable that for a tiered launch or -AllCores.
if ($AllCores) { $env:VPHONE_CPUS = 'all' }
try {
    if ($placement -eq 'Tiered') {
        $previousCpus = (Get-Item -LiteralPath Env:VPHONE_CPUS -ErrorAction Ignore).Value
        $env:VPHONE_CPUS = 'all'
    }
    $p = Start-Process -FilePath $Qemu -ArgumentList $quotedArgs -WindowStyle $style -PassThru `
        -RedirectStandardError "$VM/qemu.err.log" -RedirectStandardOutput "$VM/qemu.out.log"
} finally {
    if ($placement -eq 'Tiered') {
        # Windows PowerShell turns an empty environment value into a deletion.
        if ($previousCpus -ceq '') { [void][VPhoneCorePlacement]::SetEnvironmentVariableW('VPHONE_CPUS', '') }
        else { $env:VPHONE_CPUS = $previousCpus }
    }
}
if ($placement -eq 'WholeProcess') {
    # Optional optimization: a failure leaves affinity alone.
    try { $p.ProcessorAffinity = [IntPtr]$perfMask } catch { }
} elseif ($placement -eq 'Tiered') {
    try { [void][VPhoneCorePlacement]::PinGuestVcpus($p.Id, $Smp, $perfMask, 10000) } catch { }
}
if ($Vsock -gt 0 -and -not $NoBar) {
    # Waits for iOS, sets its clock, unlocks it and shows the Home/Lock/Volume bar.
    Start-Process powershell -WindowStyle Hidden -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass',
        '-File', "`"$ctl`"", '-Attend', '-Control', $controlPort, '-Port', $Vsock, '-Qmp', $Qmp, '-QemuPid', $p.Id, '-VM', ('"' + $VM + '"'), '-DropFile', "`"$dropFile`"")
}
if (-not $Gui) {
    "vphone-windows started (pid $($p.Id)); the iPhone window appears in about a minute."
    "Stop it with: vphone.cmd -Stop"
}
