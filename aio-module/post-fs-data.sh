#!/system/bin/sh
# post-fs-data.sh - Chay TRUOC khi zygote va system_server khoi dong (v1.5.0)
# Dam bao HMA-OSS co san config.json sach + dung nhan SELinux ngay tu lan boot dau tien!

MODDIR="${0%/*}"
LOG_FILE="/data/adb/vn_banking_hide_aio.log"

for hdir in /data/misc/hide_my_applist_*; do
    [ -d "$hdir" ] || continue
    if [ ! -s "$hdir/config.json" ] && [ -f "$MODDIR/hma_default_config.json" ]; then
        cp "$MODDIR/hma_default_config.json" "$hdir/config.json"
        echo "$(date '+%F %T') [post-fs-data] SEEDED default safe HMA-OSS config -> $hdir/config.json" >> "$LOG_FILE"
    fi
    if [ -f "$hdir/config.json" ]; then
        # Tat 2 co gay loi Play Store statusCode 1047 tren Android 16 neu lo bi bat
        sed -i 's/"forceMountData":true/"forceMountData":false/g; s/"altAppDataIsolation":true/"altAppDataIsolation":false/g' "$hdir/config.json" 2>/dev/null || true
        chown system:system "$hdir/config.json" 2>/dev/null || chown root:root "$hdir/config.json"
        chmod 0644 "$hdir/config.json" 2>/dev/null || true
        restorecon -R "$hdir" 2>/dev/null || chcon -R u:object_r:system_data_file:s0 "$hdir" 2>/dev/null || true
    fi
done
