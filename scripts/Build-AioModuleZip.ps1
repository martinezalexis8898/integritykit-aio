<#
.SYNOPSIS
    Dong goi module KernelSU All-in-One (.zip) de flash truc tiep trong KernelSU Manager tren dien thoai.
.EXAMPLE
    .\scripts\Build-AioModuleZip.ps1 -Preset minimal-existing
    .\scripts\Build-AioModuleZip.ps1 -Preset zygisk-next
#>
[CmdletBinding()]
param(
    [ValidateSet("zygisk-next","rezygisk","minimal-existing","alwaysstrong")]
    [string]$Preset = "zygisk-next",
    [switch]$SkipDownload
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

. (Join-Path $PSScriptRoot "Common.ps1")

$root = Get-ToolkitRoot
$aioSrc = Join-Path $root "aio-module"
$distDir = Join-Path $root "dist"
if (-not (Test-Path -LiteralPath $distDir)) {
    New-Item -ItemType Directory -Path $distDir -Force | Out-Null
}

if (-not $SkipDownload) {
    & (Join-Path $PSScriptRoot "2_Download-Modules.ps1") -Preset $Preset
}

$manifestPath = Join-Path $root "downloads\manifest.json"
if (-not (Test-Path -LiteralPath $manifestPath)) {
    throw "Khong tim thay $manifestPath. Hay chay khong co -SkipDownload."
}
$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
$payloadItems = @($manifest.items | Where-Object { $_.kind -eq "ksu_module" })
if ($payloadItems.Count -eq 0) {
    throw "Manifest khong co module nao de dong goi."
}

# Doc version tu module.prop
$propRaw = Get-Content -LiteralPath (Join-Path $aioSrc "module.prop") -Raw -Encoding UTF8
$ver = "v1.0.0"
if ($propRaw -match '(?m)^version=(.+)$') {
    $ver = $Matches[1].Trim()
}

$outZipName = "VN-Banking-Hide-AIO-$Preset-$ver.zip"
$outZipPath = Join-Path $distDir $outZipName
if (Test-Path -LiteralPath $outZipPath) {
    Remove-Item -LiteralPath $outZipPath -Force
}

Write-Section "DONG GOI MODULE FLASH TRUC TIEP: $outZipName"

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$zipStream = [System.IO.File]::Open($outZipPath, [System.IO.FileMode]::Create)
$archive = New-Object System.IO.Compression.ZipArchive($zipStream, [System.IO.Compression.ZipArchiveMode]::Create, $false)

try {
    # 1. Them toan bo file text cua aio-module voi LF chuan Unix & duong dan forward-slash '/'
    $srcFiles = Get-ChildItem -Path $aioSrc -Recurse -File
    foreach ($f in $srcFiles) {
        $rel = $f.FullName.Substring($aioSrc.Length + 1).Replace('\', '/')
        $entry = $archive.CreateEntry($rel, [System.IO.Compression.CompressionLevel]::Optimal)
        $text = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
        $lfText = $text -replace "`r`n", "`n"
        $bytes = $utf8NoBom.GetBytes($lfText)
        $es = $entry.Open()
        try {
            $es.Write($bytes, 0, $bytes.Length)
        } finally {
            $es.Dispose()
        }
        Write-Status "INFO" "  + $rel (LF, $($bytes.Length) bytes)"
    }

    # 2. Them cac module .zip con vao payloads/ theo thu tu uu tien cai dat (Zygisk truoc -> HMA-OSS -> SUSFS)
    $orderMap = @{
        "zygisk_next"         = "01"
        "rezygisk"            = "01"
        "nohello"             = "02"
        "tricky_store_oss"    = "03"
        "alwaysstrong"        = "03"
        "play_integrity_fork" = "04"
        "hma_oss_zygisk"      = "05"
        "susfs4ksu"           = "06"
        "rkp_auto_keybox"     = "07"
    }
    foreach ($item in $payloadItems) {
        if (-not (Test-Path -LiteralPath $item.local_path)) {
            throw "Thieu file payload: $($item.local_path)"
        }
        $prefix = if ($orderMap.ContainsKey($item.key)) { $orderMap[$item.key] } else { "99" }
        $rel = "payloads/${prefix}_$($item.file_name)"
        $entry = $archive.CreateEntry($rel, [System.IO.Compression.CompressionLevel]::NoCompression)
        $es = $entry.Open()
        $fs = [System.IO.File]::OpenRead($item.local_path)
        try {
            $fs.CopyTo($es)
        } finally {
            $fs.Dispose()
            $es.Dispose()
        }
        $szMB = [Math]::Round((Get-Item -LiteralPath $item.local_path).Length / 1MB, 2)
        Write-Status "PASS" "  + $rel ($($item.display_name) $($item.tag), ${szMB} MB)"
    }
} finally {
    $archive.Dispose()
    $zipStream.Dispose()
}

$finalSizeMB = [Math]::Round((Get-Item -LiteralPath $outZipPath).Length / 1MB, 2)
$sha = (Get-FileHash -LiteralPath $outZipPath -Algorithm SHA256).Hash

Write-Section "HOAN TAT DONG GOI"
Write-Status "PASS" "File ZIP: $outZipPath (${finalSizeMB} MB)"
Write-Status "INFO" "SHA256:   $sha"
Write-Status "INFO" "Copy len dien thoai: adb push `"$outZipPath`" /sdcard/Download/"
Write-Status "INFO" "Sau do mo KernelSU Manager -> Module -> Install -> chon $outZipName -> Reboot."
