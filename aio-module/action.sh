#!/system/bin/sh
# action.sh - Chay full tat ca cac buoc da bat trong /data/adb/vn_aio_settings.conf (v1.5.0)
# Ho tro goi rieng tung buoc tu WebUI: action.sh [full|keybox|pif|sync|selinux]

MODDIR="${0%/*}"
SETTINGS_FILE="/data/adb/vn_aio_settings.conf"
STEP="${1:-full}"

# Gia tri mac dinh
RUN_KEYBOX=1
RUN_PIF=1
RUN_SYNC=1
AUTO_SYNC_BOOT=1

[ -f "$SETTINGS_FILE" ] && . "$SETTINGS_FILE"

run_step_keybox() {
    echo ">>> [1/3] Cap nhat Keybox RKP..."
    if [ -f /data/adb/modules/rkp_auto_keybox/action.sh ]; then
        sh /data/adb/modules/rkp_auto_keybox/action.sh
        echo "[OK] Hoan tat buoc Keybox RKP."
    elif [ -f /data/adb/modules/tricky_store/keybox_fetch.sh ]; then
        sh /data/adb/modules/tricky_store/keybox_fetch.sh
        echo "[OK] Hoan tat buoc Keybox (AlwaysStrong)."
    else
        echo "[!] Khong tim thay module rkp_auto_keybox hoac AlwaysStrong."
    fi
}

run_step_pif() {
    echo ">>> [2/3] Cap nhat PIF (Fingerprint & Patch)..."
    if [ -f /data/adb/modules/playintegrityfix/action.sh ]; then
        sh /data/adb/modules/playintegrityfix/action.sh
        echo "[OK] Hoan tat cap nhat Play Integrity Fork."
    elif [ -f /data/adb/modules/tricky_store/autopif.sh ]; then
        sh /data/adb/modules/tricky_store/autopif.sh
        echo "[OK] Hoan tat cap nhat PIF (AlwaysStrong)."
    else
        echo "[i] Khong tim thay module PIF."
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
    keybox)
        run_step_keybox
        ;;
    pif)
        run_step_pif
        ;;
    sync)
        run_step_sync
        ;;
    selinux)
        run_step_selinux
        ;;
    full|*)
        echo "================================================"
        echo "  VN Banking & VNeID Hide AIO (v1.5.0) - FULL"
        echo "================================================"
        [ "$RUN_KEYBOX" = "1" ] && run_step_keybox || echo "[SKIP] Keybox (da tat trong WebUI)"
        [ "$RUN_PIF" = "1" ] && run_step_pif || echo "[SKIP] PIF (da tat trong WebUI)"
        [ "$RUN_SYNC" = "1" ] && run_step_sync || echo "[SKIP] Sync target (da tat trong WebUI)"
        KB_SZ=$([ -s /data/adb/tricky_store/keybox.xml ] && wc -c < /data/adb/tricky_store/keybox.xml || echo 0)
        SP=$(cat /data/adb/tricky_store/security_patch.txt 2>/dev/null | tr -d '\r\n')
        echo "================================================"
        echo "[+] Tong ket: keybox=${KB_SZ}B | patch=${SP}"
        echo "[i] Neu vua them app moi vao HMA-OSS, hay Reboot 1 lan."
        echo "================================================"
        ;;
esac
