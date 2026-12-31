# Checks CLI -Stop in the real vphone.ps1 and vphone-ctl.ps1:
# 1) vphone.ps1 -Stop forwards -Qmp and does not leak a stale non-zero $LASTEXITCODE on success.
# 2) vphone-ctl.ps1 -Stop queries QMP status, resumes only when paused, re-pauses (or reports
#    that the phone is still running) if system.shutdown fails, ends CommCenter first, ignores unreachable QMP, skips QMP
#    when -Qmp 0, and exits 0 after QEMU exits.
# Windows PowerShell 5.1; no phone, no QEMU.
$ErrorActionPreference = 'Stop'
$appDir = Split-Path $PSScriptRoot -Parent
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("vphone-stop-test-" + [guid]::NewGuid().ToString('N'))
$bad = 0

try {
    $install = Join-Path $tmp 'install'
    [void](New-Item -ItemType Directory -Path $install)
    foreach ($f in Get-ChildItem -LiteralPath $appDir -File -Filter '*.ps1') { Copy-Item -LiteralPath $f.FullName -Destination $install }
    $seen = Join-Path $tmp 'seen.txt'
    $installQuoted = $install.Replace("'", "''")
    @'
param([int]$Port = 0, [int]$Qmp = -1, [switch]$Stop)
Set-Content -LiteralPath $env:VPHONE_STOP_TEST_OUT -Value "$Port|$Qmp|$($Stop.IsPresent)" -Encoding ASCII
if ($env:VPHONE_STOP_TEST_EXIT -eq '1') { exit 1 }
if ($env:VPHONE_STOP_TEST_EXIT -eq '0') { exit 0 }
'@ | Set-Content -LiteralPath (Join-Path $install 'vphone-ctl.ps1') -Encoding ASCII

    # Case 1a: vphone.ps1 forwards -Qmp and returns 0 even with a stale non-zero $LASTEXITCODE.
    $env:VPHONE_STOP_TEST_OUT = $seen
    $env:VPHONE_STOP_TEST_EXIT = 'none'
    Remove-Item -LiteralPath $seen -ErrorAction SilentlyContinue
    $null = & powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "cmd /c exit 7; & '$installQuoted\vphone.ps1' -Vsock 4556 -Qmp 4555 -Stop; exit `$LASTEXITCODE"
    $rc = $LASTEXITCODE
    $got = (Get-Content -LiteralPath $seen -Raw).Trim()
    if ($rc -ne 0) { "FAIL: vphone.ps1 -Stop leaked stale exit code $rc"; $bad++ }
    if ($got -ne '4556|4555|True') { "FAIL: vphone.ps1 -Stop forwarded '$got', expected '4556|4555|True'"; $bad++ }

    # Case 1b: vphone.ps1 forwards -Qmp 0 and propagates failure exit code 1.
    $env:VPHONE_STOP_TEST_EXIT = '1'
    Remove-Item -LiteralPath $seen -ErrorAction SilentlyContinue
    $null = & powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& '$installQuoted\vphone.ps1' -Vsock 4556 -Qmp 0 -Stop; exit `$LASTEXITCODE"
    $rc = $LASTEXITCODE
    $got = (Get-Content -LiteralPath $seen -Raw).Trim()
    if ($rc -ne 1) { "FAIL: vphone.ps1 -Stop returned $rc on failure, expected 1"; $bad++ }
    if ($got -ne '4556|0|True') { "FAIL: vphone.ps1 -Stop with -Qmp 0 forwarded '$got', expected '4556|0|True'"; $bad++ }

    # Case 2: Extract and run the real elseif ($Stop) block from vphone-ctl.ps1.
    $ctlText = [IO.File]::ReadAllText((Join-Path $appDir 'vphone-ctl.ps1'))
    $tokens = $null; $errors = $null
    $ast = [Management.Automation.Language.Parser]::ParseInput($ctlText, [ref]$tokens, [ref]$errors)
    if ($errors.Count) { throw "Parse errors in vphone-ctl.ps1: $($errors -join '; ')" }
    $ifAst = $ast.FindAll({ param($n) $n -is [Management.Automation.Language.IfStatementAst] }, $true) |
        Where-Object { $_.Clauses | Where-Object { $_.Item1.Extent.Text -eq '$Stop' } } |
        Select-Object -First 1
    if (-not $ifAst) { throw 'The elseif ($Stop) block was not found in vphone-ctl.ps1.' }
    $stopClause = $ifAst.Clauses | Where-Object { $_.Item1.Extent.Text -eq '$Stop' } | Select-Object -First 1
    $stopBlock = $stopClause.Item2.Extent.Text
    $stopBody = $stopBlock.Substring(1, $stopBlock.Length - 2)

    $runnerPath = Join-Path $tmp 'run-stop-branch.ps1'
    @"
param([int]`$Qmp, [string]`$QmpStatus = 'paused', [switch]`$FailQmp, [switch]`$FailRepause, [switch]`$FailShutdown, [string]`$LogPath)
`$events = New-Object Collections.ArrayList
function Get-Process {
    param([string]`$Name, `$ErrorAction)
    `$p = New-Object PSObject
    `$p | Add-Member -MemberType ScriptMethod -Name WaitForExit -Value { param([int]`$ms) [void]`$events.Add("wait:`$ms"); return `$true }
    return `$p
}
function Invoke-Qmp([string]`$Command) {
    [void]`$events.Add("qmp:`$Command")
    if (`$FailQmp) { throw 'qmp unavailable' }
    if (`$Command -eq 'stop' -and `$FailRepause) { throw 'qmp stop failed' }
    if (`$Command -eq 'query-status') { return (New-Object PSObject -Property @{ status = `$QmpStatus }) }
    return (New-Object PSObject)
}
function Stop-VphoneCommCenter { [void]`$events.Add('commcenter') }
function Invoke-Vphoned([string]`$Name, `$Arguments) {
    [void]`$events.Add("rpc:`$Name")
    if (`$FailShutdown) { throw 'timed out' }
    return @{}
}
cmd /c exit 7
try {
$stopBody
} finally {
    Set-Content -LiteralPath `$LogPath -Value (`$events -join ',') -Encoding ASCII
}
exit `$LASTEXITCODE
"@ | Set-Content -LiteralPath $runnerPath -Encoding UTF8

    $evLog = Join-Path $tmp 'events.txt'
    # 2a: Paused phone -> queries status, resumes via QMP 'cont' before system.shutdown, exits 0.
    Remove-Item -LiteralPath $evLog -ErrorAction SilentlyContinue
    $out = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $runnerPath -Qmp 4455 -QmpStatus paused -LogPath $evLog | Out-String).Trim()
    $rc = $LASTEXITCODE
    $ev = (Get-Content -LiteralPath $evLog -Raw).Trim()
    if ($rc -ne 0) { "FAIL: 2a paused -Stop exited with $rc instead of 0"; $bad++ }
    if ($ev -ne 'qmp:query-status,qmp:cont,commcenter,rpc:system.shutdown,wait:90000') { "FAIL: 2a sequence '$ev'"; $bad++ }

    # 2b: Running phone -> queries status, does not send 'cont', shuts down, exits 0.
    Remove-Item -LiteralPath $evLog -ErrorAction SilentlyContinue
    $out = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $runnerPath -Qmp 4455 -QmpStatus running -LogPath $evLog | Out-String).Trim()
    $rc = $LASTEXITCODE
    $ev = (Get-Content -LiteralPath $evLog -Raw).Trim()
    if ($rc -ne 0) { "FAIL: 2b running -Stop exited with $rc instead of 0"; $bad++ }
    if ($ev -ne 'qmp:query-status,commcenter,rpc:system.shutdown,wait:90000') { "FAIL: 2b sequence '$ev'"; $bad++ }

    # 2c: Paused phone, shutdown fails, re-pause succeeds -> exits 1 and reports paused again.
    Remove-Item -LiteralPath $evLog -ErrorAction SilentlyContinue
    $out = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $runnerPath -Qmp 4455 -QmpStatus paused -FailShutdown -LogPath $evLog | Out-String).Trim()
    $rc = $LASTEXITCODE
    $ev = (Get-Content -LiteralPath $evLog -Raw).Trim()
    if ($rc -ne 1) { "FAIL: 2c exited with $rc instead of 1"; $bad++ }
    if ($ev -ne 'qmp:query-status,qmp:cont,commcenter,rpc:system.shutdown,qmp:stop') { "FAIL: 2c sequence '$ev'"; $bad++ }
    if ($out -notmatch 'paused again') { "FAIL: 2c output '$out' did not say paused again"; $bad++ }

    # 2d: Paused phone, shutdown fails, re-pause fails -> exits 1 and reports still running.
    Remove-Item -LiteralPath $evLog -ErrorAction SilentlyContinue
    $out = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $runnerPath -Qmp 4455 -QmpStatus paused -FailShutdown -FailRepause -LogPath $evLog | Out-String).Trim()
    $rc = $LASTEXITCODE
    $ev = (Get-Content -LiteralPath $evLog -Raw).Trim()
    if ($rc -ne 1) { "FAIL: 2d exited with $rc instead of 1"; $bad++ }
    if ($ev -ne 'qmp:query-status,qmp:cont,commcenter,rpc:system.shutdown,qmp:stop') { "FAIL: 2d sequence '$ev'"; $bad++ }
    if ($out -notmatch 'resumed.*still running') { "FAIL: 2d output '$out' did not say resumed and still running"; $bad++ }

    # 2e: QMP unreachable -> still sends system.shutdown and exits 0.
    Remove-Item -LiteralPath $evLog -ErrorAction SilentlyContinue
    $out = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $runnerPath -Qmp 4455 -FailQmp -LogPath $evLog | Out-String).Trim()
    $rc = $LASTEXITCODE
    $ev = (Get-Content -LiteralPath $evLog -Raw).Trim()
    if ($rc -ne 0) { "FAIL: 2e exited with $rc when QMP failed"; $bad++ }
    if ($ev -ne 'qmp:query-status,commcenter,rpc:system.shutdown,wait:90000') { "FAIL: 2e sequence '$ev'"; $bad++ }

    # 2f: QMP disabled (-Qmp 0) -> skips QMP, sends system.shutdown, exits 0.
    Remove-Item -LiteralPath $evLog -ErrorAction SilentlyContinue
    $out = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $runnerPath -Qmp 0 -LogPath $evLog | Out-String).Trim()
    $rc = $LASTEXITCODE
    $ev = (Get-Content -LiteralPath $evLog -Raw).Trim()
    if ($rc -ne 0) { "FAIL: 2f with -Qmp 0 exited with $rc"; $bad++ }
    if ($ev -ne 'commcenter,rpc:system.shutdown,wait:90000') { "FAIL: 2f sequence '$ev'"; $bad++ }

    if ($bad) { exit 1 }
    'OK: CLI -Stop resumes paused phones, restores pause on failure, and exits cleanly'
} finally {
    Remove-Item Env:VPHONE_STOP_TEST_OUT -ErrorAction SilentlyContinue
    Remove-Item Env:VPHONE_STOP_TEST_EXIT -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
