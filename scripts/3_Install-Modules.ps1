<#
.SYNOPSIS
    Cai dat cac module KernelSU va APK da tai trong downloads\manifest.json len thiet bi.
    Ho tro bo qua thong minh module da cai san (theo versionCode), loai tru thu cong (-ExcludeModules),
    va tu dong go bo (-RemoveConflicts) hoac tat (-DisableConflicts) cac module tuong tu / xung dot.
.EXAMPLE
    .\scripts\3_Install-Modules.ps1 -Serial e78a656c -RemoveConflicts -DryRun
    .\scripts\3_Install-Modules.ps1 -Serial e78a656c -RemoveConflicts -ExcludeModules playintegrityfix
#>
[CmdletBinding()]
param(
    [string]$Serial = "",
    [string[]]$ExcludeModules = @(),
    [switch]$DisableConflicts,
    [switch]$RemoveConflicts,
    [switch]$ForceReinstall,
    [switch]$SkipApks,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.IO.Compression.FileSystem
. (Join-Path $PSScriptRoot "Common.ps1")

function Read-ZipModuleProp {
    param([string]$ZipPath)
    $res = @{ id = ""; version = ""; versionCode = 0; author = "" }
    $arc = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        $entry = $arc.Entries | Where-Object { $_.FullName -eq "module.prop" } | Select-Object -First 1
        if ($entry) {
            $sr = New-Object System.IO.StreamReader($entry.Open())
            $txt = $sr.ReadToEnd()
            $sr.Dispose()
            foreach ($line in ($txt -split "`r?`n")) {
                if ($line -match '^id=(.*)$') { $res.id = $Matches[1].Trim() }
                elseif ($line -match '^version=(.*)$') { $res.version = $Matches[1].Trim() }
                elseif ($line -match '^versionCode=(\d+)$') { $res.versionCode = [int]$Matches[1] }
                elseif ($line -match '^author=(.*)$') { $res.author = $Matches[1].Trim() }
            }
        }
    } finally {
        $arc.Dispose()
    }
    return $res
}

$root = Get-ToolkitRoot
$manifestPath = Join-Path $root "downloads\manifest.json"
if (-not (Test-Path -LiteralPath $manifestPath)) {
    throw "Chua co $manifestPath. Hay chay .\scripts\2_Download-Modules.ps1 truoc."
}

$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
$modulesCfg = Load-JsonConfig "config\modules.json"
$dev = Resolve-AdbDevice -Serial $Serial

if (-not (Test-AdbRootAccess -Serial $dev)) {
    throw "ADB Shell chua co quyen root tren $dev. Cap quyen cho com.android.shell trong KernelSU Manager."
}

Write-Section "1. KIEM TRA XUNG DOT & MODULE TUONG TU ($dev)"
$installedMods = @(Get-InstalledKsuModules -Serial $dev)
$installedMap = @{}
foreach ($im in $installedMods) { $installedMap[$im.Id] = $im }

$toInstallModules = @($manifest.items | Where-Object { $_.kind -eq "ksu_module" })
$conflictsFound = @()

foreach ($item in $toInstallModules) {
    $modDef = $modulesCfg.modules.($item.key)
    if (-not $modDef) { continue }
    $targetId = $modDef.module_id
    if ($ExcludeModules -contains $targetId) { continue }

    foreach ($groupProp in $modulesCfg.conflict_groups.PSObject.Properties) {
        $gIds = @($groupProp.Value)
        if ($gIds -contains $targetId) {
            foreach ($im in $installedMods) {
                if (($gIds -contains $im.Id) -and ($im.Id -ne $targetId) -and (-not $im.Remove)) {
                    if ($conflictsFound -notcontains $im.Id) { $conflictsFound += $im.Id }
                }
            }
        }
    }
}

if ($conflictsFound.Count -gt 0) {
    if ($RemoveConflicts) {
        Write-Status "WARN" ("Se GO BO (uninstall) cac module tuong tu/xung dot: {0}" -f ($conflictsFound -join ", "))
        foreach ($cid in $conflictsFound) {
            if ($DryRun) {
                Write-Status "INFO" "[DryRun] Se chay: ksud module uninstall $cid + danh dau remove/disable"
            } else {
                $r = Invoke-AdbRootScript -Serial $dev -Script "/data/adb/ksud module uninstall $cid 2>&1; touch /data/adb/modules/$cid/remove /data/adb/modules/$cid/disable 2>/dev/null"
                Write-Status "PASS" "Da go bo module xung dot: $cid"
            }
        }
    } elseif ($DisableConflicts) {
        Write-Status "WARN" ("Se VO HIEU HOA cac module xung dot: {0}" -f ($conflictsFound -join ", "))
        foreach ($cid in $conflictsFound) {
            if ($DryRun) {
                Write-Status "INFO" "[DryRun] Se chay: ksud module disable $cid"
            } else {
                $r = Invoke-AdbRootScript -Serial $dev -Script "/data/adb/ksud module disable $cid"
                Write-Status "INFO" "ksud disable $cid -> exit=$($r.ExitCode)"
            }
        }
    } else {
        throw ("Phat hien module tuong tu/xung dot: [{0}]. Chay lai voi -RemoveConflicts (khuyen nghi) hoac -DisableConflicts." -f ($conflictsFound -join ", "))
    }
} else {
    Write-Status "PASS" "Khong phat hien module xung dot."
}

Write-Section "2. SAO LUU /data/adb/tricky_store"
$tsStamp = (Get-Date).ToString("yyyyMMdd_HHmmss")
if ($DryRun) {
    Write-Status "INFO" "[DryRun] Se sao luu /data/adb/tricky_store -> /data/adb/tricky_store.bak.$tsStamp"
} else {
    $bakRes = Invoke-AdbRootScript -Serial $dev -Script "if [ -d /data/adb/tricky_store ]; then cp -a /data/adb/tricky_store /data/adb/tricky_store.bak.$tsStamp && echo BACKUP_OK; else echo NO_TRICKY_DIR; fi"
    Write-Status "INFO" $bakRes.Output
}

Write-Section "3. CAI DAT THONG MINH MODULE KERNELSU"
foreach ($item in $toInstallModules) {
    if (-not (Test-Path -LiteralPath $item.local_path)) {
        throw "Khong tim thay file local: $($item.local_path)"
    }
    $zipProp = Read-ZipModuleProp -ZipPath $item.local_path
    $modId = if ($zipProp.id) { $zipProp.id } else { $modulesCfg.modules.($item.key).module_id }

    if ($ExcludeModules -contains $modId) {
        Write-Status "INFO" "[SKIP] $modId ($($item.display_name)): nam trong -ExcludeModules."
        continue
    }

    if ((-not $ForceReinstall) -and $installedMap.ContainsKey($modId) -and (-not $installedMap[$modId].Remove)) {
        $inst = $installedMap[$modId]
        $sameFamily = $true
        if ($modId -eq "playintegrityfix" -and $inst.Author -and $zipProp.author -and ($inst.Author -ne $zipProp.author)) {
            $sameFamily = $false
        }
        if ($sameFamily -and ($inst.VersionCode -ge $zipProp.versionCode) -and ($inst.VersionCode -gt 0)) {
            if ($inst.Disabled) {
                Write-Status "PASS" "[SKIP+ENABLE] $modId da cai san ($($inst.Version), vc=$($inst.VersionCode) >= $($zipProp.versionCode)) -> bat lai."
                if (-not $DryRun) {
                    [void](Invoke-AdbRootScript -Serial $dev -Script "/data/adb/ksud module enable $modId")
                }
            } else {
                Write-Status "PASS" "[SKIP] $modId da cai san ($($inst.Version), vc=$($inst.VersionCode) >= $($zipProp.versionCode))."
            }
            continue
        } elseif (-not $sameFamily) {
            Write-Status "WARN" "[REPLACE] $modId ($($inst.Version) by $($inst.Author)) -> $($zipProp.version) by $($zipProp.author)"
        } else {
            Write-Status "INFO" "[UPGRADE] $modId ($($inst.Version), vc=$($inst.VersionCode)) -> $($zipProp.version) (vc=$($zipProp.versionCode))"
        }
    }

    $remoteZip = "/data/local/tmp/$($item.file_name)"
    if ($DryRun) {
        Write-Status "INFO" "[DryRun] Se push & ksud module install: $($item.file_name) ($($item.display_name) $($item.tag))"
        continue
    }

    Write-Status "INFO" "Dang cai $($item.display_name) ($($item.tag))..."
    & adb -s $dev push $item.local_path $remoteZip | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "adb push that bai: $($item.local_path)" }

    $instRes = Invoke-AdbRootScript -Serial $dev -Script "/data/adb/ksud module install `"$remoteZip`"; rc=`$?; rm -f `"$remoteZip`"; exit `$rc"
    if ($instRes.ExitCode -ne 0) {
        Write-Status "FAIL" "Cai that bai $($item.file_name): $($instRes.Output)"
        throw "Loi khi cai module $($item.display_name)"
    }
    Write-Status "PASS" "Cai xong $($item.display_name) ($($item.tag))."
}

if (-not $SkipApks) {
    $apks = @($manifest.items | Where-Object { $_.kind -eq "apk" })
    if ($apks.Count -gt 0) {
        Write-Section "4. CAI DAT APK KIEM THU"
        foreach ($a in $apks) {
            if ($DryRun) {
                Write-Status "INFO" "[DryRun] Se adb install -r: $($a.file_name)"
                continue
            }
            Write-Status "INFO" "Dang cai $($a.display_name) ($($a.tag))..."
            $apkOut = & adb -s $dev install -r $a.local_path 2>&1
            if ($LASTEXITCODE -ne 0) {
                Write-Status "WARN" "Khong cai duoc $($a.file_name): $apkOut"
            } else {
                Write-Status "PASS" "Da cai $($a.display_name)."
            }
        }
    }
}

Write-Section "BUOC TIEP THEO"
Write-Status "INFO" "Chay .\scripts\4_Configure-HideStack.ps1 -Serial $dev de cap nhat target.txt & security_patch.txt, sau do REBOOT thiet bi."
