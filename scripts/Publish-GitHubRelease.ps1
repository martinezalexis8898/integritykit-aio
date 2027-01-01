<#
.SYNOPSIS
    Publish a GitHub Release with both VN and Global EN ZIP assets using GitHub REST API
    (no gh CLI required). Reads token & repo from .github_publish.local.json or env GITHUB_TOKEN.
.EXAMPLE
    .\scripts\Publish-GitHubRelease.ps1 -Version v1.7.8 -Owner "iamhnk" -Repo "integritykit-aio"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$Version,
    [string]$Owner = "",
    [string]$Repo = "",
    [string]$Token = ""
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$LocalCfg = Join-Path $Root ".github_publish.local.json"

if (Test-Path $LocalCfg) {
    $cfg = Get-Content $LocalCfg -Raw | ConvertFrom-Json
    if ([string]::IsNullOrWhiteSpace($Owner) -and $cfg.Owner) { $Owner = $cfg.Owner }
    if ([string]::IsNullOrWhiteSpace($Repo)  -and $cfg.Repo)  { $Repo  = $cfg.Repo }
    if ([string]::IsNullOrWhiteSpace($Token) -and $cfg.Token) { $Token = $cfg.Token }
}
if ([string]::IsNullOrWhiteSpace($Token)) { $Token = $env:GITHUB_TOKEN }
if ([string]::IsNullOrWhiteSpace($Owner) -or [string]::IsNullOrWhiteSpace($Repo) -or [string]::IsNullOrWhiteSpace($Token)) {
    throw "Missing GitHub Owner/Repo/Token. Create $LocalCfg with {`"Owner`":`"...`",`"Repo`":`"...`",`"Token`":`"ghp_...`"} or pass parameters."
}

$DistDir = Join-Path $Root "dist"
$vnZip = Join-Path $DistDir "IntegrityKit-AIO-Single-$Version-VN.zip"
$enZip = Join-Path $DistDir "IntegrityKit-AIO-Single-$Version-EN.zip"
if (-not (Test-Path $vnZip)) { $vnZip = Join-Path $DistDir "VN-integritykit-aio-Single-$Version.zip" }
if (-not (Test-Path $enZip)) { $enZip = Join-Path $DistDir "Global-integritykit-aio-Single-$Version-EN.zip" }
if (-not (Test-Path $vnZip)) { throw "Missing VN ZIP for $Version in $DistDir" }
if (-not (Test-Path $enZip)) { throw "Missing EN ZIP for $Version in $DistDir" }

$enChangelog = Join-Path $Root "release-r2\aio\en\changelog.md"
$vnChangelog = Join-Path $Root "release-r2\aio\vn\changelog.md"
$body = ""
if (Test-Path $enChangelog) { $body += ([System.IO.File]::ReadAllText($enChangelog, [System.Text.Encoding]::UTF8)).Trim() + "`n`n---`n`n" }
if (Test-Path $vnChangelog) { $body += ([System.IO.File]::ReadAllText($vnChangelog, [System.Text.Encoding]::UTF8)).Trim() }

$headers = @{
    Authorization = "Bearer $Token"
    Accept        = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
    "User-Agent"  = "IamHNK-Release-Script"
}

$apiBase = "https://api.github.com/repos/$Owner/$Repo"

# Check if release tag already exists
$rel = $null
try {
    $rel = Invoke-RestMethod -Uri "$apiBase/releases/tags/$Version" -Headers $headers -Method Get
    Write-Host "[=] Release tag $Version already exists (id=$($rel.id)). Updating body..."
    $patchPayload = (@{ name = "IntegrityKit AIO $Version (VN & Global EN)"; body = $body } | ConvertTo-Json -Depth 4)
    $rel = Invoke-RestMethod -Uri "$apiBase/releases/$($rel.id)" -Headers $headers -Method Patch -Body ([System.Text.Encoding]::UTF8.GetBytes($patchPayload)) -ContentType "application/json; charset=utf-8"
} catch {
    Write-Host "[+] Creating new GitHub release $Version on $Owner/$Repo..."
    $createPayload = (@{
        tag_name   = $Version
        name       = "IntegrityKit AIO $Version (VN & Global EN)"
        body       = $body
        draft      = $false
        prerelease = $false
    } | ConvertTo-Json -Depth 4)
    $rel = Invoke-RestMethod -Uri "$apiBase/releases" -Headers $headers -Method Post -Body ([System.Text.Encoding]::UTF8.GetBytes($createPayload)) -ContentType "application/json; charset=utf-8"
}

$uploadBase = ($rel.upload_url -replace '\{\?name,label\}$', '')
foreach ($assetPath in @($enZip, $vnZip)) {
    $fname = [System.IO.Path]::GetFileName($assetPath)
    # Delete existing asset with same name if re-uploading
    $existing = $rel.assets | Where-Object { $_.name -eq $fname } | Select-Object -First 1
    if ($existing) {
        Write-Host "  [-] Replacing existing asset $fname..."
        Invoke-RestMethod -Uri "$apiBase/releases/assets/$($existing.id)" -Headers $headers -Method Delete | Out-Null
    }
    Write-Host "  [+] Uploading $fname..."
    $upHeaders = @{
        Authorization = "Bearer $Token"
        Accept        = "application/vnd.github+json"
        "User-Agent"  = "IamHNK-Release-Script"
    }
    Invoke-RestMethod -Uri "${uploadBase}?name=$([uri]::EscapeDataString($fname))" -Headers $upHeaders -Method Post -InFile $assetPath -ContentType "application/zip" | Out-Null
}

Write-Host "[OK] GitHub Release LIVE: $($rel.html_url)"
