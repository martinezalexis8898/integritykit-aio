<#
.SYNOPSIS
    Build VN-Banking-Hide-AIO-Single-v1.6.0.zip (1 unified module card + Zygisk Next).
    Compiles src/zygisk_mux.c with portable Zig, binary-patches PIF .so path, embeds
    TrickyStoreOSS + PlayIntegrityFork + HMA-OSS + RKP Auto Keybox + Duck-ToolBox + WebUI.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem

$Root = Split-Path -Parent $PSScriptRoot
$SingleDir = Join-Path $Root "single-module"
$AioDir = Join-Path $Root "aio-module"
$DlDir = Join-Path $Root "downloads"
$DistDir = Join-Path $Root "dist"
$ZigExe = Join-Path $Root "tools\zig-windows-x86_64-0.13.0\zig.exe"
$MuxSrc = Join-Path $Root "src\zygisk_mux.c"
$OutZip = Join-Path $DistDir "VN-Banking-Hide-AIO-Single-v1.6.0.zip"

if (-not (Test-Path $ZigExe)) { throw "Zig compiler not found at $ZigExe" }
if (-not (Test-Path $MuxSrc)) { throw "zygisk_mux.c not found at $MuxSrc" }

function Patch-BytesAscii {
    param([byte[]]$Data, [string]$OldStr, [string]$NewStr)
    $oldB = [System.Text.Encoding]::ASCII.GetBytes($OldStr)
    $newB = [System.Text.Encoding]::ASCII.GetBytes($NewStr)
    if ($oldB.Length -ne $newB.Length) {
        throw "Patch length mismatch: $($oldB.Length) != $($newB.Length)"
    }
    $count = 0
    for ($i = 0; $i -le ($Data.Length - $oldB.Length); $i++) {
        $match = $true
        for ($j = 0; $j -lt $oldB.Length; $j++) {
            if ($Data[$i + $j] -ne $oldB[$j]) { $match = $false; break }
        }
        if ($match) {
            [Array]::Copy($newB, 0, $Data, $i, $newB.Length)
            $count++
            $i += ($oldB.Length - 1)
        }
    }
    return $count
}

function Write-LfText {
    param([string]$Path, [string]$Text)
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $lf = $Text.Replace("`r`n", "`n").Replace("`r", "`n")
    [System.IO.File]::WriteAllBytes($Path, [System.Text.UTF8Encoding]::new($false).GetBytes($lf))
}

function Extract-ZipEntry {
    param([System.IO.Compression.ZipArchive]$Zip, [string]$EntryName, [string]$DestPath)
    $e = $Zip.Entries | Where-Object { $_.FullName -eq $EntryName } | Select-Object -First 1
    if (-not $e) { throw "Missing entry '$EntryName' in archive" }
    $dir = Split-Path -Parent $DestPath
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $fs = [System.IO.File]::Create($DestPath)
    try {
        $es = $e.Open()
        try { $es.CopyTo($fs) } finally { $es.Dispose() }
    } finally { $fs.Dispose() }
}

# 1. Compile zygisk_mux.c -> arm64-v8a.so and armeabi-v7a.so
$ZygiskOutDir = Join-Path $SingleDir "zygisk"
New-Item -ItemType Directory -Path $ZygiskOutDir -Force | Out-Null

Write-Host "[1/5] Compiling zygisk_mux.c (arm64-v8a & armeabi-v7a)..."
$arm64So = Join-Path $ZygiskOutDir "arm64-v8a.so"
$arm32So = Join-Path $ZygiskOutDir "armeabi-v7a.so"

$AndroidLibs = Join-Path $Root "tools\android-libs"
& $ZigExe cc -target aarch64-linux-android -shared -fPIC -O2 -Wall -Wextra -nostdlib "-Wl,--gc-sections" "-Wl,-soname,arm64-v8a.so" -s "$MuxSrc" "$AndroidLibs\arm64-v8a\libc.so" "$AndroidLibs\arm64-v8a\libdl.so" -o "$arm64So"
if ($LASTEXITCODE -ne 0) { throw "arm64-v8a compile failed (rc=$LASTEXITCODE)" }

& $ZigExe cc -target arm-linux-android -mcpu=cortex_a7 -mfloat-abi=softfp -shared -fPIC -O2 -Wall -Wextra -nostdlib "-Wl,--gc-sections" "-Wl,-soname,armeabi-v7a.so" -s "$MuxSrc" "$AndroidLibs\armeabi-v7a\libc.so" "$AndroidLibs\armeabi-v7a\libdl.so" -o "$arm32So"
if ($LASTEXITCODE -ne 0) { throw "armeabi-v7a compile failed (rc=$LASTEXITCODE)" }

Write-Host ("  arm64-v8a.so: {0} bytes | armeabi-v7a.so: {1} bytes" -f (Get-Item $arm64So).Length, (Get-Item $arm32So).Length)

# 2. Prepare staging directory
$Stage = Join-Path $env:TEMP ("vn_aio_single_v160_" + [guid]::NewGuid().ToString("N").Substring(0,8))
New-Item -ItemType Directory -Path $Stage -Force | Out-Null

try {
    Write-Host "[2/5] Staging base single-module files..."
    Copy-Item -Path "$SingleDir\*" -Destination $Stage -Recurse -Force
    # Copy shared files from aio-module if not already in single-module
    Copy-Item -Path "$AioDir\META-INF" -Destination "$Stage\META-INF" -Recurse -Force
    foreach ($shared in @("hma_default_config.json", "sync_targets.sh", "vn_targets.txt")) {
        Copy-Item -Path (Join-Path $AioDir $shared) -Destination (Join-Path $Stage $shared) -Force
    }
    Copy-Item -Path "$AioDir\webroot\style.css" -Destination "$Stage\webroot\style.css" -Force

    Write-Host "[3/5] Extracting & patching sub-modules (HMA-OSS, PIF, TrickyStoreOSS, RKP+Duck)..."
    # 3a. HMA-OSS
    $hmaZip = [System.IO.Compression.ZipFile]::OpenRead((Join-Path $DlDir "HMA-OSS-ZYGISK-oss-179-release.zip"))
    try {
        Extract-ZipEntry $hmaZip "classes.dex" "$Stage\classes.dex"
        Extract-ZipEntry $hmaZip "packages/android" "$Stage\packages\android"
        Extract-ZipEntry $hmaZip "zygisk/arm64-v8a.so" "$Stage\lib_mux\arm64-v8a\lib_hma.so"
        Extract-ZipEntry $hmaZip "zygisk/armeabi-v7a.so" "$Stage\lib_mux\armeabi-v7a\lib_hma.so"
    } finally { $hmaZip.Dispose() }

    # 3b. PlayIntegrityFork (binary-patch 34-byte path!)
    $pifOld = "/data/adb/modules/playintegrityfix"
    $pifNew = "/data/adb/vn_aio_runtime/pif_store"
    $pifZip = [System.IO.Compression.ZipFile]::OpenRead((Join-Path $DlDir "PlayIntegrityFork-v19.zip"))
    try {
        foreach ($abi in @("arm64-v8a", "armeabi-v7a")) {
            $dst = "$Stage\lib_mux\$abi\lib_pif.so"
            Extract-ZipEntry $pifZip "zygisk/$abi.so" $dst
            $bytes = [System.IO.File]::ReadAllBytes($dst)
            $hits = Patch-BytesAscii -Data $bytes -OldStr $pifOld -NewStr $pifNew
            if ($hits -lt 1) { throw "Failed to binary-patch $pifOld in PIF $abi.so (hits=0)" }
            [System.IO.File]::WriteAllBytes($dst, $bytes)
            Write-Host "  Patched PIF lib_pif.so ($abi): $hits occurrence(s)"
        }
        $pifFiles = @("action.sh", "app_replace_list.txt", "autopif4.sh", "classes.dex", "common_func.sh", "common_setup.sh", "example.pif.prop", "killpi.sh", "migrate.sh", "post-fs-data.sh", "service.sh")
        foreach ($pf in $pifFiles) {
            Extract-ZipEntry $pifZip $pf "$Stage\sub\pif\$pf"
        }
        # Update autopif4.sh path & ensure post-fs-data.sh sees Zygisk mode
        $autopif = [System.IO.File]::ReadAllText("$Stage\sub\pif\autopif4.sh")
        $autopif = $autopif.Replace($pifOld, $pifNew)
        Write-LfText "$Stage\sub\pif\autopif4.sh" $autopif

        $pifPfd = [System.IO.File]::ReadAllText("$Stage\sub\pif\post-fs-data.sh")
        $pifPfd = $pifPfd.Replace('if [ -d "$MODPATH/zygisk" ]; then', 'if [ -d "/data/adb/modules/vn_banking_hide_aio/zygisk" ]; then')
        Write-LfText "$Stage\sub\pif\post-fs-data.sh" $pifPfd
    } finally { $pifZip.Dispose() }

    # 3c. TrickyStoreOSS
    $tsZip = [System.IO.Compression.ZipFile]::OpenRead((Join-Path $DlDir "Tricky-Store-OSS-v3.1.0-172-41383f5-Release.zip"))
    try {
        Extract-ZipEntry $tsZip "daemon" "$Stage\sub\tricky_store\daemon"
        Extract-ZipEntry $tsZip "classes.dex" "$Stage\sub\tricky_store\classes.dex"
        Extract-ZipEntry $tsZip "keybox.xml" "$Stage\sub\tricky_store\keybox.xml"
        Extract-ZipEntry $tsZip "lib/arm64-v8a/libTrickyStoreOSS.so" "$Stage\sub\tricky_store\libTrickyStoreOSS.so"
        Extract-ZipEntry $tsZip "lib/arm64-v8a/libinject.so" "$Stage\sub\tricky_store\inject"
    } finally { $tsZip.Dispose() }

    # 3d. RKP Auto Keybox + embedded Duck-ToolBox (minimal files only)
    $rkpZip = [System.IO.Compression.ZipFile]::OpenRead((Join-Path $DlDir "rkp-auto-keybox-aio-v1.0.0.zip"))
    try {
        Extract-ZipEntry $rkpZip "action.sh" "$Stage\sub\rkp_auto_keybox\action.sh"
        Extract-ZipEntry $rkpZip "config.conf" "$Stage\sub\rkp_auto_keybox\config.conf"
        $rkpAct = [System.IO.File]::ReadAllText("$Stage\sub\rkp_auto_keybox\action.sh")
        $rkpAct = $rkpAct.Replace('DUCKCTL="/data/adb/modules/duck-toolbox/bin/duckctl.sh"', 'DUCKCTL="$MODDIR/../duck-toolbox/bin/duckctl.sh"')
        Write-LfText "$Stage\sub\rkp_auto_keybox\action.sh" $rkpAct

        $duckEntry = $rkpZip.Entries | Where-Object { $_.FullName -eq "bundled/duck-toolbox-0.2.2-Stable.zip" } | Select-Object -First 1
        $ms = New-Object System.IO.MemoryStream
        $es = $duckEntry.Open()
        $es.CopyTo($ms); $es.Dispose()
        $ms.Position = 0
        $duckZip = New-Object System.IO.Compression.ZipArchive($ms, [System.IO.Compression.ZipArchiveMode]::Read)
        try {
            foreach ($df in @("module.prop", "bin/duckctl.sh", "bin/duckd", "util_functions.sh", "identity.sh")) {
                Extract-ZipEntry $duckZip $df "$Stage\sub\duck-toolbox\$df"
            }
        } finally { $duckZip.Dispose(); $ms.Dispose() }
    } finally { $rkpZip.Dispose() }

    # 3e. Bundle Zygisk-Next (installed ONLY if no Zygisk present)
    New-Item -ItemType Directory -Path "$Stage\bundled" -Force | Out-Null
    Copy-Item -Path (Join-Path $DlDir "Zygisk-Next-1.5.3-880-22a1bf5-release.zip") -Destination "$Stage\bundled\Zygisk-Next.zip" -Force

    # 4. Normalize LF on all text/script files in Stage
    Write-Host "[4/5] Normalizing LF line endings on scripts & configs..."
    Get-ChildItem -Path $Stage -Recurse -File | Where-Object {
        $_.Extension -in @(".sh", ".prop", ".rule", ".txt", ".conf", ".json", ".html", ".css", ".js") -or $_.Name -in @("update-binary", "updater-script")
    } | ForEach-Object {
        $txt = [System.IO.File]::ReadAllText($_.FullName)
        Write-LfText $_.FullName $txt
    }

    # 5. Create ZIP with forward-slash entries
    Write-Host "[5/5] Creating $OutZip..."
    if (Test-Path $OutZip) { Remove-Item -LiteralPath $OutZip -Force }
    $zipOut = [System.IO.Compression.ZipFile]::Open($OutZip, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        $baseLen = $Stage.Length + 1
        Get-ChildItem -Path $Stage -Recurse -File | ForEach-Object {
            $rel = $_.FullName.Substring($baseLen).Replace('\', '/')
            $level = if ($rel.EndsWith(".zip")) { [System.IO.Compression.CompressionLevel]::NoCompression } else { [System.IO.Compression.CompressionLevel]::Optimal }
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zipOut, $_.FullName, $rel, $level) | Out-Null
        }
    } finally { $zipOut.Dispose() }

    $fi = Get-Item $OutZip
    Write-Host ("[OK] Built {0} ({1:N2} MB)" -f $fi.FullName, ($fi.Length / 1MB))
} finally {
    Remove-Item -LiteralPath $Stage -Recurse -Force -ErrorAction SilentlyContinue
}
