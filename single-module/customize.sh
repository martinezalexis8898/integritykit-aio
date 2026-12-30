#!/system/bin/sh
# customize.sh - VN Banking & VNeID Hide AIO Single-Module (v1.6.0)
# Gop toan bo TrickyStoreOSS + PlayIntegrityFork + HMA-OSS + RKP Auto Keybox + WebUI vao 1 the duy nhat.

SKIPUNZIP=0
KSUD="/data/adb/ksud"
APD="/data/adb/apd"
MAGISK_BIN=$(command -v magisk 2>/dev/null)
PIF_RUNTIME="/data/adb/vn_aio_runtime/pif_store"
TS_CONFIG="/data/adb/tricky_store"
SETTINGS_FILE="/data/adb/vn_aio_settings.conf"

ui_print "================================================"
ui_print "  IntegrityKit AIO - SINGLE v1.6.0"
ui_print "  All-in-One Android Integrity & Privacy Toolkit"
ui_print "================================================"
ui_print "[!] CANH BAO BAO MAT / SECURITY NOTICE:"
ui_print "    Thiet bi mo khoa bootloader/root tiem an rui ro"
ui_print "    bao mat. Chi dung cho nghien cuu/tuong thich;"
ui_print "    nguoi dung tu chiu trach nhiem khi su dung."
ui_print "------------------------------------------------"

# 1. Tu dong cai Zygisk Next neu may chua co Zygisk
if [ -d /data/adb/modules/zygisksu ] || [ -d /data/adb/modules/rezygisk ]; then
    ui_print "[SKIP] Da co Zygisk (Zygisk Next / ReZygisk)."
elif [ -f "$MODPATH/bundled/Zygisk-Next.zip" ]; then
    ui_print "[+] Chua thay Zygisk -> tu dong cai Zygisk Next..."
    if [ -x "$KSUD" ]; then
        "$KSUD" module install "$MODPATH/bundled/Zygisk-Next.zip"
    elif [ -x "$APD" ]; then
        "$APD" module install "$MODPATH/bundled/Zygisk-Next.zip"
    elif [ -n "$MAGISK_BIN" ]; then
        "$MAGISK_BIN" --install-module "$MODPATH/bundled/Zygisk-Next.zip"
    else
        ui_print "[!] Khong thay ksud/apd/magisk CLI -> chep Zygisk-Next ra /sdcard/Download/"
        cp "$MODPATH/bundled/Zygisk-Next.zip" /sdcard/Download/Zygisk-Next.zip 2>/dev/null || true
    fi
fi
rm -rf "$MODPATH/bundled"

# 2. Chuyen custom.pif.prop cu (neu nang cap tu ban 1.5.0) sang PIF runtime truoc khi go the cu
mkdir -p "$PIF_RUNTIME"
if [ -f /data/adb/modules/playintegrityfix/custom.pif.prop ] && [ ! -f "$PIF_RUNTIME/custom.pif.prop" ]; then
    ui_print "[+] Giu lai custom.pif.prop tu ban cu..."
    cp -af /data/adb/modules/playintegrityfix/custom.pif.prop "$PIF_RUNTIME/custom.pif.prop"
fi

# Copy PIF runtime files (khong ghi de custom.pif.prop dang co)
if [ -d "$MODPATH/sub/pif" ]; then
    for f in "$MODPATH/sub/pif"/*; do
        [ -e "$f" ] || continue
        bn=$(basename "$f")
        if [ "$bn" = "custom.pif.prop" ] && [ -f "$PIF_RUNTIME/custom.pif.prop" ]; then
            _old_prod=$(sed -n 's/^PRODUCT=//p' "$PIF_RUNTIME/custom.pif.prop" 2>/dev/null | head -n1 | sed 's/_beta$//')
            _old_dev=$(sed -n 's/^DEVICE=//p' "$PIF_RUNTIME/custom.pif.prop" 2>/dev/null | head -n1)
            if [ -n "$_old_prod" ] && [ -n "$_old_dev" ] && [ "$_old_prod" != "$_old_dev" ]; then
                ui_print "[!] Phat hien custom.pif.prop cu bi sai DEVICE ($_old_dev != $_old_prod) -> tu dong sua ve Pixel 6a (bluejay)!"
            else
                continue
            fi
        fi
        cp -af "$f" "$PIF_RUNTIME/$bn"
    done
    chmod 0755 "$PIF_RUNTIME"/*.sh 2>/dev/null || true
fi

# 3. Go bo toan bo the module roi cu + module xung dot de chi con 2 the
# Xoa symlink /data/adb/modules/playintegrityfix cu (neu nang cap tu v1.7.2-1.7.4, tranh the ma tren Magisk)
[ -L /data/adb/modules/playintegrityfix ] && rm -f /data/adb/modules/playintegrityfix 2>/dev/null || true

OLD_AND_CONFLICT="tricky_store playintegrityfix hma_oss_zygisk rkp_auto_keybox duck-toolbox susfs4ksu zygisk_nohello nohello playintegrityfix_inject PlayIntegrityFix tricky_store_oss shamiko integrity_box adb_auto_hide alwaysstrong AlwaysStrong"
for mid in $OLD_AND_CONFLICT; do
    if [ -d "/data/adb/modules/$mid" ] && [ ! -L "/data/adb/modules/$mid" ]; then
        ui_print "[-] Danh dau tat & go module trung/xung dot: $mid"
        touch "/data/adb/modules/$mid/disable" "/data/adb/modules/$mid/remove"
    fi
done
rm -f /data/adb/boot-completed.d/hmaoss.sh /data/adb/post-fs-data.d/hmaoss.sh /data/adb/post-mount.d/hmaoss.sh 2>/dev/null || true

# 4. Chuan bi thu muc cau hinh Tricky Store
mkdir -p "$TS_CONFIG"
if [ ! -f "$TS_CONFIG/keybox.xml" ] && [ -f "$MODPATH/sub/tricky_store/keybox.xml" ]; then
    cp "$MODPATH/sub/tricky_store/keybox.xml" "$TS_CONFIG/keybox.xml"
    chmod 0600 "$TS_CONFIG/keybox.xml"
fi
if [ ! -f "$TS_CONFIG/target.txt" ]; then
    printf 'com.google.android.gms!\ncom.android.vending!\n' > "$TS_CONFIG/target.txt"
    chmod 0644 "$TS_CONFIG/target.txt"
fi

# 5. Chuan bi thu muc HMA-OSS + config.json an toan + sua SELinux
if [ -d /data/misc/hide_my_applist ]; then
    RAND=$(tr -dc 'a-z0-9' < /dev/urandom | dd bs=1 count=16 2>/dev/null)
    [ -z "$RAND" ] && RAND="vnbankingaio160"
    mv /data/misc/hide_my_applist "/data/misc/hide_my_applist_$RAND"
fi
HMA_FOUND=0
for hdir in /data/misc/hide_my_applist_*; do
    [ -d "$hdir" ] && HMA_FOUND=1 && break
done
if [ "$HMA_FOUND" -eq 0 ]; then
    RAND=$(tr -dc 'a-z0-9' < /dev/urandom | dd bs=1 count=16 2>/dev/null)
    [ -z "$RAND" ] && RAND="vnbankingaio160"
    mkdir -p "/data/misc/hide_my_applist_$RAND"
fi
for hdir in /data/misc/hide_my_applist_*; do
    [ -d "$hdir" ] || continue
    if [ ! -s "$hdir/config.json" ] && [ -f "$MODPATH/hma_default_config.json" ]; then
        cp "$MODPATH/hma_default_config.json" "$hdir/config.json"
        ui_print "[+] Da nap HMA-OSS config.json mac dinh an toan."
    fi
    chown -R system:system "$hdir" 2>/dev/null || true
    chmod 0700 "$hdir" 2>/dev/null || true
    [ -f "$hdir/config.json" ] && chmod 0644 "$hdir/config.json" 2>/dev/null || true
    restorecon -R "$hdir" 2>/dev/null || chcon -R u:object_r:system_data_file:s0 "$hdir" 2>/dev/null || true
done

# 6. Khoi tao settings mac dinh neu chua co
if [ ! -f "$SETTINGS_FILE" ]; then
    cat << 'EOF' > "$SETTINGS_FILE"
RUN_KEYBOX=1
RUN_PIF=1
RUN_SYNC=1
CLOSE_DEV_ON_ACTION=1
SPOOF_VENDING_FINGER=1
PIF_DEFAULT_DEVICE=bluejay
AUTO_SYNC_BOOT=1
EOF
    chmod 0644 "$SETTINGS_FILE"
fi
if [ -f "$PIF_RUNTIME/custom.pif.prop" ]; then
    sed -i 's/^spoofVendingFinger=0/spoofVendingFinger=1/' "$PIF_RUNTIME/custom.pif.prop" 2>/dev/null || true
fi

# 7. Cap quyen thuc thi & nhan SELinux system_file cho module
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/sync_targets.sh" 0 0 0755
chmod 0755 "$MODPATH/sub/tricky_store/daemon" "$MODPATH/sub/tricky_store/inject" 2>/dev/null || true
chmod 0755 "$MODPATH/sub/duck-toolbox/bin/duckctl.sh" "$MODPATH/sub/duck-toolbox/bin/duckd" 2>/dev/null || true
chmod 0755 "$MODPATH/sub/rkp_auto_keybox/action.sh" 2>/dev/null || true
chmod 0600 "$MODPATH/sub/rkp_auto_keybox/config.conf" 2>/dev/null || true
chcon -R u:object_r:system_file:s0 "$MODPATH" 2>/dev/null || true
chcon -R u:object_r:system_lib_file:s0 "$MODPATH/lib_mux" "$MODPATH/zygisk" 2>/dev/null || true
chmod 0644 "$MODPATH/lib_mux"/*/*.so "$MODPATH/zygisk"/*.so 2>/dev/null || true

ui_print "================================================"
ui_print "  CAI DAT HOAN TAT! KHOI DONG LAI MAY 1 LAN."
ui_print "================================================"
