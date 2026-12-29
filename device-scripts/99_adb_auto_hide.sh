#!/system/bin/sh
# 99_adb_auto_hide.sh - Tuy chon cai vao /data/adb/service.d/
# Tu dong tam tat adb_enabled va development_settings_enabled khi app ngan hang / VNeID
# dang o foreground, va bat lai khi thoat ra man hinh khac.
# Dung de xu ly cac app kiem tra native ADB / DevOpts ma khong can inject hook vao app.
#
# Tat nhanh tinh nang: tao file /data/adb/adb_auto_hide.disable

DISABLE_FILE="/data/adb/adb_auto_hide.disable"
TARGET_LIST="/data/adb/adb_auto_hide_targets.txt"
LOG_FILE="/data/adb/adb_auto_hide.log"

# Doi he thong boot xong
while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2
done

# Tranh chay trung nhieu instance
PID_FILE="/data/adb/adb_auto_hide.pid"
if [ -f "$PID_FILE" ]; then
    OLD_PID=$(cat "$PID_FILE" 2>/dev/null)
    if [ -n "$OLD_PID" ] && kill -0 "$OLD_PID" 2>/dev/null; then
        exit 0
    fi
fi
echo $$ > "$PID_FILE"

if [ ! -f "$TARGET_LIST" ]; then
    cat << 'EOF' > "$TARGET_LIST"
com.vnid
com.vnpay.vpbankonline
com.mservice.momotransfer
com.VCB
com.vnpay.bidv
com.mbmobile
vn.com.techcombank.bb.app
com.vietinbank.ipay
EOF
fi

HIDDEN_ACTIVE=0
SAVED_ADB=0
SAVED_DEV=0

get_foreground_pkg() {
    # Tuong thich Android 13 - 16
    dumpsys activity activities 2>/dev/null | grep -E 'topResumedActivity=|mResumedActivity:' | head -n 1 | sed -n 's/.* \([a-zA-Z0-9_.]*\)\/.*/\1/p'
}

is_target_pkg() {
    pkg="$1"
    [ -z "$pkg" ] && return 1
    grep -Fxq "$pkg" "$TARGET_LIST" 2>/dev/null
}

while true; do
    if [ -f "$DISABLE_FILE" ]; then
        if [ "$HIDDEN_ACTIVE" -eq 1 ]; then
            [ "$SAVED_DEV" = "1" ] && settings put global development_settings_enabled 1
            [ "$SAVED_ADB" = "1" ] && settings put global adb_enabled 1
            HIDDEN_ACTIVE=0
        fi
        sleep 5
        continue
    fi

    FG_PKG=$(get_foreground_pkg)
    if is_target_pkg "$FG_PKG"; then
        if [ "$HIDDEN_ACTIVE" -eq 0 ]; then
            SAVED_ADB=$(settings get global adb_enabled 2>/dev/null)
            SAVED_DEV=$(settings get global development_settings_enabled 2>/dev/null)
            [ "$SAVED_ADB" = "1" ] && settings put global adb_enabled 0
            [ "$SAVED_DEV" = "1" ] && settings put global development_settings_enabled 0
            HIDDEN_ACTIVE=1
            echo "$(date '+%F %T') HIDE for $FG_PKG (saved adb=$SAVED_ADB dev=$SAVED_DEV)" >> "$LOG_FILE"
        fi
    else
        if [ "$HIDDEN_ACTIVE" -eq 1 ]; then
            [ "$SAVED_DEV" = "1" ] && settings put global development_settings_enabled 1
            [ "$SAVED_ADB" = "1" ] && settings put global adb_enabled 1
            HIDDEN_ACTIVE=0
            echo "$(date '+%F %T') RESTORE (fg=$FG_PKG)" >> "$LOG_FILE"
        fi
    fi

    sleep 2
done
