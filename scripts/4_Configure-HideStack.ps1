<#
.SYNOPSIS
    Cau hinh Tricky Store (target.txt, security_patch.txt), kiem tra HMA-OSS, tuy chon cai 99_adb_auto_hide.sh va Clear Data app ngan hang.
.EXAMPLE
    .\scripts\4_Configure-HideStack.ps1 -Serial e78a656c -DryRun
    .\scripts\4_Configure-HideStack.ps1 -Serial e78a656c -InstallAdbAutoHide
#>
[CmdletBinding()]
param(
    [string]$Serial = "",
    [switch]$LeafHackBanking,
    [switch]$InstallAdbAutoHide,
    [switch]$ClearBankingData,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "Common.ps1")

$root = Get-ToolkitRoot
$targetsCfg = Load-JsonConfig "config\targets.json"
$dev = Resolve-AdbDevice -Serial $Serial

if (-not (Test-AdbRootAccess -Serial $dev)) {
    throw "ADB Shell chua co quyen root tren $dev."
}

$installed = @(Get-InstalledThirdPartyPackages -Serial $dev)
$secPatch = (Invoke-AdbShell -Serial $dev -Command "getprop ro.build.version.security_patch").Output.Trim()

Write-Section "1. CAP NHAT /data/adb/tricky_store/target.txt"
$existingRes = Invoke-AdbRootScript -Serial $dev -Script "cat /data/adb/tricky_store/target.txt 2>/dev/null"
$existingRaw = @($existingRes.Lines)
$existingBase = @{}
foreach ($l in $existingRaw) {
    $clean = ($l -replace '#.*$', '').Trim()
    if ($clean) {
        $base = ($clean -replace '[!?]+$', '')
        $existingBase[$base] = $true
    }
}

$toAdd = @()
foreach ($g in $targetsCfg.google_core_targets) {
    if (-not $existingBase.ContainsKey($g)) {
        $toAdd += $g
        $existingBase[$g] = $true
    }
}

$installedBankingPkgs = @()
foreach ($b in $targetsCfg.vietnam_gov_and_banking_targets) {
    if ($installed -contains $b.package) {
        $installedBankingPkgs += $b.package
        if (-not $existingBase.ContainsKey($b.package)) {
            $entry = if ($LeafHackBanking) { "$($b.package)!" } else { $b.package }
            $toAdd += $entry
            $existingBase[$b.package] = $true
        }
    }
}

foreach ($v in $targetsCfg.verification_targets) {
    if (($installed -contains $v) -and (-not $existingBase.ContainsKey($v))) {
        $toAdd += $v
        $existingBase[$v] = $true
    }
}

if ($toAdd.Count -eq 0) {
    Write-Status "PASS" "target.txt da co day du cac app ngan hang / Google / test dang cai."
} else {
    Write-Status "INFO" ("Se them {0} package vao target.txt: {1}" -f $toAdd.Count, ($toAdd -join ", "))
    $newLines = New-Object System.Collections.Generic.List[string]
    foreach ($l in $existingRaw) { [void]$newLines.Add($l) }
    [void]$newLines.Add("")
    [void]$newLines.Add("# Added by android-root-hide-toolkit ($(Get-Date -Format 'yyyy-MM-dd HH:mm'))")
    foreach ($a in $toAdd) { [void]$newLines.Add($a) }
    $newContent = ($newLines -join "`n") + "`n"

    if ($DryRun) {
        Write-Status "INFO" "[DryRun] Khong ghi target.txt."
    } else {
        Push-TextFileUnix -Serial $dev -Content $newContent -RemoteTempPath "/data/local/tmp/target.txt.new"
        $applyRes = Invoke-AdbRootScript -Serial $dev -Script @'
mkdir -p /data/adb/tricky_store
[ -f /data/adb/tricky_store/target.txt ] && cp -a /data/adb/tricky_store/target.txt /data/adb/tricky_store/target.txt.bak
mv /data/local/tmp/target.txt.new /data/adb/tricky_store/target.txt
chmod 0644 /data/adb/tricky_store/target.txt
'@
        if ($applyRes.ExitCode -ne 0) { throw "Khong cap nhat duoc target.txt: $($applyRes.Output)" }
        Write-Status "PASS" "Da cap nhat /data/adb/tricky_store/target.txt (backup tai target.txt.bak)."
    }
}

Write-Section "2. DONG BO security_patch.txt"
if ($secPatch -match '^\d{4}-\d{2}-\d{2}$') {
    Write-Status "INFO" "Security patch he thong: $secPatch"
    if (-not $DryRun) {
        Push-TextFileUnix -Serial $dev -Content "all=$secPatch`n" -RemoteTempPath "/data/local/tmp/security_patch.txt.new"
        $spRes = Invoke-AdbRootScript -Serial $dev -Script "mkdir -p /data/adb/tricky_store; mv /data/local/tmp/security_patch.txt.new /data/adb/tricky_store/security_patch.txt; chmod 0644 /data/adb/tricky_store/security_patch.txt"
        if ($spRes.ExitCode -eq 0) {
            Write-Status "PASS" "Da dong bo /data/adb/tricky_store/security_patch.txt = all=$secPatch"
        }
    } else {
        Write-Status "INFO" "[DryRun] Se ghi all=$secPatch vao security_patch.txt"
    }
} else {
    Write-Status "WARN" "Khong doc duoc ro.build.version.security_patch hop le ($secPatch)."
}

if ($InstallAdbAutoHide) {
    Write-Section "3. CAI DAT SCRIPT TU DONG AN ADB KHI MO APP NGAN HANG"
    $localSh = Join-Path $root "device-scripts\99_adb_auto_hide.sh"
    $shContent = Get-Content -LiteralPath $localSh -Raw -Encoding UTF8
    $autoTargets = @()
    if ($installedBankingPkgs.Count -gt 0) {
        $autoTargets = $installedBankingPkgs
    } else {
        $autoTargets = @($targetsCfg.vietnam_gov_and_banking_targets | ForEach-Object { $_.package })
    }
    $targetListContent = ($autoTargets -join "`n") + "`n"

    if ($DryRun) {
        Write-Status "INFO" ("[DryRun] Se cai /data/adb/service.d/99_adb_auto_hide.sh cho {0} app." -f $autoTargets.Count)
    } else {
        Push-TextFileUnix -Serial $dev -Content $shContent -RemoteTempPath "/data/local/tmp/99_adb_auto_hide.sh"
        Push-TextFileUnix -Serial $dev -Content $targetListContent -RemoteTempPath "/data/local/tmp/adb_auto_hide_targets.txt"
        $insSh = Invoke-AdbRootScript -Serial $dev -Script @'
mkdir -p /data/adb/service.d
mv /data/local/tmp/99_adb_auto_hide.sh /data/adb/service.d/99_adb_auto_hide.sh
chmod 0755 /data/adb/service.d/99_adb_auto_hide.sh
mv /data/local/tmp/adb_auto_hide_targets.txt /data/adb/adb_auto_hide_targets.txt
chmod 0644 /data/adb/adb_auto_hide_targets.txt
rm -f /data/adb/adb_auto_hide.disable
'@
        if ($insSh.ExitCode -ne 0) { throw "Loi khi cai 99_adb_auto_hide.sh: $($insSh.Output)" }
        Write-Status "PASS" "Da cai /data/adb/service.d/99_adb_auto_hide.sh (se tu chay sau khi reboot; tao /data/adb/adb_auto_hide.disable de tam tat)."
    }
}

if ($ClearBankingData) {
    Write-Section "4. CLEAR DATA APP NGAN HANG / VNEID"
    foreach ($pkg in $installedBankingPkgs) {
        if ($DryRun) {
            Write-Status "INFO" "[DryRun] Se chay: pm clear $pkg"
        } else {
            $clr = Invoke-AdbRootScript -Serial $dev -Script "pm clear $pkg"
            Write-Status "INFO" "pm clear $pkg -> $($clr.Output)"
        }
    }
}

Write-Section "CHECKLIST CAU HINH HMA-OSS TREN DIEN THOAI"
$installedRootApps = @($targetsCfg.hma_blacklist_apps_to_hide | Where-Object { $installed -contains $_ })
Write-Status "INFO" "1. Mo app HMA-OSS (org.frknkrc44.hma_oss) -> tao Template Blacklist va tick cac app sau:"
foreach ($rApp in $installedRootApps) { Write-Host "   - $rApp" -ForegroundColor Yellow }
Write-Status "INFO" "2. Ap dung Template + bat an Settings (Developer Options / USB Debugging) cho:"
foreach ($bPkg in $installedBankingPkgs) { Write-Host "   - $bPkg" -ForegroundColor Green }
if ($installed -contains "com.google.android.apps.walletnfcrel") {
    Write-Host "   - com.google.android.apps.walletnfcrel" -ForegroundColor Green
}
Write-Status "INFO" "3. Trong KernelSU Manager -> Superuser: TAT quyen ROOT cho Duck Detector va Native Detector truoc khi kiem tra do sach."
Write-Status "INFO" "4. Reboot thiet bi, sau do chay .\scripts\5_Verify-Setup.ps1 -Serial $dev"
