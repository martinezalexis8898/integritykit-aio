<#
.SYNOPSIS
    1-Command End-to-End Release Pipeline:
    1) Build VN + Global EN Single-Module ZIPs & release-r2/
    2) Upload release-r2/aio/* to Cloudflare R2 bucket (iamhnk-releases)
    3) Verify live HTTPS 200 on dl.iamhnk.com
    4) Publish release announcement to @iamhnk_aio & auto-update pinned posts on @iamhnk_aio + @iamhnk_aio_chat
.EXAMPLE
    .\scripts\Release-All.ps1 -Version "v1.7.4" -VersionCode 174
    .\scripts\Release-All.ps1 -Version "v1.7.3" -VersionCode 173 -SkipBuild
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$Version,
    [Parameter(Mandatory=$true)]
    [int]$VersionCode,
    [string]$Domain = "dl.iamhnk.com",
    [string]$BucketName = "iamhnk-releases",
    [string]$PhotoPath = "",
    [switch]$SkipBuild,
    [switch]$SkipR2,
    [switch]$SkipTelegram
)

$ErrorActionPreference = "Stop"
$ScriptsDir = $PSScriptRoot

Write-Host "========================================================"
Write-Host "  BANKING HIDE AIO - FULL AUTO RELEASE ($Version / $VersionCode)"
Write-Host "========================================================"

# Step 1: Build VN + EN + release-r2/ + MMRL repo
if (-not $SkipBuild) {
    Write-Host "`n[STEP 1/4] Building VN + Global EN ZIPs..."
    & (Join-Path $ScriptsDir "Build-SingleModuleV17.ps1") -Version $Version -VersionCode $VersionCode -Domain $Domain
    if ($LASTEXITCODE -ne 0) { throw "Build failed (rc=$LASTEXITCODE)" }
} else {
    Write-Host "`n[STEP 1/4] Skipped build (-SkipBuild)."
}
& (Join-Path $ScriptsDir "Build-MmrlRepo.ps1") -Version $Version -VersionCode $VersionCode -Domain $Domain
if ($LASTEXITCODE -ne 0) { throw "MMRL repo generation failed (rc=$LASTEXITCODE)" }

# Step 2: Upload to Cloudflare R2
if (-not $SkipR2) {
    Write-Host "`n[STEP 2/4] Uploading release-r2/ to Cloudflare R2 ($BucketName)..."
    & (Join-Path $ScriptsDir "Publish-R2.ps1") -BucketName $BucketName
    if ($LASTEXITCODE -ne 0) { throw "R2 upload failed (rc=$LASTEXITCODE)" }
} else {
    Write-Host "`n[STEP 2/4] Skipped R2 upload (-SkipR2)."
}

# Step 3: Verify live OTA JSON on dl.iamhnk.com
Write-Host "`n[STEP 3/4] Verifying live OTA endpoints on https://$Domain ..."
foreach ($ch in @("vn", "en")) {
    $u = "https://$Domain/aio/$ch/update.json?ts=$([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())"
    $raw = curl.exe --ssl-no-revoke -sSL "$u"
    $obj = $raw | ConvertFrom-Json
    if ([int]$obj.versionCode -ne $VersionCode) {
        Write-Warning "Live $ch update.json versionCode=$($obj.versionCode) (expected $VersionCode - Cloudflare edge cache may take 1 min)."
    } else {
        Write-Host ("  [OK] {0}: version={1} versionCode={2}" -f $ch.ToUpper(), $obj.version, $obj.versionCode)
    }
}

# Step 4: Publish to Telegram Channel & update pinned posts
if (-not $SkipTelegram) {
    Write-Host "`n[STEP 4/4] Publishing to Telegram (@iamhnk_aio) & updating pinned posts..."
    $tgScript = Join-Path $ScriptsDir "Publish-Telegram.ps1"
    if (-not [string]::IsNullOrWhiteSpace($PhotoPath)) {
        & $tgScript -Mode release -Target channel -PhotoPath $PhotoPath
    } else {
        & $tgScript -Mode release -Target channel
    }
    if ($LASTEXITCODE -ne 0) { throw "Telegram release post failed (rc=$LASTEXITCODE)" }

    & $tgScript -Mode update-pin -Target both
    if ($LASTEXITCODE -ne 0) { throw "Telegram update-pin failed (rc=$LASTEXITCODE)" }
} else {
    Write-Host "`n[STEP 4/4] Skipped Telegram (-SkipTelegram)."
}

# Step 5 (optional): Auto-publish GitHub Release if .github_publish.local.json exists
$ghLocalCfg = Join-Path (Split-Path -Parent $ScriptsDir) ".github_publish.local.json"
if (Test-Path $ghLocalCfg) {
    Write-Host "`n[STEP 5/5] Publishing GitHub Release ($Version)..."
    & (Join-Path $ScriptsDir "Publish-GitHubRelease.ps1") -Version $Version
    if ($LASTEXITCODE -ne 0) { Write-Warning "GitHub Release upload failed (rc=$LASTEXITCODE)" }
}

Write-Host "`n========================================================"
Write-Host "  ALL DONE! $Version ($VersionCode) IS LIVE!"
Write-Host "========================================================"
