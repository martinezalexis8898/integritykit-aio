#!/system/bin/sh
# service.sh - Single-Module v1.6.0
# Khoi chay TrickyStoreOSS daemon + PIF service + auto-setup + sync target

MODDIR="${0%/*}"
PIF_RUNTIME="/data/adb/vn_aio_runtime/pif_store"
SETTINGS_FILE="/data/adb/vn_aio_settings.conf"
LOG_FILE="/data/adb/vn_banking_hide_aio.log"

AUTO_SYNC_BOOT=1
[ -f "$SETTINGS_FILE" ] && . "$SETTINGS_FILE"

# 0. Xoa symlink /data/adb/modules/playintegrityfix cu (tranh tao the rong tren Magisk)
[ -L /data/adb/modules/playintegrityfix ] && rm -f /data/adb/modules/playintegrityfix 2>/dev/null || true

# 1. Khoi dong TrickyStoreOSS daemon ngay lap tuc (chi chay neu khong co module tricky_store roi dang bat)
if [ -d /data/adb/modules/tricky_store ] && [ ! -f /data/adb/modules/tricky_store/disable ] && [ ! -f /data/adb/modules/tricky_store/remove ]; then
    echo "$(date '+%F %T') [service] WARNING: Phat hien module tricky_store roi dang bat -> bo qua khoi chay daemon trung!" >> "$LOG_FILE"
elif [ -x "$MODDIR/sub/tricky_store/daemon" ]; then
    (
        cd "$MODDIR/sub/tricky_store" || exit 1
        while true; do
            ./daemon "$MODDIR/sub/tricky_store" || exit 1
            sleep 2
        done
    ) &
    echo "$(date '+%F %T') [service] Started embedded TrickyStoreOSS daemon" >> "$LOG_FILE"
fi

# 2. Chay PlayIntegrityFork service.sh (resetprop muon)
if [ -f "$PIF_RUNTIME/service.sh" ]; then
    sh "$PIF_RUNTIME/service.sh" >> "$LOG_FILE" 2>&1 &
fi

# 3. Cho boot hoan tat de dong bo target & auto-fetch lan dau
while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2
done
sleep 5

# Dam bao HMA-OSS config.json + SELinux
for hdir in /data/misc/hide_my_applist_*; do
    [ -d "$hdir" ] || continue
    if [ ! -s "$hdir/config.json" ] && [ -f "$MODDIR/hma_default_config.json" ]; then
        cp "$MODDIR/hma_default_config.json" "$hdir/config.json"
    fi
    if [ -f "$hdir/config.json" ]; then
        chown system:system "$hdir/config.json" 2>/dev/null || chown root:root "$hdir/config.json"
        chmod 0644 "$hdir/config.json" 2>/dev/null || true
        restorecon -R "$hdir" 2>/dev/null || chcon -R u:object_r:system_data_file:s0 "$hdir" 2>/dev/null || true
    fi
done

# Tu dong lay PIF lan dau neu chua co custom.pif.prop
if [ -f "$PIF_RUNTIME/action.sh" ] && [ ! -f "$PIF_RUNTIME/custom.pif.prop" ]; then
    sh "$PIF_RUNTIME/action.sh" >> "$LOG_FILE" 2>&1 || true
fi

# Tu dong lay Keybox RKP lan dau neu chua co keybox.xml hoac dang la file rong
if [ -f "$MODDIR/sub/rkp_auto_keybox/action.sh" ] && [ ! -s /data/adb/tricky_store/keybox.xml ]; then
    sh "$MODDIR/sub/rkp_auto_keybox/action.sh" >> "$LOG_FILE" 2>&1 || true
fi

# Tu dong cai app HMA-OSS companion neu may chua cai (ho tro kiem tra/bat app truc quan & Force stop and launch)
if [ -f "$MODDIR/bundled_apk/hma_oss.apk" ] && ! pm path org.frknkrc44.hma_oss >/dev/null 2>&1; then
    pm install -r "$MODDIR/bundled_apk/hma_oss.apk" >> "$LOG_FILE" 2>&1 || true
    echo "$(date '+%F %T') [service] Auto-installed bundled HMA-OSS companion APK" >> "$LOG_FILE"
fi

# Dong bo target.txt luc boot
if [ "$AUTO_SYNC_BOOT" = "1" ]; then
    sh "$MODDIR/sync_targets.sh" "$MODDIR/vn_targets.txt" >> "$LOG_FILE" 2>&1 || true
fi

# Cap nhat trang thai len module.prop
KB_ST="NO"
[ -s /data/adb/tricky_store/keybox.xml ] && KB_ST="OK"
SP=$(sed -n 's/^all=//p' /data/adb/tricky_store/security_patch.txt 2>/dev/null | head -n 1 | tr -d '\r\n')
[ -z "$SP" ] && SP="N/A"
DESC="[IntegrityKit AIO v1.6.0 | Keybox: $KB_ST | Patch: $SP] TrickyStoreOSS + PIF + HMA-OSS + RKP Auto Keybox (Single Module)."
sed -i "s|^description=.*|description=$DESC|" "$MODDIR/module.prop" 2>/dev/null || true
