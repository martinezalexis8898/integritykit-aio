// app.js - Banking Hide AIO Single-Module WebUI (v1.7.0, VI/EN Bilingual)
(function () {
  "use strict";

  const MODDIR = "/data/adb/modules/vn_banking_hide_aio";
  const SETTINGS_FILE = "/data/adb/vn_aio_settings.conf";
  const CUSTOM_TARGETS = "/data/adb/vn_aio_custom_targets.txt";
  const TS_TARGET = "/data/adb/tricky_store/target.txt";

  const I18N = {
    vi: {
      title: "IntegrityKit AIO",
      subtitle: "v1.7.4 Single • Bộ công cụ Integrity & Privacy (1 thẻ)",
      tab_dashboard: "Điều khiển",
      tab_apps: "Quản lý App",
      tab_settings: "Tùy chọn",
      sec_status: "Trạng thái hệ thống (Single Module)",
      conflict_title: "⚠️ Phát hiện module trùng / xung đột!",
      btn_fix_conflicts: "🧹 Tắt & Gỡ các module trùng (Cần Reboot)",
      lbl_mode: "Chế độ",
      sec_steps: "Chạy từng bước (Yuri-style)",
      s1_title: "1. Cập nhật Keybox RKP (Tự động)",
      s1_desc: "Xin & nạp keybox.xml mới vào Tricky Store",
      s1b_title: "1b. Nạp Keybox thủ công (File .xml)",
      s1b_desc: "Dùng cho máy không xin được RKP — tự backup file cũ",
      btn_browse: "Duyệt /sdcard",
      btn_scan: "Quét nhanh .xml",
      s2_title: "2. Cập nhật PIF (Hằng tháng)",
      s2_desc: "Lấy Pixel fingerprint & security patch mới nhất",
      s3_title: "3. Đồng bộ danh sách App",
      s3_desc: "Cập nhật target.txt (!) & sửa SELinux HMA-OSS",
      s4_title: "4. Sửa nhãn SELinux HMA-OSS",
      s4_desc: "Khắc phục HMA không đọc được config.json",
      btn_run: "Chạy",
      btn_full: "⚡ Chạy toàn bộ (Full Action)",
      sec_log: "Nhật ký thực thi",
      btn_clear_log: "Xóa log",
      log_ready: "Sẵn sàng. Chọn một bước ở trên để chạy...",
      sub_targets: "App cần bảo vệ",
      sub_blacklist: "App cần ẩn danh sách",
      search_ph: "Tìm tên package...",
      loading_apps: "Đang tải danh sách ứng dụng...",
      btn_save_apps: "💾 Lưu & Đồng bộ (target.txt + HMA-OSS)",
      sec_opts: "Tùy chọn khi bấm nút Action",
      opt_keybox: "Tự cập nhật Keybox RKP",
      opt_pif: "Tự cập nhật PIF (Fingerprint)",
      opt_sync: "Tự đồng bộ target.txt & SELinux",
      opt_closedev: "Tự đóng Chế độ nhà phát triển khi bấm Action",
      opt_vending: "Spoof fingerprint cho CH Play (spoofVendingFinger)",
      opt_boot: "Tự đồng bộ danh sách app lúc khởi động",
      btn_save_opts: "Lưu tùy chọn",
      sec_tools: "Công cụ nhanh",
      sec_community: "Cập nhật & Hỗ trợ (Telegram)",
      disclaimer_footer: "⚠️ Cảnh báo: Thiết bị đã mở khóa bootloader/root có rủi ro bảo mật cao hơn máy nguyên bản. Công cụ chỉ phục vụ kiểm thử môi trường Android & quyền riêng tư; người dùng tự chịu trách nhiệm khi sử dụng.",
      disc_title: "Cảnh báo bảo mật & Miễn trừ trách nhiệm",
      disc_body: "Thiết bị đã mở khóa bootloader hoặc cấp quyền root luôn tiềm ẩn rủi ro bảo mật cao hơn thiết bị nguyên bản. IntegrityKit AIO chỉ là công cụ nghiên cứu, quản lý môi trường Android, kiểm thử Play Integrity và bảo vệ quyền riêng tư danh sách ứng dụng; không chỉnh sửa dữ liệu hay cơ chế bảo mật của ứng dụng bên thứ ba. Người dùng tự cân nhắc và tự chịu hoàn toàn trách nhiệm khi sử dụng.",
      disc_btn: "Tôi đã hiểu & Tiếp tục",
      btn_open_hma: "Mở App HMA-OSS",
      btn_closedev: "Đóng Developer Options",
      btn_clear_vnid: "Clear Data VNeID",
      btn_clear_ps: "Clear Data Play Store",
      btn_reboot: "Khởi động lại máy",
      t_refreshed: "Đã tải lại trạng thái",
      t_saved_apps: "Đã lưu target.txt + HMA-OSS (full 7 presets)! Hãy Reboot 1 lần.",
      t_saved_opts: "Đã lưu tùy chọn!",
      t_closed_dev: "Đã đóng Chế độ nhà phát triển & USB Debugging!",
      t_cleared_vnid: "Đã xóa dữ liệu VNeID!",
      t_cleared_ps: "Đã xóa dữ liệu Play Store!",
      t_rebooting: "Đang khởi động lại...",
      t_bad_kb: "File không phải keybox.xml hợp lệ!",
      t_kb_too_big: "File quá lớn (>512KB)!"
    },
    en: {
      title: "IntegrityKit AIO",
      subtitle: "v1.7.4 Single • Android Integrity & Privacy Toolkit",
      tab_dashboard: "Dashboard",
      tab_apps: "App Manager",
      tab_settings: "Settings",
      sec_status: "System Status (Single Module)",
      conflict_title: "⚠️ Conflicting / Duplicate Modules Detected!",
      btn_fix_conflicts: "🧹 Disable & Remove Duplicates (Reboot Required)",
      lbl_mode: "Mode",
      sec_steps: "Step-by-Step Runner (Yuri-style)",
      s1_title: "1. Update RKP Keybox (Auto)",
      s1_desc: "Provision & install fresh keybox.xml to Tricky Store",
      s1b_title: "1b. Import Keybox Manually (.xml)",
      s1b_desc: "For devices without RKP support — auto-backs up old file",
      btn_browse: "Browse /sdcard",
      btn_scan: "Quick Scan .xml",
      s2_title: "2. Update PIF (Monthly)",
      s2_desc: "Fetch latest Pixel fingerprint & security patch",
      s3_title: "3. Sync App Scope",
      s3_desc: "Update target.txt (!) & fix HMA-OSS presets/SELinux",
      s4_title: "4. Fix HMA-OSS SELinux Context",
      s4_desc: "Fix HMA-OSS failing to read config.json",
      btn_run: "Run",
      btn_full: "⚡ Run All Steps (Full Action)",
      sec_log: "Execution Log",
      btn_clear_log: "Clear",
      log_ready: "Ready. Choose a step above to run...",
      sub_targets: "Protected Apps",
      sub_blacklist: "Isolated Packages",
      search_ph: "Search package name...",
      loading_apps: "Loading installed apps...",
      btn_save_apps: "💾 Save & Sync (target.txt + HMA-OSS)",
      sec_opts: "Action Button Options",
      opt_keybox: "Auto-update RKP Keybox",
      opt_pif: "Auto-update PIF (Fingerprint)",
      opt_sync: "Auto-sync target.txt & SELinux",
      opt_closedev: "Auto-close Developer Options & ADB on Action",
      opt_vending: "Spoof Play Store fingerprint (spoofVendingFinger)",
      opt_boot: "Auto-sync app scope on boot",
      btn_save_opts: "Save Settings",
      sec_tools: "Quick Tools",
      sec_community: "Updates & Support (Telegram)",
      disclaimer_footer: "⚠️ Security Notice: Unlocked/rooted devices carry higher security risks than stock devices. This toolkit is provided for Android environment testing & app privacy research only; users assume full responsibility.",
      disc_title: "Security Warning & Disclaimer",
      disc_body: "Devices with an unlocked bootloader or root access carry inherently higher security risks than unmodified stock devices. IntegrityKit AIO is provided solely for Android environment research, Play Integrity compatibility testing, and app-list privacy management; it does not modify third-party application data or security logic. Use at your own discretion and responsibility.",
      disc_btn: "I Understand & Continue",
      btn_open_hma: "Open HMA-OSS App",
      btn_closedev: "Close Developer Options",
      btn_clear_vnid: "Clear Data VNeID",
      btn_clear_ps: "Clear Data Play Store",
      btn_reboot: "Reboot Device",
      t_refreshed: "Status refreshed",
      t_saved_apps: "Saved target.txt + HMA-OSS (full 7 presets)! Reboot once.",
      t_saved_opts: "Settings saved!",
      t_closed_dev: "Developer Options & USB Debugging disabled!",
      t_cleared_vnid: "Cleared VNeID data!",
      t_cleared_ps: "Cleared Play Store data!",
      t_rebooting: "Rebooting device...",
      t_bad_kb: "Invalid keybox.xml file!",
      t_kb_too_big: "File too large (>512KB)!"
    }
  };

  const defaultLang = document.body.dataset.defaultLang === "en" ? "en" : "vi";
  let currentLang = (localStorage.getItem("aio_lang") || defaultLang);
  if (!I18N[currentLang]) currentLang = defaultLang;

  function tr(key) {
    return (I18N[currentLang] && I18N[currentLang][key]) || I18N.vi[key] || key;
  }

  function applyLang() {
    document.documentElement.lang = currentLang;
    document.querySelectorAll("[data-i18n]").forEach((el) => {
      const k = el.dataset.i18n;
      if (k === "log_ready" && consoleEl && consoleEl.dataset.dirty === "1") return;
      el.textContent = tr(k);
    });
    document.querySelectorAll("[data-i18n-placeholder]").forEach((el) => {
      el.placeholder = tr(el.dataset.i18nPlaceholder);
    });
    const langBtn = document.getElementById("btn-lang");
    if (langBtn) langBtn.textContent = currentLang === "vi" ? "EN" : "VI";
  }

  let cbCounter = 0;
  function exec(cmd) {
    return new Promise((resolve, reject) => {
      if (typeof window.ksu === "undefined" || typeof window.ksu.exec !== "function") {
        reject(new Error("ksu.exec API not found (open WebUI inside KernelSU Manager / KsuWebUI)."));
        return;
      }
      const cbName = "__aio_cb_" + Date.now() + "_" + (++cbCounter);
      window[cbName] = (errno, stdout, stderr) => {
        delete window[cbName];
        resolve({ errno: Number(errno), stdout: stdout || "", stderr: stderr || "" });
      };
      try {
        window.ksu.exec(cmd, "{}", cbName);
      } catch (e) {
        delete window[cbName];
        reject(e);
      }
    });
  }

  function toBase64Utf8(str) {
    const bytes = new TextEncoder().encode(str);
    let bin = "";
    for (let i = 0; i < bytes.length; i++) bin += String.fromCharCode(bytes[i]);
    return btoa(bin);
  }

  const $ = (id) => document.getElementById(id);
  const consoleEl = $("console");

  function log(msg) {
    if (consoleEl.dataset.dirty !== "1") {
      consoleEl.textContent = "";
      consoleEl.dataset.dirty = "1";
    }
    consoleEl.textContent += (consoleEl.textContent ? "\n" : "") + msg;
    consoleEl.scrollTop = consoleEl.scrollHeight;
  }

  function showToast(msg) {
    const t = $("toast");
    t.textContent = msg;
    t.classList.add("show");
    setTimeout(() => t.classList.remove("show"), 2400);
  }

  function showPopup(ok, title, msg) {
    const ov = $("popup-overlay");
    if (!ov) { showToast(msg || title); return; }
    $("popup-icon").textContent = ok ? "✅" : "❌";
    $("popup-title").textContent = title || (ok ? (currentLang === "en" ? "Success" : "Thành công") : (currentLang === "en" ? "Failed" : "Thất bại"));
    $("popup-msg").textContent = msg || "";
    ov.style.display = "flex";
  }

  $("popup-ok").addEventListener("click", () => { $("popup-overlay").style.display = "none"; });
  $("popup-overlay").addEventListener("click", (e) => {
    if (e.target === $("popup-overlay")) $("popup-overlay").style.display = "none";
  });

  function setBadge(id, text, cls) {
    const el = $(id);
    el.textContent = text;
    el.className = "badge " + (cls || "");
  }

  $("btn-lang").addEventListener("click", () => {
    currentLang = currentLang === "vi" ? "en" : "vi";
    localStorage.setItem("aio_lang", currentLang);
    applyLang();
  });

  document.querySelectorAll(".tab").forEach((btn) => {
    btn.addEventListener("click", () => {
      document.querySelectorAll(".tab").forEach((b) => b.classList.remove("active"));
      document.querySelectorAll(".panel").forEach((p) => p.classList.remove("active"));
      btn.classList.add("active");
      $("tab-" + btn.dataset.tab).classList.add("active");
      if (btn.dataset.tab === "apps" && allPackages.length === 0) loadAppsData();
    });
  });

  async function loadStatus() {
    try {
      const cmd = `
echo "ZYGISK=$(grep -m1 '^name=' /data/adb/modules/zygisksu/module.prop /data/adb/modules/rezygisk/module.prop 2>/dev/null | head -n1 | cut -d= -f2)"
if pgrep -f "TrickyStoreOSS" >/dev/null 2>&1; then
  echo "TRICKY=TrickyStoreOSS (Running)"
elif [ -x ${MODDIR}/sub/tricky_store/daemon ]; then
  echo "TRICKY=Embedded (Stopped)"
else
  echo "TRICKY="
fi
echo "KB=$([ -s /data/adb/tricky_store/keybox.xml ] && wc -c < /data/adb/tricky_store/keybox.xml || echo 0)"
echo "PATCH=$(sed -n 's/^all=//p' /data/adb/tricky_store/security_patch.txt 2>/dev/null | head -n1)"
PIF_FILE="/data/adb/vn_aio_runtime/pif_store/custom.pif.prop"
echo "PIF_MODEL=$(sed -n 's/^MODEL=//p' "$PIF_FILE" 2>/dev/null | head -n1)"
echo "PIF_DEV=$(sed -n 's/^DEVICE=//p' "$PIF_FILE" 2>/dev/null | head -n1)"
echo "PIF_VEND=$(sed -n 's/^spoofVendingFinger=//p' "$PIF_FILE" 2>/dev/null | head -n1)"
HCFG=$(ls /data/misc/hide_my_applist_*/config.json 2>/dev/null | head -n1)
echo "HMA_CFG=$HCFG"
if [ -n "$HCFG" ]; then
  echo "HMA_CTX=$(ls -Z "$HCFG" 2>/dev/null | awk '{print $1}')"
else
  echo "HMA_CTX=NONE"
fi
SS_PID=$(pidof system_server 2>/dev/null)
if [ -n "$SS_PID" ] && grep -q "lib_hma.so" "/proc/$SS_PID/maps" 2>/dev/null; then
  echo "HMA_LOADED=1"
else
  echo "HMA_LOADED=0"
fi
CONFLICTS=""
for mid in tricky_store playintegrityfix PlayIntegrityFix playintegrityfix_inject hma_oss_zygisk rkp_auto_keybox duck-toolbox zygisk_nohello nohello shamiko integrity_box alwaysstrong AlwaysStrong; do
  if [ -L "/data/adb/modules/$mid" ] || { [ -d "/data/adb/modules/$mid" ] && [ ! -f "/data/adb/modules/$mid/disable" ] && [ ! -f "/data/adb/modules/$mid/remove" ]; }; then
    CONFLICTS="$CONFLICTS $mid"
  fi
done
echo "CONFLICTS=$CONFLICTS"
cat ${SETTINGS_FILE} 2>/dev/null | sed 's/^/OPT_/'
`;
      const res = await exec(cmd);
      const map = {};
      res.stdout.split(/\r?\n/).forEach((l) => {
        const idx = l.indexOf("=");
        if (idx > 0) map[l.slice(0, idx)] = l.slice(idx + 1).trim();
      });

      setBadge("st-zygisk", map.ZYGISK || "Not installed", map.ZYGISK ? "ok" : "err");
      setBadge("st-tricky", map.TRICKY || "Not running", (map.TRICKY || "").includes("Running") ? "ok" : "warn");
      const kb = parseInt(map.KB || "0", 10);
      setBadge("st-keybox", kb > 100 ? `OK (${kb}B)` : "Missing", kb > 100 ? "ok" : "err");
      setBadge("st-patch", map.PATCH || "N/A", map.PATCH ? "ok" : "warn");
      const pifLabel = map.PIF_MODEL ? `${map.PIF_MODEL}${map.PIF_DEV ? " (" + map.PIF_DEV + ")" : ""}` : "N/A";
      setBadge("st-pifmodel", pifLabel, map.PIF_MODEL ? "ok" : "warn");

      if (!map.HMA_CFG) {
        setBadge("st-hma", "No config", "warn");
      } else if (!(map.HMA_CTX || "").includes("system_data_file")) {
        setBadge("st-hma", "SELinux Error!", "err");
      } else if (map.HMA_LOADED === "1") {
        setBadge("st-hma", "Active (SELinux OK)", "ok");
      } else {
        setBadge("st-hma", "Not loaded (Reboot)", "warn");
      }

      const banner = $("conflict-banner");
      if (banner) {
        const cf = (map.CONFLICTS || "").trim();
        if (cf) {
          banner.style.display = "block";
          $("conflict-list").textContent = (currentLang === "en"
            ? "Active conflicting modules found: "
            : "Đang bật trùng các module đã tích hợp sẵn trong AIO: ") + cf.split(/\s+/).join(", ");
        } else {
          banner.style.display = "none";
        }
      }

      if (map.OPT_RUN_KEYBOX !== undefined) $("opt-keybox").checked = map.OPT_RUN_KEYBOX === "1";
      if (map.OPT_RUN_PIF !== undefined) $("opt-pif").checked = map.OPT_RUN_PIF === "1";
      if (map.OPT_RUN_SYNC !== undefined) $("opt-sync").checked = map.OPT_RUN_SYNC === "1";
      if (map.OPT_CLOSE_DEV_ON_ACTION !== undefined) $("opt-closedev").checked = map.OPT_CLOSE_DEV_ON_ACTION === "1";
      if (map.OPT_SPOOF_VENDING_FINGER !== undefined) $("opt-vending").checked = map.OPT_SPOOF_VENDING_FINGER === "1";
      else if (map.PIF_VEND !== undefined) $("opt-vending").checked = map.PIF_VEND === "1";
      if (map.OPT_PIF_DEFAULT_DEVICE && $("pif-device-select")) {
        const sel = $("pif-device-select");
        if (Array.from(sel.options).some((o) => o.value === map.OPT_PIF_DEFAULT_DEVICE)) {
          sel.value = map.OPT_PIF_DEFAULT_DEVICE;
        }
      }
      if (map.OPT_AUTO_SYNC_BOOT !== undefined) $("opt-boot").checked = map.OPT_AUTO_SYNC_BOOT === "1";
    } catch (e) {
      log("[ERR] " + e.message);
    }
  }

  async function runStep(step, extraArg) {
    const btns = document.querySelectorAll("button[data-step], #btn-run-full, #btn-run-pif");
    btns.forEach((b) => (b.disabled = true));
    const argStr = extraArg ? ` ${extraArg}` : "";
    log(`\n$ sh ${MODDIR}/action.sh ${step}${argStr}`);
    try {
      const res = await exec(`sh ${MODDIR}/action.sh ${step}${argStr}`);
      if (res.stdout) log(res.stdout.trim());
      if (res.stderr) log("[STDERR] " + res.stderr.trim());
      await loadStatus();
      const ok = res.errno === 0;
      const lines = (res.stdout || "").trim().split(/\r?\n/).filter(Boolean);
      const summary = lines.slice(-3).join("\n") || (ok ? `Step '${step}' completed.` : (res.stderr || `Exit code ${res.errno}`));
      const title = ok
        ? (currentLang === "en" ? `Completed: ${step}` : `Chạy thành công: ${step}`)
        : (currentLang === "en" ? `Failed: ${step} (rc=${res.errno})` : `Có lỗi khi chạy: ${step} (rc=${res.errno})`);
      showPopup(ok, title, summary);
    } catch (e) {
      log("[ERR] " + e.message);
      showPopup(false, currentLang === "en" ? "Execution Error" : "Lỗi thực thi", e.message);
    } finally {
      btns.forEach((b) => (b.disabled = false));
    }
  }

  document.querySelectorAll("button[data-step]").forEach((btn) => {
    btn.addEventListener("click", () => runStep(btn.dataset.step));
  });
  $("btn-run-pif").addEventListener("click", () => {
    const dev = $("pif-device-select").value || "bluejay";
    runStep("pif", dev);
  });
  $("btn-run-full").addEventListener("click", () => runStep("full"));
  $("btn-refresh").addEventListener("click", () => { loadStatus(); showToast(tr("t_refreshed")); });
  $("btn-clear-log").addEventListener("click", () => { consoleEl.textContent = ""; consoleEl.dataset.dirty = "1"; });

  // Manual Keybox (.xml) import - File picker + /sdcard/Download scanner
  async function installKeyboxXmlContent(xmlText, sourceLabel) {
    if (!xmlText || !xmlText.includes("<AndroidAttestation") || !xmlText.includes("<Keybox")) {
      showToast(tr("t_bad_kb"));
      log(`[ERR] File '${sourceLabel}' is missing <AndroidAttestation> or <Keybox>. Aborted.`);
      return;
    }
    const b64 = toBase64Utf8(xmlText);
    const cmd = `
mkdir -p /data/adb/tricky_store
TS=$(date +%Y%m%d_%H%M%S)
[ -f /data/adb/tricky_store/keybox.xml ] && cp /data/adb/tricky_store/keybox.xml "/data/adb/tricky_store/keybox.xml.bak.$TS"
printf '%s' '${b64}' | base64 -d > /data/adb/tricky_store/keybox.xml.tmp && mv /data/adb/tricky_store/keybox.xml.tmp /data/adb/tricky_store/keybox.xml
chmod 0600 /data/adb/tricky_store/keybox.xml
killall com.google.android.gms.unstable com.android.vending 2>/dev/null || true
wc -c < /data/adb/tricky_store/keybox.xml
`;
    const res = await exec(cmd);
    if (res.errno === 0) {
      const sz = (res.stdout || "").trim();
      log(`[OK] Imported keybox.xml from '${sourceLabel}' (${sz}B, previous backed up).`);
      await loadStatus();
      showPopup(true, currentLang === "en" ? "Keybox Imported" : "Nạp Keybox thành công", `${sourceLabel}\nSize: ${sz} bytes`);
    } else {
      log(`[ERR] Failed to write keybox.xml: ${res.stderr || res.stdout}`);
      showPopup(false, currentLang === "en" ? "Import Failed" : "Nạp Keybox thất bại", res.stderr || res.stdout || "Write error");
    }
  }

  async function installKeyboxFromPath(fpath) {
    const safePath = fpath.replace(/'/g, "'\\''");
    const r = await exec(`cat '${safePath}' 2>/dev/null`);
    await installKeyboxXmlContent(r.stdout, fpath);
  }

  async function openFolderBrowser(dirPath) {
    const box = $("kb-scan-list");
    box.style.display = "flex";
    box.textContent = `Loading ${dirPath}...`;
    try {
      const safeDir = dirPath.replace(/'/g, "'\\''");
      const cmd = `
for d in '${safeDir}'/*; do
  [ -d "$d" ] && printf 'D|%s\n' "$d"
done
for f in '${safeDir}'/*.xml '${safeDir}'/*.XML; do
  [ -f "$f" ] && printf 'F|%s\n' "$f"
done
`;
      const res = await exec(cmd);
      const lines = res.stdout.split(/\r?\n/).map((s) => s.trim()).filter(Boolean);
      box.innerHTML = "";

      const hdr = document.createElement("div");
      hdr.style.cssText = "font-size:11px;color:#93c5fd;padding:2px 4px;word-break:break-all;";
      hdr.textContent = dirPath;
      box.appendChild(hdr);

      if (dirPath !== "/sdcard" && dirPath.startsWith("/sdcard/")) {
        const upBtn = document.createElement("button");
        upBtn.className = "kb-item";
        upBtn.textContent = "⬆ .. (Quay lai)";
        const parentDir = dirPath.replace(/\/[^/]+$/, "") || "/sdcard";
        upBtn.addEventListener("click", () => openFolderBrowser(parentDir));
        box.appendChild(upBtn);
      }

      if (lines.length === 0) {
        const empty = document.createElement("div");
        empty.style.padding = "4px";
        empty.textContent = "Khong co thu muc con hoac file .xml trong thu muc nay.";
        box.appendChild(empty);
        return;
      }

      lines.forEach((line) => {
        const type = line.slice(0, 1);
        const full = line.slice(2);
        const base = full.split("/").pop();
        const btn = document.createElement("button");
        btn.className = "kb-item";
        btn.textContent = (type === "D" ? "📁 " : "📄 ") + base;
        btn.addEventListener("click", async () => {
          if (type === "D") {
            openFolderBrowser(full);
          } else {
            btn.disabled = true;
            try {
              await installKeyboxFromPath(full);
              box.style.display = "none";
            } catch (e) {
              log("[ERR] " + e.message);
            } finally {
              btn.disabled = false;
            }
          }
        });
        box.appendChild(btn);
      });
    } catch (e) {
      box.textContent = "Browse error: " + e.message;
    }
  }

  $("btn-kb-browse").addEventListener("click", () => openFolderBrowser("/sdcard"));

  $("btn-kb-scan").addEventListener("click", async () => {
    const box = $("kb-scan-list");
    box.style.display = "flex";
    box.textContent = "Scanning /sdcard/{Download,Documents,Telegram} for *.xml...";
    try {
      const cmd = `
for root in /sdcard/Download /sdcard/Documents /sdcard/Telegram; do
  [ -d "$root" ] && find "$root" -maxdepth 3 -type f -iname '*.xml' 2>/dev/null
done | sort -ru | head -n 40
`;
      const res = await exec(cmd);
      const files = res.stdout.split(/\r?\n/).map((s) => s.trim()).filter(Boolean);
      box.innerHTML = "";
      if (files.length === 0) {
        box.textContent = "No .xml files found in /sdcard/Download, Documents, or Telegram.";
        return;
      }
      files.forEach((fpath) => {
        const btn = document.createElement("button");
        btn.className = "kb-item";
        btn.textContent = "📄 " + fpath.replace("/sdcard/", "");
        btn.addEventListener("click", async () => {
          btn.disabled = true;
          try {
            await installKeyboxFromPath(fpath);
            box.style.display = "none";
          } catch (e) {
            log("[ERR] " + e.message);
          } finally {
            btn.disabled = false;
          }
        });
        box.appendChild(btn);
      });
    } catch (e) {
      box.textContent = "Scan error: " + e.message;
    }
  });

  let appMode = "targets";
  let allPackages = [];
  let targetSet = new Set();
  let blacklistSet = new Set();
  let hmaConfigPath = "";
  let hmaConfigObj = null;

  document.querySelectorAll(".subtab").forEach((btn) => {
    btn.addEventListener("click", () => {
      document.querySelectorAll(".subtab").forEach((b) => b.classList.remove("active"));
      btn.classList.add("active");
      appMode = btn.dataset.appmode;
      renderAppList();
    });
  });

  $("app-search").addEventListener("input", renderAppList);

  async function loadAppsData() {
    $("app-list").textContent = tr("loading_apps");
    try {
      const pkgRes = await exec("pm list packages -3 | sed 's/^package://' | sort");
      allPackages = pkgRes.stdout.split(/\r?\n/).map((s) => s.trim()).filter(Boolean);

      const tgtRes = await exec(`cat ${TS_TARGET} 2>/dev/null`);
      targetSet = new Set(
        tgtRes.stdout.split(/\r?\n/)
          .map((l) => l.replace(/#.*$/, "").replace(/[!?]+$/, "").trim())
          .filter(Boolean)
      );

      const pathRes = await exec("ls /data/misc/hide_my_applist_*/config.json 2>/dev/null | head -n1");
      hmaConfigPath = pathRes.stdout.trim();
      blacklistSet = new Set();
      if (hmaConfigPath) {
        const cfgRes = await exec(`cat "${hmaConfigPath}" 2>/dev/null`);
        try {
          hmaConfigObj = JSON.parse(cfgRes.stdout);
          const tplNames = Object.keys(hmaConfigObj.templates || {});
          const tplKey = tplNames.includes("VN_HIDE_ROOT") ? "VN_HIDE_ROOT" : (tplNames[0] || "VN_HIDE_ROOT");
          const tpl = (hmaConfigObj.templates || {})[tplKey];
          if (tpl && Array.isArray(tpl.appList)) {
            tpl.appList.forEach((p) => blacklistSet.add(p));
          }
        } catch (e) {
          hmaConfigObj = null;
        }
      }
      renderAppList();
    } catch (e) {
      $("app-list").textContent = "Error: " + e.message;
    }
  }

  function renderAppList() {
    const q = ($("app-search").value || "").trim().toLowerCase();
    const activeSet = appMode === "targets" ? targetSet : blacklistSet;
    const filtered = allPackages.filter((p) => !q || p.toLowerCase().includes(q));
    filtered.sort((a, b) => (activeSet.has(b) ? 1 : 0) - (activeSet.has(a) ? 1 : 0) || a.localeCompare(b));

    const container = $("app-list");
    container.innerHTML = "";
    filtered.forEach((pkg) => {
      const row = document.createElement("label");
      row.className = "app-item";
      const span = document.createElement("span");
      span.textContent = pkg;
      const chk = document.createElement("input");
      chk.type = "checkbox";
      chk.checked = activeSet.has(pkg);
      chk.addEventListener("change", () => {
        if (chk.checked) activeSet.add(pkg);
        else activeSet.delete(pkg);
      });
      row.appendChild(span);
      row.appendChild(chk);
      container.appendChild(row);
    });
  }

  $("btn-save-apps").addEventListener("click", async () => {
    const btn = $("btn-save-apps");
    btn.disabled = true;
    try {
      const core = ["com.google.android.gms", "com.android.vending"];
      core.forEach((c) => targetSet.add(c));
      const targetLines = Array.from(targetSet).sort().map((p) => p + "!").join("\n") + "\n";
      const customLines = Array.from(targetSet).filter((p) => !core.includes(p)).sort().join("\n") + "\n";

      const b64Tgt = toBase64Utf8(targetLines);
      const b64Cust = toBase64Utf8(customLines);
      await exec(`mkdir -p /data/adb/tricky_store; printf '%s' '${b64Tgt}' | base64 -d > ${TS_TARGET}; printf '%s' '${b64Cust}' | base64 -d > ${CUSTOM_TARGETS}; chmod 0644 ${TS_TARGET} ${CUSTOM_TARGETS}`);

      if (hmaConfigPath && hmaConfigObj) {
        hmaConfigObj.forceMountData = false;
        hmaConfigObj.altAppDataIsolation = false;
        hmaConfigObj.skipSystemAppDataIsolation = true;
        if (!hmaConfigObj.templates) hmaConfigObj.templates = {};
        const tplNames = Object.keys(hmaConfigObj.templates);
        const tplKey = tplNames.includes("VN_HIDE_ROOT") ? "VN_HIDE_ROOT" : (tplNames[0] || "VN_HIDE_ROOT");
        if (!hmaConfigObj.templates[tplKey]) {
          hmaConfigObj.templates[tplKey] = { isWhitelist: false, appList: [] };
        }
        hmaConfigObj.templates[tplKey].appList = Array.from(blacklistSet).sort();

        const fullPresets = ["accessibility_apps", "custom_rom", "detector_apps", "root_apps", "shizuku_dhizuku", "sus_apps", "xposed"];
        const fullSettingsPresets = ["accessibility", "dev_options", "input_method"];
        if (!hmaConfigObj.scope) hmaConfigObj.scope = {};
        targetSet.forEach((pkg) => {
          if (core.includes(pkg)) return;
          if (!hmaConfigObj.scope[pkg]) {
            hmaConfigObj.scope[pkg] = {
              useWhitelist: false,
              excludeSystemApps: true,
              hideInstallationSource: false,
              hideSystemInstallationSource: false,
              excludeTargetInstallationSource: false,
              invertActivityLaunchProtection: false,
              excludeVoldIsolation: false,
              restrictedZygotePermissions: [],
              applyTemplates: [tplKey],
              applyPresets: [...fullPresets],
              applySettingTemplates: [],
              applySettingsPresets: [...fullSettingsPresets],
              extraSettings: { settingsList: [] },
              extraAppList: [],
              extraOppositeAppList: []
            };
          } else {
            hmaConfigObj.scope[pkg].useWhitelist = false;
            if (!Array.isArray(hmaConfigObj.scope[pkg].applyTemplates) || hmaConfigObj.scope[pkg].applyTemplates.length === 0) {
              hmaConfigObj.scope[pkg].applyTemplates = [tplKey];
            }
            if (!Array.isArray(hmaConfigObj.scope[pkg].applyPresets) || hmaConfigObj.scope[pkg].applyPresets.length < fullPresets.length) {
              hmaConfigObj.scope[pkg].applyPresets = [...fullPresets];
            }
            if (!Array.isArray(hmaConfigObj.scope[pkg].applySettingsPresets) || hmaConfigObj.scope[pkg].applySettingsPresets.length < fullSettingsPresets.length) {
              hmaConfigObj.scope[pkg].applySettingsPresets = [...fullSettingsPresets];
            }
          }
        });

        const b64Hma = toBase64Utf8(JSON.stringify(hmaConfigObj));
        const chunkSize = 32768;
        for (let i = 0; i < b64Hma.length; i += chunkSize) {
          const chunk = b64Hma.slice(i, i + chunkSize);
          const redir = i === 0 ? ">" : ">>";
          const wr = await exec(`printf '%s' '${chunk}' ${redir} "${hmaConfigPath}.b64"`);
          if (wr.errno !== 0) throw new Error("Chunk write failed: " + (wr.stderr || wr.stdout || wr.errno));
        }
        const decRes = await exec(`base64 -d "${hmaConfigPath}.b64" > "${hmaConfigPath}.tmp" && rm -f "${hmaConfigPath}.b64" && mv "${hmaConfigPath}.tmp" "${hmaConfigPath}" && chown system:system "${hmaConfigPath}" && chmod 0644 "${hmaConfigPath}" && restorecon -R "$(dirname "${hmaConfigPath}")"`);
        if (decRes.errno !== 0) throw new Error("Decode/save config.json failed: " + (decRes.stderr || decRes.stdout || decRes.errno));
      }

      log("[OK] Saved target.txt + HMA-OSS config.json (7 presets + 3 settings presets + SELinux fixed).");
      await loadStatus();
      showPopup(true, currentLang === "en" ? "Apps Saved & Synced" : "Đã lưu & đồng bộ App", tr("t_saved_apps"));
    } catch (e) {
      showPopup(false, currentLang === "en" ? "Save Error" : "Lỗi lưu cấu hình", e.message);
      log("[ERR] " + e.message);
    } finally {
      btn.disabled = false;
    }
  });

  $("btn-save-settings").addEventListener("click", async () => {
    const vendVal = $("opt-vending").checked ? 1 : 0;
    const pifDev = ($("pif-device-select") && $("pif-device-select").value) || "bluejay";
    const content = [
      `RUN_KEYBOX=${$("opt-keybox").checked ? 1 : 0}`,
      `RUN_PIF=${$("opt-pif").checked ? 1 : 0}`,
      `RUN_SYNC=${$("opt-sync").checked ? 1 : 0}`,
      `CLOSE_DEV_ON_ACTION=${$("opt-closedev").checked ? 1 : 0}`,
      `SPOOF_VENDING_FINGER=${vendVal}`,
      `PIF_DEFAULT_DEVICE=${pifDev}`,
      `AUTO_SYNC_BOOT=${$("opt-boot").checked ? 1 : 0}`
    ].join("\n") + "\n";
    const b64 = toBase64Utf8(content);
    await exec(`printf '%s' '${b64}' | base64 -d > ${SETTINGS_FILE} && chmod 0644 ${SETTINGS_FILE} && sh ${MODDIR}/action.sh pifvending ${vendVal}`);
    await loadStatus();
    showPopup(true, currentLang === "en" ? "Settings Saved" : "Đã lưu tùy chọn", tr("t_saved_opts"));
  });

  const openHmaBtn = $("btn-open-hma");
  if (openHmaBtn) {
    openHmaBtn.addEventListener("click", async () => {
      openHmaBtn.disabled = true;
      try {
        const res = await exec(`
if ! pm path org.frknkrc44.hma_oss >/dev/null 2>&1; then
  if [ -f "${MODDIR}/bundled_apk/hma_oss.apk" ]; then
    pm install -r "${MODDIR}/bundled_apk/hma_oss.apk" 2>&1
  else
    echo "APK_MISSING"
    exit 1
  fi
fi
monkey -p org.frknkrc44.hma_oss -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
`);
        if (res.errno !== 0) {
          showPopup(false, "HMA-OSS", res.stderr || res.stdout || "Cannot launch HMA-OSS");
        }
      } catch (e) {
        showPopup(false, "HMA-OSS", e.message);
      } finally {
        openHmaBtn.disabled = false;
      }
    });
  }

  $("btn-close-dev").addEventListener("click", async () => {
    await exec(`sh ${MODDIR}/action.sh closedev`);
    showPopup(true, currentLang === "en" ? "Developer Options Closed" : "Đã đóng Developer Options", tr("t_closed_dev"));
  });

  $("btn-clear-vnid").addEventListener("click", async () => {
    await exec("pm clear com.vnid");
    showPopup(true, "VNeID", tr("t_cleared_vnid"));
  });

  $("btn-clear-ps").addEventListener("click", async () => {
    await exec("pm clear com.android.vending");
    showPopup(true, "Google Play Store", tr("t_cleared_ps"));
  });

  $("btn-reboot").addEventListener("click", async () => {
    showToast(tr("t_rebooting"));
    await exec("svc power reboot || reboot");
  });

  $("btn-tg-channel").addEventListener("click", async () => {
    await exec("am start -a android.intent.action.VIEW -d 'https://t.me/iamhnk_aio' >/dev/null 2>&1");
  });

  $("btn-tg-chat").addEventListener("click", async () => {
    await exec("am start -a android.intent.action.VIEW -d 'https://t.me/iamhnk_aio_chat' >/dev/null 2>&1");
  });

  const fixCfBtn = $("btn-fix-conflicts");
  if (fixCfBtn) {
    fixCfBtn.addEventListener("click", async () => {
      fixCfBtn.disabled = true;
      try {
        const cmd = `
for mid in tricky_store playintegrityfix PlayIntegrityFix playintegrityfix_inject hma_oss_zygisk rkp_auto_keybox duck-toolbox zygisk_nohello nohello shamiko integrity_box alwaysstrong AlwaysStrong; do
  if [ -L "/data/adb/modules/$mid" ]; then
    rm -f "/data/adb/modules/$mid"
  elif [ -d "/data/adb/modules/$mid" ]; then
    touch "/data/adb/modules/$mid/disable" "/data/adb/modules/$mid/remove"
  fi
done
`;
        await exec(cmd);
        await loadStatus();
        showPopup(true,
          currentLang === "en" ? "Duplicates Marked for Removal" : "Đã đánh dấu gỡ module trùng",
          currentLang === "en" ? "Please reboot your device once so only Zygisk Next + Banking Hide AIO remain active." : "Hãy khởi động lại máy 1 lần để chỉ còn Zygisk Next + Banking Hide AIO hoạt động."
        );
      } catch (e) {
        showPopup(false, "Error", e.message);
      } finally {
        fixCfBtn.disabled = false;
      }
    });
  }

  const discOverlay = $("disclaimer-overlay");
  const discAccept = $("disclaimer-accept");
  if (discOverlay && discAccept) {
    if (localStorage.getItem("aio_disclaimer_v1") !== "1") {
      discOverlay.style.display = "flex";
    }
    discAccept.addEventListener("click", () => {
      localStorage.setItem("aio_disclaimer_v1", "1");
      discOverlay.style.display = "none";
    });
  }

  applyLang();
  loadStatus();
})();
