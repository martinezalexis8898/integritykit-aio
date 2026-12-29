# Banking Hide AIO (Single Module) — VN & Global

[![Latest Release](https://img.shields.io/badge/release-v1.7.8-blue.svg)](https://dl.iamhnk.com/aio/en/update.json)
[![Root Managers](https://img.shields.io/badge/Root-KernelSU%20%7C%20KSUN%20%7C%20Magisk%20%7C%20APatch-brightgreen.svg)](#supported-root-managers)
[![Play Integrity](https://img.shields.io/badge/Play%20Integrity-BASIC%20%7C%20DEVICE%20%7C%20STRONG-success.svg)](#features)
[![Telegram Channel](https://img.shields.io/badge/Telegram-@iamhnk__aio-26A5E4.svg?logo=telegram)](https://t.me/iamhnk_aio)

> **Language:** **English** | [Tiếng Việt](README_VI.md)

**Banking Hide AIO (Single Module)** is an All-in-One root-hiding and Play Integrity module for **KernelSU, KernelSU Next, SukiSU Ultra, Magisk, and APatch**. Instead of juggling 5–6 conflicting modules, everything is multiplexed into **one single module card** alongside **Zygisk Next** (or ReZygisk) with a built-in bilingual **WebUI (EN / VI)**, automatic **RKP Keybox provisioning**, and direct **OTA updates**.

---

## Features

- **True Single-Module Architecture (Only 2 Cards)**: Combines **TrickyStoreOSS v3.1.0** + **PlayIntegrityFork v19** + **HMA-OSS (Zygisk + Companion App)** + **RKP Auto Keybox v1.1** into one clean module via a lightweight freestanding C Zygisk API v2 multiplexer (`zygisk_mux.c`), with zero `fd-leaking` warnings on Zygisk Next 1.5.3.
- **3/3 Play Integrity (`BASIC` + `DEVICE` + `STRONG`) — Including Inside Play Store**: Pre-configured with `Pixel 6a (bluejay)` + `spoofVendingFinger=1`, plus a **26-model Pixel selector (`Pixel 6` → `Pixel 11 Pro Fold`)** directly inside WebUI. Uses native Android `/system/bin/curl` first to avoid musl BusyBox DNS failures.
- **Automatic RKP Keybox Provisioning + Manual `.xml` Import**:
  - Automatically requests a fresh hardware-backed RKP keybox from Google on eligible devices (Android 13+ launch / KeyMint 2.0+ devices such as Xiaomi 13/14/15, Redmi K60/K70/K80, Redmi Note 12 Turbo / POCO F5, POCO F6, OnePlus 11/12/13, etc.) and imports it straight into Tricky Store.
  - For devices without RKP support, WebUI provides **Quick Scan `.xml`** and a native **`/sdcard` folder browser** to import a manual `keybox.xml` with automatic backup.
- **873 Pre-Configured Banking, Fintech & Gov Apps**: Covers Vietnam (VNeID, VCB, MB, Techcombank, BIDV, VietinBank, ACB, VPBank NEO, MyVIB, LPBank Plus, MoMo, ZaloPay...), India (YONO SBI, HDFC, ICICI, BHIM, PhonePe, Paytm, GPay...), Pakistan (Meezan, HBL, JazzCash, EasyPaisa...), SEA, and Global banks — with all **7 HMA app presets + 3 settings presets** enforced automatically.
- **Bundled HMA-OSS Companion App (`org.frknkrc44.hma_oss`)**: Auto-installs after boot if not already present, plus a 1-tap **Open HMA-OSS App** button in WebUI to visually inspect presets or live-toggle newly installed banking apps without rebooting.
- **Built-in Conflict Detector & Cleaner**: Automatically disables/removes duplicate modules (`tricky_store`, `playintegrityfix`, `hma_oss_zygisk`, `shamiko`, `nohello`, `integrity_box`, `alwaysstrong`...) so modules never clash.
- **Auto-Close Developer Options & USB Debugging**: Optional toggle (enabled by default) to close Developer Options / ADB on Action so strict banks (VPBank NEO, MyVIB, VCB, etc.) don't flag ADB.

---

## Supported Root Managers

| Root Manager | Status | Notes |
| --- | --- | --- |
| **KernelSU (KSU)** | Fully Supported | Auto-installs Zygisk Next via `ksud`; native WebUI; `Umount modules by default` built-in. |
| **KernelSU Next / SukiSU Ultra** | Fully Supported | Same `ksud` flow + native WebUI; compatible with SUSFS setups. |
| **Magisk (Official / Kitsune / Alpha)** | Fully Supported | Disable Magisk's built-in Zygisk to use bundled `Zygisk Next`; install **KsuWebUI** to open WebUI. |
| **APatch** | Supported | Auto-installs Zygisk Next via `apd`; **must enable `Exclude modifications`** in APatch Superuser for banking/gov apps, and keep it **OFF** for `Google Play Services` & `Google Play Store`. |

---

## Direct Downloads & OTA

| Edition | Default WebUI | Direct Download (`v1.7.8`) | OTA `updateJson` |
| --- | --- | --- | --- |
| **Global English (EN)** | English (EN/VI toggle) | [Global-Banking-Hide-AIO-Single-v1.7.8-EN.zip](https://dl.iamhnk.com/aio/en/Global-Banking-Hide-AIO-Single-v1.7.8-EN.zip) | `https://dl.iamhnk.com/aio/en/update.json` |
| **Vietnamese (VN)** | Tiếng Việt (VI/EN toggle) | [VN-Banking-Hide-AIO-Single-v1.7.8.zip](https://dl.iamhnk.com/aio/vn/VN-Banking-Hide-AIO-Single-v1.7.8.zip) | `https://dl.iamhnk.com/aio/vn/update.json` |

### MMRL (Magisk Module Repo Loader)
Add this custom repository URL inside **MMRL → Repositories → Add**:
```text
https://dl.iamhnk.com/mmrl/
```

---

## Installation Guide

1. **Flash** either the **Global EN** or **VN** ZIP in KernelSU / KSUN / Magisk / APatch.
   - If your device does not have Zygisk yet, the installer automatically bundles and installs **Zygisk Next 1.5.3**.
   - Conflicting modules (`Tricky Store`, `PlayIntegrityFix`, `HMA-OSS`, `Shamiko`, `NoHello`, `AlwaysStrong`, etc.) are automatically marked for removal.
2. **Reboot once**.
3. Open your root manager → tap **Action (`▶`)** on the module card (or open **WebUI** and run **Full Action**).
4. **APatch users only**: Open **APatch → Superuser**, enable **`Exclude modifications`** on your banking/gov apps, and make sure it is **disabled** for `Google Play Services` and `Google Play Store`.
5. If Google Play Store still displays an old cached verdict, open **WebUI → Settings → Clear Data Play Store** and re-check.

---

## Open-Source Components & Credits

This module integrates and orchestrates the following upstream open-source projects:
- **TrickyStoreOSS** (Keystore attestation interception)
- **PlayIntegrityFork** by osm0sis (Play Integrity fingerprint & Play Store spoofing)
- **HMA-OSS** by frknkrc44 (Hide My Applist Zygisk + Companion App)
- **Zygisk Next** by LSPosed Developers
- **Duck-ToolBox / RKP Auto Keybox** (Remote Key Provisioning automation)

---

## Official Community & Support

- **Telegram Release Channel**: [@iamhnk_aio](https://t.me/iamhnk_aio)
- **Telegram Support Group**: [@iamhnk_aio_chat](https://t.me/iamhnk_aio_chat)
