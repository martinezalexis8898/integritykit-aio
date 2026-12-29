<#
.SYNOPSIS
    Generate an MMRL (Magisk Module Repo Loader) compatible repository structure
    under release-r2/mmrl/ so users can add https://dl.iamhnk.com/mmrl/ in MMRL
    and install/update both VN and Global EN editions in 1 tap.
#>
[CmdletBinding()]
param(
    [string]$Version = "v1.7.8",
    [int]$VersionCode = 178,
    [string]$Domain = "dl.iamhnk.com"
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$R2Dir = Join-Path $Root "release-r2"
$MmrlJsonDir = Join-Path $R2Dir "mmrl\json"
New-Item -ItemType Directory -Path $MmrlJsonDir -Force | Out-Null

function Write-LfText {
    param([string]$Path, [string]$Text)
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $lf = $Text.Replace("`r`n", "`n").Replace("`r", "`n")
    [System.IO.File]::WriteAllBytes($Path, [System.Text.UTF8Encoding]::new($false).GetBytes($lf))
}

$nowTs = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()

$vnZipFile = Join-Path $R2Dir "aio\vn\VN-Banking-Hide-AIO-Single-$Version.zip"
$enZipFile = Join-Path $R2Dir "aio\en\Global-Banking-Hide-AIO-Single-$Version-EN.zip"
$vnSize = if (Test-Path $vnZipFile) { (Get-Item $vnZipFile).Length } else { 0 }
$enSize = if (Test-Path $enZipFile) { (Get-Item $enZipFile).Length } else { 0 }

$repoJson = [ordered]@{
    name        = "IamHNK Banking Hide AIO Repo"
    metadata    = [ordered]@{
        version   = 1
        timestamp = $nowTs
    }
    website     = "https://t.me/iamhnk_aio"
    support     = "https://t.me/iamhnk_aio_chat"
    description = "Official MMRL repository for VN & Global Banking Hide AIO (Single Module) — TrickyStoreOSS + PlayIntegrityFork + HMA-OSS + RKP Auto Keybox."
}
Write-LfText (Join-Path $MmrlJsonDir "repo.json") ($repoJson | ConvertTo-Json -Depth 6)

$modules = @(
    [ordered]@{
        id          = "vn_banking_hide_aio"
        name        = "VN Banking & VNeID Hide AIO (Single)"
        version     = $Version
        versionCode = $VersionCode
        author      = "IamHNK (@iamhnk_aio)"
        description = "All-in-One Single Module: TrickyStoreOSS + PlayIntegrityFork + HMA-OSS App (873 apps) + RKP Auto Keybox v1.1 + WebUI VI/EN."
        track       = [ordered]@{
            type  = "ONLINE_JSON"
            added = 1766534400
            support = "https://t.me/iamhnk_aio_chat"
            readme  = "https://$Domain/aio/vn/changelog.md"
        }
        versions    = @(
            [ordered]@{
                timestamp   = $nowTs
                version     = $Version
                versionCode = $VersionCode
                zipUrl      = "https://$Domain/aio/vn/VN-Banking-Hide-AIO-Single-$Version.zip"
                changelog   = "https://$Domain/aio/vn/changelog.md"
                size        = $vnSize
            }
        )
        categories  = @("Security", "Root", "Banking", "Play Integrity")
        features    = [ordered]@{
            service       = $true
            post_fs_data  = $true
            zygisk        = $true
            webui         = $true
            action        = $true
            sepolicy      = $true
        }
    },
    [ordered]@{
        id          = "global_banking_hide_aio_en"
        name        = "Global Banking Hide AIO (Single EN)"
        version     = $Version
        versionCode = $VersionCode
        author      = "IamHNK (@iamhnk_aio)"
        description = "All-in-One Single Module: TrickyStoreOSS + PlayIntegrityFork + HMA-OSS App (873 Global/IN/PK/VN banks) + RKP Auto Keybox v1.1 + WebUI EN/VI."
        track       = [ordered]@{
            type    = "ONLINE_JSON"
            added   = 1766534400
            support = "https://t.me/iamhnk_aio_chat"
            readme  = "https://$Domain/aio/en/changelog.md"
        }
        versions    = @(
            [ordered]@{
                timestamp   = $nowTs
                version     = $Version
                versionCode = $VersionCode
                zipUrl      = "https://$Domain/aio/en/Global-Banking-Hide-AIO-Single-$Version-EN.zip"
                changelog   = "https://$Domain/aio/en/changelog.md"
                size        = $enSize
            }
        )
        categories  = @("Security", "Root", "Banking", "Play Integrity")
        features    = [ordered]@{
            service       = $true
            post_fs_data  = $true
            zygisk        = $true
            webui         = $true
            action        = $true
            sepolicy      = $true
        }
    }
)

$modulesJson = [ordered]@{
    name     = "IamHNK Banking Hide AIO Repo"
    metadata = [ordered]@{
        version   = 1
        timestamp = $nowTs
    }
    modules  = $modules
}
Write-LfText (Join-Path $MmrlJsonDir "modules.json") ($modulesJson | ConvertTo-Json -Depth 8)

Write-Host "[OK] Generated MMRL repo in $MmrlJsonDir (VN=$vnSize B, EN=$enSize B)"
Write-Host "     MMRL Repo URL: https://$Domain/mmrl/"
