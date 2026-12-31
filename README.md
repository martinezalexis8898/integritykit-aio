# IntegrityKit AIO (Single Module)

[![Latest Release](https://img.shields.io/badge/release-v1.7.9-blue.svg)](https://github.com/martinezalexis8898/integritykit-aio/releases/latest)
[![Root Managers](https://img.shields.io/badge/Root-KernelSU%20%7C%20KSUN%20%7C%20Magisk%20%7C%20APatch-brightgreen.svg)](#supported-root-managers)
[![Play Integrity](https://img.shields.io/badge/Play%20Integrity-BASIC%20%7C%20DEVICE%20%7C%20STRONG-success.svg)](#features)
[![Telegram Channel](https://img.shields.io/badge/Telegram-@iamhnk__aio-26A5E4.svg?logo=telegram)](https://t.me/iamhnk_aio)

> **Language:** **English** | [Tiếng Việt](README_VI.md)

> **⚠️ Security Warning & Disclaimer**
> Devices with an unlocked bootloader or root access carry inherently higher security risks than unmodified stock devices. **IntegrityKit AIO** is provided solely for Android environment research, Play Integrity & Key Attestation compatibility testing, and app-list privacy management. It does **not** modify third-party application binaries, data, or security logic. By installing or using this module, you acknowledge these risks and assume full responsibility for your device and data.

**IntegrityKit AIO (Single Module)** is an All-in-One Android Integrity, Key Attestation, and App Privacy toolkit for **KernelSU, KernelSU Next, SukiSU Ultra, Magisk, and APatch**. Instead of juggling 5–6 conflicting modules, everything is multiplexed into **one single module card** alongside **Zygisk Next** (or ReZygisk) with a built-in bilingual **WebUI (EN / VI)**, automatic **RKP Keybox provisioning**, and direct **OTA / MMRL updates**.

---

## Screenshots (Real Rooted Android 16 Device)

| 2 Clean Cards | WebUI (7/7 Green) | Play Store 3/3 STRONG | Root Checker (Android 16) |
| :---: | :---: | :---: | :---: |
| <img src="docs/images/01_kernelsu_2cards.png" width="190" alt="2 Module Cards" /> | <img src="docs/images/02_webui_dashboard.png" width="190" alt="WebUI Dashboard" /> | <img src="docs/images/03_play_integrity_3of3_strong.png" width="190" alt="Play Integrity 3/3 Strong" /> | <img src="docs/images/05_root_checker_a16.png" width="190" alt="Root Checker Android 16" /> |

---

## Features

- **True Single-Module Architecture (Only 2 Cards)**: Combines **TrickyStoreOSS v3.1.0** + **PlayIntegrityFork v19** + **HMA-OSS (Zygisk + Companion App)** + **RKP Auto Keybox v1.1** into one clean module via a lightweight freestanding C **Zygisk API v2** multiplexer (`src/zygisk_mux.c`), with zero `fd-leaking` warnings on Zygisk Next 1.5.3.
- **3/3 Play Integrity (`BASIC` + `DEVICE` + `STRONG`) — Including Inside Play Store**: Pre-configured with `Pixel 6a (bluejay)` + `spoofVendingFinger=1`, plus a **26-model Pixel selector (`Pixel 6` → `Pixel 11 Pro Fold`)** directly inside WebUI. Uses native Android `/system/bin/curl` first to avoid musl BusyBox DNS failures.
- **Automatic RKP Keybox Provisioning + Manual `.xml` Import**:
  - Automatically requests a fresh hardware-backed RKP keybox from Google on eligible Android 13+ / KeyMint 2.0+ devices (e.g., Xiaomi 13/14/15, Redmi K60/K70/K80, Redmi Note 12 Turbo / POCO F5, POCO F6, OnePlus 11/12/13) and imports it straight into Tricky Store.
  - For non-RKP devices, WebUI provides **Quick Scan `.xml`** and a native **`/sdcard` folder browser** to import a manual `keybox.xml` with automatic backup.
- **873 Pre-Configured App Privacy Profiles**: Broad global app-list isolation coverage with all **7 HMA app presets + 3 settings presets** enforced automatically, plus a chunked 32 KB `config.json` writer in WebUI (zero `E2BIG` errors).
- **Bundled HMA-OSS Companion App (`org.frknkrc44.hma_oss`)**: Auto-installs after boot if not already present, plus a 1-tap **Open HMA-OSS App** button in WebUI to visually inspect presets or live-toggle newly installed apps without rebooting.
- **Built-in Conflict Detector & Developer Options Toggle**: Automatically marks duplicate modules (`tricky_store`, `playintegrityfix`, `hma_oss_zygisk`, `shamiko`, `nohello`, `integrity_box`, `alwaysstrong`...) for removal and optionally closes Developer Options / USB Debugging on Action.

---

## Supported Root Managers

| Root Manager | Status | Notes |
| --- | --- | --- |
| **KernelSU (KSU)** | Fully Supported | Auto-installs Zygisk Next via `ksud`; native WebUI; `Umount modules by default` built-in. |
| **KernelSU Next / SukiSU Ultra** | Fully Supported | Same `ksud` flow + native WebUI; compatible with SUSFS setups. |
| **Magisk (Official / Kitsune / Alpha)** | Fully Supported | Disable Magisk's built-in Zygisk to use bundled `Zygisk Next`; install **KsuWebUI** to open WebUI. |
| **APatch** | Supported | Auto-installs Zygisk Next via `apd`; **must enable `Exclude modifications`** in APatch Superuser for protected apps, and keep it **OFF** for `Google Play Services` & `Google Play Store`. |

---

## Downloads, OTA & MMRL

| Edition | Default WebUI | Direct Download (`v1.7.9`) | OTA `updateJson` |
| --- | --- | --- | --- |
| **Global English (EN)** | English (EN/VI toggle) | [IntegrityKit-AIO-Single-v1.7.9-EN.zip](https://dl.iamhnk.com/aio/en/IntegrityKit-AIO-Single-v1.7.9-EN.zip) | `https://dl.iamhnk.com/aio/en/update.json` |
| **Vietnamese (VI)** | Tiếng Việt (VI/EN toggle) | [IntegrityKit-AIO-Single-v1.7.9-VN.zip](https://dl.iamhnk.com/aio/vn/IntegrityKit-AIO-Single-v1.7.9-VN.zip) | `https://dl.iamhnk.com/aio/vn/update.json` |

- **GitHub Releases**: https://github.com/martinezalexis8898/integritykit-aio/releases
- **MMRL Custom Repo URL** (*MMRL → Repositories → Add*):
  ```text
  https://dl.iamhnk.com/mmrl/
  ```

---

## Installation Guide

1. **Flash** either the **EN** or **VN** ZIP in KernelSU / KSUN / Magisk / APatch.
   - If your device does not have Zygisk yet, the installer automatically installs **Zygisk Next 1.5.3**.
   - Conflicting modules are automatically marked for removal.
   - *Upgrading from `v1.7.0–v1.7.8`*: Seamless in-place upgrade (module `id` and OTA endpoints remain unchanged; existing `keybox.xml` and app lists are preserved).
2. **Reboot once**.
3. Open your root manager → tap **Action (`▶`)** on the module card (or open **WebUI** and run **Full Action**).
4. **APatch users only**: Open **APatch → Superuser**, enable **`Exclude modifications`** on protected apps, and keep it **disabled** for `Google Play Services` and `Google Play Store`.
5. If Play Store still displays a cached verdict, open **WebUI → Settings → Clear Data Play Store** and re-check.

---

## Open-Source Components & Credits

IntegrityKit AIO integrates and orchestrates the following upstream open-source projects:
- **TrickyStoreOSS** (Keystore attestation interception)
- **PlayIntegrityFork** by osm0sis (Play Integrity fingerprint & Play Store spoofing)
- **HMA-OSS** by frknkrc44 (Hide My Applist Zygisk + Companion App)
- **Zygisk Next** by LSPosed Developers
- **Duck-ToolBox / RKP Auto Keybox** (Remote Key Provisioning automation)

---

## Official Community & Support

- **Telegram Release Channel**: [@iamhnk_aio](https://t.me/iamhnk_aio)
- **Telegram Support Group**: [@iamhnk_aio_chat](https://t.me/iamhnk_aio_chat)
