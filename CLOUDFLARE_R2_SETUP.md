# Hướng dẫn cấu hình Cloudflare R2 OTA cho `iamhnk.com`

Module `v1.7.0` (cả bản **VN** và **Global EN**) đã gắn sẵn trường `updateJson` trong `module.prop`:
- Bản Tiếng Việt: `https://iamhnk.com/aio/vn/update.json`
- Bản Tiếng Anh (Global): `https://iamhnk.com/aio/en/update.json`

## Bước 1: Tạo Bucket R2 & gắn tên miền `iamhnk.com` (chỉ làm 1 lần)
1. Đăng nhập **Cloudflare Dashboard** → mục **R2 Object Storage** → bấm **Create bucket** (ví dụ đặt tên: `iamhnk-releases`, location: `APAC` cho tốc độ nhanh nhất ở VN/Châu Á).
2. Vào bucket vừa tạo → tab **Settings** → mục **Public access / Custom Domains** → bấm **Connect Domain**.
3. Nhập `iamhnk.com` (nếu `iamhnk.com` đã gắn web chính thì dùng subdomain như `dl.iamhnk.com` và truyền `-Domain "dl.iamhnk.com"` khi build). Cloudflare sẽ tự tạo bản ghi DNS & SSL HTTPS.

## Bước 2: Đẩy bản phát hành lên R2 (1 lệnh)
Cách 1 — Dùng script tự động (khuyên dùng):
```powershell
npm install -g wrangler
wrangler login
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "F:\Final\Android-hide-root\scripts\Publish-R2.ps1" -BucketName "iamhnk-releases"
```

Cách 2 — Kéo thả trực tiếp trên trình duyệt:
- Mở bucket `iamhnk-releases` trên Cloudflare Dashboard → kéo thả thư mục `aio/` nằm trong `F:\Final\Android-hide-root\release-r2\` vào gốc bucket.

## Bước 3: Kiểm tra link OTA hoạt động
Mở trình duyệt hoặc chạy `curl`:
- `https://iamhnk.com/aio/vn/update.json`
- `https://iamhnk.com/aio/en/update.json`

Nếu trả về JSON có `version`, `versionCode`, `zipUrl`, `changelog` là **Magisk / KernelSU / KernelSU-Next** sẽ tự hiện nút **Cập nhật (Update)** mỗi khi bạn tăng `versionCode` (ví dụ `171`, `180`...) và chạy lại:
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "F:\Final\Android-hide-root\scripts\Build-SingleModuleV17.ps1" -Version "v1.7.1" -VersionCode 171
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "F:\Final\Android-hide-root\scripts\Publish-R2.ps1" -BucketName "iamhnk-releases"
```
