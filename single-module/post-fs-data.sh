#!/system/bin/sh
# post-fs-data.sh - Single-Module v1.6.0 (chay TRUOC zygote & system_server)

MODDIR="${0%/*}"
PIF_RUNTIME="/data/adb/vn_aio_runtime/pif_store"
LOG_FILE="/data/adb/vn_banking_hide_aio.log"

# 0. Dam bao nhan SELinux system_lib_file cho lib_mux & zygisk de zygote/system_server dlopen duoc
chcon -R u:object_r:system_lib_file:s0 "$MODDIR/lib_mux" "$MODDIR/zygisk" 2>/dev/null || true

# 1. Dam bao HMA-OSS config.json sach + dung nhan SELinux
for hdir in /data/misc/hide_my_applist_*; do
    [ -d "$hdir" ] || continue
    if [ ! -s "$hdir/config.json" ] && [ -f "$MODDIR/hma_default_config.json" ]; then
        cp "$MODDIR/hma_default_config.json" "$hdir/config.json"
        echo "$(date '+%F %T') [post-fs-data] SEEDED HMA-OSS config -> $hdir/config.json" >> "$LOG_FILE"
    fi
    if [ -f "$hdir/config.json" ]; then
        sed -i 's/"forceMountData":true/"forceMountData":false/g; s/"altAppDataIsolation":true/"altAppDataIsolation":false/g; s/"useWhitelist":true/"useWhitelist":false/g; s/"applyTemplates":\[\]/"applyTemplates":["VN_HIDE_ROOT"]/g; s/"applyPresets":\[\]/"applyPresets":["accessibility_apps","custom_rom","detector_apps","root_apps","shizuku_dhizuku","sus_apps","xposed"]/g; s/"applySettingsPresets":\[\]/"applySettingsPresets":["accessibility","dev_options","input_method"]/g' "$hdir/config.json" 2>/dev/null || true
        chown system:system "$hdir/config.json" 2>/dev/null || chown root:root "$hdir/config.json"
        chmod 0644 "$hdir/config.json" 2>/dev/null || true
        restorecon -R "$hdir" 2>/dev/null || chcon -R u:object_r:system_data_file:s0 "$hdir" 2>/dev/null || true
    fi
done

# 2. Chay PlayIntegrityFork post-fs-data (resetprop som)
if [ -f "$PIF_RUNTIME/post-fs-data.sh" ]; then
    sh "$PIF_RUNTIME/post-fs-data.sh" >> "$LOG_FILE" 2>&1 || true
fi
