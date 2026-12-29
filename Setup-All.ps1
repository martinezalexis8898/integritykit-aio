<#
.SYNOPSIS
    Diem vao chinh cua Android Root Hide Toolkit (cho VNeID & app ngan hang Viet Nam).
.EXAMPLE
    .\Setup-All.ps1 -Serial e78a656c -Action Audit
    .\Setup-All.ps1 -Serial e78a656c -Action Full -Preset zygisk-next -DryRun
#>
[CmdletBinding()]
param(
    [string]$Serial = "",
    [ValidateSet("","Audit","Download","Install","Configure","Verify","BuildZip","Full")]
    [string]$Action = "",
    [ValidateSet("zygisk-next","rezygisk","minimal-existing","alwaysstrong")]
    [string]$Preset = "zygisk-next",
    [switch]$IncludeVerificationApks,
    [string[]]$ExcludeModules = @(),
    [switch]$DisableConflicts,
    [switch]$RemoveConflicts,
    [switch]$ForceReinstall,
    [switch]$InstallAdbAutoHide,
    [switch]$ClearBankingData,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptsDir = Join-Path $PSScriptRoot "scripts"
. (Join-Path $scriptsDir "Common.ps1")

function Run-Action {
    param([string]$Act)
    switch ($Act) {
        "Audit" {
            & (Join-Path $scriptsDir "1_Audit-Device.ps1") -Serial $Serial
        }
        "Download" {
            $p = @{ Preset = $Preset }
            if ($IncludeVerificationApks) { $p.IncludeVerificationApks = $true }
            & (Join-Path $scriptsDir "2_Download-Modules.ps1") @p
        }
        "Install" {
            $p = @{ Serial = $Serial }
            if ($ExcludeModules.Count -gt 0) { $p.ExcludeModules = $ExcludeModules }
            if ($DisableConflicts) { $p.DisableConflicts = $true }
            if ($RemoveConflicts) { $p.RemoveConflicts = $true }
            if ($ForceReinstall) { $p.ForceReinstall = $true }
            if ($DryRun) { $p.DryRun = $true }
            & (Join-Path $scriptsDir "3_Install-Modules.ps1") @p
        }
        "Configure" {
            $p = @{ Serial = $Serial }
            if ($InstallAdbAutoHide) { $p.InstallAdbAutoHide = $true }
            if ($ClearBankingData) { $p.ClearBankingData = $true }
            if ($DryRun) { $p.DryRun = $true }
            & (Join-Path $scriptsDir "4_Configure-HideStack.ps1") @p
        }
        "Verify" {
            & (Join-Path $scriptsDir "5_Verify-Setup.ps1") -Serial $Serial
        }
        "BuildZip" {
            & (Join-Path $scriptsDir "Build-AioModuleZip.ps1") -Preset $Preset
        }
        "Full" {
            Run-Action "Audit"
            Run-Action "Download"
            Run-Action "Install"
            Run-Action "Configure"
            Write-Section "HOAN TAT QUY TRINH CAI DAT"
            Write-Status "INFO" "Hay REBOOT dien thoai (adb -s <serial> reboot), cau hinh HMA-OSS, sau do chay: .\Setup-All.ps1 -Serial $Serial -Action Verify"
        }
    }
}

if (-not [string]::IsNullOrWhiteSpace($Action)) {
    Run-Action $Action
    exit 0
}

Write-Section "ANDROID ROOT HIDE TOOLKIT (KernelSU + VNeID / Banking VN)"
Write-Host "  1. Audit thiet bi (chi doc)"
Write-Host "  2. Tai cac module moi nhat tu GitHub ($Preset)"
Write-Host "  3. Cai module len thiet bi (ksud module install)"
Write-Host "  4. Cau hinh Tricky Store target.txt & security_patch.txt"
Write-Host "  5. Kiem tra sau reboot (Verify)"
Write-Host "  6. Chay tron bo (1 -> 4, che do DryRun an toan)"
Write-Host "  0. Thoat"
$choice = Read-Host "Chon thao tac (0-6)"

switch ($choice) {
    "1" { Run-Action "Audit" }
    "2" { Run-Action "Download" }
    "3" { Run-Action "Install" }
    "4" { Run-Action "Configure" }
    "5" { Run-Action "Verify" }
    "6" { $DryRun = $true; Run-Action "Full" }
    default { Write-Host "Da thoat." }
}
