# VN Banking & VNeID Hide AIO (Single Module)

[![Phiên bản mới nhất](https://img.shields.io/badge/release-v1.7.8-blue.svg)](https://dl.iamhnk.com/aio/vn/update.json)
[![Hỗ trợ Root](https://img.shields.io/badge/Root-KernelSU%20%7C%20KSUN%20%7C%20Magisk%20%7C%20APatch-brightgreen.svg)](#phần-mềm-root-hỗ-trợ)
[![Play Integrity](https://img.shields.io/badge/Play%20Integrity-3%2F3%20STRONG-success.svg)](#tính-năng-nổi-bật)
[![Telegram](https://img.shields.io/badge/Telegram-@iamhnk__aio-26A5E4.svg?logo=telegram)](https://t.me/iamhnk_aio)

> **Ngôn ngữ:** [English](README.md) | **Tiếng Việt**

**VN Banking & VNeID Hide AIO (Single Module)** là giải pháp ẩn root và pass Play Integrity **All-in-One gộp toàn bộ vào 1 thẻ module duy nhất** (chạy cùng **Zygisk Next** hoặc **ReZygisk**), thiết kế tối ưu cho cộng đồng **Xiaomi / Redmi / POCO (HyperOS / MIUI)** và người dùng Android root cần sử dụng mượt **VNeID** cùng các ứng dụng ngân hàng Việt Nam & Quốc tế.

---

## Tính năng nổi bật

- **Gộp 1 thẻ duy nhất — không xung đột module**: Tích hợp sẵn **TrickyStoreOSS v3.1.0 + PlayIntegrityFork v19 + HMA-OSS (Zygisk + App) + RKP Auto Keybox v1.1** thông qua bộ ghép Zygisk API v2 (`zygisk_mux.c`), sạch 100% không cảnh báo `fd-leaking` trên Zygisk Next 1.5.3.
- **Đạt 3/3 Play Integrity (`BASIC` + `DEVICE` + `STRONG`) cả trong CH Play**: Khóa mặc định `Pixel 6a (bluejay)` + `spoofVendingFinger=1`, cho phép chọn **26 dòng máy Pixel (`Pixel 6` → `Pixel 11 Pro Fold`)** trực tiếp trong WebUI, dùng `/system/bin/curl` gốc của Android không lo lỗi `wget broken`.
- **Tự xin Keybox RKP từ Google + Nạp `.xml` thủ công**:
  - Các dòng máy đủ điều kiện RKP (Android 13+ / KeyMint 2.0+ như Xiaomi 13/14/15, Redmi K60/K70/K80, Redmi Note 12 Turbo / POCO F5, Redmi Turbo 3/4, POCO F6...) tự động xin Keybox thật và nạp thẳng vào Tricky Store.
  - Máy không hỗ trợ RKP có thể nạp file `keybox.xml` thủ công qua nút **Quét nhanh `.xml`** hoặc **Duyệt `/sdcard`** ngay trong WebUI.
- **Hỗ trợ sẵn 873 app Ngân hàng / VNeID / Tài chính**: VNeID, VCB Digibank, MB Bank, Techcombank, BIDV, VietinBank iPay, ACB, VPBank NEO, MyVIB, LPBank Plus, MoMo, ZaloPay, cùng hệ thống ngân hàng Ấn Độ, Pakistan, Đông Nam Á, Quốc tế — tự động bật đủ **7 app presets + 3 settings presets**.
- **Tích hợp sẵn App HMA-OSS (`org.frknkrc44.hma_oss`)**: Tự cài sau khi khởi động nếu máy chưa có, kèm nút **Mở App HMA-OSS** trong WebUI giúp kiểm tra trực quan hoặc bật ẩn cho app mới cài (`Force stop and launch`) ăn ngay không cần reboot.
- **WebUI song ngữ VI / EN & Tự đóng Developer Options**: Tự tắt Chế độ nhà phát triển / USB Debugging khi bấm Action, tự phát hiện và dọn module xung đột, hỗ trợ **cập nhật OTA trực tiếp**.

---

## Phần mềm Root hỗ trợ

- **KernelSU (gốc)** & **KernelSU Next / SukiSU Ultra**: Hỗ trợ đầy đủ 100%, tự cài Zygisk Next qua `ksud`, mở WebUI trực tiếp.
- **Magisk (Gốc / Kitsune / Alpha)**: Tắt Zygisk mặc định của Magisk để dùng `Zygisk Next` đi kèm; cài thêm **KsuWebUI** nếu muốn mở WebUI.
- **APatch**: Hỗ trợ tự cài Zygisk Next qua `apd`; lưu ý vào **APatch → Superuser** bật **`Exclude modifications`** cho `VNeID` + các app ngân hàng, và **tắt** cho `Google Play Services` & `Google Play Store`.

---

## Tải về & Cập nhật OTA

- **Bản Tiếng Việt (`v1.7.8`)**: [VN-Banking-Hide-AIO-Single-v1.7.8.zip](https://dl.iamhnk.com/aio/vn/VN-Banking-Hide-AIO-Single-v1.7.8.zip)
- **Bản Tiếng Anh Global (`v1.7.8`)**: [Global-Banking-Hide-AIO-Single-v1.7.8-EN.zip](https://dl.iamhnk.com/aio/en/Global-Banking-Hide-AIO-Single-v1.7.8-EN.zip)
- **Kho MMRL**: Thêm `https://dl.iamhnk.com/mmrl/` vào app MMRL để cài và cập nhật 1 chạm.

---

## Hướng dẫn nhanh

1. Flash file `.zip` trong KernelSU / KSUN / Magisk / APatch → **Khởi động lại máy 1 lần**.
2. Bấm nút **Action (`▶`)** trên thẻ module (hoặc mở **WebUI** → bấm **Chạy toàn bộ**).
3. Nếu CH Play vẫn hiển thị kết quả cũ do cache → vào **WebUI → Tùy chọn → Clear Data Play Store** rồi kiểm tra lại.
4. Khi cài thêm app ngân hàng mới → vào **WebUI → Quản lý App** tích chọn rồi bấm **Lưu & Đồng bộ**, hoặc bấm **Mở App HMA-OSS** để bật trực tiếp ăn ngay.

---

## Kênh chính thức & Hỗ trợ

- **Kênh phát hành Telegram**: [@iamhnk_aio](https://t.me/iamhnk_aio)
- **Nhóm hỗ trợ Telegram**: [@iamhnk_aio_chat](https://t.me/iamhnk_aio_chat)
