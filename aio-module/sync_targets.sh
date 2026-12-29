#!/system/bin/sh
# sync_targets.sh - Dong bo app ngan hang/VNeID da cai vao /data/adb/tricky_store/target.txt (!)
# dong bo security_patch.txt va sua nhan SELinux cho HMA-OSS (v1.5.0)

TARGETS_DEF="${1:-/data/adb/modules/vn_banking_hide_aio/vn_targets.txt}"
CUSTOM_TARGETS="/data/adb/vn_aio_custom_targets.txt"
TS_DIR="/data/adb/tricky_store"
TS_TARGET="$TS_DIR/target.txt"
TS_PATCH="$TS_DIR/security_patch.txt"

mkdir -p "$TS_DIR"
touch "$TS_TARGET"

INSTALLED_PKGS=$(pm list packages -3 2>/dev/null | sed 's/^package://; s/\r//')

ADDED=0
BANK_COUNT=0

process_list_file() {
    src_file="$1"
    [ -f "$src_file" ] || return 0
    while IFS= read -r pkg; do
        pkg=$(printf '%s' "$pkg" | sed 's/#.*//; s/[[:space:]]//g')
        [ -z "$pkg" ] && continue

        IS_CORE=0
        case "$pkg" in
            com.google.android.gms|com.android.vending) IS_CORE=1 ;;
        esac

        IS_INSTALLED=0
        if [ "$IS_CORE" -eq 1 ]; then
            IS_INSTALLED=1
        elif [ -n "$INSTALLED_PKGS" ]; then
            if printf '%s\n' "$INSTALLED_PKGS" | grep -Fxq "$pkg"; then
                IS_INSTALLED=1
            fi
        else
            [ -d "/data/data/$pkg" ] && IS_INSTALLED=1
        fi

        if [ "$IS_INSTALLED" -eq 1 ]; then
            if ! sed 's/#.*//; s/[!?]*$//; s/[[:space:]]//g' "$TS_TARGET" | grep -Fxq "$pkg"; then
                printf '%s!\n' "$pkg" >> "$TS_TARGET"
                ADDED=$((ADDED + 1))
            fi
            case "$pkg" in
                com.google.android.gms|com.android.vending|com.google.android.apps.walletnfcrel|io.github.vvb2060.keyattestation|com.reveny.nativecheck|com.eltavine.duckdetector|gr.nikolasspyr.integritycheck)
                    ;;
                *)
                    BANK_COUNT=$((BANK_COUNT + 1))
                    ;;
            esac
        fi
    done < "$src_file"
}

process_list_file "$TARGETS_DEF"
process_list_file "$CUSTOM_TARGETS"
chmod 0644 "$TS_TARGET"

# Sua nhan SELinux & tranh useWhitelist:true / forceMountData:true trong HMA-OSS
for hdir in /data/misc/hide_my_applist_*; do
    [ -d "$hdir" ] || continue
    if [ -f "$hdir/config.json" ]; then
        sed -i 's/"forceMountData":true/"forceMountData":false/g; s/"altAppDataIsolation":true/"altAppDataIsolation":false/g; s/"useWhitelist":true/"useWhitelist":false/g; s/"applyTemplates":\[\]/"applyTemplates":["VN_HIDE_ROOT"]/g; s/"applyPresets":\[\]/"applyPresets":["accessibility_apps","custom_rom","detector_apps","root_apps","shizuku_dhizuku","sus_apps","xposed"]/g; s/"applySettingsPresets":\[\]/"applySettingsPresets":["accessibility","dev_options","input_method"]/g' "$hdir/config.json" 2>/dev/null || true
        chown system:system "$hdir/config.json" 2>/dev/null || true
        chmod 0644 "$hdir/config.json" 2>/dev/null || true
        restorecon -R "$hdir" 2>/dev/null || chcon -R u:object_r:system_data_file:s0 "$hdir" 2>/dev/null || true
    fi
done

# Dong bo security_patch.txt (ton trong AlwaysStrong & Play Integrity Fork v1.5/v1.6)
IS_AS=0
if [ -f /data/adb/modules/tricky_store/module.prop ] && grep -qi "^name=AlwaysStrong" /data/adb/modules/tricky_store/module.prop 2>/dev/null; then
    IS_AS=1
fi
PIF_PROP="/data/adb/vn_aio_runtime/pif_store/custom.pif.prop"
[ -f "$PIF_PROP" ] || PIF_PROP="/data/adb/modules/playintegrityfix/custom.pif.prop"
PATCH=""
if [ "$IS_AS" -eq 1 ] && [ -s "$TS_PATCH" ]; then
    PATCH=$(sed -n 's/^all=//p' "$TS_PATCH" 2>/dev/null | head -n 1 | tr -d '\r\n')
else
    if [ -f "$PIF_PROP" ]; then
        PATCH=$(sed -n 's/^SECURITY_PATCH=//p' "$PIF_PROP" 2>/dev/null | head -n 1 | tr -d '\r\n')
    fi
    if [ -z "$PATCH" ]; then
        PATCH=$(getprop ro.build.version.security_patch 2>/dev/null | tr -d '\r\n')
    fi
    if [ -n "$PATCH" ]; then
        printf 'all=%s\n' "$PATCH" > "$TS_PATCH"
        chmod 0644 "$TS_PATCH"
    fi
fi

echo "[+] target.txt: them $ADDED package moi | Ngan hang/VNeID: $BANK_COUNT | Patch: $PATCH"
