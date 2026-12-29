# Common.ps1 - Shared helpers for Android Root Hide Toolkit (Windows PowerShell 5.1 compatible)
Set-StrictMode -Version Latest

function Get-ToolkitRoot {
    return (Split-Path -Parent $PSScriptRoot)
}

function Write-Section {
    param([Parameter(Mandatory=$true)][string]$Title)
    Write-Host ""
    Write-Host ("=" * 68) -ForegroundColor Cyan
    Write-Host "  $Title" -ForegroundColor Cyan
    Write-Host ("=" * 68) -ForegroundColor Cyan
}

function Write-Status {
    param(
        [Parameter(Mandatory=$true)][ValidateSet("PASS","WARN","FAIL","INFO")][string]$Level,
        [Parameter(Mandatory=$true)][string]$Message
    )
    $color = switch ($Level) {
        "PASS" { "Green" }
        "WARN" { "Yellow" }
        "FAIL" { "Red" }
        "INFO" { "Gray" }
    }
    Write-Host ("[{0}] {1}" -f $Level, $Message) -ForegroundColor $color
}

function Test-AdbAvailable {
    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if (-not $cmd) {
        throw "Khong tim thay 'adb' trong PATH. Hay cai Android Platform-Tools va them vao PATH."
    }
}

function Resolve-AdbDevice {
    param([string]$Serial = "")
    Test-AdbAvailable

    $raw = & adb devices 2>&1
    $devices = @()
    foreach ($line in $raw) {
        if ($line -match '^([^\s]+)\s+device\s*$') {
            $devices += $Matches[1]
        }
    }

    if ($devices.Count -eq 0) {
        throw "Khong co thiet bi Android nao o trang thai 'device'. Kiem tra cap USB va USB Debugging."
    }

    if (-not [string]::IsNullOrWhiteSpace($Serial)) {
        if ($devices -notcontains $Serial) {
            throw ("Khong tim thay thiet bi serial '{0}'. Danh sach hien co: {1}" -f $Serial, ($devices -join ", "))
        }
        return $Serial
    }

    if ($devices.Count -eq 1) {
        return $devices[0]
    }

    throw ("Co nhieu hon 1 thiet bi ADB ({0}). Hay truyen tham so -Serial <id>." -f ($devices -join ", "))
}

function Invoke-AdbShell {
    param(
        [Parameter(Mandatory=$true)][string]$Serial,
        [Parameter(Mandatory=$true)][string]$Command
    )
    $output = & adb -s $Serial shell $Command 2>&1
    return [PSCustomObject]@{
        ExitCode = $LASTEXITCODE
        Output   = ($output | Out-String).TrimEnd()
        Lines    = @($output | ForEach-Object { $_.ToString().TrimEnd("`r") })
    }
}

function Invoke-AdbRootScript {
    param(
        [Parameter(Mandatory=$true)][string]$Serial,
        [Parameter(Mandatory=$true)][string]$Script
    )
    # Normalize to LF to avoid Android /system/bin/sh CRLF syntax errors
    $lfScript = ($Script -replace "`r`n", "`n") + "`n"
    $output = $lfScript | & adb -s $Serial shell su 2>&1
    return [PSCustomObject]@{
        ExitCode = $LASTEXITCODE
        Output   = ($output | Out-String).TrimEnd()
        Lines    = @($output | ForEach-Object { $_.ToString().TrimEnd("`r") })
    }
}

function Test-AdbRootAccess {
    param([Parameter(Mandatory=$true)][string]$Serial)
    $res = Invoke-AdbRootScript -Serial $Serial -Script "id -u"
    return ($res.Output.Trim() -eq "0")
}

function Load-JsonConfig {
    param([Parameter(Mandatory=$true)][string]$RelativePath)
    $fullPath = Join-Path (Get-ToolkitRoot) $RelativePath
    if (-not (Test-Path -LiteralPath $fullPath)) {
        throw "Khong tim thay file cau hinh: $fullPath"
    }
    return (Get-Content -LiteralPath $fullPath -Raw -Encoding UTF8 | ConvertFrom-Json)
}

function Get-InstalledThirdPartyPackages {
    param([Parameter(Mandatory=$true)][string]$Serial)
    $res = Invoke-AdbShell -Serial $Serial -Command "pm list packages -3"
    $pkgs = @()
    foreach ($line in $res.Lines) {
        if ($line -match '^package:(.+)$') {
            $pkgs += $Matches[1].Trim()
        }
    }
    return $pkgs
}

function Get-InstalledKsuModules {
    param([Parameter(Mandatory=$true)][string]$Serial)
    $script = @'
for d in /data/adb/modules/*; do
  [ -d "$d" ] || continue
  id=$(basename "$d")
  dis=0; [ -f "$d/disable" ] && dis=1
  rem=0; [ -f "$d/remove" ] && rem=1
  name=$(sed -n 's/^name=//p' "$d/module.prop" 2>/dev/null | head -n 1 | tr -d '\r')
  ver=$(sed -n 's/^version=//p' "$d/module.prop" 2>/dev/null | head -n 1 | tr -d '\r')
  vc=$(sed -n 's/^versionCode=//p' "$d/module.prop" 2>/dev/null | head -n 1 | tr -d '\r')
  author=$(sed -n 's/^author=//p' "$d/module.prop" 2>/dev/null | head -n 1 | tr -d '\r')
  desc=$(sed -n 's/^description=//p' "$d/module.prop" 2>/dev/null | head -n 1 | tr -d '\r')
  printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" "$id" "$dis" "$rem" "$name" "$ver" "$vc" "$author" "$desc"
done
'@
    $res = Invoke-AdbRootScript -Serial $Serial -Script $script
    $list = @()
    foreach ($line in $res.Lines) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $parts = $line -split "`t", 8
        if ($parts.Count -ge 3) {
            $vcInt = 0
            if ($parts.Count -ge 6 -and $parts[5] -match '^\d+$') { $vcInt = [int]$parts[5] }
            $list += [PSCustomObject]@{
                Id          = $parts[0]
                Disabled    = ($parts[1] -eq "1")
                Remove      = ($parts[2] -eq "1")
                Name        = if ($parts.Count -ge 4) { $parts[3] } else { "" }
                Version     = if ($parts.Count -ge 5) { $parts[4] } else { "" }
                VersionCode = $vcInt
                Author      = if ($parts.Count -ge 7) { $parts[6] } else { "" }
                Description = if ($parts.Count -ge 8) { $parts[7] } else { "" }
            }
        }
    }
    return $list
}

function Push-TextFileUnix {
    param(
        [Parameter(Mandatory=$true)][string]$Serial,
        [Parameter(Mandatory=$true)][string]$Content,
        [Parameter(Mandatory=$true)][string]$RemoteTempPath
    )
    $tempLocal = [System.IO.Path]::GetTempFileName()
    try {
        $lfContent = ($Content -replace "`r`n", "`n")
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($tempLocal, $lfContent, $utf8NoBom)
        & adb -s $Serial push $tempLocal $RemoteTempPath | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "adb push that bai toi $RemoteTempPath"
        }
    } finally {
        if (Test-Path -LiteralPath $tempLocal) {
            Remove-Item -LiteralPath $tempLocal -Force -ErrorAction SilentlyContinue
        }
    }
}
