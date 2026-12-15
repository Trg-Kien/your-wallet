<div align="center">
  <img src="assets/icon/wallet_logo.png" alt="Your Wallet Logo" width="120" />
  <h1>Your Wallet</h1>
  <p><strong>Ứng dụng quản lý tài chính và chi tiêu cá nhân trên nền tảng Flutter, Firebase &amp; Vercel</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Dart-%5E3.13.4-0175C2?logo=dart&logoColor=white" alt="Dart" />
    <img src="https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?logo=firebase&logoColor=black" alt="Firebase" />
    <img src="https://img.shields.io/badge/Vercel-Web%20%2B%20API-000000?logo=vercel&logoColor=white" alt="Vercel" />
    <img src="https://img.shields.io/badge/State%20Management-Provider-00BFA5" alt="Provider" />
    <img src="https://img.shields.io/badge/Routing-GoRouter-6200EA" alt="GoRouter" />
  </p>

  <p>
    <a href="#giới-thiệu">Giới thiệu</a> •
    <a href="#ảnh-chụp-màn-hình">Ảnh màn hình</a> •
    <a href="#tính-năng-chi-tiết">Tính năng</a> •
    <a href="#kiến-trúc--cơ-sở-dữ-liệu">Kiến trúc &amp; API</a> •
    <a href="#cấu-trúc-thư-mục">Cấu trúc</a> •
    <a href="#hướng-dẫn-cài-đặt--chạy-dự-án">Cài đặt</a> •
    <a href="#kiểm-thử--triển-khai">Kiểm thử &amp; Deploy</a> •
    <a href="#tác-giả">Tác giả</a>
  </p>
</div>

---

## Giới thiệu

**Your Wallet** (`chi_tieu`) là dự án cá nhân giúp ghi chép thu chi hằng ngày, quản lý đồng thời nhiều nguồn ví, kiểm soát ngân sách theo từng danh mục/tháng, lưu giữ ảnh khoảnh khắc chi tiêu, quét hóa đơn AI OCR và theo dõi biểu đồ thống kê tài chính theo thời gian thực.

Dự án kết hợp **Flutter** (Web & Android), hệ sinh thái **Firebase** (Authentication, Cloud Firestore, Security Rules) và **Vercel** (deploy hợp nhất Flutter Web FE cùng Serverless Functions `/api/*` BE trong cùng 1 project), hỗ trợ giao diện **Light / Dark Mode** linh hoạt theo từng tài khoản.

- **Web App (Production)**: [your-wallet-theta.vercel.app](https://your-wallet-theta.vercel.app)
- **Repository**: [Trg-Kien/your-wallet](https://github.com/Trg-Kien/your-wallet)
- **Firebase Project**: `your-wallet-tgkien` (Web & Android)

---

## Ảnh chụp màn hình

### Chế độ Sáng (Light Mode)

| Trang chủ | Thêm giao dịch (AI OCR) | Lịch chi tiêu | Thống kê chi tiêu | Ngân sách &amp; Tài chính |
| :-------: | :---------------------: | :-----------: | :---------------: | :-----------------------: |
| <img src="docs/screenshots/Lightmode.png" alt="Trang chủ Light Mode" width="180" /> | <img src="docs/screenshots/Add-light.png" alt="Thêm giao dịch Light Mode" width="180" /> | <img src="docs/screenshots/Schedule-light.png" alt="Lịch chi tiêu Light Mode" width="180" /> | <img src="docs/screenshots/Static-light.png" alt="Thống kê Light Mode" width="180" /> | <img src="docs/screenshots/Finance-light.png" alt="Ngân sách Light Mode" width="180" /> |

| Quản lý ví | Lịch sử giao dịch | Tổng kết tháng | Thông báo | Hồ sơ cá nhân |
| :--------: | :---------------: | :------------: | :-------: | :-----------: |
| <img src="docs/screenshots/Wallet-light.png" alt="Quản lý ví Light Mode" width="180" /> | <img src="docs/screenshots/History-pay-light.png" alt="Lịch sử giao dịch Light Mode" width="180" /> | <img src="docs/screenshots/Summary-light.png" alt="Tổng kết tháng Light Mode" width="180" /> | <img src="docs/screenshots/Noti-light.png" alt="Thông báo Light Mode" width="180" /> | <img src="docs/screenshots/User-light.png" alt="Hồ sơ cá nhân Light Mode" width="180" /> |

### Chế độ Tối (Dark Mode)

| Trang chủ | Thêm giao dịch (AI OCR) | Lịch chi tiêu | Thống kê chi tiêu | Ngân sách &amp; Tài chính |
| :-------: | :---------------------: | :-----------: | :---------------: | :-----------------------: |
| <img src="docs/screenshots/Darkmode.png" alt="Trang chủ Dark Mode" width="180" /> | <img src="docs/screenshots/Add-dark.png" alt="Thêm giao dịch Dark Mode" width="180" /> | <img src="docs/screenshots/Schedule-dark.png" alt="Lịch chi tiêu Dark Mode" width="180" /> | <img src="docs/screenshots/Static-dark.png" alt="Thống kê Dark Mode" width="180" /> | <img src="docs/screenshots/Finance-dark.png" alt="Ngân sách Dark Mode" width="180" /> |

| Quản lý ví | Lịch sử giao dịch | Tổng kết tháng | Thông báo | Hồ sơ cá nhân |
| :--------: | :---------------: | :------------: | :-------: | :-----------: |
| <img src="docs/screenshots/Wallet-dark.png" alt="Quản lý ví Dark Mode" width="180" /> | <img src="docs/screenshots/History-pay-dark.png" alt="Lịch sử giao dịch Dark Mode" width="180" /> | <img src="docs/screenshots/Summary-dark.png" alt="Tổng kết tháng Dark Mode" width="180" /> | <img src="docs/screenshots/Noti-dark.png" alt="Thông báo Dark Mode" width="180" /> | <img src="docs/screenshots/User-dark.png" alt="Hồ sơ cá nhân Dark Mode" width="180" /> |

---

## Tính năng chi tiết

### 1. Xác thực & Quản lý tài khoản
- **Đa phương thức đăng nhập**:
  - Email & Mật khẩu (`LoginScreen`, `RegisterScreen`).
  - Đăng nhập nhanh bằng tài khoản **Google** (`GoogleSignIn` + `FirebaseAuth`).
  - Đăng nhập, liên kết số điện thoại và đặt lại mật khẩu qua **OTP SMS** (`PhoneLoginScreen`, `OtpScreen`, `PhoneResetPasswordScreen`).
- **Khôi phục mật khẩu**: gửi yêu cầu đặt lại mật khẩu qua Email (`ForgotPasswordScreen`, `ResetPasswordScreen`, `ResetPasswordSuccessScreen`).
- **Hồ sơ cá nhân (`ProfileScreen`, `EditProfileScreen`)**:
  - Thống kê nhanh tổng số giao dịch, số giao dịch có **ảnh đính kèm** và chuỗi ngày ghi chép liên tiếp (**streak**).
  - Chỉnh sửa tên hiển thị, ảnh đại diện và đăng xuất an toàn với hộp thoại xác nhận (`LogoutDialog`).

### 2. Trang chủ & Theo dõi thu chi tức thì
- **Trang chủ (`HomeScreen`)**:
  - Thẻ tổng số dư toàn bộ ví, hiển thị tách biệt **Tổng thu** (xanh lá) và **Tổng chi** (đỏ).
  - Thẻ **Chi tiêu tháng này** kèm thanh tiến độ so với tổng hạn mức ngân sách tháng.
  - Hiển thị **Tổng chi hôm nay** và dải **Khoảnh khắc hôm nay** (xem nhanh ảnh chụp trong ngày và mở thẳng chi tiết giao dịch khi chạm vào).
  - **Tiện ích nhanh**: truy cập trực tiếp Ví, Danh mục, Ngân sách, Tổng kết và Lịch sử giao dịch.

### 3. Ghi chép, Quét hóa đơn OCR & Lịch sử giao dịch
- **Thêm giao dịch (`AddExpenseScreen`)**:
  - Phân loại **Chi tiêu / Thu nhập**, chọn danh mục, ví thanh toán, ngày giờ, tên món và ghi chú.
  - Cập nhật số dư ví nguyên tử qua **Firestore Transaction** (`TransactionProvider.addTransactionWithWalletUpdate`).
  - Hỗ trợ quét hóa đơn (`ReceiptOcrService`) qua proxy backend `/api/ocr-receipt` hoặc trực tiếp khi cấu hình `GEMINI_API_KEY`.
  - Hỗ trợ chụp ảnh từ Camera hoặc chọn từ Thư viện (`MomentImageService`) với fallback lưu cục bộ khi chưa bật Firebase Storage.
- **Chi tiết & Chỉnh sửa giao dịch (`TransactionDetailScreen`)**: xem đầy đủ thông tin, ảnh khoảnh khắc, chỉnh sửa hoặc xóa giao dịch (tự động hoàn lại số dư ví).
- **Lịch sử giao dịch (`TransactionListScreen`)**: gom nhóm theo từng ngày, lọc theo **Tháng**, **Tất cả / Thu / Chi** và **Danh mục**.

### 4. Quản lý Ví & Danh mục
- **Quản lý ví (`WalletsScreen`)**: tạo mới, chỉnh sửa tên, loại ví (_Tiền mặt_, _Ngân hàng_, _Ví điện tử_, _Ví khác_), cập nhật số dư trực tiếp, đặt ví mặc định và xóa ví.
- **Quản lý danh mục (`CategoriesScreen`)**: khởi tạo sẵn bộ danh mục Thu/Chi mặc định (`DefaultDataService`), cho phép thêm hoặc xóa danh mục tùy chỉnh.

### 5. Ngân sách, Tổng kết & Thông báo cục bộ
- **Đặt ngân sách (`SetBudgetScreen`)**: thiết lập mục tiêu chi tiêu tổng theo tháng (`monthly_budget_totals`) và hạn mức từng danh mục (`budgets`), hỗ trợ tên hiển thị tùy chỉnh theo tháng cho danh mục **Khác**.
- **Cảnh báo & Nhắc nhở (`LocalNotificationService`, `NotificationScreen`)**: cảnh báo khi chi tiêu đạt **90%** hoặc **vượt hạn mức**, bật/tắt nhắc ghi chép hằng ngày lúc **20:00** (có guard an toàn trên Web).

### 6. Lịch chi tiêu, Thống kê & Giao diện Sáng / Tối
- **Lịch chi tiêu (`CalendarScreen`)**, **Thống kê (`StatisticScreen`)**, **Tổng kết tháng (`MonthSummaryScreen`)**.
- **Light / Dark Mode (`ThemeController`)**: lưu riêng theo từng tài khoản người dùng qua `SharedPreferences`.

---

## Kiến trúc & Cơ sở dữ liệu

### Tầng ứng dụng & Backend hợp nhất
- **Frontend (Flutter)**: `UI (Screens / Widgets)` → `Providers` → `Repositories` & `Services` (`ApiClientService`, `AuthService`, `ReceiptOcrService`, ...).
- **Backend Serverless (`/api/*` trên Vercel, Node.js ESM)**:
  - `GET /api/health` — Kiểm tra trạng thái hoạt động của dịch vụ.
  - `GET /api/config` — Trả về cấu hình công khai phía client (từ biến môi trường Vercel).
  - `POST /api/budget-summary` — Tính toán tổng hợp ngân sách & trạng thái cảnh báo.
  - `POST /api/ocr-receipt` — Proxy quét hóa đơn OCR (yêu cầu xác thực Firebase ID token và `GEMINI_API_KEY`).

### Cấu trúc Cloud Firestore

```text
users/{uid}
├── wallets/{walletId}                  # Tên ví, loại ví, số dư (balance), mặc định (isDefault)
├── categories/{categoryId}             # Tên, loại (income/expense), icon, màu sắc, isDefault
├── transactions/{transactionId}        # Loại, số tiền, categoryId, categoryName, walletId, title, note, date, imagePath
├── budgets/{categoryId_YYYY_MM}        # Hạn mức theo danh mục & tháng, tên hiển thị (name)
├── monthly_budget_totals/{YYYY_MM}     # Mục tiêu tổng chi tiêu tháng và cờ cảnh báo 90% (notifyAt90)
└── notifications/{notificationId}      # Cảnh báo ngân sách, trạng thái đã đọc (isRead)
```

---

## Cấu trúc thư mục

```text
your-wallet/
├── android/                  # Cấu hình Android (Manifest, Gradle, google-services.json, Adaptive Icons)
├── api/                      # Vercel Serverless Functions (_lib/http.mjs, health, config, budget-summary, ocr-receipt)
├── api_test/                 # Unit & regression tests cho API Node.js (node --test)
├── assets/icon/              # Logo ứng dụng
├── ios/ & web/               # Cấu hình iOS và Web
├── lib/
│   ├── app/                  # AppRouter & AuthRouterNotifier (go_router)
│   ├── models/               # Models dữ liệu
│   ├── providers/            # ChangeNotifier Providers
│   ├── repositories/         # Lớp truy vấn Firestore
│   ├── screens/              # Màn hình chức năng
│   ├── services/             # AuthService, ApiClientService, ReceiptOcrService, LocalNotificationService, ...
│   ├── theme/                # AppColors, AppTheme, YourWalletThemes
│   ├── utils/                # Formatters & helpers
│   ├── widgets/              # Shared UI components
│   ├── firebase_options.dart # Cấu hình Firebase (FlutterFire CLI)
│   └── main.dart             # Entry point
├── scripts/                  # PowerShell automation (verify, build_web, deploy_firebase, deploy_vercel, verify_live)
├── test/                     # Flutter unit & widget tests
├── AGENTS.md                 # Rulebase & quy ước kiến trúc dự án
├── firebase.json             # Cấu hình Firebase Hosting, Firestore & Storage rules
├── firestore.rules           # Security Rules cho Cloud Firestore
├── storage.rules             # Security Rules cho Firebase Storage
├── vercel.json               # Cấu hình build/routing hợp nhất FE + BE trên Vercel
└── pubspec.yaml              # Khai báo dependencies Flutter
```

---

## Hướng dẫn cài đặt & Chạy dự án

### 1. Yêu cầu môi trường
- **Flutter SDK** (Dart SDK `^3.13.4`)
- **Node.js** (cho Vercel Serverless Functions `/api/*` & `node --test`)
- **Firebase CLI**, **FlutterFire CLI**, **Vercel CLI**

### 2. Tải mã nguồn và cài đặt thư viện

```bash
git clone https://github.com/Trg-Kien/your-wallet.git
cd your-wallet
flutter pub get
```

### 3. Cấu hình biến môi trường & Firebase
- Tham khảo `.env.example` để biết các biến môi trường cần thiết trên Vercel (`APP_ENV`, `FIREBASE_PROJECT_ID`, `FIREBASE_AUTH_DOMAIN`, `FIREBASE_STORAGE_BUCKET`, `FIREBASE_WEB_API_KEY`, `GEMINI_MODEL`, `ALLOWED_ORIGIN`, và `GEMINI_API_KEY` nếu bật OCR proxy).
- Nếu đổi sang project Firebase khác, chạy `flutterfire configure` để tạo lại `lib/firebase_options.dart` và `android/app/google-services.json`.

### 4. Chạy ứng dụng cục bộ

```bash
flutter run
```

---

## Kiểm thử & Triển khai

Dự án có sẵn bộ script tự động hóa trong `scripts/`:

```powershell
# Kiểm tra toàn diện cục bộ (flutter analyze, flutter test, node --test, secret-hygiene)
.\scripts\verify.ps1

# Build Flutter Web cho production
.\scripts\build_web.ps1

# Deploy Firestore rules & indexes (thêm -IncludeStorage nếu đã bật Blaze Storage)
.\scripts\deploy_firebase.ps1

# Deploy hợp nhất FE + BE lên Vercel
.\scripts\deploy_vercel.ps1

# Kiểm tra HTTP live sau khi deploy
.\scripts\verify_live.ps1
```

Hoặc chạy thủ công từng bộ kiểm thử:

```bash
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub
node --test api_test/*.test.mjs
```

---

## Tác giả

- **Trg-Kien** — [GitHub @Trg-Kien](https://github.com/Trg-Kien)

---

## Hướng phát triển

- [ ] Kích hoạt Firebase Storage (Blaze) và triển khai `storage.rules` để đồng bộ ảnh khoảnh khắc đa thiết bị.
- [ ] Cấu hình `GEMINI_API_KEY` trên Vercel để bật đầy đủ tính năng quét hóa đơn OCR qua `/api/ocr-receipt`.
- [ ] Xuất báo cáo thu chi định kỳ ra file **CSV / PDF**.
- [ ] Hỗ trợ **giao dịch định kỳ tự động** và đa tiền tệ.
