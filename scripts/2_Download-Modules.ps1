<#
.SYNOPSIS
    Tai cac module an root va APK kiem thu moi nhat tu GitHub Releases (ho tro fallback HTML khi GitHub API gioi han 403).
.EXAMPLE
    .\scripts\2_Download-Modules.ps1 -Preset zygisk-next -IncludeVerificationApks
#>
[CmdletBinding()]
param(
    [ValidateSet("zygisk-next","rezygisk","minimal-existing","alwaysstrong")]
    [string]$Preset = "zygisk-next",
    [switch]$IncludeVerificationApks,
    [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "Common.ps1")

$root = Get-ToolkitRoot
$cfg = Load-JsonConfig "config\modules.json"
$dlDir = Join-Path $root "downloads"
if (-not (Test-Path -LiteralPath $dlDir)) {
    New-Item -ItemType Directory -Path $dlDir -Force | Out-Null
}

$headers = @{ "User-Agent" = "Android-Root-Hide-Toolkit-PS5" }

function Resolve-GitHubLatestAsset {
    param(
        [string]$Repo,
        [string]$AssetRegex
    )
    # 1. Thu GitHub REST API truoc
    try {
        $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers $headers -TimeoutSec 15
        $asset = $rel.assets | Where-Object { $_.name -match $AssetRegex } | Select-Object -First 1
        if ($asset) {
            return [PSCustomObject]@{
                Tag  = $rel.tag_name
                Name = $asset.name
                Url  = $asset.browser_download_url
            }
        }
    } catch {
        # Fallback HTML khi bi 403 rate-limit
    }

    # 2. Fallback qua trang releases/latest -> expanded_assets/<tag> (khong bi API rate-limit)
    $latResp = Invoke-WebRequest -Uri "https://github.com/$Repo/releases/latest" -Headers $headers -UseBasicParsing -TimeoutSec 20
    $finalUrl = $latResp.BaseResponse.ResponseUri.AbsoluteUri
    if ($finalUrl -notmatch '/releases/tag/(.+)$') {
        throw "Khong lay duoc tag moi nhat tu $finalUrl"
    }
    $tagEncoded = $Matches[1]
    $tagDecoded = [System.Uri]::UnescapeDataString($tagEncoded)

    $expResp = Invoke-WebRequest -Uri "https://github.com/$Repo/releases/expanded_assets/$tagEncoded" -Headers $headers -UseBasicParsing -TimeoutSec 20
    $hrefMatches = [regex]::Matches($expResp.Content, 'href="(/[^"]+/releases/download/[^"]+)"')
    $candidates = @()
    foreach ($m in $hrefMatches) {
        $href = $m.Groups[1].Value
        $fname = [System.Uri]::UnescapeDataString(($href -split '/')[-1])
        if ($fname -match $AssetRegex) {
            return [PSCustomObject]@{
                Tag  = $tagDecoded
                Name = $fname
                Url  = "https://github.com$href"
            }
        }
        $candidates += $fname
    }
    throw "Khong tim thay asset khop '$AssetRegex' o $Repo ($tagDecoded). Co san: $($candidates -join ', ')"
}

function Download-GitHubAsset {
    param(
        [string]$Key,
        [string]$DisplayName,
        [string]$Repo,
        [string]$AssetRegex,
        [string]$Kind
    )
    Write-Status "INFO" "Kiem tra release moi nhat: $DisplayName ($Repo)..."
    $info = Resolve-GitHubLatestAsset -Repo $Repo -AssetRegex $AssetRegex

    $destPath = Join-Path $dlDir $info.Name
    if ((Test-Path -LiteralPath $destPath) -and (-not $Force)) {
        Write-Status "PASS" "Da co san trong cache: $($info.Name) ($($info.Tag))"
    } else {
        Write-Status "INFO" "Dang tai $($info.Name) ($($info.Tag))..."
        Invoke-WebRequest -Uri $info.Url -OutFile $destPath -Headers $headers -UseBasicParsing -TimeoutSec 120
        if (-not (Test-Path -LiteralPath $destPath) -or ((Get-Item -LiteralPath $destPath).Length -lt 1024)) {
            throw "File tai ve khong hop le hoac rong: $destPath"
        }
        Write-Status "PASS" "Tai thanh cong: $($info.Name)"
    }

    $sha = (Get-FileHash -LiteralPath $destPath -Algorithm SHA256).Hash
    return [PSCustomObject]@{
        key          = $Key
        display_name = $DisplayName
        kind         = $Kind
        repo         = $Repo
        tag          = $info.Tag
        file_name    = $info.Name
        local_path   = $destPath
        sha256       = $sha
        url          = $info.Url
    }
}

function Download-DirectAsset {
    param(
        [string]$Key,
        [string]$DisplayName,
        [string]$DirectUrl,
        [string]$FileName,
        [string]$Tag,
        [string]$Kind
    )
    $destPath = Join-Path $dlDir $FileName
    if ((Test-Path -LiteralPath $destPath) -and (-not $Force)) {
        Write-Status "PASS" "Da co san trong cache: $FileName ($Tag)"
    } else {
        Write-Status "INFO" "Dang tai $FileName ($Tag) tu $DirectUrl..."
        Invoke-WebRequest -Uri $DirectUrl -OutFile $destPath -Headers $headers -UseBasicParsing -TimeoutSec 120
        if (-not (Test-Path -LiteralPath $destPath) -or ((Get-Item -LiteralPath $destPath).Length -lt 1024)) {
            throw "File tai ve khong hop le hoac rong: $destPath"
        }
        Write-Status "PASS" "Tai thanh cong: $FileName"
    }

    $sha = (Get-FileHash -LiteralPath $destPath -Algorithm SHA256).Hash
    return [PSCustomObject]@{
        key          = $Key
        display_name = $DisplayName
        kind         = $Kind
        repo         = "direct"
        tag          = $Tag
        file_name    = $FileName
        local_path   = $destPath
        sha256       = $sha
        url          = $DirectUrl
    }
}

Write-Section "TAI MODULE THEO PRESET: $Preset"
$selectedKeys = @($cfg.presets.$Preset)
$manifestItems = @()

foreach ($k in $selectedKeys) {
    $m = $cfg.modules.$k
    if (-not $m) { throw "Khong tim thay key module '$k' trong config\modules.json" }
    if ($m.PSObject.Properties.Name -contains "local_file" -and $m.local_file) {
        $localPath = Join-Path $root $m.local_file
        if (-not (Test-Path -LiteralPath $localPath)) {
            throw "Khong tim thay file local: $localPath"
        }
        $sha = (Get-FileHash -LiteralPath $localPath -Algorithm SHA256).Hash
        Write-Status "PASS" "Dung file local dong goi san: $($m.file_name) ($($m.verified_tag))"
        $manifestItems += [PSCustomObject]@{
            key          = $k
            display_name = $m.display_name
            kind         = "ksu_module"
            repo         = "local"
            tag          = $m.verified_tag
            file_name    = $m.file_name
            local_path   = $localPath
            sha256       = $sha
            url          = "local"
        }
    } elseif ($m.PSObject.Properties.Name -contains "direct_url" -and $m.direct_url) {
        $manifestItems += Download-DirectAsset -Key $k -DisplayName $m.display_name -DirectUrl $m.direct_url -FileName $m.file_name -Tag $m.verified_tag -Kind "ksu_module"
    } else {
        $manifestItems += Download-GitHubAsset -Key $k -DisplayName $m.display_name -Repo $m.repo -AssetRegex $m.asset_regex -Kind "ksu_module"
    }
}

if ($IncludeVerificationApks) {
    Write-Section "TAI APK KIEM THU"
    foreach ($prop in $cfg.verification_apks.PSObject.Properties) {
        $a = $prop.Value
        $manifestItems += Download-GitHubAsset -Key $prop.Name -DisplayName $a.display_name -Repo $a.repo -AssetRegex $a.asset_regex -Kind "apk"
    }
}

$manifestObj = [PSCustomObject]@{
    generated_at = (Get-Date).ToString("o")
    preset       = $Preset
    items        = $manifestItems
}

$manifestPath = Join-Path $dlDir "manifest.json"
$manifestObj | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
Write-Section "HOAN TAT TAI VE"
Write-Status "PASS" "Da luu manifest va SHA256 tai: $manifestPath"
