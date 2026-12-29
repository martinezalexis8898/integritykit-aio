#!/system/bin/sh
# service.sh - Chay nen gon nhe sau khi boot xong (v1.5.0, da bo ADB Auto-Hide)

MODDIR="${0%/*}"
KSUD="/data/adb/ksud"
MAGISK_BIN=$(command -v magisk 2>/dev/null)
PENDING_DIR="$MODDIR/pending_zips"
SETTINGS_FILE="/data/adb/vn_aio_settings.conf"
LOG_FILE="/data/adb/vn_banking_hide_aio.log"

AUTO_SYNC_BOOT=1
[ -f "$SETTINGS_FILE" ] && . "$SETTINGS_FILE"

while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2
done
sleep 5

# 1. Cai not cac module con dang xep hang trong pending_zips/ (neu co)
NEED_REBOOT=0
if [ -d "$PENDING_DIR" ]; then
    for z in "$PENDING_DIR"/*.zip; do
        [ -f "$z" ] || continue
        zname=$(basename "$z")
        OK=0
        if [ -x "$KSUD" ] && "$KSUD" module install "$z" >>"$LOG_FILE" 2>&1; then
            OK=1
        elif [ -n "$MAGISK_BIN" ] && "$MAGISK_BIN" --install-module "$z" >>"$LOG_FILE" 2>&1; then
            OK=1
        fi
        if [ "$OK" -eq 1 ]; then
            echo "$(date '+%F %T') INSTALLED deferred module: $zname" >> "$LOG_FILE"
            rm -f "$z"
            NEED_REBOOT=1
        fi
    done
fi

# 2. Dam bao HMA-OSS config.json sach + dung nhan SELinux
for hdir in /data/misc/hide_my_applist_*; do
    [ -d "$hdir" ] || continue
    if [ ! -s "$hdir/config.json" ] && [ -f "$MODDIR/hma_default_config.json" ]; then
        cp "$MODDIR/hma_default_config.json" "$hdir/config.json"
        echo "$(date '+%F %T') SEEDED default safe HMA-OSS config -> $hdir/config.json" >> "$LOG_FILE"
    fi
    if [ -f "$hdir/config.json" ]; then
        chown system:system "$hdir/config.json" 2>/dev/null || chown root:root "$hdir/config.json"
        chmod 0644 "$hdir/config.json" 2>/dev/null || true
        restorecon -R "$hdir" 2>/dev/null || chcon -R u:object_r:system_data_file:s0 "$hdir" 2>/dev/null || true
    fi
done

# 3. Tu dong lay PIF lan dau neu Play Integrity Fork chua co custom.pif.prop
if [ -f /data/adb/modules/playintegrityfix/action.sh ] && [ ! -f /data/adb/modules/playintegrityfix/custom.pif.prop ]; then
    sh /data/adb/modules/playintegrityfix/action.sh >> "$LOG_FILE" 2>&1 || true
fi

# 4. Tu dong lay Keybox RKP lan dau neu chua co keybox.xml
if [ -f /data/adb/modules/rkp_auto_keybox/action.sh ] && [ ! -s /data/adb/tricky_store/keybox.xml ]; then
    sh /data/adb/modules/rkp_auto_keybox/action.sh >> "$LOG_FILE" 2>&1 || true
fi

# 5. Dong bo target.txt luc boot (neu bat)
if [ "$AUTO_SYNC_BOOT" = "1" ]; then
    sh "$MODDIR/sync_targets.sh" "$MODDIR/vn_targets.txt" >> "$LOG_FILE" 2>&1
fi

# 6. Cap nhat mo ta trang thai vao module.prop
KB_ST="NO"
[ -s /data/adb/tricky_store/keybox.xml ] && KB_ST="OK"
SP=$(sed -n 's/^all=//p' /data/adb/tricky_store/security_patch.txt 2>/dev/null | head -n 1 | tr -d '\r\n')
[ -z "$SP" ] && SP="N/A"
if [ "$NEED_REBOOT" -eq 1 ]; then
    DESC="[Can reboot 1 lan de kich hoat module con | Keybox: $KB_ST | Patch: $SP] Mo WebUI de quan ly."
else
    DESC="[Active | Keybox: $KB_ST | Patch: $SP] Mo WebUI kieu Yuri Manager de chay tung buoc hoac nhan Action de chay full."
fi
sed -i "s|^description=.*|description=$DESC|" "$MODDIR/module.prop" 2>/dev/null || true
