# TestIOS – App .NET MAUI build iOS từ Windows bằng GitHub Actions

```
TestIOS/                    <- project MAUI (.NET 10): iOS (build trên GitHub) + Windows (chạy/debug trong Rider)
.github/workflows/ios.yml   <- pipeline build trên máy macOS của GitHub
scripts/tao-chung-chi.ps1   <- tạo chứng chỉ ký app ngay trên Windows
```

Pipeline có 3 job:

| Job | Khi nào chạy | Cần gì |
|---|---|---|
| `build-simulator` | Mỗi lần push lên `main` | Không cần gì – kiểm tra code build được cho iOS |
| `build-ipa-unsigned` | Mỗi lần push lên `main` | Không cần gì – ra file `TestIOS.ipa` **chưa ký** để cài bằng Sideloadly (miễn phí) |
| `build-ipa` | Bấm **Actions → iOS Build → Run workflow**, tick *Build IPA đã ký* | Apple Developer trả phí + secrets chứng chỉ, profile (giai đoạn 2) |

---

## Giai đoạn 1 – Build thử, chưa cần tài khoản Apple

1. Tạo repo mới trên github.com (ví dụ `TestIOS`).
   - **Public**: phút macOS miễn phí không giới hạn.
   - **Private**: dùng quota 2000 phút/tháng, phút macOS tính x10 (≈ 200 phút macOS, mỗi lần build ~10 phút).
2. Push code lên:
   ```powershell
   git remote add origin https://github.com/<user>/TestIOS.git
   git push -u origin main
   ```
3. Vào tab **Actions** → job `build-simulator` xanh ✅ là code + pipeline đã OK.

### Cài lên iPhone miễn phí (Apple ID thường, app hết hạn sau 7 ngày)

Trên Windows cần: **iTunes** + **iCloud** (bản tải từ apple.com, không dùng bản Microsoft Store) + **Sideloadly** (sideloadly.io).

1. Actions → lần chạy xanh ✅ → mục **Artifacts** → tải `TestIOS-unsigned-ipa-…` → giải nén ra `TestIOS.ipa`.
2. Cắm iPhone vào máy → trên iPhone bấm **Tin cậy**.
3. Mở Sideloadly → kéo `TestIOS.ipa` vào → nhập Apple ID (nên dùng Apple ID phụ) → **Start** → nhập mật khẩu + mã 6 số.
4. iPhone: **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển** → bật (máy khởi động lại).
5. iPhone: **Cài đặt → Cài đặt chung → Quản lý VPN & Thiết bị** → chọn Apple ID → **Tin cậy** → mở app.

Sau 7 ngày app không mở được → cài lại bằng Sideloadly (hoặc bật *Automatic refresh* trong Sideloadly để tự gia hạn qua Wi-Fi).

---

## Giai đoạn 2 – Build IPA đã ký (cần Apple Developer Program 99 USD/năm)

### 2.1 Đăng ký App ID
developer.apple.com → **Certificates, Identifiers & Profiles → Identifiers → +** → App IDs → App
→ Bundle ID **Explicit**, ví dụ `com.tenban.testios`.

Sửa `<ApplicationId>` trong [TestIOS/TestIOS.csproj](TestIOS/TestIOS.csproj) cho trùng.

### 2.2 Tạo chứng chỉ Apple Distribution (trên Windows)
```powershell
.\scripts\tao-chung-chi.ps1 csr -Email "email@cuaban.com" -Name "Ten Ban"
```
→ developer.apple.com → **Certificates → +** → **Apple Distribution** → upload `signing\ios.csr` → tải `distribution.cer`.

```powershell
.\scripts\tao-chung-chi.ps1 p12 -CerFile "$HOME\Downloads\distribution.cer" -Password "dat-mat-khau"
```
→ ra `signing\IOS_P12_BASE64.txt`.

> Giữ kỹ `signing\ios.key` – mất là phải tạo chứng chỉ mới.

### 2.3 Tạo Provisioning Profile
developer.apple.com → **Profiles → +**
- **App Store Connect** (để lên TestFlight/App Store) – khuyên dùng, hoặc
- **Ad Hoc** (cài trực tiếp IPA lên máy đã đăng ký UDID).

Chọn App ID ở 2.1 + chứng chỉ ở 2.2 → tải file `.mobileprovision`.
```powershell
.\scripts\tao-chung-chi.ps1 profile -ProfileFile "$HOME\Downloads\TestIOS_AppStore.mobileprovision"
```

### 2.4 Thêm GitHub Secrets
Repo → **Settings → Secrets and variables → Actions → New repository secret**:

| Secret | Giá trị |
|---|---|
| `IOS_P12_BASE64` | nội dung `signing\IOS_P12_BASE64.txt` |
| `IOS_P12_PASSWORD` | mật khẩu đã đặt ở bước 2.2 |
| `IOS_PROFILE_BASE64` | nội dung `signing\IOS_PROFILE_BASE64.txt` |

### 2.5 Chạy
**Actions → iOS Build → Run workflow** (tick *Build IPA*) → xong tải IPA ở mục **Artifacts**.

---

## Giai đoạn 3 – Tự upload lên TestFlight (tuỳ chọn)

1. appstoreconnect.apple.com → **Apps → +** → tạo app với Bundle ID ở 2.1.
2. **Users and Access → Integrations → App Store Connect API → +** (quyền *App Manager*) → tải file `AuthKey_XXXX.p8` (chỉ tải được 1 lần).
3. Thêm secrets:

| Secret | Giá trị |
|---|---|
| `ASC_KEY_ID` | Key ID (ví dụ `ABC123XYZ`) |
| `ASC_ISSUER_ID` | Issuer ID ở đầu trang API Keys |
| `ASC_PRIVATE_KEY` | toàn bộ nội dung file `.p8` (kể cả dòng BEGIN/END) |

4. Run workflow, tick thêm *Upload lên TestFlight*. Sau ~10–30 phút build hiện trong TestFlight → cài app **TestFlight** trên iPhone để test.

Số build (`ApplicationVersion`) tự lấy theo số lần chạy workflow nên không bị trùng khi upload.

---

## Lỗi hay gặp

| Lỗi | Cách xử lý |
|---|---|
| `This version of .NET for iOS requires Xcode XX` | Đổi `xcode-version` trong workflow sang đúng bản yêu cầu (ví dụ `'26.0'`) |
| Không tìm thấy identity ký | Sai mật khẩu p12, hoặc p12 không tạo bằng script (thiếu `-legacy`) |
| `No valid iOS code signing keys` / profile không khớp | Bundle ID trong csproj ≠ App ID của profile, hoặc profile không chứa chứng chỉ đã dùng |
| Upload báo trùng build number | Tăng `ApplicationDisplayVersion` hoặc chạy lại workflow |
