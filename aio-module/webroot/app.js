// app.js - VN Banking & VNeID Hide AIO WebUI (v1.5.0, KernelSU / KsuWebUI API)
(function () {
  "use strict";

  const MODDIR = "/data/adb/modules/vn_banking_hide_aio";
  const SETTINGS_FILE = "/data/adb/vn_aio_settings.conf";
  const CUSTOM_TARGETS = "/data/adb/vn_aio_custom_targets.txt";
  const TS_TARGET = "/data/adb/tricky_store/target.txt";

  let cbCounter = 0;
  function exec(cmd) {
    return new Promise((resolve, reject) => {
      if (typeof window.ksu === "undefined" || typeof window.ksu.exec !== "function") {
        reject(new Error("Khong tim thay API ksu.exec (hay mo WebUI trong KernelSU Manager / KsuWebUI)."));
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
    consoleEl.textContent += (consoleEl.textContent ? "\n" : "") + msg;
    consoleEl.scrollTop = consoleEl.scrollHeight;
  }

  function showToast(msg) {
    const t = $("toast");
    t.textContent = msg;
    t.classList.add("show");
    setTimeout(() => t.classList.remove("show"), 2400);
  }

  function setBadge(id, text, cls) {
    const el = $(id);
    el.textContent = text;
    el.className = "badge " + (cls || "");
  }

  // Tabs
  document.querySelectorAll(".tab").forEach((btn) => {
    btn.addEventListener("click", () => {
      document.querySelectorAll(".tab").forEach((b) => b.classList.remove("active"));
      document.querySelectorAll(".panel").forEach((p) => p.classList.remove("active"));
      btn.classList.add("active");
      $("tab-" + btn.dataset.tab).classList.add("active");
      if (btn.dataset.tab === "apps" && allPackages.length === 0) loadAppsData();
    });
  });

  // Load status dashboard
  async function loadStatus() {
    try {
      const cmd = `
echo "ZYGISK=$(grep -m1 '^name=' /data/adb/modules/zygisksu/module.prop /data/adb/modules/rezygisk/module.prop 2>/dev/null | head -n1 | cut -d= -f2)"
echo "TRICKY=$(grep -m1 '^name=' /data/adb/modules/tricky_store/module.prop 2>/dev/null | cut -d= -f2)"
echo "KB=$([ -s /data/adb/tricky_store/keybox.xml ] && wc -c < /data/adb/tricky_store/keybox.xml || echo 0)"
echo "PATCH=$(sed -n 's/^all=//p' /data/adb/tricky_store/security_patch.txt 2>/dev/null | head -n1)"
HCFG=$(ls /data/misc/hide_my_applist_*/config.json 2>/dev/null | head -n1)
echo "HMA_CFG=$HCFG"
if [ -n "$HCFG" ]; then
  echo "HMA_CTX=$(ls -Z "$HCFG" 2>/dev/null | awk '{print $1}')"
else
  echo "HMA_CTX=NONE"
fi
if [ -x /data/adb/ksu/bin/ksu_susfs ]; then
  S=$(/data/adb/ksu/bin/ksu_susfs show version 2>&1)
  case "$S" in *"not supported"*) echo "SUSFS=NO" ;; *) echo "SUSFS=$S" ;; esac
else
  echo "SUSFS=NO"
fi
cat ${SETTINGS_FILE} 2>/dev/null | sed 's/^/OPT_/'
`;
      const res = await exec(cmd);
      const map = {};
      res.stdout.split(/\r?\n/).forEach((l) => {
        const idx = l.indexOf("=");
        if (idx > 0) map[l.slice(0, idx)] = l.slice(idx + 1).trim();
      });

      setBadge("st-zygisk", map.ZYGISK || "Chua cai", map.ZYGISK ? "ok" : "err");
      setBadge("st-tricky", map.TRICKY || "Chua cai", map.TRICKY ? "ok" : "err");
      const kb = parseInt(map.KB || "0", 10);
      setBadge("st-keybox", kb > 100 ? `OK (${kb}B)` : "Thieu keybox", kb > 100 ? "ok" : "err");
      setBadge("st-patch", map.PATCH || "Chua co", map.PATCH ? "ok" : "warn");

      if (!map.HMA_CFG) {
        setBadge("st-hma", "Chua co config", "warn");
      } else if ((map.HMA_CTX || "").includes("system_data_file")) {
        setBadge("st-hma", "OK (SELinux OK)", "ok");
      } else {
        setBadge("st-hma", "Loi SELinux!", "err");
      }

      setBadge("st-susfs", map.SUSFS && map.SUSFS !== "NO" ? map.SUSFS : "Khong co (Optional)", map.SUSFS && map.SUSFS !== "NO" ? "ok" : "warn");

      if (map.OPT_RUN_KEYBOX !== undefined) $("opt-keybox").checked = map.OPT_RUN_KEYBOX === "1";
      if (map.OPT_RUN_PIF !== undefined) $("opt-pif").checked = map.OPT_RUN_PIF === "1";
      if (map.OPT_RUN_SYNC !== undefined) $("opt-sync").checked = map.OPT_RUN_SYNC === "1";
      if (map.OPT_AUTO_SYNC_BOOT !== undefined) $("opt-boot").checked = map.OPT_AUTO_SYNC_BOOT === "1";
    } catch (e) {
      log("[ERR] " + e.message);
    }
  }

  // Step buttons
  async function runStep(step) {
    const btns = document.querySelectorAll("button[data-step], #btn-run-full");
    btns.forEach((b) => (b.disabled = true));
    log(`\n$ sh ${MODDIR}/action.sh ${step}`);
    try {
      const res = await exec(`sh ${MODDIR}/action.sh ${step}`);
      if (res.stdout) log(res.stdout.trim());
      if (res.stderr) log("[STDERR] " + res.stderr.trim());
      showToast(res.errno === 0 ? `Hoan tat: ${step}` : `Loi (rc=${res.errno})`);
      await loadStatus();
    } catch (e) {
      log("[ERR] " + e.message);
    } finally {
      btns.forEach((b) => (b.disabled = false));
    }
  }

  document.querySelectorAll("button[data-step]").forEach((btn) => {
    btn.addEventListener("click", () => runStep(btn.dataset.step));
  });
  $("btn-run-full").addEventListener("click", () => runStep("full"));
  $("btn-refresh").addEventListener("click", () => { loadStatus(); showToast("Da tai lai trang thai"); });
  $("btn-clear-log").addEventListener("click", () => { consoleEl.textContent = ""; });

  // App Manager state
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
    $("app-list").textContent = "Dang doc danh sach ung dung & HMA-OSS...";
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
      $("app-list").textContent = "Loi tai danh sach: " + e.message;
    }
  }

  function renderAppList() {
    const q = ($("app-search").value || "").trim().toLowerCase();
    const activeSet = appMode === "targets" ? targetSet : blacklistSet;
    const filtered = allPackages.filter((p) => !q || p.toLowerCase().includes(q));
    // Checked items first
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
      // 1. Ghi target.txt (!) & vn_aio_custom_targets.txt
      const core = ["com.google.android.gms", "com.android.vending"];
      core.forEach((c) => targetSet.add(c));
      const targetLines = Array.from(targetSet).sort().map((p) => p + "!").join("\n") + "\n";
      const customLines = Array.from(targetSet).filter((p) => !core.includes(p)).sort().join("\n") + "\n";

      const b64Tgt = toBase64Utf8(targetLines);
      const b64Cust = toBase64Utf8(customLines);
      await exec(`mkdir -p /data/adb/tricky_store; printf '%s' '${b64Tgt}' | base64 -d > ${TS_TARGET}; printf '%s' '${b64Cust}' | base64 -d > ${CUSTOM_TARGETS}; chmod 0644 ${TS_TARGET} ${CUSTOM_TARGETS}`);

      // 2. Cap nhat HMA-OSS config.json + restorecon SELinux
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
              applyPresets: ["accessibility_apps", "custom_rom", "detector_apps", "root_apps", "shizuku_dhizuku", "sus_apps", "xposed"],
              applySettingTemplates: [],
              applySettingsPresets: ["accessibility", "dev_options", "input_method"],
              extraSettings: { settingsList: [] },
              extraAppList: [],
              extraOppositeAppList: []
            };
          } else {
            hmaConfigObj.scope[pkg].useWhitelist = false;
            if (!Array.isArray(hmaConfigObj.scope[pkg].applyTemplates) || hmaConfigObj.scope[pkg].applyTemplates.length === 0) {
              hmaConfigObj.scope[pkg].applyTemplates = [tplKey];
            }
          }
        });

        const b64Hma = toBase64Utf8(JSON.stringify(hmaConfigObj));
        await exec(`printf '%s' '${b64Hma}' | base64 -d > "${hmaConfigPath}.tmp" && mv "${hmaConfigPath}.tmp" "${hmaConfigPath}" && chown system:system "${hmaConfigPath}" && chmod 0644 "${hmaConfigPath}" && restorecon -R "$(dirname "${hmaConfigPath}")"`);
      }

      showToast("Da luu target.txt + HMA-OSS! Hay Reboot 1 lan.");
      log("[OK] Da luu cau hinh App -> target.txt & HMA-OSS config.json (da sua SELinux).");
      await loadStatus();
    } catch (e) {
      showToast("Loi luu cau hinh!");
      log("[ERR] " + e.message);
    } finally {
      btn.disabled = false;
    }
  });

  // Settings tab
  $("btn-save-settings").addEventListener("click", async () => {
    const content = [
      `RUN_KEYBOX=${$("opt-keybox").checked ? 1 : 0}`,
      `RUN_PIF=${$("opt-pif").checked ? 1 : 0}`,
      `RUN_SYNC=${$("opt-sync").checked ? 1 : 0}`,
      `AUTO_SYNC_BOOT=${$("opt-boot").checked ? 1 : 0}`
    ].join("\n") + "\n";
    const b64 = toBase64Utf8(content);
    await exec(`printf '%s' '${b64}' | base64 -d > ${SETTINGS_FILE} && chmod 0644 ${SETTINGS_FILE}`);
    showToast("Da luu tuy chon!");
  });

  $("btn-clear-vnid").addEventListener("click", async () => {
    await exec("pm clear com.vnid");
    showToast("Da xoa du lieu VNeID!");
  });

  $("btn-clear-ps").addEventListener("click", async () => {
    await exec("pm clear com.android.vending");
    showToast("Da xoa du lieu Play Store!");
  });

  $("btn-reboot").addEventListener("click", async () => {
    showToast("Dang khoi dong lai...");
    await exec("svc power reboot || reboot");
  });

  loadStatus();
})();
