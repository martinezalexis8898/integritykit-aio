#!/system/bin/sh
# action.sh - Single-Module v1.6.0
# Ho tro: action.sh [full|keybox|pif|sync|selinux]

MODDIR="${0%/*}"
export PATH="/data/adb/ksu/bin:/data/adb/ap/bin:/data/adb/magisk:$PATH"
PIF_RUNTIME="/data/adb/vn_aio_runtime/pif_store"
SETTINGS_FILE="/data/adb/vn_aio_settings.conf"
STEP="${1:-full}"
ARG2="${2:-}"

RUN_KEYBOX=1
RUN_PIF=1
RUN_SYNC=1
CLOSE_DEV_ON_ACTION=1
AUTO_SYNC_BOOT=1
SPOOF_VENDING_FINGER=1
PIF_DEFAULT_DEVICE="bluejay"

[ -f "$SETTINGS_FILE" ] && . "$SETTINGS_FILE"

run_step_closedev() {
    DEV_CUR=$(settings get global development_settings_enabled 2>/dev/null)
    ADB_CUR=$(settings get global adb_enabled 2>/dev/null)
    if [ "$DEV_CUR" = "1" ] || [ "$ADB_CUR" = "1" ]; then
        echo ">>> Dang dong Che do nha phat trien & USB Debugging..."
        settings put global adb_enabled 0 2>/dev/null || true
        settings put global adb_wifi_enabled 0 2>/dev/null || true
        settings put global development_settings_enabled 0 2>/dev/null || true
        echo "[OK] Da tat Che do nha phat trien & USB Debugging."
    else
        echo "[OK] Che do nha phat trien & USB Debugging da tat san."
    fi
}

run_step_keybox() {
    echo ">>> [1/3] Cap nhat Keybox RKP (Embedded Duck-ToolBox)..."
    if [ -f "$MODDIR/sub/rkp_auto_keybox/action.sh" ]; then
        sh "$MODDIR/sub/rkp_auto_keybox/action.sh"
        echo "[OK] Hoan tat buoc Keybox RKP."
    else
        echo "[!] Khong tim thay sub/rkp_auto_keybox/action.sh."
    fi
}

run_step_pif() {
    TARGET_DEV="${1:-$PIF_DEFAULT_DEVICE}"
    [ -z "$TARGET_DEV" ] && TARGET_DEV="bluejay"
    PIF_RC=0
    if [ "$TARGET_DEV" != "auto" ]; then
        echo ">>> [2/3] Cap nhat PIF theo may: $TARGET_DEV..."
        PIF_DEVICE="$TARGET_DEV" sh "$PIF_RUNTIME/action.sh" || PIF_RC=$?
    else
        echo ">>> [2/3] Cap nhat PIF (Embedded Play Integrity Fork - Auto)..."
        if [ -f "$PIF_RUNTIME/action.sh" ]; then
            sh "$PIF_RUNTIME/action.sh" || PIF_RC=$?
        else
            echo "[!] Khong tim thay $PIF_RUNTIME/action.sh."
            return 1
        fi
    fi
    if [ "$PIF_RC" -ne 0 ]; then
        echo "[ERR] Cap nhat PIF that bai (rc=$PIF_RC). Kiem tra mang/DNS (tat Private DNS/VPN tam thoi) hoac cai BusyBox NDK."
        return 1
    fi
    if [ "$SPOOF_VENDING_FINGER" = "1" ] && [ -f "$PIF_RUNTIME/custom.pif.prop" ]; then
        sed -i 's/^spoofVendingFinger=.*/spoofVendingFinger=1/' "$PIF_RUNTIME/custom.pif.prop" 2>/dev/null || true
        killall com.google.android.gms.unstable com.android.vending 2>/dev/null || true
        echo "[OK] Da bat spoofVendingFinger=1 cho CH Play."
    fi
    echo "[OK] Hoan tat cap nhat Play Integrity Fork."
}

run_step_pifvending() {
    VAL="${1:-1}"
    if [ -f "$PIF_RUNTIME/custom.pif.prop" ]; then
        if grep -q '^spoofVendingFinger=' "$PIF_RUNTIME/custom.pif.prop"; then
            sed -i "s/^spoofVendingFinger=.*/spoofVendingFinger=$VAL/" "$PIF_RUNTIME/custom.pif.prop"
        else
            printf '\nspoofVendingFinger=%s\n' "$VAL" >> "$PIF_RUNTIME/custom.pif.prop"
        fi
        killall com.google.android.gms.unstable com.android.vending 2>/dev/null || true
        echo "[OK] Da dat spoofVendingFinger=$VAL va khoi dong lai GMS/Play Store."
    else
        echo "[!] Chua co $PIF_RUNTIME/custom.pif.prop."
    fi
}

run_step_sync() {
    echo ">>> [3/3] Dong bo target.txt & sua nhan SELinux HMA-OSS..."
    sh "$MODDIR/sync_targets.sh" "$MODDIR/vn_targets.txt"
    killall com.google.android.gms.unstable com.android.vending 2>/dev/null || true
    echo "[OK] Hoan tat dong bo target & HMA SELinux."
}

run_step_selinux() {
    echo ">>> Sua nhanh nhan SELinux HMA-OSS..."
    FIXED=0
    for hdir in /data/misc/hide_my_applist_*; do
        [ -d "$hdir" ] || continue
        chown -R system:system "$hdir" 2>/dev/null || true
        [ -f "$hdir/config.json" ] && chmod 0644 "$hdir/config.json" 2>/dev/null || true
        restorecon -R "$hdir" 2>/dev/null || chcon -R u:object_r:system_data_file:s0 "$hdir" 2>/dev/null || true
        FIXED=$((FIXED + 1))
    done
    echo "[OK] Da sua nhan SELinux cho $FIXED thu muc HMA-OSS."
}

case "$STEP" in
    keybox)     run_step_keybox ;;
    pif)        run_step_pif "$ARG2" ;;
    pifvending) run_step_pifvending "$ARG2" ;;
    sync)       run_step_sync ;;
    selinux)    run_step_selinux ;;
    closedev)   run_step_closedev ;;
    full|*)
        echo "================================================"
        echo "  VN Banking & VNeID Hide AIO (Single v1.6.0)"
        echo "================================================"
        [ "$RUN_KEYBOX" = "1" ] && run_step_keybox || echo "[SKIP] Keybox (da tat trong WebUI)"
        [ "$RUN_PIF" = "1" ] && run_step_pif || echo "[SKIP] PIF (da tat trong WebUI)"
        [ "$RUN_SYNC" = "1" ] && run_step_sync || echo "[SKIP] Sync target (da tat trong WebUI)"
        [ "$CLOSE_DEV_ON_ACTION" = "1" ] && run_step_closedev || echo "[SKIP] Dong Developer Options (da tat trong WebUI)"
        KB_SZ=$([ -s /data/adb/tricky_store/keybox.xml ] && wc -c < /data/adb/tricky_store/keybox.xml || echo 0)
        SP=$(cat /data/adb/tricky_store/security_patch.txt 2>/dev/null | tr -d '\r\n')
        echo "================================================"
        echo "[+] Tong ket: keybox=${KB_SZ}B | patch=${SP}"
        echo "[i] Neu vua them app moi vao HMA-OSS, hay Reboot 1 lan."
        echo "================================================"
        ;;
esac
