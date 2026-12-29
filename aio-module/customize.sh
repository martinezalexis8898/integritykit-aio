#!/system/bin/sh
# customize.sh - VN Banking & VNeID Hide AIO Installer (v1.3.0)
# Ho tro ca KernelSU (ksud) va Magisk (magisk --install-module):
#  - Tu dong loai tru module da cai san (id + versionCode hoac /data/adb/vn_aio_exclude.txt)
#  - Tu dong go bo module tuong tu / xung dot (va go zygisk_nohello gay loi Play Store 1047 tren A16)
#  - Tu dong cai susfs4ksu neu kernel da tich hop SUSFS
#  - Tu dong nap /sdcard/Download/keybox.xml neu tricky_store chua co keybox.xml

SKIPUNZIP=0

ui_print "===================================================="
ui_print "  VN Banking & VNeID Hide AIO Installer (v1.5.0)"
ui_print "===================================================="

KSUD="/data/adb/ksud"
MAGISK_BIN=$(command -v magisk 2>/dev/null)
MODS_ROOT="/data/adb/modules"
EXCLUDE_FILE="/data/adb/vn_aio_exclude.txt"
CONFLICTS_CONF="$MODPATH/conflicts.conf"

ROOT_BACKEND="unknown"
if [ -x "$KSUD" ]; then
    ROOT_BACKEND="ksu"
    ui_print "[+] Root backend: KernelSU ($KSUD)"
elif [ -n "$MAGISK_BIN" ]; then
    ROOT_BACKEND="magisk"
    ui_print "[+] Root backend: Magisk ($MAGISK_BIN)"
else
    ui_print "[!] Khong tim thay ksud hoac magisk."
fi

install_sub_zip() {
    zfile="$1"
    if [ "$ROOT_BACKEND" = "ksu" ]; then
        "$KSUD" module install "$zfile" >/dev/null 2>&1
        return $?
    elif [ "$ROOT_BACKEND" = "magisk" ]; then
        "$MAGISK_BIN" --install-module "$zfile" >/dev/null 2>&1
        return $?
    fi
    return 1
}

SDK=$(getprop ro.build.version.sdk)
PATCH=$(getprop ro.build.version.security_patch)
KVER=$(uname -r)
ui_print "[*] Android SDK: $SDK | Patch: $PATCH"
ui_print "[*] Kernel: $KVER"

get_prop_val() {
    printf '%s\n' "$1" | sed -n "s/^$2=//p" | head -n 1 | tr -d '\r'
}

is_user_excluded() {
    [ -f "$EXCLUDE_FILE" ] || return 1
    sed 's/#.*//; s/[[:space:]]//g' "$EXCLUDE_FILE" | grep -Fxq "$1"
}

remove_conflict_module() {
    cid="$1"
    reason="$2"
    [ -d "$MODS_ROOT/$cid" ] || return 0
    if [ -f "$MODS_ROOT/$cid/remove" ]; then
        return 0
    fi
    ui_print "[x] Go bo module xung dot/tuong tu: $cid ($reason)"
    if [ "$ROOT_BACKEND" = "ksu" ]; then
        "$KSUD" module uninstall "$cid" >/dev/null 2>&1 || true
    fi
    touch "$MODS_ROOT/$cid/remove" "$MODS_ROOT/$cid/disable" 2>/dev/null || true
    REMOVED_COUNT=$((REMOVED_COUNT + 1))
}

# 1. Kiem tra SUSFS trong kernel
SUSFS_SUPPORTED=0
if [ -x /data/adb/ksu/bin/ksu_susfs ]; then
    SUS_OUT=$(/data/adb/ksu/bin/ksu_susfs show version 2>&1)
    case "$SUS_OUT" in
        *"not supported"*|"")
            ui_print "[!] SUSFS: kernel chua kich hoat (se bo qua susfs4ksu; can kernel GKI co SUSFS cho VNeID)."
            ;;
        *)
            SUSFS_SUPPORTED=1
            ui_print "[+] SUSFS: ho tro ($SUS_OUT) -> se tu dong cai susfs4ksu."
            ;;
    esac
elif grep -qi "susfs" /proc/kallsyms 2>/dev/null; then
    SUSFS_SUPPORTED=1
    ui_print "[+] SUSFS: phat hien trong kernel -> se tu dong cai susfs4ksu."
else
    ui_print "[i] SUSFS: chua co trong kernel hien tai (cac app ngan hang/MoMo/GPay van chay tot; rieng VNeID can kernel co SUSFS)."
fi

# 2. Sao luu /data/adb/tricky_store & tu dong nap /sdcard/Download/keybox.xml neu chua co
if [ -d /data/adb/tricky_store ]; then
    TS=$(date '+%Y%m%d_%H%M%S')
    cp -a /data/adb/tricky_store "/data/adb/tricky_store.bak.$TS" 2>/dev/null && \
        ui_print "[+] Da sao luu /data/adb/tricky_store -> tricky_store.bak.$TS"
fi
mkdir -p /data/adb/tricky_store
if [ ! -s /data/adb/tricky_store/keybox.xml ] && [ -s /sdcard/Download/keybox.xml ]; then
    cp /sdcard/Download/keybox.xml /data/adb/tricky_store/keybox.xml
    chmod 0644 /data/adb/tricky_store/keybox.xml
    ui_print "[+] Da tu dong nap /sdcard/Download/keybox.xml -> /data/adb/tricky_store/keybox.xml"
fi

# 3. Quet truoc tat ca payload trong payloads/
BUNDLE_IDS=""
HAS_ALWAYSSTRONG=0
if [ -d "$MODPATH/payloads" ]; then
    for z in "$MODPATH/payloads"/*.zip; do
        [ -f "$z" ] || continue
        p_prop=$(unzip -p "$z" module.prop 2>/dev/null)
        p_id=$(get_prop_val "$p_prop" "id")
        p_name=$(get_prop_val "$p_prop" "name")
        [ -n "$p_id" ] && BUNDLE_IDS="$BUNDLE_IDS $p_id"
        case "$p_name" in
            AlwaysStrong*) HAS_ALWAYSSTRONG=1 ;;
        esac
    done
fi

# 4. Tu dong go bo cac module tuong tu / xung dot + go NoHello (gay loi Play Store 1047 tren Android 16)
REMOVED_COUNT=0
for bad_unmount in zygisk_nohello nohello; do
    if [ -d "$MODS_ROOT/$bad_unmount" ]; then
        remove_conflict_module "$bad_unmount" "tranh loi Play Store statusCode 1047 tren Android 16"
    fi
done

# Neu goi nay dung AlwaysStrong (tich hop san PIF + TrickyStore) -> go sach cac module PIF/IntegrityBox roi
if [ "$HAS_ALWAYSSTRONG" -eq 1 ]; then
    for pif_mod in playintegrityfix playintegritynext pif PIF_inject safetynet-fix UniversalSafetyNetFix usnf; do
        remove_conflict_module "$pif_mod" "AlwaysStrong da tich hop san PIF"
    done
fi

if [ -f "$CONFLICTS_CONF" ]; then
    while IFS= read -r line; do
        line=$(printf '%s' "$line" | sed 's/#.*//' | tr -d '\r')
        [ -z "$line" ] && continue
        grp="${line%%:*}"
        members="${line#*:}"

        chosen=""
        for m in $members; do
            case " $BUNDLE_IDS " in
                *" $m "*)
                    if ! is_user_excluded "$m"; then
                        chosen="$m"
                        break
                    fi
                    ;;
            esac
        done

        if [ -n "$chosen" ]; then
            for m in $members; do
                [ "$m" = "$chosen" ] && continue
                remove_conflict_module "$m" "xung dot nhom $grp voi $chosen"
            done
        else
            if [ "$grp" = "integrity_fix" ]; then
                for legacy in safetynet-fix UniversalSafetyNetFix usnf; do
                    remove_conflict_module "$legacy" "module cu loi thoi"
                done
            fi
        fi
    done < "$CONFLICTS_CONF"
fi

# 5. Cai dat thong minh cac module con theo thu tu uu tien (01_ -> 06_)
PENDING_DIR="$MODPATH/pending_zips"
mkdir -p "$PENDING_DIR"
INSTALLED_COUNT=0
SKIPPED_COUNT=0
DEFERRED_COUNT=0

if [ -d "$MODPATH/payloads" ]; then
    for z in "$MODPATH/payloads"/*.zip; do
        [ -f "$z" ] || continue
        zname=$(basename "$z")
        p_prop=$(unzip -p "$z" module.prop 2>/dev/null)
        p_id=$(get_prop_val "$p_prop" "id")
        p_ver=$(get_prop_val "$p_prop" "version")
        p_vc=$(get_prop_val "$p_prop" "versionCode")
        p_author=$(get_prop_val "$p_prop" "author")

        # Bo qua susfs4ksu neu kernel chua ho tro SUSFS
        if [ "$p_id" = "susfs4ksu" ] && [ "$SUSFS_SUPPORTED" -eq 0 ]; then
            ui_print "[SKIP-NO-SUSFS] $p_id ($p_ver): kernel chua co SUSFS (bo qua de tranh loi)."
            SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
            rm -f "$z"
            continue
        fi

        if [ -n "$p_id" ] && is_user_excluded "$p_id"; then
            ui_print "[SKIP] $p_id ($zname): nam trong $EXCLUDE_FILE"
            SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
            rm -f "$z"
            continue
        fi

        if [ -n "$p_id" ] && [ -f "$MODS_ROOT/$p_id/module.prop" ] && [ ! -f "$MODS_ROOT/$p_id/remove" ]; then
            inst_prop=$(cat "$MODS_ROOT/$p_id/module.prop" 2>/dev/null)
            inst_ver=$(get_prop_val "$inst_prop" "version")
            inst_vc=$(get_prop_val "$inst_prop" "versionCode")
            inst_author=$(get_prop_val "$inst_prop" "author")

            SAME_FAMILY=1
            if [ "$p_id" = "playintegrityfix" ] || [ "$p_id" = "tricky_store" ]; then
                if [ -n "$inst_author" ] && [ -n "$p_author" ] && [ "$inst_author" != "$p_author" ]; then
                    SAME_FAMILY=0
                fi
            fi

            if [ "$SAME_FAMILY" -eq 1 ]; then
                case "$inst_vc" in ''|*[!0-9]*) inst_vc=0 ;; esac
                case "$p_vc" in ''|*[!0-9]*) p_vc=0 ;; esac

                if [ "$inst_vc" -ge "$p_vc" ] && [ "$inst_vc" -gt 0 ]; then
                    if [ -f "$MODS_ROOT/$p_id/disable" ]; then
                        rm -f "$MODS_ROOT/$p_id/disable"
                        ui_print "[SKIP+ENABLE] $p_id da cai san ($inst_ver, vc=$inst_vc >= $p_vc) -> da bat lai"
                    else
                        ui_print "[SKIP] $p_id da cai san ($inst_ver, vc=$inst_vc >= $p_vc)"
                    fi
                    SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
                    rm -f "$z"
                    continue
                else
                    ui_print "[UPGRADE] $p_id: $inst_ver (vc=$inst_vc) -> $p_ver (vc=$p_vc)"
                fi
            else
                ui_print "[REPLACE] $p_id ($inst_ver by $inst_author) -> $p_ver by $p_author"
            fi
        else
            ui_print "[INSTALL] $p_id ($p_ver) tu $zname ..."
        fi

        if install_sub_zip "$z"; then
            ui_print "    [OK] Da cai xong $zname"
            INSTALLED_COUNT=$((INSTALLED_COUNT + 1))
            rm -f "$z"
        else
            ui_print "    [i] Trinh cai dang ban, xep hang cai tu dong sau khi boot: $zname"
            mv "$z" "$PENDING_DIR/$zname"
            DEFERRED_COUNT=$((DEFERRED_COUNT + 1))
        fi
    done
fi

# 6. Dong bo target.txt (!) va security_patch.txt + tao file settings mac dinh
chmod 0755 "$MODPATH/post-fs-data.sh" "$MODPATH/sync_targets.sh" "$MODPATH/service.sh" "$MODPATH/action.sh"
if [ ! -f /data/adb/vn_aio_settings.conf ]; then
    cat << 'EOF' > /data/adb/vn_aio_settings.conf
RUN_KEYBOX=1
RUN_PIF=1
RUN_SYNC=1
AUTO_SYNC_BOOT=1
EOF
    chmod 0644 /data/adb/vn_aio_settings.conf
fi
# Don dep file ADB Auto-Hide cu (khong dung tu v1.5.0)
rm -f /data/adb/adb_auto_hide.disable /data/adb/adb_auto_hide.pid /data/adb/adb_auto_hide_targets.txt /data/adb/service.d/99_adb_auto_hide.sh 2>/dev/null || true

sh "$MODPATH/sync_targets.sh" "$MODPATH/vn_targets.txt" | while IFS= read -r line; do
    ui_print "    $line"
done

ui_print "===================================================="
ui_print "[+] Ket qua: Cai moi=$INSTALLED_COUNT | Bo qua=$SKIPPED_COUNT | Go xung dot=$REMOVED_COUNT | Xep hang=$DEFERRED_COUNT"
if [ "$DEFERRED_COUNT" -gt 0 ]; then
    ui_print "[!] Luu y: Co module xep hang, sau khi reboot doi 30s roi reboot them 1 lan."
fi
ui_print "[*] Mo WebUI trong KernelSU Manager de chay tung buoc (Keybox, PIF, Sync App, HMA-OSS) hoac nhan Action de chay full."
ui_print "===================================================="
