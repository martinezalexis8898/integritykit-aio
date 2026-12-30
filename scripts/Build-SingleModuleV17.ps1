<#
.SYNOPSIS
    Build BOTH v1.7.0 Single-Module editions (VN + Global EN) with Cloudflare R2 OTA (iamhnk.com)
    and generate the ready-to-upload release-r2/ directory.
#>
[CmdletBinding()]
param(
    [string]$Version = "v1.7.9",
    [int]$VersionCode = 179,
    [string]$Domain = "dl.iamhnk.com"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem

$Root = Split-Path -Parent $PSScriptRoot
$SingleDir = Join-Path $Root "single-module"
$AioDir = Join-Path $Root "aio-module"
$DlDir = Join-Path $Root "downloads"
$DistDir = Join-Path $Root "dist"
$R2Dir = Join-Path $Root "release-r2"
$ZigExe = Join-Path $Root "tools\zig-windows-x86_64-0.13.0\zig.exe"
$MuxSrc = Join-Path $Root "src\zygisk_mux.c"
$RkpZipPath = Join-Path $DlDir "rkp-auto-keybox-aio-v1.1.0.zip"
$GlobalTargetsPath = Join-Path $AioDir "global_targets.txt"

if (-not (Test-Path $ZigExe)) { throw "Zig compiler not found at $ZigExe" }
if (-not (Test-Path $MuxSrc)) { throw "zygisk_mux.c not found at $MuxSrc" }
if (-not (Test-Path $RkpZipPath)) { throw "RKP Auto Keybox v1.1.0 not found at $RkpZipPath" }
if (-not (Test-Path $GlobalTargetsPath)) { throw "global_targets.txt not found at $GlobalTargetsPath" }

function Patch-BytesAscii {
    param([byte[]]$Data, [string]$OldStr, [string]$NewStr)
    $oldB = [System.Text.Encoding]::ASCII.GetBytes($OldStr)
    $newB = [System.Text.Encoding]::ASCII.GetBytes($NewStr)
    if ($oldB.Length -ne $newB.Length) { throw "Patch length mismatch: $($oldB.Length) != $($newB.Length)" }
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

# 1. Compile zygisk_mux.c once for both editions
$ZygiskOutDir = Join-Path $SingleDir "zygisk"
New-Item -ItemType Directory -Path $ZygiskOutDir -Force | Out-Null
Write-Host "[1/4] Compiling zygisk_mux.c (arm64-v8a & armeabi-v7a)..."
$arm64So = Join-Path $ZygiskOutDir "arm64-v8a.so"
$arm32So = Join-Path $ZygiskOutDir "armeabi-v7a.so"
$AndroidLibs = Join-Path $Root "tools\android-libs"

& $ZigExe cc -target aarch64-linux-android -shared -fPIC -O2 -Wall -Wextra -nostdlib "-Wl,--gc-sections" "-Wl,-soname,arm64-v8a.so" -s "$MuxSrc" "$AndroidLibs\arm64-v8a\libc.so" "$AndroidLibs\arm64-v8a\libdl.so" -o "$arm64So"
if ($LASTEXITCODE -ne 0) { throw "arm64-v8a compile failed (rc=$LASTEXITCODE)" }

& $ZigExe cc -target arm-linux-android -mcpu=cortex_a7 -mfloat-abi=softfp -shared -fPIC -O2 -Wall -Wextra -nostdlib "-Wl,--gc-sections" "-Wl,-soname,armeabi-v7a.so" -s "$MuxSrc" "$AndroidLibs\armeabi-v7a\libc.so" "$AndroidLibs\armeabi-v7a\libdl.so" -o "$arm32So"
if ($LASTEXITCODE -ne 0) { throw "armeabi-v7a compile failed (rc=$LASTEXITCODE)" }

Write-Host ("  arm64-v8a.so: {0} bytes | armeabi-v7a.so: {1} bytes" -f (Get-Item $arm64So).Length, (Get-Item $arm32So).Length)

function Build-Edition {
    param(
        [string]$Lang,        # "vi" or "en"
        [string]$OutZipName,
        [string]$ModName,
        [string]$ModDesc,
        [string]$ChannelPath  # "aio/vn" or "aio/en"
    )
    $OutZip = Join-Path $DistDir $OutZipName
    $UpdateUrl = "https://$Domain/$ChannelPath/update.json"
    $Stage = Join-Path $env:TEMP ("vn_aio_v170_${Lang}_" + [guid]::NewGuid().ToString("N").Substring(0,8))
    New-Item -ItemType Directory -Path $Stage -Force | Out-Null

    try {
        Copy-Item -Path "$SingleDir\*" -Destination $Stage -Recurse -Force
        Copy-Item -Path "$AioDir\META-INF" -Destination "$Stage\META-INF" -Recurse -Force
        Copy-Item -Path (Join-Path $AioDir "hma_default_config.json") -Destination (Join-Path $Stage "hma_default_config.json") -Force
        Copy-Item -Path (Join-Path $AioDir "sync_targets.sh") -Destination (Join-Path $Stage "sync_targets.sh") -Force
        # Use global_targets.txt (VN + India + Pakistan + SEA + Global) as vn_targets.txt for seamless sync_targets.sh compat
        Copy-Item -Path $GlobalTargetsPath -Destination (Join-Path $Stage "vn_targets.txt") -Force
        Copy-Item -Path "$AioDir\webroot\style.css" -Destination "$Stage\webroot\style.css" -Force

        # Generate module.prop with updateJson
        $modProp = @"
id=vn_banking_hide_aio
name=$ModName
version=$Version
versionCode=$VersionCode
author=IamHNK (@iamhnk_aio)
description=$ModDesc
updateJson=$UpdateUrl
entrypoint=org.frknkrc44.hma_oss.zygote.ZygoteEntry
attachNativeLibs=false
"@
        Write-LfText "$Stage\module.prop" $modProp

        # Update version strings & default WebUI language
        foreach ($vf in @("customize.sh", "service.sh", "action.sh", "webroot\index.html", "webroot\app.js")) {
            $fp = Join-Path $Stage $vf
            $t = [System.IO.File]::ReadAllText($fp)
            $t = $t.Replace("v1.6.0", $Version).Replace("v1.7.0", $Version).Replace("v1.7.4", $Version).Replace("Single v1.6", "Single $Version").Replace("Single v1.7", "Single $Version")
            if ($vf -eq "webroot\index.html" -and $Lang -eq "en") {
                $t = $t.Replace('data-default-lang="vi"', 'data-default-lang="en"').Replace('<html lang="vi">', '<html lang="en">')
            }
            Write-LfText $fp $t
        }

        # Extract HMA-OSS
        $hmaZip = [System.IO.Compression.ZipFile]::OpenRead((Join-Path $DlDir "HMA-OSS-ZYGISK-oss-179-release.zip"))
        try {
            Extract-ZipEntry $hmaZip "classes.dex" "$Stage\classes.dex"
            Extract-ZipEntry $hmaZip "packages/android" "$Stage\packages\android"
            Extract-ZipEntry $hmaZip "zygisk/arm64-v8a.so" "$Stage\lib_mux\arm64-v8a\lib_hma.so"
            Extract-ZipEntry $hmaZip "zygisk/armeabi-v7a.so" "$Stage\lib_mux\armeabi-v7a\lib_hma.so"
        } finally { $hmaZip.Dispose() }

        # Extract & binary-patch PlayIntegrityFork
        $pifOld = "/data/adb/modules/playintegrityfix"
        $pifNew = "/data/adb/vn_aio_runtime/pif_store"
        $pifZip = [System.IO.Compression.ZipFile]::OpenRead((Join-Path $DlDir "PlayIntegrityFork-v19.zip"))
        try {
            foreach ($abi in @("arm64-v8a", "armeabi-v7a")) {
                $dst = "$Stage\lib_mux\$abi\lib_pif.so"
                Extract-ZipEntry $pifZip "zygisk/$abi.so" $dst
                $bytes = [System.IO.File]::ReadAllBytes($dst)
                $hits = Patch-BytesAscii -Data $bytes -OldStr $pifOld -NewStr $pifNew
                if ($hits -lt 1) { throw "Failed to binary-patch $pifOld in PIF $abi.so" }
                [System.IO.File]::WriteAllBytes($dst, $bytes)
            }
            foreach ($pf in @("action.sh", "app_replace_list.txt", "autopif4.sh", "classes.dex", "common_func.sh", "common_setup.sh", "example.pif.prop", "killpi.sh", "migrate.sh", "post-fs-data.sh", "service.sh")) {
                Extract-ZipEntry $pifZip $pf "$Stage\sub\pif\$pf"
            }
            $autopif = ([System.IO.File]::ReadAllText("$Stage\sub\pif\autopif4.sh")).Replace($pifOld, $pifNew)
            $wgetAnchor = @'
if ! which wget >/dev/null || grep -q "wget-curl" $(which wget); then
  if ! find_busybox; then
    die_bb "wget not found";
  elif $BUSYBOX ping -c1 -s2 android.com 2>&1 | grep -q "bad address"; then
    die_bb "wget broken";
  else
    wget() { $BUSYBOX wget "$@"; }
  fi;
fi;
'@
            $wgetReplace = @'
_curl_wget() {
  _cw_out="" _cw_hdr="" _cw_spider=0 _cw_to=15 _cw_ref="" _cw_url=""
  while [ $# -gt 0 ]; do
    case "$1" in
      -q|-S|--no-check-certificate) shift ;;
      --spider) _cw_spider=1; shift ;;
      -T) _cw_to="$2"; shift 2 ;;
      -O) _cw_out="$2"; shift 2 ;;
      -o) _cw_hdr="$2"; shift 2 ;;
      --header) _cw_ref="$2"; shift 2 ;;
      *) _cw_url="$1"; shift ;;
    esac
  done
  if [ "$_cw_spider" = "1" ]; then
    if [ -n "$_cw_hdr" ]; then
      curl -sSkL -I --connect-timeout "$_cw_to" --max-time 30 -D "$_cw_hdr" -o /dev/null "$_cw_url"
    else
      curl -sSkL -I --connect-timeout "$_cw_to" --max-time 30 -o /dev/null "$_cw_url"
    fi
  elif [ -n "$_cw_ref" ]; then
    curl -sSkL --connect-timeout "$_cw_to" --max-time 30 -H "$_cw_ref" -o "$_cw_out" "$_cw_url"
  else
    curl -sSkL --connect-timeout "$_cw_to" --max-time 30 -o "$_cw_out" "$_cw_url"
  fi
}
if command -v curl >/dev/null 2>&1; then
  wget() { _curl_wget "$@"; }
elif ! which wget >/dev/null || grep -q "wget-curl" $(which wget); then
  if ! find_busybox; then
    die_bb "wget not found";
  elif $BUSYBOX ping -c1 -s2 android.com 2>&1 | grep -q "bad address"; then
    die_bb "wget broken";
  else
    wget() { $BUSYBOX wget "$@"; }
  fi;
fi;
'@
            $autopifNorm = $autopif.Replace("`r`n", "`n")
            $wgetAnchorNorm = $wgetAnchor.Replace("`r`n", "`n")
            if (-not $autopifNorm.Contains($wgetAnchorNorm)) { throw "Could not find wget anchor in autopif4.sh" }
            $autopif = $autopifNorm.Replace($wgetAnchorNorm, $wgetReplace.Replace("`r`n", "`n"))
            $pifAnchor = 'item "Selecting Pixel Beta device ...";'
            $pifInject = @'
item "Selecting Pixel Beta device ...";
_PIF_CUSTOM_FALLBACK=""
if [ -n "$PIF_DEVICE" ] && [ "$PIF_DEVICE" != "auto" ]; then
  _pif_idx=1
  for _pif_prod in $PRODUCT_LIST; do
    if [ "$_pif_prod" = "${PIF_DEVICE}_beta" ] || [ "$_pif_prod" = "$PIF_DEVICE" ]; then
      PRODUCT="$_pif_prod"
      DEVICE="$(echo "$PRODUCT" | sed 's/_beta//')"
      MODEL="$(echo "$MODEL_LIST" | sed -n "${_pif_idx}p")"
      break
    fi
    _pif_idx=$((_pif_idx + 1))
  done
  if [ -z "$PRODUCT" ]; then
    DEVICE="$(echo "$PIF_DEVICE" | sed 's/_beta//')"
    PRODUCT="${DEVICE}_beta"
    case "$DEVICE" in
      oriole)  MODEL="Pixel 6" ;;
      raven)   MODEL="Pixel 6 Pro" ;;
      bluejay) MODEL="Pixel 6a" ;;
      *)       MODEL="Pixel ($DEVICE)" ;;
    esac
    _PIF_CUSTOM_FALLBACK=1
  fi
fi;
'@
            if (-not $autopif.Contains($pifAnchor)) { throw "Could not find anchor in autopif4.sh" }
            $autopif = $autopif.Replace($pifAnchor, $pifInject)
            $fmAnchor = 'if [ "$FORCE_MATCH" ]; then'
            if (-not $autopif.Contains($fmAnchor)) { throw "Could not find FORCE_MATCH anchor in autopif4.sh" }
            $autopif = $autopif.Replace($fmAnchor, 'if [ "$FORCE_MATCH" ] && [ -z "$PIF_DEVICE" -o "$PIF_DEVICE" = "auto" ]; then')
            $retryAnchor = 'if [ -z "$ID" -o -z "$INCREMENTAL" ] && [ "$FORCE_MATCH" ]; then'
            if (-not $autopif.Contains($retryAnchor)) { throw "Could not find retry anchor in autopif4.sh" }
            $autopif = $autopif.Replace($retryAnchor, 'if [ -z "$ID" -o -z "$INCREMENTAL" ] && { [ "$FORCE_MATCH" ] || [ "$_PIF_CUSTOM_FALLBACK" ]; }; then')
            $sdkAnchor = '  bluejay) DEVICE_INITIAL_SDK_INT=32;; # Pixel 6a'
            if ($autopif.Contains($sdkAnchor)) {
                $autopif = $autopif.Replace($sdkAnchor, "  oriole|raven) DEVICE_INITIAL_SDK_INT=31;; # Pixel 6 Series`n  bluejay) DEVICE_INITIAL_SDK_INT=32;; # Pixel 6a")
            }
            $tsAnchor = 'if [ -f /data/adb/modules/tricky_store/libTEESimulator.so -o -f /data/adb/modules/tricky_store/libTrickyStoreOSS.so ]; then'
            if ($autopif.Contains($tsAnchor)) {
                $autopif = $autopif.Replace($tsAnchor, 'if [ -f /data/adb/modules/tricky_store/libTEESimulator.so -o -f /data/adb/modules/tricky_store/libTrickyStoreOSS.so -o -f /data/adb/modules/vn_banking_hide_aio/sub/tricky_store/libTrickyStoreOSS.so ]; then')
            }
            Write-LfText "$Stage\sub\pif\autopif4.sh" $autopif
            # Disable PlayIntegrityFork -m (FORCE_MATCH) flag so action.sh never overrides selected Pixel DEVICE with real device codename
            Write-LfText "$Stage\sub\pif\skipmatchdevice" "1`n"
            $pifPfd = ([System.IO.File]::ReadAllText("$Stage\sub\pif\post-fs-data.sh")).Replace('if [ -d "$MODPATH/zygisk" ]; then', 'if [ -d "/data/adb/modules/vn_banking_hide_aio/zygisk" ]; then')
            Write-LfText "$Stage\sub\pif\post-fs-data.sh" $pifPfd

            # Pre-seed default Pixel 6a (bluejay) custom.pif.prop (verified Canary build ZP11.261120.006 / 17159518)
            $defaultBluejayPif = @'
# Build Fields (Default Pixel 6a bluejay - locked by default, changeable in WebUI)
MANUFACTURER=Google
MODEL=Pixel 6a
FINGERPRINT=google/bluejay_beta/bluejay:CANARY/ZP11.261120.006/17159518:user/release-keys
BRAND=google
PRODUCT=bluejay_beta
DEVICE=bluejay
RELEASE=CANARY
ID=ZP11.261120.006
INCREMENTAL=17159518
TYPE=user
TAGS=release-keys
SECURITY_PATCH=2026-12-05
DEVICE_INITIAL_SDK_INT=32

# System Properties
ro.build.fingerprint=google/bluejay_beta/bluejay:CANARY/ZP11.261120.006/17159518:user/release-keys
ro.build.id=ZP11.261120.006
ro.product.device=bluejay
ro.product.name=bluejay_beta
ro.build.version.security_patch=2026-12-05
ro.board.first_api_level=32
ro.product.first_api_level=32

# Advanced Settings
spoofBuild=1
spoofProps=1
spoofProvider=0
spoofSignature=0
spoofVendingFinger=1
spoofVendingSdk=0
verboseLogs=0
'@
            Write-LfText "$Stage\sub\pif\custom.pif.prop" $defaultBluejayPif
        } finally { $pifZip.Dispose() }

        # Extract TrickyStoreOSS
        $tsZip = [System.IO.Compression.ZipFile]::OpenRead((Join-Path $DlDir "Tricky-Store-OSS-v3.1.0-172-41383f5-Release.zip"))
        try {
            Extract-ZipEntry $tsZip "daemon" "$Stage\sub\tricky_store\daemon"
            Extract-ZipEntry $tsZip "classes.dex" "$Stage\sub\tricky_store\classes.dex"
            Extract-ZipEntry $tsZip "keybox.xml" "$Stage\sub\tricky_store\keybox.xml"
            Extract-ZipEntry $tsZip "lib/arm64-v8a/libTrickyStoreOSS.so" "$Stage\sub\tricky_store\libTrickyStoreOSS.so"
            Extract-ZipEntry $tsZip "lib/arm64-v8a/libinject.so" "$Stage\sub\tricky_store\inject"
        } finally { $tsZip.Dispose() }

        # Extract RKP Auto Keybox v1.1.0 + Duck-ToolBox
        $rkpZip = [System.IO.Compression.ZipFile]::OpenRead($RkpZipPath)
        try {
            Extract-ZipEntry $rkpZip "action.sh" "$Stage\sub\rkp_auto_keybox\action.sh"
            Extract-ZipEntry $rkpZip "config.conf" "$Stage\sub\rkp_auto_keybox\config.conf"
            $rkpAct = [System.IO.File]::ReadAllText("$Stage\sub\rkp_auto_keybox\action.sh")
            $rkpAct = $rkpAct.Replace('DUCKCTL="/data/adb/modules/duck-toolbox/bin/duckctl.sh"', 'DUCKCTL="$MODDIR/../duck-toolbox/bin/duckctl.sh"')
            Write-LfText "$Stage\sub\rkp_auto_keybox\action.sh" $rkpAct

            $duckEntry = $rkpZip.Entries | Where-Object { $_.FullName -eq "bundled/duck-toolbox-0.2.2-Stable.zip" } | Select-Object -First 1
            $ms = New-Object System.IO.MemoryStream
            $es = $duckEntry.Open(); $es.CopyTo($ms); $es.Dispose()
            $ms.Position = 0
            $duckZip = New-Object System.IO.Compression.ZipArchive($ms, [System.IO.Compression.ZipArchiveMode]::Read)
            try {
                foreach ($df in @("module.prop", "bin/duckctl.sh", "bin/duckd", "util_functions.sh", "identity.sh")) {
                    Extract-ZipEntry $duckZip $df "$Stage\sub\duck-toolbox\$df"
                }
            } finally { $duckZip.Dispose(); $ms.Dispose() }
        } finally { $rkpZip.Dispose() }

        # Bundle Zygisk Next + HMA-OSS Companion APK
        New-Item -ItemType Directory -Path "$Stage\bundled", "$Stage\bundled_apk" -Force | Out-Null
        Copy-Item -Path (Join-Path $DlDir "Zygisk-Next-1.5.3-880-22a1bf5-release.zip") -Destination "$Stage\bundled\Zygisk-Next.zip" -Force
        $hmaApk = Join-Path $DlDir "org.frknkrc44.hma_oss.apk"
        if (-not (Test-Path $hmaApk)) { throw "HMA-OSS companion APK not found at $hmaApk" }
        Copy-Item -Path $hmaApk -Destination "$Stage\bundled_apk\hma_oss.apk" -Force

        # Normalize LF
        Get-ChildItem -Path $Stage -Recurse -File | Where-Object {
            $_.Extension -in @(".sh", ".prop", ".rule", ".txt", ".conf", ".json", ".html", ".css", ".js") -or $_.Name -in @("update-binary", "updater-script")
        } | ForEach-Object {
            Write-LfText $_.FullName ([System.IO.File]::ReadAllText($_.FullName))
        }

        # Package ZIP
        if (Test-Path $OutZip) { Remove-Item -LiteralPath $OutZip -Force }
        $zipOut = [System.IO.Compression.ZipFile]::Open($OutZip, [System.IO.Compression.ZipArchiveMode]::Create)
        try {
            $baseLen = $Stage.Length + 1
            Get-ChildItem -Path $Stage -Recurse -File | ForEach-Object {
                $rel = $_.FullName.Substring($baseLen).Replace('\', '/')
                $level = if ($rel.EndsWith(".zip") -or $rel.EndsWith(".apk")) { [System.IO.Compression.CompressionLevel]::NoCompression } else { [System.IO.Compression.CompressionLevel]::Optimal }
                [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zipOut, $_.FullName, $rel, $level) | Out-Null
            }
        } finally { $zipOut.Dispose() }

        $fi = Get-Item $OutZip
        Write-Host ("  [OK] {0} ({1:N2} MB) | updateJson={2}" -f $fi.Name, ($fi.Length / 1MB), $UpdateUrl)
    } finally {
        Remove-Item -LiteralPath $Stage -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host "[2/4] Building Vietnamese Edition (IntegrityKit AIO - VI default)..."
$vnZipName = "IntegrityKit-AIO-Single-$Version-VN.zip"
Build-Edition -Lang "vi" -OutZipName $vnZipName `
    -ModName "IntegrityKit AIO (Single)" `
    -ModDesc "All-in-One Android Integrity & App Privacy Toolkit: TrickyStoreOSS + PlayIntegrityFork + HMA-OSS App + RKP Auto Keybox + WebUI VI/EN." `
    -ChannelPath "aio/vn"

Write-Host "[3/4] Building Global English Edition (IntegrityKit AIO - EN default)..."
$enZipName = "IntegrityKit-AIO-Single-$Version-EN.zip"
Build-Edition -Lang "en" -OutZipName $enZipName `
    -ModName "IntegrityKit AIO (Single EN)" `
    -ModDesc "All-in-One Android Integrity & App Privacy Toolkit: TrickyStoreOSS + PlayIntegrityFork + HMA-OSS App + RKP Auto Keybox + WebUI EN/VI." `
    -ChannelPath "aio/en"

Write-Host "[4/4] Generating Cloudflare R2 release directory ($R2Dir)..."
if (Test-Path $R2Dir) { Remove-Item -LiteralPath $R2Dir -Recurse -Force }
$r2Vn = Join-Path $R2Dir "aio\vn"
$r2En = Join-Path $R2Dir "aio\en"
New-Item -ItemType Directory -Path $r2Vn, $r2En -Force | Out-Null

Copy-Item (Join-Path $DistDir $vnZipName) (Join-Path $r2Vn $vnZipName) -Force
Copy-Item (Join-Path $DistDir $enZipName) (Join-Path $r2En $enZipName) -Force

$vnUpdateJson = ([ordered]@{
    version = $Version
    versionCode = $VersionCode
    zipUrl = "https://$Domain/aio/vn/$vnZipName"
    changelog = "https://$Domain/aio/vn/changelog.md"
} | ConvertTo-Json)
Write-LfText (Join-Path $r2Vn "update.json") $vnUpdateJson

$enUpdateJson = ([ordered]@{
    version = $Version
    versionCode = $VersionCode
    zipUrl = "https://$Domain/aio/en/$enZipName"
    changelog = "https://$Domain/aio/en/changelog.md"
} | ConvertTo-Json)
Write-LfText (Join-Path $r2En "update.json") $enUpdateJson

$vnChangelog = @"
# IntegrityKit AIO — Single $Version (VI)

## Thay đổi mới
- **Đổi tên thương hiệu chính thức sang `IntegrityKit AIO`**: Tên gọi trung tính, chuẩn kỹ thuật Android cho cả cộng đồng Việt Nam & Quốc tế (giữ nguyên `id=vn_banking_hide_aio` và đường dẫn OTA nên 100% máy bản cũ nâng cấp mượt mà, không tạo thẻ trùng).
- **Thêm Cảnh báo bảo mật & Miễn trừ trách nhiệm**: Hiển thị thông báo an toàn thiết bị root/bootloader mở khóa lúc cài đặt (`customize.sh`) và hộp thoại xác nhận 1 lần đầu tiên trong WebUI.
- **Giữ nguyên toàn bộ nền tảng ổn định**: Zygisk API v2 ABI (`PlayIntegrityFork v19` đạt 3/3 Play Integrity cả trong CH Play), `/system/bin/curl` cho PIF, tự cài App HMA-OSS (`org.frknkrc44.hma_oss`), lưu `config.json` chia mảnh 32 KB chống `E2BIG`, hỗ trợ 873 app và tương thích KernelSU / KSUN / Magisk / APatch.

## Cảnh báo bảo mật
Thiết bị đã mở khóa bootloader/root có rủi ro bảo mật cao hơn thiết bị nguyên bản. IntegrityKit AIO chỉ phục vụ nghiên cứu, kiểm thử môi trường Android & quyền riêng tư danh sách ứng dụng; người dùng tự chịu trách nhiệm khi sử dụng.

## Kênh chính thức & Hỗ trợ
- Telegram Channel: https://t.me/iamhnk_aio
- Nhóm hỗ trợ: https://t.me/iamhnk_aio_chat
"@
Write-LfText (Join-Path $r2Vn "changelog.md") $vnChangelog

$enChangelog = @"
# IntegrityKit AIO — Single $Version (EN)

## What's New
- **Official Rebrand to `IntegrityKit AIO`**: Clean, neutral Android Integrity & App Privacy branding (module `id` and OTA endpoints remain unchanged so existing users upgrade seamlessly with zero duplicate cards).
- **Added Security Warning & Disclaimer**: Clear rooted/unlocked-bootloader security notice during installation (`customize.sh`) and a 1-time acknowledgement dialog on first WebUI launch.
- **Full Stability Foundation**: Zygisk API v2 ABI (`PlayIntegrityFork v19` 3/3 Play Integrity inside Play Store), native Android `curl` for PIF, bundled HMA-OSS Companion App, chunked 32 KB `config.json` writer (fixes `E2BIG`), 873 pre-configured app scopes, and full KernelSU / KSUN / Magisk / APatch support.

## Security Notice & Disclaimer
Devices with an unlocked bootloader or root access carry higher security risks than unmodified stock devices. IntegrityKit AIO is provided solely for Android environment research, Play Integrity testing, and app-list privacy management; users assume full responsibility.

## Official Community
- Telegram Channel: https://t.me/iamhnk_aio
- Support Group: https://t.me/iamhnk_aio_chat
"@
Write-LfText (Join-Path $r2En "changelog.md") $enChangelog

Write-Host "[DONE] Built VN + EN v1.7.0 ZIPs and generated release-r2/ for https://$Domain"
