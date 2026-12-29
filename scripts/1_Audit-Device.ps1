<#
.SYNOPSIS
    Kiem toan toan dien (chi doc) thiet bi Android da root truoc/sau khi an root cho VNeID va ngan hang.
.EXAMPLE
    .\scripts\1_Audit-Device.ps1 -Serial e78a656c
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

Write-Section "1. THONG TIN THIET BI ($dev)"
$infoRes = Invoke-AdbShell -Serial $dev -Command 'echo MODEL=$(getprop ro.product.manufacturer) $(getprop ro.product.model) [$(getprop ro.product.device)]; echo ANDROID=$(getprop ro.build.version.release) SDK=$(getprop ro.build.version.sdk) PATCH=$(getprop ro.build.version.security_patch); echo KERNEL=$(uname -r); echo SU=$(su -v 2>/dev/null)'
foreach ($l in $infoRes.Lines) { Write-Status "INFO" $l }

$hasRoot = Test-AdbRootAccess -Serial $dev
if (-not $hasRoot) {
    Write-Status "FAIL" "ADB Shell (com.android.shell) chua co quyen root trong KernelSU. Cap quyen tam cho Shell roi chay lai."
    exit 2
}
Write-Status "PASS" "ADB Shell co quyen root (uid=0)."

Write-Section "2. TRANG THAI BOOT & DEVELOPER OPTIONS / USB DEBUG"
$propsRes = Invoke-AdbShell -Serial $dev -Command 'echo vb=$(getprop ro.boot.verifiedbootstate); echo vbmeta=$(getprop ro.boot.vbmeta.device_state); echo locked=$(getprop ro.boot.flash.locked); echo debuggable=$(getprop ro.debuggable); echo adbd=$(getprop init.svc.adbd); echo usbcfg=$(getprop sys.usb.config); echo pusbcfg=$(getprop persist.sys.usb.config); echo devopt=$(settings get global development_settings_enabled); echo adb=$(settings get global adb_enabled); echo adbwifi=$(settings get global adb_wifi_enabled)'
$p = @{}
foreach ($l in $propsRes.Lines) {
    if ($l -match '^([^=]+)=(.*)$') { $p[$Matches[1]] = $Matches[2].Trim() }
}

if ($p["vb"] -eq "green" -and $p["vbmeta"] -eq "locked" -and $p["locked"] -eq "1") {
    Write-Status "PASS" "Boot props sach (verifiedbootstate=green, vbmeta=locked, flash.locked=1)."
} else {
    Write-Status "WARN" ("Boot props chua sach: vb={0}, vbmeta={1}, locked={2}" -f $p["vb"], $p["vbmeta"], $p["locked"])
}

if ($p["devopt"] -eq "1" -or $p["adb"] -eq "1") {
    Write-Status "WARN" ("Dang bat DevOpts/USB Debug: development_settings_enabled={0}, adb_enabled={1}, adb_wifi={2}" -f $p["devopt"], $p["adb"], $p["adbwifi"])
    Write-Status "WARN" ("Native ADB props dang lo: init.svc.adbd={0}, sys.usb.config={1}, persist.sys.usb.config={2}" -f $p["adbd"], $p["usbcfg"], $p["pusbcfg"])
} else {
    Write-Status "PASS" "Developer Options / USB Debugging dang tat."
}

Write-Section "3. MODULE KERNELSU & XUNG DOT"
$mods = @(Get-InstalledKsuModules -Serial $dev)
$activeIds = @($mods | Where-Object { -not $_.Disabled -and -not $_.Remove } | ForEach-Object { $_.Id })

foreach ($m in $mods) {
    $state = if ($m.Remove) { "MARKED_REMOVE" } elseif ($m.Disabled) { "DISABLED" } else { "ACTIVE" }
    Write-Status "INFO" ("[{0}] {1} | {2} ({3})" -f $state, $m.Id, $m.Name, $m.Version)
}

foreach ($groupProp in $modulesCfg.conflict_groups.PSObject.Properties) {
    $gName = $groupProp.Name
    $gIds = @($groupProp.Value)
    $found = @($activeIds | Where-Object { $gIds -contains $_ })
    if ($found.Count -gt 1) {
        Write-Status "FAIL" ("Xung dot nhom '{0}': dang bat cung luc [{1}]!" -f $gName, ($found -join ", "))
    } elseif ($found.Count -eq 1) {
        Write-Status "PASS" ("Nhom '{0}': dang dung [{1}] (khong xung dot)." -f $gName, $found[0])
    } else {
        Write-Status "WARN" ("Nhom '{0}': chua co module nao dang bat." -f $gName)
    }
}

Write-Section "4. SUSFS (TANG KERNEL)"
$susfsRes = Invoke-AdbRootScript -Serial $dev -Script 'if [ -x /data/adb/ksu/bin/ksu_susfs ]; then /data/adb/ksu/bin/ksu_susfs show version 2>&1; else echo "NO_BINARY"; fi'
if ($susfsRes.Output -match "not supported" -or $susfsRes.Output -match "NO_BINARY") {
    Write-Status "WARN" ("SUSFS chua duoc kich hoat trong kernel hien tai ({0})." -f $susfsRes.Output.Trim())
} else {
    Write-Status "PASS" ("SUSFS dang hoat dong: {0}" -f $susfsRes.Output.Trim())
}

Write-Section "5. TRICKY STORE & HMA-OSS"
$tsRes = Invoke-AdbRootScript -Serial $dev -Script @'
echo "KEYBOX=$([ -s /data/adb/tricky_store/keybox.xml ] && wc -c < /data/adb/tricky_store/keybox.xml || echo 0)"
echo "TEE=$(cat /data/adb/tricky_store/tee_status 2>/dev/null | tr -d '\r\n')"
echo "PATCH=$(cat /data/adb/tricky_store/security_patch.txt 2>/dev/null | tr -d '\r\n')"
echo "TARGET_START"
cat /data/adb/tricky_store/target.txt 2>/dev/null
echo "TARGET_END"
echo "HMA_STATUS_FILES=$(ls /data/misc/hide_my_applist_*/status.json 2>/dev/null | tr '\n' ' ')"
echo "HMA_CONFIG_FILES=$(ls /data/misc/hide_my_applist_*/config.json 2>/dev/null | tr '\n' ' ')"
'@

$kbSize = 0
$tee = ""
$tsPatch = ""
$inTarget = $false
$targetLines = @()
$hmaStatus = ""
$hmaConfig = ""

foreach ($l in $tsRes.Lines) {
    if ($l -eq "TARGET_START") { $inTarget = $true; continue }
    if ($l -eq "TARGET_END") { $inTarget = $false; continue }
    if ($inTarget) {
        $clean = ($l -replace '#.*$', '').Trim()
        if ($clean) { $targetLines += ($clean -replace '[!?]+$', '') }
        continue
    }
    if ($l -match '^KEYBOX=(\d+)') { $kbSize = [int]$Matches[1] }
    elseif ($l -match '^TEE=(.*)$') { $tee = $Matches[1] }
    elseif ($l -match '^PATCH=(.*)$') { $tsPatch = $Matches[1] }
    elseif ($l -match '^HMA_STATUS_FILES=(.*)$') { $hmaStatus = $Matches[1].Trim() }
    elseif ($l -match '^HMA_CONFIG_FILES=(.*)$') { $hmaConfig = $Matches[1].Trim() }
}

if ($kbSize -gt 100) {
    Write-Status "PASS" "Tricky Store co keybox.xml ($kbSize bytes), tee_status=[$tee], security_patch=[$tsPatch]."
} else {
    Write-Status "FAIL" "Khong tim thay /data/adb/tricky_store/keybox.xml hop le!"
}

if ($hmaStatus) {
    Write-Status "PASS" "HMA-OSS Zygisk service dang chay ($hmaStatus)."
} else {
    Write-Status "WARN" "Khong thay status.json cua HMA-OSS trong /data/misc/hide_my_applist_*/."
}
if ($hmaConfig) {
    Write-Status "PASS" "HMA-OSS da co file cau hinh ($hmaConfig)."
} else {
    Write-Status "WARN" "HMA-OSS chua co config.json (chua tao template an app & an Settings)."
}

Write-Section "6. APP NGAN HANG / VNEID & APP ROOT DANG CAI"
$installed = @(Get-InstalledThirdPartyPackages -Serial $dev)
$installedBanking = @()
foreach ($b in $targetsCfg.vietnam_gov_and_banking_targets) {
    if ($installed -contains $b.package) {
        $installedBanking += $b
        $inTs = ($targetLines -contains $b.package)
        if ($inTs) {
            Write-Status "PASS" ("{0} ({1}) -> da co trong tricky_store/target.txt" -f $b.name, $b.package)
        } else {
            Write-Status "WARN" ("{0} ({1}) -> THIEU trong tricky_store/target.txt" -f $b.name, $b.package)
        }
    }
}
if ($installed -contains "com.google.android.apps.walletnfcrel") {
    $inTs = ($targetLines -contains "com.google.android.apps.walletnfcrel")
    $lvl = if ($inTs) { "PASS" } else { "WARN" }
    Write-Status $lvl ("Google Wallet (com.google.android.apps.walletnfcrel) -> trong target.txt = {0}" -f $inTs)
}
if ($installedBanking.Count -eq 0) {
    Write-Status "INFO" "Chua cai app ngan hang VN nao trong danh sach config\targets.json."
}

$installedRootApps = @($targetsCfg.hma_blacklist_apps_to_hide | Where-Object { $installed -contains $_ })
Write-Status "INFO" ("Cac app root/tool/detector can giau trong HMA-OSS ({0}): {1}" -f $installedRootApps.Count, ($installedRootApps -join ", "))
