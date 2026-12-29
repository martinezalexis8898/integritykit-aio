<#
.SYNOPSIS
    Upload release-r2/ (update.json, changelog.md, and .zip releases) to Cloudflare R2 bucket for iamhnk.com.
.EXAMPLE
    .\scripts\Publish-R2.ps1 -BucketName "iamhnk-releases"
#>
[CmdletBinding()]
param(
    [string]$BucketName = "iamhnk-releases",
    [string]$R2Dir = ""
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($R2Dir)) {
    $R2Dir = Join-Path (Split-Path -Parent $PSScriptRoot) "release-r2"
}

$wranglerBin = Get-Command wrangler.cmd -ErrorAction SilentlyContinue
if (-not $wranglerBin) { $wranglerBin = Get-Command wrangler -ErrorAction SilentlyContinue }
if (-not $wranglerBin) {
    Write-Error "Cloudflare Wrangler CLI not found. Install with: npm.cmd install -g wrangler  then run: wrangler.cmd login"
    exit 1
}

if (-not (Test-Path $R2Dir)) {
    Write-Error "release-r2 directory not found at $R2Dir. Run Build-SingleModuleV17.ps1 first."
    exit 1
}

$files = Get-ChildItem -Path $R2Dir -Recurse -File
$baseLen = $R2Dir.Length + 1

foreach ($f in $files) {
    $key = $f.FullName.Substring($baseLen).Replace('\', '/')
    $contentType = switch ($f.Extension.ToLowerInvariant()) {
        ".json" { "application/json; charset=utf-8" }
        ".md"   { "text/markdown; charset=utf-8" }
        ".zip"  { "application/zip" }
        default { "application/octet-stream" }
    }
    $cacheCtrl = if ($f.Extension -in @(".json", ".md")) { "no-cache, max-age=60" } else { "public, max-age=31536000, immutable" }

    Write-Host "Uploading $key ($contentType)..."
    & $wranglerBin.Source r2 object put "$BucketName/$key" --file "$($f.FullName)" --content-type "$contentType" --cache-control "$cacheCtrl" --remote
    if ($LASTEXITCODE -ne 0) {
        throw "Upload failed for $key (rc=$LASTEXITCODE)"
    }
}

Write-Host "[OK] Uploaded $($files.Count) file(s) to R2 bucket '$BucketName'."
Write-Host "  VN OTA: https://dl.iamhnk.com/aio/vn/update.json"
Write-Host "  EN OTA: https://dl.iamhnk.com/aio/en/update.json"
