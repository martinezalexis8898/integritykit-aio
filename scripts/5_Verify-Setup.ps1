<#
.SYNOPSIS
    Kiem tra sau reboot xem toan bo combo an root (Zygisk, Unmount, Tricky Store, HMA-OSS, target.txt) da hoat dong on dinh chua.
.EXAMPLE
    .\scripts\5_Verify-Setup.ps1 -Serial e78a656c
#>
[CmdletBinding()]
param(
    [string]$Serial = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "Common.ps1")

$dev = Resolve-AdbDevice -Serial $Serial
$modulesCfg = Load-JsonConfig "config\modules.json"
$targetsCfg = Load-JsonConfig "config\targets.json"

if (-not (Test-AdbRootAccess -Serial $dev)) {
    throw "ADB Shell chua co quyen root tren $dev."
}

$passCount = 0
$warnCount = 0
$failCount = 0

function Record-Check {
    param([string]$Level, [string]$Msg)
    Write-Status $Level $Msg
    if ($Level -eq "PASS") { $script:passCount++ }
    elseif ($Level -eq "WARN") { $script:warnCount++ }
    elseif ($Level -eq "FAIL") { $script:failCount++ }
}

Write-Section "KIEM TRA SAU REBOOT ($dev)"

$mods = @(Get-InstalledKsuModules -Serial $dev)
$active = @($mods | Where-Object { -not $_.Disabled -and -not $_.Remove })
$activeIds = @($active | ForEach-Object { $_.Id })

# 1. Check Zygisk provider
$zActive = @($activeIds | Where-Object { $modulesCfg.conflict_groups.zygisk_provider -contains $_ })
if ($zActive.Count -eq 1) {
    $zMod = $active | Where-Object { $_.Id -eq $zActive[0] } | Select-Object -First 1
    Record-Check "PASS" "Zygisk provider hoat dong: $($zMod.Name) ($($zMod.Version)) - $($zMod.Description)"
} elseif ($zActive.Count -gt 1) {
    Record-Check "FAIL" "Xung dot nhieu Zygisk provider: $($zActive -join ', ')"
} else {
    Record-Check "FAIL" "Khong co Zygisk provider nao dang bat!"
}

# 2. Check unmount hider
$uActive = @($activeIds | Where-Object { $modulesCfg.conflict_groups.unmount_hider -contains $_ })
if ($uActive.Count -eq 1) {
    Record-Check "PASS" "Module unmount/an Zygisk: $($uActive[0])"
} elseif ($uActive.Count -gt 1) {
    Record-Check "FAIL" "Xung dot nhieu module unmount: $($uActive -join ', ')"
} else {
    Record-Check "WARN" "Chua bat module unmount rieng (NoHello / Shamiko)."
}

# 3. Check Tricky Store
if ($activeIds -contains "tricky_store") {
    $tsInfo = Invoke-AdbRootScript -Serial $dev -Script @'
echo "KB=$([ -s /data/adb/tricky_store/keybox.xml ] && echo OK || echo MISSING)"
echo "TEE=$(cat /data/adb/tricky_store/tee_status 2>/dev/null | tr -d '\r\n')"
echo "TARGETS=$(grep -v '^#' /data/adb/tricky_store/target.txt 2>/dev/null | tr -d '\r' | sed 's/[!?]*$//' | tr '\n' ' ')"
'@
    $kb = ""; $tee = ""; $tgts = ""
    foreach ($l in $tsInfo.Lines) {
        if ($l -match '^KB=(.*)$') { $kb = $Matches[1] }
        elseif ($l -match '^TEE=(.*)$') { $tee = $Matches[1] }
        elseif ($l -match '^TARGETS=(.*)$') { $tgts = $Matches[1] }
    }
    if ($kb -eq "OK") { Record-Check "PASS" "Tricky Store: keybox.xml OK, $tee" }
    else { Record-Check "FAIL" "Tricky Store: THIEU keybox.xml!" }

    $installed = @(Get-InstalledThirdPartyPackages -Serial $dev)
    $tgtArr = @($tgts -split '\s+' | Where-Object { $_ })
    $missing = @()
    foreach ($b in $targetsCfg.vietnam_gov_and_banking_targets) {
        if (($installed -contains $b.package) -and ($tgtArr -notcontains $b.package)) {
            $missing += $b.package
        }
    }
    if ($missing.Count -eq 0) {
        Record-Check "PASS" "Tat ca app ngan hang/VNeID da cai deu co trong tricky_store/target.txt."
    } else {
        Record-Check "WARN" "Con thieu trong target.txt (co the bi script khac ghi de sau reboot): $($missing -join ', ')"
    }
} else {
    Record-Check "FAIL" "Module tricky_store chua duoc bat!"
}

# 4. Check HMA-OSS
if ($activeIds -contains "hma_oss_zygisk") {
    $hmaMod = $active | Where-Object { $_.Id -eq "hma_oss_zygisk" } | Select-Object -First 1
    $hmaCheck = Invoke-AdbRootScript -Serial $dev -Script 'ls /data/misc/hide_my_applist_*/config.json 2>/dev/null | head -n 1'
    if ($hmaCheck.Output.Trim()) {
        Record-Check "PASS" "HMA-OSS Zygisk da tai va co config.json ($($hmaMod.Description))."
    } else {
        Record-Check "WARN" "HMA-OSS Zygisk da tai nhung CHUA co config.json -> mo app HMA-OSS de tao template."
    }
} else {
    Record-Check "WARN" "Module hma_oss_zygisk chua bat."
}

# 5. Check optional ADB Auto-Hide script
$autoCheck = Invoke-AdbRootScript -Serial $dev -Script 'if [ -f /data/adb/service.d/99_adb_auto_hide.sh ]; then pid=$(cat /data/adb/adb_auto_hide.pid 2>/dev/null); if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then echo RUNNING:$pid; else echo INSTALLED_NOT_RUNNING; fi; else echo NOT_INSTALLED; fi'
$aState = $autoCheck.Output.Trim()
if ($aState -match '^RUNNING:') {
    Record-Check "PASS" "99_adb_auto_hide.sh dang chay ($aState)."
} elseif ($aState -eq "INSTALLED_NOT_RUNNING") {
    Record-Check "WARN" "99_adb_auto_hide.sh da cai nhung chua chay (hay reboot may)."
} else {
    Write-Status "INFO" "99_adb_auto_hide.sh: chua cai (tuy chon, chi can neu app soi native ADB prop)."
}

Write-Section "TONG KET: PASS=$passCount | WARN=$warnCount | FAIL=$failCount"
Write-Status "INFO" "Kiem tra thu cong tren dien thoai:"
Write-Host "  1. Key Attestation      -> Bootloader state: Locked, khong bao revoked."
Write-Host "  2. Play Integrity Check -> Dat MEETS_DEVICE_INTEGRITY (tot nhat la MEETS_STRONG_INTEGRITY)."
Write-Host "  3. Native Detector      -> Tat ROOT trong KernelSU truoc khi mo; kiem tra cac dong do (neu co)."
Write-Host "  4. VNeID / VPBank / MoMo-> Clear Data roi mo thu va dang nhap."
