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
            @{ text = "📢 Channel @iamhnk_aio"; url = "https://t.me/iamhnk_aio" },
            @{ text = "💬 Group @iamhnk_aio_chat"; url = $chatGroupUrl }
        )
    )
}

function Build-ReleaseText {
    return @"
🔥 <b>Banking Hide AIO — Single $ver (All-in-One 1-Card + OTA)</b>

🇻🇳 <b>Tiếng Việt:</b>
• Gộp trọn bộ <b>Tricky Store OSS + Play Integrity Fork + HMA-OSS + RKP Auto Keybox</b> vào 1 thẻ duy nhất (chỉ 2 thẻ cùng <code>Zygisk Next</code>).
• Tự xin Keybox RKP trực tiếp từ Google trên máy đủ điều kiện + Nạp thủ công <code>.xml</code> (Quét nhanh / Duyệt <code>/sdcard</code>).
• Khóa mặc định <b>Pixel 6a (bluejay)</b> + chọn 25 dòng <b>Pixel 6 → 11 Pro Fold</b>, bật sẵn <code>spoofVendingFinger=1</code> (3/3 Play Integrity trên API Checker &amp; CH Play).
• Cấu hình sẵn <b>872 app ngân hàng VN &amp; Quốc tế</b> + <b>472 app ẩn root</b>, WebUI song ngữ VI/EN có popup thông báo, tự đóng Developer Options/ADB &amp; hỗ trợ OTA.

🌍 <b>English (Global):</b>
• 1-card Single Module (only 2 cards total with <code>Zygisk Next</code>), 3/3 Play Integrity, auto RKP Keybox from Google + manual <code>.xml</code> importer, 872 pre-configured global/IN/PK/VN banking apps, bilingual EN/VI WebUI &amp; in-app OTA updates.

🔐 <b>SHA-256:</b>
• VN: <code>$vnSha</code>
• EN: <code>$enSha</code>

#release #$($ver -replace '\.','') #kernelsu #magisk #banking
"@
}

function Build-PinnedText {
    return @"
📌 <b>BANKING HIDE AIO — OFFICIAL (@iamhnk_aio)</b>

All-in-One Single Module (1 card + <code>Zygisk Next</code>) for <b>Magisk / KernelSU / KernelSU-Next</b>.
Hỗ trợ <b>VNeID + 872 app ngân hàng VN &amp; Quốc tế</b>, vượt <b>3/3 Play Integrity</b>, tự xin RKP Keybox từ Google + nạp thủ công <code>.xml</code>, WebUI song ngữ VI/EN &amp; cập nhật OTA.

📦 <b>Latest Version / Bản mới nhất:</b> <code>$ver</code>

📲 <b>Quick Setup / Hướng dẫn nhanh:</b>
1. Flash ZIP in KernelSU / Magisk → Reboot once.
2. Enable <code>Unmount modules by default</code> in KernelSU Settings.
3. Tap <b>Action (▶)</b> on the module card for 1-tap full setup.
4. Clear Data once for any banking app / Play Store with cached verdict.

⚠️ <b>Khi báo lỗi vui lòng gửi kèm:</b> Dòng máy + Android + trình root + ảnh WebUI + ảnh mã lỗi.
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
