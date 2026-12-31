# IntegrityKit AIO (Single Module)

[![Phiên bản mới nhất](https://img.shields.io/badge/release-v1.7.9-blue.svg)](https://github.com/martinezalexis8898/integritykit-aio/releases/latest)
[![Hỗ trợ Root](https://img.shields.io/badge/Root-KernelSU%20%7C%20KSUN%20%7C%20Magisk%20%7C%20APatch-brightgreen.svg)](#phần-mềm-root-hỗ-trợ)
[![Play Integrity](https://img.shields.io/badge/Play%20Integrity-3%2F3%20STRONG-success.svg)](#tính-năng-nổi-bật)
[![Telegram](https://img.shields.io/badge/Telegram-@iamhnk__aio-26A5E4.svg?logo=telegram)](https://t.me/iamhnk_aio)

> **Ngôn ngữ:** [English](README.md) | **Tiếng Việt**

> **⚠️ Cảnh báo bảo mật & Miễn trừ trách nhiệm**
> Thiết bị đã mở khóa bootloader hoặc cấp quyền root luôn tiềm ẩn rủi ro bảo mật cao hơn thiết bị nguyên bản. **IntegrityKit AIO** chỉ là công cụ phục vụ nghiên cứu, quản lý môi trường Android, kiểm thử tương thích Play Integrity / Key Attestation và bảo vệ quyền riêng tư danh sách ứng dụng; **không** chỉnh sửa dữ liệu hay cơ chế bảo mật của ứng dụng bên thứ ba. Người dùng tự cân nhắc và tự chịu hoàn toàn trách nhiệm khi cài đặt và sử dụng.

**IntegrityKit AIO (Single Module)** là bộ công cụ All-in-One gộp toàn bộ thành phần kiểm thử **Play Integrity, Key Attestation, RKP Keybox và App Privacy (HMA-OSS)** vào **1 thẻ module duy nhất** (chạy cùng **Zygisk Next** hoặc **ReZygisk**), hỗ trợ **KernelSU / KSUN / SukiSU Ultra / Magisk / APatch** với WebUI song ngữ VI/EN và cập nhật OTA trực tiếp.

---

## Ảnh thực tế trên thiết bị thật (Root Android 16)

| Chỉ 2 thẻ gọn gàng | WebUI xanh 7/7 | CH Play 3/3 STRONG | Root Checker (Android 16) |
| :---: | :---: | :---: | :---: |
| <img src="docs/images/01_kernelsu_2cards.png" width="190" alt="2 thẻ module" /> | <img src="docs/images/02_webui_dashboard.png" width="190" alt="WebUI 7/7 xanh" /> | <img src="docs/images/03_play_integrity_3of3_strong.png" width="190" alt="CH Play 3/3 Strong" /> | <img src="docs/images/05_root_checker_a16.png" width="190" alt="Root Checker Android 16" /> |

---

## Tính năng nổi bật

- **Gộp 1 thẻ duy nhất — không xung đột module**: Tích hợp sẵn **TrickyStoreOSS v3.1.0 + PlayIntegrityFork v19 + HMA-OSS (Zygisk + App) + RKP Auto Keybox v1.1** qua bộ ghép C thuần **Zygisk API v2** (`src/zygisk_mux.c`), sạch không cảnh báo `fd-leaking` trên Zygisk Next 1.5.3.
- **Đạt 3/3 Play Integrity (`BASIC` + `DEVICE` + `STRONG`) cả trong CH Play**: Khóa mặc định `Pixel 6a (bluejay)` + `spoofVendingFinger=1`, cho phép chọn **26 dòng máy Pixel (`Pixel 6` → `Pixel 11 Pro Fold`)** trong WebUI và ưu tiên dùng `/system/bin/curl` gốc của Android (không bị lỗi `wget broken`).
- **Tự xin Keybox RKP từ Google + Nạp `.xml` thủ công**:
  - Máy Android 13+ / KeyMint 2.0+ đủ điều kiện RKP tự động xin Keybox nạp thẳng vào Tricky Store.
  - Máy không hỗ trợ RKP có thể nạp file `keybox.xml` thủ công bằng **Quét nhanh `.xml`** hoặc **Duyệt `/sdcard`** ngay trong WebUI.
- **873 cấu hình App Privacy + Cài sẵn App HMA-OSS**: Tự động áp đủ **7 app presets + 3 settings presets**, ghi `config.json` chia mảnh 32 KB chống lỗi `E2BIG`, tự cài ứng dụng `HMA-OSS` sau khi boot kèm nút **Mở App HMA-OSS** trên WebUI.
- **Tự dọn module xung đột & Tự đóng Developer Options**: Tự đánh dấu gỡ module trùng chức năng, tùy chọn tự tắt Chế độ nhà phát triển / USB Debugging khi bấm Action.

---

## Phần mềm Root hỗ trợ

- **KernelSU (gốc)** & **KernelSU Next / SukiSU Ultra**: Hỗ trợ đầy đủ 100%, tự cài Zygisk Next qua `ksud`, mở WebUI trực tiếp.
- **Magisk (Gốc / Kitsune / Alpha)**: Tắt Zygisk mặc định của Magisk để dùng `Zygisk Next` đi kèm; cài thêm **KsuWebUI** nếu muốn mở WebUI.
- **APatch**: Hỗ trợ tự cài Zygisk Next qua `apd`; lưu ý vào **APatch → Superuser** bật **`Exclude modifications`** cho các app cần bảo vệ, và **tắt** cho `Google Play Services` & `Google Play Store`.

---

## Tải về, OTA & MMRL

- **Bản Tiếng Việt (`v1.7.9`)**: [IntegrityKit-AIO-Single-v1.7.9-VN.zip](https://dl.iamhnk.com/aio/vn/IntegrityKit-AIO-Single-v1.7.9-VN.zip)
- **Bản Tiếng Anh Global (`v1.7.9`)**: [IntegrityKit-AIO-Single-v1.7.9-EN.zip](https://dl.iamhnk.com/aio/en/IntegrityKit-AIO-Single-v1.7.9-EN.zip)
- **GitHub Releases**: https://github.com/martinezalexis8898/integritykit-aio/releases
- **Kho MMRL**: Thêm `https://dl.iamhnk.com/mmrl/` vào app MMRL để cài và cập nhật 1 chạm.

---

## Hướng dẫn nhanh

1. Flash file `.zip` trong KernelSU / KSUN / Magisk / APatch → **Khởi động lại máy 1 lần**. *(Máy đang ở `v1.7.0–v1.7.8` nâng cấp đè trực tiếp qua OTA, không bị mất `keybox.xml` hay tạo thẻ trùng).*
2. Bấm nút **Action (`▶`)** trên thẻ module (hoặc mở **WebUI** → bấm **Chạy toàn bộ**).
3. Nếu CH Play vẫn hiển thị kết quả cũ do cache → vào **WebUI → Tùy chọn → Clear Data Play Store** rồi kiểm tra lại.

---

## Kênh chính thức & Hỗ trợ

- **Kênh phát hành Telegram**: [@iamhnk_aio](https://t.me/iamhnk_aio)
- **Nhóm hỗ trợ Telegram**: [@iamhnk_aio_chat](https://t.me/iamhnk_aio_chat)
