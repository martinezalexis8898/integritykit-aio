<#
.SYNOPSIS
    Auto-publish release announcements & auto-update pinned posts on BOTH
    Telegram Channel (@iamhnk_aio) and Support Group (@iamhnk_aio_chat) via Bot API.
.EXAMPLE
    .\scripts\Publish-Telegram.ps1 -Mode test
    .\scripts\Publish-Telegram.ps1 -Mode pin-init      # Post & pin welcome message on channel + group
    .\scripts\Publish-Telegram.ps1 -Mode release       # Post v1.7.x release with Inline URL buttons
    .\scripts\Publish-Telegram.ps1 -Mode update-pin    # Edit pinned messages on channel + group to latest version
#>
[CmdletBinding()]
param(
    [ValidateSet("test", "pin-init", "release", "update-pin")]
    [string]$Mode = "release",
    [ValidateSet("both", "channel", "group")]
    [string]$Target = "both",
    [string]$PhotoPath = "",
    [string]$ConfigPath = ""
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($ConfigPath)) {
    $ConfigPath = Join-Path $Root ".telegram_publish.local.json"
}
$R2Vn = Join-Path $Root "release-r2\aio\vn"
$R2En = Join-Path $Root "release-r2\aio\en"

if (-not (Test-Path $ConfigPath)) {
    throw "Missing config file: $ConfigPath"
}

$cfg = Get-Content $ConfigPath -Raw | ConvertFrom-Json
$botToken = $cfg.BotToken
$channelId = if ($cfg.ChannelId) { $cfg.ChannelId } else { "@iamhnk_aio" }
$groupId = if ($cfg.GroupId) { $cfg.GroupId } else { "@iamhnk_aio_chat" }
$chatGroupUrl = if ($cfg.SupportGroupUrl) { $cfg.SupportGroupUrl } else { "https://t.me/iamhnk_aio_chat" }

if ([string]::IsNullOrWhiteSpace($botToken) -or $botToken -like "*PASTE_YOUR*") {
    throw "BotToken is not set in $ConfigPath"
}

$vnMeta = Get-Content (Join-Path $R2Vn "update.json") -Raw | ConvertFrom-Json
$enMeta = Get-Content (Join-Path $R2En "update.json") -Raw | ConvertFrom-Json

$ver = $vnMeta.version
$vnZipFile = Split-Path -Leaf $vnMeta.zipUrl
$enZipFile = Split-Path -Leaf $enMeta.zipUrl
$vnZipPath = Join-Path $R2Vn $vnZipFile
$enZipPath = Join-Path $R2En $enZipFile

$vnSha = if (Test-Path $vnZipPath) { (Get-FileHash $vnZipPath -Algorithm SHA256).Hash } else { "N/A" }
$enSha = if (Test-Path $enZipPath) { (Get-FileHash $enZipPath -Algorithm SHA256).Hash } else { "N/A" }

function Invoke-TgApi {
    param([string]$Method, [hashtable]$Body)
    $uri = "https://api.telegram.org/bot$botToken/$Method"
    $json = $Body | ConvertTo-Json -Depth 10 -Compress
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
    $resp = Invoke-RestMethod -Uri $uri -Method Post -ContentType "application/json; charset=utf-8" -Body $bytes
    if (-not $resp.ok) {
        throw "Telegram API '$Method' failed: $($resp | ConvertTo-Json -Compress)"
    }
    return $resp.result
}

function Save-Cfg {
    [System.IO.File]::WriteAllText($ConfigPath, ($cfg | ConvertTo-Json -Depth 5), [System.Text.UTF8Encoding]::new($false))
}

$inlineKeyboard = @{
    inline_keyboard = @(
        @(
            @{ text = "🇻🇳 Download VN ($ver)"; url = $vnMeta.zipUrl },
            @{ text = "🌍 Download EN ($ver)"; url = $enMeta.zipUrl }
        ),
        @(
            @{ text = "🐙 GitHub Official"; url = "https://github.com/martinezalexis8898/integritykit-aio" },
            @{ text = "💬 Nhóm Hỗ Trợ / Support"; url = $chatGroupUrl }
        )
    )
}

function Build-ReleaseText {
    return @"
🔥 <b>IntegrityKit AIO — Single $ver (All-in-One 1-Card + OTA)</b>

🇻🇳 <b>Tiếng Việt:</b>
• Bộ công cụ All-in-One <b>TrickyStoreOSS + PlayIntegrityFork v19 + HMA-OSS (Zygisk + App) + RKP Auto Keybox</b> gộp vào 1 thẻ duy nhất (chỉ 2 thẻ cùng <code>Zygisk Next</code>).
• Đạt <b>3/3 Play Integrity</b> cả trong CH Play (<code>Pixel 6a bluejay</code> + <code>spoofVendingFinger=1</code> + chọn 26 dòng Pixel + dùng <code>/system/bin/curl</code> gốc Android).
• Tự xin Keybox RKP từ Google trên máy đủ điều kiện + Nạp thủ công <code>.xml</code> (Quét nhanh / Duyệt <code>/sdcard</code>).
• Hỗ trợ <b>873 app</b>, tự cài app HMA-OSS, WebUI song ngữ VI/EN, tự đóng Developer Options &amp; hỗ trợ <b>OTA / MMRL</b>.

🌍 <b>English (Global):</b>
• 1-card Android Integrity &amp; App Privacy Toolkit (<code>Zygisk Next</code> + <code>IntegrityKit AIO</code>) for KernelSU / KSUN / Magisk / APatch: 3/3 Play Integrity inside Play Store, auto RKP Keybox + manual <code>.xml</code> import, bundled HMA-OSS App, bilingual EN/VI WebUI, OTA &amp; MMRL repo (<code>https://dl.iamhnk.com/mmrl/</code>).

⚠️ <b>Disclaimer / Cảnh báo:</b> Thiết bị mở khóa bootloader/root có rủi ro bảo mật cao hơn máy nguyên bản. Công cụ chỉ phục vụ nghiên cứu &amp; tương thích môi trường Android; người dùng tự chịu trách nhiệm khi sử dụng.

🔐 <b>SHA-256:</b>
• VN: <code>$vnSha</code>
• EN: <code>$enSha</code>

#release #$($ver -replace '\.','') #integritykit #kernelsu #magisk #apatch
"@
}

function Build-PinnedText {
    return @"
📌 <b>INTEGRITYKIT AIO — OFFICIAL (@iamhnk_aio)</b>
<i>All-in-One Android Integrity, Key Attestation &amp; App Privacy Single Module</i>

📦 <b>Phiên bản mới nhất / Latest:</b> <code>$ver</code>
🔗 <b>GitHub:</b> <a href="https://github.com/martinezalexis8898/integritykit-aio">martinezalexis8898/integritykit-aio</a>
📦 <b>Kho MMRL:</b> <code>https://dl.iamhnk.com/mmrl/</code>

━━━━━━━━━━━━━━━━━━━━
🇻🇳 <b>GIỚI THIỆU &amp; HƯỚNG DẪN (TIẾNG VIỆT)</b>

🎯 <b>Tác dụng chính:</b> Hỗ trợ khắc phục lỗi không truy cập / không sử dụng được các ứng dụng <b>NH, Ví điện tử, VNID</b> và các ứng dụng kiểm tra bảo mật cao trên thiết bị Android đã mở khóa Bootloader / Root.

✨ <b>Tính năng nổi bật (Chỉ 1 thẻ duy nhất + Zygisk Next):</b>
• Gộp trọn bộ <b>TrickyStoreOSS v3.1 + PlayIntegrityFork v19 + HMA-OSS (Zygisk + App) + RKP Auto Keybox v1.1</b> — không xung đột, không cảnh báo <code>fd-leaking</code>.
• Đạt <b>3/3 Play Integrity (BASIC / DEVICE / STRONG)</b> cả trong CH Play (mặc định <code>Pixel 6a bluejay</code> + chọn 26 dòng Pixel trong WebUI + dùng <code>curl</code> gốc Android).
• Tự động xin <b>RKP Keybox</b> từ Google cho máy đủ điều kiện (Android 13+ / KeyMint 2.0+) + có sẵn mục <b>Nạp Keybox .xml thủ công</b> (Quét nhanh / Duyệt <code>/sdcard</code>).
• Tích hợp sẵn <b>App HMA-OSS</b> (tự cài sau khi boot), cấu hình sẵn <b>873 app</b>, WebUI song ngữ VI/EN, tự đóng Developer Options &amp; hỗ trợ <b>cập nhật OTA trực tiếp</b>.

📲 <b>Hướng dẫn cài đặt nhanh (KernelSU / KSUN / Magisk / APatch):</b>
1. Tải bản <b>VN</b> bên dưới và flash trong trình quản lý root → <b>Khởi động lại máy 1 lần</b>. <i>(Chưa có Zygisk module tự cài Zygisk Next; module trùng tự được dọn).</i>
2. Bấm nút <b>Action (▶)</b> trên thẻ <b>IntegrityKit AIO</b> (hoặc mở <b>WebUI</b> → bấm <b>Chạy toàn bộ</b>).
3. <b>Lưu ý riêng cho APatch:</b> Vào <i>APatch → Superuser</i>, <b>BẬT</b> <code>Exclude modifications</code> cho các app cần bảo vệ và <b>TẮT</b> cho <i>Google Play Services / Play Store</i>.
4. <b>Lưu ý riêng cho Magisk:</b> Tắt Zygisk mặc định của Magisk để dùng <code>Zygisk Next</code> đi kèm; cài thêm <i>KsuWebUI</i> để mở WebUI.
5. Nếu CH Play còn lưu kết quả cũ → vào <b>WebUI → Tùy chọn → Clear Data Play Store</b> rồi kiểm tra lại.

━━━━━━━━━━━━━━━━━━━━
🌍 <b>OVERVIEW &amp; QUICK GUIDE (ENGLISH)</b>

🎯 <b>Main Purpose:</b> Resolves compatibility issues blocking <b>Finance, E-Wallet, Gov ID (VNID), Google Wallet</b>, and strict Play Integrity / Key Attestation apps on unlocked / rooted Android devices.

✨ <b>Highlights (1 Module Card + Zygisk Next):</b>
• Combines <b>TrickyStoreOSS + PlayIntegrityFork v19 + HMA-OSS (Zygisk + App) + RKP Auto Keybox</b> via a clean Zygisk API v2 multiplexer.
• Passes <b>3/3 Play Integrity (BASIC / DEVICE / STRONG)</b> including inside Play Store, with 26 Pixel models selector, native Android <code>curl</code>, 873 pre-configured app profiles, bilingual EN/VI WebUI, and OTA/MMRL updates.

📲 <b>Quick Setup:</b>
1. Flash the <b>EN</b> ZIP in KernelSU / KSUN / Magisk / APatch → <b>Reboot once</b>.
2. Tap <b>Action (▶)</b> on the module card (or open <b>WebUI → Run All</b>).
3. <b>APatch:</b> Enable <code>Exclude modifications</code> for target apps; keep it OFF for GMS &amp; Play Store.
4. Clear Play Store data once in WebUI Settings if an old cached verdict appears.

━━━━━━━━━━━━━━━━━━━━
⚠️ <b>Cảnh báo bảo mật / Security Disclaimer:</b>
Thiết bị mở khóa bootloader/root tiềm ẩn rủi ro bảo mật cao hơn máy nguyên bản. IntegrityKit AIO chỉ phục vụ nghiên cứu, kiểm thử môi trường Android &amp; quyền riêng tư; người dùng tự chịu trách nhiệm khi sử dụng.
"@
}

function Post-And-Pin {
    param([string]$ChatId, [string]$PropName)
    $res = Invoke-TgApi -Method "sendMessage" -Body @{
        chat_id = $ChatId
        text = (Build-PinnedText)
        parse_mode = "HTML"
        disable_web_page_preview = $true
        reply_markup = $inlineKeyboard
    }
    $msgId = $res.message_id
    try {
        Invoke-TgApi -Method "pinChatMessage" -Body @{
            chat_id = $ChatId
            message_id = $msgId
            disable_notification = $true
        } | Out-Null
    } catch {
        Write-Warning "Could not pin message $msgId in ${ChatId}: $($_.Exception.Message)"
    }
    $cfg | Add-Member -NotePropertyName $PropName -NotePropertyValue $msgId -Force
    Save-Cfg
    Write-Host "[OK] Posted & pinned in $ChatId (message_id=$msgId, saved as $PropName)."
}

function Edit-Pinned {
    param([string]$ChatId, [string]$PropName)
    $msgId = $cfg.$PropName
    if (-not $msgId) {
        Write-Warning "$PropName not set for $ChatId -> running pin-init automatically..."
        Post-And-Pin -ChatId $ChatId -PropName $PropName
        return
    }
    Invoke-TgApi -Method "editMessageText" -Body @{
        chat_id = $ChatId
        message_id = [int]$msgId
        text = (Build-PinnedText)
        parse_mode = "HTML"
        disable_web_page_preview = $true
        reply_markup = $inlineKeyboard
    } | Out-Null
    Write-Host "[OK] Updated pinned message in $ChatId (message_id=$msgId) to $ver."
}

function Post-Release {
    param([string]$ChatId)
    $text = Build-ReleaseText
    if (-not [string]::IsNullOrWhiteSpace($PhotoPath) -and (Test-Path $PhotoPath)) {
        $markupJson = ($inlineKeyboard | ConvertTo-Json -Depth 10 -Compress)
        $out = curl.exe -sS -X POST "https://api.telegram.org/bot$botToken/sendPhoto" `
            -F "chat_id=$ChatId" `
            -F "photo=@$PhotoPath" `
            -F "caption=$text" `
            -F "parse_mode=HTML" `
            -F "reply_markup=$markupJson"
        $parsed = $out | ConvertFrom-Json
        if (-not $parsed.ok) { throw "sendPhoto failed: $out" }
        Write-Host "[OK] Published photo release $ver to $ChatId (message_id=$($parsed.result.message_id))."
    } else {
        $res = Invoke-TgApi -Method "sendMessage" -Body @{
            chat_id = $ChatId
            text = $text
            parse_mode = "HTML"
            disable_web_page_preview = $true
            reply_markup = $inlineKeyboard
        }
        Write-Host "[OK] Published release $ver to $ChatId (message_id=$($res.message_id))."
    }
}

$doChannel = ($Target -eq "both" -or $Target -eq "channel")
$doGroup = ($Target -eq "both" -or $Target -eq "group")

switch ($Mode) {
    "test" {
        $me = Invoke-TgApi -Method "getMe" -Body @{}
        Write-Host "[OK] Bot: @$($me.username) (id=$($me.id))"
        foreach ($pair in @(@("Channel", $channelId), @("Group", $groupId))) {
            try {
                $c = Invoke-TgApi -Method "getChat" -Body @{ chat_id = $pair[1] }
                $mem = Invoke-TgApi -Method "getChatMember" -Body @{ chat_id = $pair[1]; user_id = $me.id }
                Write-Host ("[OK] {0} {1}: '{2}' | status={3} | pin={4}" -f $pair[0], $pair[1], $c.title, $mem.status, $mem.can_pin_messages)
            } catch {
                Write-Host ("[!] {0} {1}: Bot chua duoc them lam Admin hoac khong co quyen ({2})" -f $pair[0], $pair[1], $_.Exception.Message)
            }
        }
    }
    "pin-init" {
        if ($doChannel) {
            try { Post-And-Pin -ChatId $channelId -PropName "PinnedMessageId" }
            catch { Write-Host "[!] Channel $channelId failed: $($_.Exception.Message)" }
        }
        if ($doGroup) {
            try { Post-And-Pin -ChatId $groupId -PropName "GroupPinnedMessageId" }
            catch { Write-Host "[!] Group $groupId failed: $($_.Exception.Message)" }
        }
    }
    "update-pin" {
        if ($doChannel) {
            try { Edit-Pinned -ChatId $channelId -PropName "PinnedMessageId" }
            catch { Write-Host "[!] Channel $channelId failed: $($_.Exception.Message)" }
        }
        if ($doGroup) {
            try { Edit-Pinned -ChatId $groupId -PropName "GroupPinnedMessageId" }
            catch { Write-Host "[!] Group $groupId failed: $($_.Exception.Message)" }
        }
    }
    "release" {
        if ($doChannel) {
            try { Post-Release -ChatId $channelId }
            catch { Write-Host "[!] Channel $channelId failed: $($_.Exception.Message)" }
        }
        if ($doGroup) {
            try { Post-Release -ChatId $groupId }
            catch { Write-Host "[!] Group $groupId failed: $($_.Exception.Message)" }
        }
    }
}
