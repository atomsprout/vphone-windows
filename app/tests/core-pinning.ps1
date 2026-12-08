# Local checks against the launcher and Windows scheduler APIs. No QEMU process is started.
$ErrorActionPreference = 'Stop'
$launcher = Join-Path (Split-Path $PSScriptRoot -Parent) 'vphone.ps1'
"PowerShell $($PSVersionTable.PSVersion)"
foreach ($path in $launcher, $PSCommandPath) {
    if ([IO.File]::ReadAllText($path).Contains("`r")) { throw "Expected LF line endings in $path" }
    "$(Split-Path $path -Leaf) uses LF line endings"
}
$tokens = $null; $errors = $null
$ast = [Management.Automation.Language.Parser]::ParseFile($launcher, [ref]$tokens, [ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
'vphone.ps1 parsed'

$coreType = $ast.Find({
    param($node)
    $node -is [Management.Automation.Language.StringConstantExpressionAst] -and
        $node.StringConstantType -eq 'SingleQuotedHereString' -and $node.Value.Contains('public static class VPhoneCorePlacement')
}, $true)
if (-not $coreType) { throw 'VPhoneCorePlacement source was not found' }
Add-Type -TypeDefinition $coreType.Value
foreach ($functionName in 'Test-ExtraDisablesTieredPlacement', 'Get-PlacementMode') {
    $function = $ast.Find({
        param($node)
        $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $functionName
    }, $true)
    if (-not $function) { throw "$functionName was not found" }
    . ([ScriptBlock]::Create($function.Extent.Text))
}

$cases = @(
    @{ PerfMask = 0xffff; PerfThreads = 16; TotalThreads = 32; Smp = 8; AllCores = $false; Expected = 'WholeProcess' },
    @{ PerfMask = 0xf; PerfThreads = 4; TotalThreads = 16; Smp = 4; AllCores = $false; Expected = 'Tiered' },
    @{ PerfMask = 0xf; PerfThreads = 4; TotalThreads = 16; Smp = 3; AllCores = $false; Expected = 'Tiered' },
    @{ PerfMask = 0xf; PerfThreads = 4; TotalThreads = 16; Smp = 2; AllCores = $false; Expected = 'WholeProcess' },
    @{ PerfMask = 0x3f; PerfThreads = 6; TotalThreads = 14; Smp = 6; AllCores = $false; Expected = 'Tiered' },
    @{ PerfMask = 0xf; PerfThreads = 4; TotalThreads = 4; Smp = 4; AllCores = $false; Expected = 'WholeProcess' },
    @{ PerfMask = 0; PerfThreads = 4; TotalThreads = 4; Smp = 4; AllCores = $false; Expected = 'None' },
    @{ PerfMask = 0xf; PerfThreads = 4; TotalThreads = 16; Smp = 4; AllCores = $true; Expected = 'None' }
)
foreach ($case in $cases) {
    $mode = Get-PlacementMode $case.AllCores $case.PerfMask $case.PerfThreads $case.TotalThreads $case.Smp $true @()
    $topology = "P=$($case.PerfThreads) Total=$($case.TotalThreads) Mask=$($case.PerfMask) Smp=$($case.Smp) AllCores=$($case.AllCores)"
    if ($mode -ne $case.Expected) { throw "$topology expected $($case.Expected), got $mode" }
    "$topology -> $mode"
}

$extraCases = @(
    @{ Extra = @('-smp', '2,maxcpus=3'); Expected = 'WholeProcess' },
    @{ Extra = @('--smp', '2,maxcpus=3'); Expected = 'WholeProcess' },
    @{ Extra = @('-name', 'guest=phone,debug-threads=off'); Expected = 'WholeProcess' },
    @{ Extra = @('--name', 'debug-threads=false,guest=phone'); Expected = 'WholeProcess' },
    @{ Extra = @('-name', 'phone,nodebug-threads'); Expected = 'WholeProcess' },
    @{ Extra = @('-icount', 'shift=0'); Expected = 'WholeProcess' },
    @{ Extra = @('--icount', 'shift=0'); Expected = 'WholeProcess' },
    @{ Extra = @('-name', 'guest=phone,,debug-threads=off'); Expected = 'Tiered' },
    @{ Extra = @('-name', 'guest=phone,debug-threads=on'); Expected = 'Tiered' },
    @{ Extra = @('-name', '-smp'); Expected = 'Tiered' },
    @{ Extra = @('-icount', 'sleep=off'); Expected = 'Tiered' },
    @{ Extra = @('-icount', '0'); Expected = 'WholeProcess' },
    @{ Extra = @('-M', 'smp.cpus=2,smp.maxcpus=3'); Expected = 'WholeProcess' },
    @{ Extra = @('--machine', 'smp.cpus=2'); Expected = 'WholeProcess' },
    @{ Extra = @('-readconfig', 'vphone.cfg'); Expected = 'WholeProcess' }
)
foreach ($case in $extraCases) {
    $mode = Get-PlacementMode $false 0xf 4 16 4 $true $case.Extra
    $extraLabel = $case.Extra -join ' '
    if ($mode -ne $case.Expected) { throw "Extra [$extraLabel] expected $($case.Expected), got $mode" }
    "Extra [$extraLabel] -> $mode"
}
$mode = Get-PlacementMode $false 0xf 4 16 4 $false @()
if ($mode -ne 'WholeProcess') { throw "Missing thread-description API expected WholeProcess, got $mode" }
'Missing thread-description API -> WholeProcess'

$launch = $ast.Find({
    param($node)
    $node -is [Management.Automation.Language.TryStatementAst] -and
        $node.Finally -and $node.Body.Extent.Text.Contains('Start-Process -FilePath $Qemu')
}, $true)
if (-not $launch) { throw 'QEMU launch block was not found' }
$runLaunch = [ScriptBlock]::Create($launch.Extent.Text)
$placement = 'Tiered'
$style = 'Hidden'
$quotedArgs = @('/d', '/c', 'set', 'VPHONE_CPUS')
$VM = Join-Path ([IO.Path]::GetTempPath()) ('vphone-core-pinning-' + [guid]::NewGuid())
[void][IO.Directory]::CreateDirectory($VM)
$originalCpus = (Get-Item -LiteralPath Env:VPHONE_CPUS -ErrorAction Ignore).Value
try {
    foreach ($initial in $null, '', 'existing') {
        $env:VPHONE_CPUS = $initial
        if ($initial -ceq '') { [void][VPhoneCorePlacement]::SetEnvironmentVariableW('VPHONE_CPUS', '') }
        $Qemu = $env:ComSpec
        . $runLaunch
        try {
            $p.WaitForExit()
            $childCpus = Get-Content -LiteralPath "$VM/qemu.out.log"
            if ($childCpus -cne 'VPHONE_CPUS=all') { throw "Expected VPHONE_CPUS=all, got [$childCpus]" }
        } finally { $p.Dispose() }
        if ((Get-Item -LiteralPath Env:VPHONE_CPUS -ErrorAction Ignore).Value -cne $initial) {
            throw 'VPHONE_CPUS was not restored after starting the child'
        }
    }
    $Qemu = Join-Path $VM 'missing.exe'
    $failed = $false
    try { . $runLaunch } catch { $failed = $true }
    if (-not $failed -or $env:VPHONE_CPUS -cne 'existing') { throw 'VPHONE_CPUS was not restored after startup failed' }
    'Tiered child inherited all CPUs and the parent environment was restored, including on startup failure'
} finally {
    $env:VPHONE_CPUS = $originalCpus
    if ($originalCpus -ceq '') { [void][VPhoneCorePlacement]::SetEnvironmentVariableW('VPHONE_CPUS', '') }
    [IO.File]::Delete("$VM/qemu.out.log")
    [IO.File]::Delete("$VM/qemu.err.log")
    [IO.Directory]::Delete($VM)
}

$perfMask = [VPhoneCorePlacement]::Performance()
if (-not $perfMask) {
    'Win32 thread test skipped on an unsupported or non-hybrid topology'
    return
}
if (-not [VPhoneCorePlacement]::CanReadThreadDescription()) {
    'Win32 thread test skipped because thread descriptions are unavailable'
    return
}

Add-Type @"
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;

public sealed class CorePinningTestThreads : IDisposable {
    [DllImport("kernel32.dll")]
    static extern IntPtr GetCurrentThread();
    [DllImport("kernel32.dll")]
    static extern uint GetCurrentThreadId();
    [DllImport("KernelBase.dll", CharSet=CharSet.Unicode, ExactSpelling=true)]
    static extern int SetThreadDescription(IntPtr thread, string name);
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern IntPtr OpenThread(uint access, bool inherit, uint tid);
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool GetThreadSelectedCpuSets(IntPtr thread, [Out] uint[] ids, uint count, out uint required);
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool SetThreadSelectedCpuSets(IntPtr thread, uint[] ids, uint count);
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool GetThreadTimes(IntPtr thread, out long creation, out long exit, out long kernel, out long user);
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool GetSystemCpuSetInformation(IntPtr buffer, int length, out int required,
                                                  IntPtr process, uint flags);
    [DllImport("advapi32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern bool ConvertStringSecurityDescriptorToSecurityDescriptor(string sddl, uint revision,
                                                                             out IntPtr descriptor, IntPtr size);
    [DllImport("advapi32.dll", SetLastError=true)]
    static extern bool SetKernelObjectSecurity(IntPtr handle, uint information, IntPtr descriptor);
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern UIntPtr SetThreadAffinityMask(IntPtr thread, UIntPtr mask);
    [DllImport("kernel32.dll")]
    static extern IntPtr LocalFree(IntPtr memory);
    [DllImport("kernel32.dll")]
    static extern bool CloseHandle(IntPtr handle);

    readonly ManualResetEvent stop = new ManualResetEvent(false);
    readonly List<Thread> threads = new List<Thread>();

    public uint Start(string name) {
        using (var ready = new ManualResetEvent(false)) {
            uint tid = 0;
            int result = 0;
            var worker = new Thread(() => {
                tid = GetCurrentThreadId();
                result = SetThreadDescription(GetCurrentThread(), name);
                ready.Set();
                stop.WaitOne();
            });
            worker.Start();
            threads.Add(worker);
            ready.WaitOne();
            Marshal.ThrowExceptionForHR(result);
            return tid;
        }
    }

    public static uint[] SelectedCpuSets(uint tid) {
        IntPtr thread = OpenThread(0x0800, false, tid);
        if (thread == IntPtr.Zero) throw new Win32Exception();
        try {
            var ids = new uint[64];
            uint count;
            if (!GetThreadSelectedCpuSets(thread, ids, (uint)ids.Length, out count)) throw new Win32Exception();
            Array.Resize(ref ids, (int)count);
            return ids;
        } finally { CloseHandle(thread); }
    }

    public static void RestoreSelectedCpuSets(uint tid, uint[] ids) {
        IntPtr thread = OpenThread(0x0C00, false, tid);
        if (thread == IntPtr.Zero) throw new Win32Exception();
        try {
            uint[] target = (ids != null && ids.Length > 0) ? ids : null;
            uint count = target != null ? (uint)target.Length : 0;
            if (!SetThreadSelectedCpuSets(thread, target, count)) throw new Win32Exception();
        } finally { CloseHandle(thread); }
    }

    public static uint EarliestThreadId(int pid) {
        uint bestTid = 0;
        long bestCreation = long.MaxValue;
        using (var proc = System.Diagnostics.Process.GetProcessById(pid)) {
            foreach (System.Diagnostics.ProcessThread pt in proc.Threads) {
                IntPtr thread = OpenThread(0x0800, false, (uint)pt.Id);
                if (thread == IntPtr.Zero) continue;
                try {
                    long creation, exitTime, kernel, user;
                    if (GetThreadTimes(thread, out creation, out exitTime, out kernel, out user) &&
                        creation < bestCreation) {
                        bestCreation = creation;
                        bestTid = (uint)pt.Id;
                    }
                } finally { CloseHandle(thread); }
            }
        }
        return bestTid;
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

    public static long ExpectedSameLlcMask(long processMask, long effectivePerfMask, int smpCount) {
        int length;
        GetSystemCpuSetInformation(IntPtr.Zero, 0, out length, System.Diagnostics.Process.GetCurrentProcess().Handle, 0);
        if (length <= 0) throw new Win32Exception();
        IntPtr buffer = Marshal.AllocHGlobal(length);
        try {
            if (!GetSystemCpuSetInformation(buffer, length, out length, System.Diagnostics.Process.GetCurrentProcess().Handle, 0)) throw new Win32Exception();
            var lps = new List<KeyValuePair<int, byte>>();
            var perfLlcs = new HashSet<byte>();
            for (int offset = 0; offset < length; offset += Marshal.ReadInt32(buffer, offset)) {
                if (Marshal.ReadInt32(buffer, offset + 4) == 0) {
                    int lp = Marshal.ReadByte(buffer, offset + 14);
                    byte llc = Marshal.ReadByte(buffer, offset + 16);
                    byte flags = Marshal.ReadByte(buffer, offset + 19);
                    bool reservedForOther = (flags & 0x02) != 0 && (flags & 0x04) == 0;
                    long bit = 1L << lp;
                    if (!reservedForOther && (processMask & bit) != 0) {
                        lps.Add(new KeyValuePair<int, byte>(lp, llc));
                        if ((effectivePerfMask & bit) != 0) perfLlcs.Add(llc);
                    }
                }
            }
            long mask = 0;
            foreach (var item in lps) {
                if (perfLlcs.Contains(item.Value)) mask |= 1L << item.Key;
            }
            if ((mask & effectivePerfMask) == effectivePerfMask &&
                (mask & ~effectivePerfMask) != 0 &&
                PopCount(mask) >= smpCount + 2) return mask;
            return processMask;
        } finally { Marshal.FreeHGlobal(buffer); }
    }

    public static Dictionary<uint, int> LogicalProcessorIndexes() {
        int length;
        GetSystemCpuSetInformation(IntPtr.Zero, 0, out length, IntPtr.Zero, 0);
        if (length <= 0) throw new Win32Exception();
        IntPtr buffer = Marshal.AllocHGlobal(length);
        try {
            if (!GetSystemCpuSetInformation(buffer, length, out length, IntPtr.Zero, 0)) throw new Win32Exception();
            var indexes = new Dictionary<uint, int>();
            for (int offset = 0; offset < length; offset += Marshal.ReadInt32(buffer, offset)) {
                if (Marshal.ReadInt32(buffer, offset + 4) == 0) {
                    indexes.Add(unchecked((uint)Marshal.ReadInt32(buffer, offset + 8)), Marshal.ReadByte(buffer, offset + 14));
                }
            }
            return indexes;
        } finally { Marshal.FreeHGlobal(buffer); }
    }

    public static long ForceAffinityFallback(uint tid, MethodInfo pinThread, long perfMask, long processMask) {
        // Give the test thread only limited query/set rights. WRITE_DAC is used to set its ACL.
        IntPtr securityThread = OpenThread(0x40000, false, tid);
        if (securityThread == IntPtr.Zero) throw new Win32Exception();
        try {
            IntPtr descriptor;
            if (!ConvertStringSecurityDescriptorToSecurityDescriptor("D:(A;;0x0C00;;;WD)", 1, out descriptor, IntPtr.Zero)) {
                throw new Win32Exception();
            }
            try {
                if (!SetKernelObjectSecurity(securityThread, 4, descriptor)) throw new Win32Exception();
            } finally { LocalFree(descriptor); }
        } finally { CloseHandle(securityThread); }

        IntPtr fullThread = OpenThread(0x0060, false, tid);
        if (fullThread != IntPtr.Zero) {
            CloseHandle(fullThread);
            throw new InvalidOperationException("The test thread also allows full query/set access");
        }
        IntPtr thread = OpenThread(0x0C00, false, tid);
        if (thread == IntPtr.Zero) throw new Win32Exception();
        try {
            if (!(bool)pinThread.Invoke(null, new object[] { thread, new uint[] { UInt32.MaxValue }, perfMask })) {
                throw new InvalidOperationException("Thread affinity fallback failed on the limited handle");
            }
            UIntPtr previousMask = SetThreadAffinityMask(thread, new UIntPtr(unchecked((ulong)processMask)));
            if (previousMask == UIntPtr.Zero) throw new Win32Exception();
            return unchecked((long)previousMask.ToUInt64());
        } finally { CloseHandle(thread); }
    }

    public void Dispose() {
        stop.Set();
        foreach (Thread worker in threads) worker.Join();
        stop.Dispose();
    }
}
"@

$threads = New-Object CorePinningTestThreads
$process = [Diagnostics.Process]::GetCurrentProcess()
$originalAffinity = $process.ProcessorAffinity
$mainTid = [CorePinningTestThreads]::EarliestThreadId($PID)
$originalMainCpuSets = if ($mainTid -ne 0) { [CorePinningTestThreads]::SelectedCpuSets($mainTid) } else { @() }
try {
    $effectivePerfMask = $perfMask -band $originalAffinity.ToInt64()
    if (-not $effectivePerfMask) {
        $eOnlyTid = $threads.Start('CPU 0/TCG')
        $pinned = [VPhoneCorePlacement]::PinGuestVcpus($PID, 2, $perfMask, 250)
        if ($pinned -ne 0 -or [CorePinningTestThreads]::SelectedCpuSets($eOnlyTid).Length -ne 0) {
            throw 'P cores were selected for a process started without P cores in its affinity mask'
        }
        'Process started without P cores (mask 0x{0:X}) returned zero pinned threads' -f $originalAffinity.ToInt64()
        return
    }
    $expectedProcessMask = [CorePinningTestThreads]::ExpectedSameLlcMask($originalAffinity.ToInt64(), $effectivePerfMask, 2)
    $names = 'CPU 2/TCG', 'reims-vgpu.fifo', 'CPU 0/TCG', 'CPU 1/TCG'
    $tids = @($threads.Start($names[0]), $threads.Start($names[1]))
    $pinned = [VPhoneCorePlacement]::PinGuestVcpus($PID, 2, $perfMask, 250)
    if ($pinned -ne 0) { throw "Expected zero pinned threads before APs start, got $pinned" }
    $tids += @($threads.Start($names[2]), $threads.Start($names[3]))
    $pinned = [VPhoneCorePlacement]::PinGuestVcpus($PID, 2, $perfMask, 2000)
    if ($pinned -ne 2) { throw "Expected two pinned AP threads, got $pinned" }
    $process.Refresh()
    $actualProcessMask = $process.ProcessorAffinity.ToInt64()
    if ($actualProcessMask -ne $expectedProcessMask) {
        throw ('Expected same-LLC process affinity 0x{0:X}, got 0x{1:X}' -f $expectedProcessMask, $actualProcessMask)
    }
    'Same-LLC process affinity is 0x{0:X}' -f $actualProcessMask
    $indexes = [CorePinningTestThreads]::LogicalProcessorIndexes()
    $mainIds = [CorePinningTestThreads]::SelectedCpuSets($mainTid)
    $mainMask = [long]0
    foreach ($id in $mainIds) {
        if (-not $indexes.ContainsKey($id)) { throw "Unknown CPU Set ID $id for main thread" }
        $mainMask = $mainMask -bor ([long]1 -shl $indexes[$id])
    }
    if ($mainMask -ne $effectivePerfMask) {
        throw ('Main thread expected CPU Set mask 0x{0:X}, got 0x{1:X}' -f $effectivePerfMask, $mainMask)
    }
    'Main thread (tid {0}) CPU Sets [{1}], logical mask 0x{2:X}' -f $mainTid, ($mainIds -join ','), $mainMask
    for ($i = 0; $i -lt $names.Count; $i++) {
        $actualIds = [CorePinningTestThreads]::SelectedCpuSets($tids[$i])
        $actualMask = [long]0
        foreach ($id in $actualIds) {
            if (-not $indexes.ContainsKey($id)) { throw "Unknown CPU Set ID $id for $($names[$i])" }
            $actualMask = $actualMask -bor ([long]1 -shl $indexes[$id])
        }
        $expectedMask = if ($i -lt 2) { 0 } else { $effectivePerfMask }
        if ($actualMask -ne $expectedMask) {
            throw ('{0} expected CPU Set mask 0x{1:X}, got 0x{2:X}' -f $names[$i], $expectedMask, $actualMask)
        }
        '{0} CPU Sets [{1}], logical mask 0x{2:X}' -f $names[$i], ($actualIds -join ','), $actualMask
    }

    # Verify same-LLC narrowing does not shrink an inherited mask below smpCount + 2.
    $process.ProcessorAffinity = $originalAffinity
    $otherLlcBits = $originalAffinity.ToInt64() -band (-bnot $expectedProcessMask)
    $sameLlcEBits = $expectedProcessMask -band (-bnot $effectivePerfMask)
    if ($otherLlcBits -ne 0 -and $sameLlcEBits -ne 0) {
        $onePBit = $effectivePerfMask -band (-$effectivePerfMask)
        $oneEBit = $sameLlcEBits -band (-$sameLlcEBits)
        $crampedMask = $onePBit -bor $oneEBit -bor $otherLlcBits
        try {
            $process.ProcessorAffinity = [IntPtr]$crampedMask
            [void][VPhoneCorePlacement]::PinGuestVcpus($PID, 4, $perfMask, 200)
            $process.Refresh()
            if ($process.ProcessorAffinity.ToInt64() -ne $crampedMask) {
                throw ('Cramped mask 0x{0:X} shrank to 0x{1:X} below smpCount+2' -f $crampedMask, $process.ProcessorAffinity.ToInt64())
            }
            'Cramped mask 0x{0:X} was not narrowed below smpCount+2' -f $crampedMask
        } finally { $process.ProcessorAffinity = $originalAffinity }
    }

    $efficiencyMask = $originalAffinity.ToInt64() -band (-bnot $perfMask)
    if ($efficiencyMask) {
        $restrictedTid = $threads.Start('CPU 1/TCG')
        try {
            $process.ProcessorAffinity = [IntPtr]$efficiencyMask
            $pinned = [VPhoneCorePlacement]::PinGuestVcpus($PID, 2, $perfMask, 2000)
            if ($pinned -ne 0 -or [CorePinningTestThreads]::SelectedCpuSets($restrictedTid).Length -ne 0) {
                throw 'P cores were selected for a process restricted to E cores'
            }
            'Process restricted to E cores (mask 0x{0:X}) returned zero pinned threads' -f $efficiencyMask
        } finally { $process.ProcessorAffinity = $originalAffinity }
    } else {
        'E-core restriction subtest skipped because no E cores are in the process affinity mask'
    }

    $fallbackTid = $threads.Start('affinity-fallback')
    $pinThread = [VPhoneCorePlacement].GetMethod('PinThread', [Reflection.BindingFlags]'NonPublic,Static')
    $fallbackMask = [CorePinningTestThreads]::ForceAffinityFallback($fallbackTid, $pinThread, $effectivePerfMask, $originalAffinity.ToInt64())
    if ($fallbackMask -ne $effectivePerfMask) {
        throw ('Limited-handle fallback expected P-core mask 0x{0:X}, got 0x{1:X}' -f $effectivePerfMask, $fallbackMask)
    }
    'CPU Set failure fell back to P-core mask 0x{0:X} with the 0x0C00 handle' -f $fallbackMask
} finally {
    if ($mainTid -ne 0) { try { [CorePinningTestThreads]::RestoreSelectedCpuSets($mainTid, $originalMainCpuSets) } catch { } }
    try { $process.ProcessorAffinity = $originalAffinity } catch { }
    $threads.Dispose()
    $process.Dispose()
}
