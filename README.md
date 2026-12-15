<div align="center">
  <img src="assets/icon/wallet_logo.png" alt="Your Wallet Logo" width="120" />
  <h1>Your Wallet</h1>
  <p><strong>Ứng dụng quản lý tài chính và chi tiêu cá nhân thông minh trên nền tảng Flutter &amp; Firebase</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Dart-%5E3.13.4-0175C2?logo=dart&logoColor=white" alt="Dart" />
    <img src="https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore%20%7C%20Storage-FFCA28?logo=firebase&logoColor=black" alt="Firebase" />
    <img src="https://img.shields.io/badge/State%20Management-Provider-00BFA5" alt="Provider" />
    <img src="https://img.shields.io/badge/Routing-GoRouter-6200EA" alt="GoRouter" />
    <img src="https://img.shields.io/badge/UI%20Design-Figma-F24E1E?logo=figma&logoColor=white" alt="Figma" />
  </p>

  <p>
    <a href="#giới-thiệu">Giới thiệu</a> •
    <a href="#ảnh-chụp-màn-hình">Ảnh màn hình</a> •
    <a href="#tính-năng-chi-tiết">Tính năng</a> •
    <a href="#kiến-trúc--cơ-sở-dữ-liệu">Kiến trúc &amp; Firestore</a> •
    <a href="#công-nghệ-sử-dụng">Công nghệ</a> •
    <a href="#cấu-trúc-thư-mục">Cấu trúc</a> •
    <a href="#hướng-dẫn-cài-đặt--chạy-dự-án">Cài đặt</a> •
    <a href="#kiểm-thử--build">Kiểm thử</a> •
    <a href="#thành-viên-thực-hiện">Thành viên</a> •
    <a href="#hướng-phát-triển">Hướng phát triển</a>
  </p>
</div>

---

## Giới thiệu

**Your Wallet** là ứng dụng di động giúp người dùng ghi chép thu chi hằng ngày, quản lý đồng thời nhiều nguồn ví, kiểm soát ngân sách theo từng danh mục/tháng, lưu giữ ảnh khoảnh khắc chi tiêu và theo dõi biểu đồ thống kê tài chính theo thời gian thực.

Ứng dụng được phát triển bằng **Flutter** kết hợp hệ sinh thái **Firebase** (Authentication, Cloud Firestore, Firebase Storage), hỗ trợ đồng bộ dữ liệu tức thì và giao diện **Light / Dark Mode** linh hoạt theo từng tài khoản.

- **Thiết kế UI/UX (Figma)**: [Ứng dụng Quản Lí Chi Tiêu](https://www.figma.com/design/QEtNsFrLRx8mHoXft177r8/%E1%BB%A8ng-d%E1%BB%A5ng-Qu%E1%BA%A3n-L%C3%AD-Chi-Ti%C3%AAu?node-id=1-4&t=ZqDZqEQo8EK8HarE-1)
- **Repository**: [Baro-ctrl/BTL_Your_Wallet](https://github.com/Baro-ctrl/BTL_Your_Wallet)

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
  - Hiển thị **Tổng chi hôm nay** và dải **Khoảnh khắc hôm nay** (xem nhanh các ảnh chụp trong ngày và mở thẳng chi tiết giao dịch khi chạm vào).
  - **Tiện ích nhanh**: truy cập trực tiếp Ví, Danh mục, Ngân sách, Tổng kết và Lịch sử giao dịch.

### 3. Ghi chép, Lưu ảnh khoảnh khắc & Lịch sử giao dịch

- **Thêm giao dịch (`AddExpenseScreen`)**:
  - Phân loại **Chi tiêu / Thu nhập**, chọn danh mục, ví thanh toán, ngày giờ, tên món và ghi chú.
  - Cập nhật số dư ví nguyên tử qua **Firestore Transaction** (`TransactionProvider.addTransactionWithWalletUpdate`).
  - Hỗ trợ chụp ảnh từ Camera hoặc chọn từ Thư viện (`MomentImageService`): ưu tiên upload lên **Firebase Storage** và tự động fallback sang lưu đường dẫn cục bộ nếu Storage chưa được kích hoạt.
- **Chi tiết & Chỉnh sửa giao dịch (`TransactionDetailScreen`)**: xem đầy đủ thông tin, ảnh khoảnh khắc, chỉnh sửa hoặc xóa giao dịch (tự động hoàn lại số dư ví).
- **Lịch sử giao dịch (`TransactionListScreen`)**:
  - Gom nhóm giao dịch theo từng ngày kèm tổng thu/chi trong ngày.
  - Lọc linh hoạt theo **Tháng**, **Tất cả / Thu / Chi** và **Danh mục**.

### 4. Quản lý Ví & Danh mục

- **Quản lý ví (`WalletsScreen`)**:
  - Tạo mới, chỉnh sửa tên, loại ví (_Tiền mặt_, _Ngân hàng_, _Ví điện tử_, _Ví khác_), cập nhật số dư ví trực tiếp, đặt ví mặc định và xóa ví.
- **Quản lý danh mục (`CategoriesScreen`)**:
  - Khởi tạo sẵn bộ danh mục Thu/Chi mặc định khi tạo tài khoản (`DefaultDataService`), đồng thời cho phép thêm hoặc xóa danh mục tùy chỉnh.

### 5. Ngân sách, Tổng kết & Thông báo cục bộ

- **Đặt ngân sách (`SetBudgetScreen`)**:
  - Thiết lập mục tiêu chi tiêu tổng cho từng tháng (`monthly_budget_totals`) và hạn mức riêng cho từng danh mục (`budgets`).
  - Khi chọn danh mục **Khác**, hỗ trợ đặt **tên hiển thị tùy chỉnh theo tháng** (ví dụ: _Du lịch_) nhưng vẫn giữ nguyên bản chất thuộc danh mục **Khác** để mọi giao dịch **Khác** trong tháng đó được cộng dồn chính xác và đồng bộ tên hiển thị trên Trang chủ, Lịch sử giao dịch, Lịch chi tiêu.
  - Chỉnh sửa hạn mức hoặc xóa ngân sách đã đặt kèm hộp thoại xác nhận.
- **Cảnh báo & Nhắc nhở (`LocalNotificationService`, `NotificationScreen`)**:
  - Tự động gửi thông báo cục bộ và lưu lịch sử thông báo khi chi tiêu danh mục đạt **90%** hoặc **vượt hạn mức**.
  - Bật/tắt nhắc nhở ghi chép giao dịch hằng ngày lúc **20:00** trong Hồ sơ cá nhân.

### 6. Lịch chi tiêu, Thống kê & Tổng kết tháng

- **Lịch chi tiêu (`CalendarScreen`)**:
  - Lịch tháng trực quan đánh dấu các ngày có giao dịch và ngày có ảnh khoảnh khắc.
  - Hiển thị thu/chi của ngày được chọn, dải **Khoảnh khắc trong ngày**, danh sách giao dịch và **Xem bảng trượt** (`DraggableScrollableSheet`).
- **Thống kê (`StatisticScreen`)**: biểu đồ tròn tỷ trọng chi tiêu theo danh mục và biểu đồ cột thu/chi theo ngày trong tháng.
- **Tổng kết tháng (`MonthSummaryScreen`)**: tổng hợp thu nhập, chi tiêu, số dư ròng và đánh giá trạng thái ngân sách từng danh mục (`MonthSummaryLogic`).

### 7. Giao diện Sáng / Tối (Light & Dark Mode)

- Chuyển đổi trực tiếp trong Hồ sơ cá nhân (`ThemeController`), tự động lưu cấu hình riêng cho từng tài khoản người dùng qua `SharedPreferences`.
- Light Mode sử dụng nền xanh pastel `#EAF3FF`; Dark Mode sử dụng nền tối `#111827` và bề mặt thẻ `#1F2937`.

---

## Kiến trúc & Cơ sở dữ liệu

### Luồng điều hướng & Tầng ứng dụng

- **Định tuyến (`AppRouter` - `go_router`)**:
  - Tự động lắng nghe `FirebaseAuth.instance.authStateChanges()` qua `AuthRouterNotifier` để bảo vệ các route riêng tư và điều hướng người dùng đã đăng nhập vào `/home`.
  - Thanh điều hướng 5 nút dùng chung (`AppBottomNav`): **Trang chủ**, **Lịch**, **Thêm giao dịch** (nút nổi trung tâm), **Thống kê**, **Hồ sơ**.
- **Tổ chức tầng dữ liệu**:
  - `UI (Screens / Widgets)` → `Providers (TransactionProvider, ExpenseProvider)` → `Repositories (TransactionRepository)` & `Services` → `Firebase (Auth / Firestore / Storage)` & `Local Storage`.

### Cấu trúc Cloud Firestore

Mỗi người dùng có nhánh dữ liệu riêng biệt dưới `users/{uid}`:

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

## Công nghệ sử dụng

| Nhóm                  | Công nghệ / Package                                                     | Phiên bản                         | Mục đích                                          |
| :-------------------- | :---------------------------------------------------------------------- | :-------------------------------- | :------------------------------------------------ |
| Framework             | Flutter & Dart SDK                                                      | `^3.13.4`                         | Xây dựng ứng dụng đa nền tảng                     |
| State Management      | `provider`                                                              | `^6.1.5+1`                        | Quản lý trạng thái giao dịch & chi tiêu           |
| Điều hướng            | `go_router`                                                             | `^18.1.1`                         | Định tuyến declarative & Auth guard               |
| Firebase              | `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage` | `^5.1.0` / `^7.x` / `^14.0.1`     | Xác thực, CSDL thời gian thực & lưu trữ ảnh       |
| Đăng nhập mở rộng     | `google_sign_in`, `pinput`                                              | `^7.2.0` / `^6.0.2`               | Google Sign-In & nhập mã OTP                      |
| Media & Lưu trữ       | `image_picker`, `path_provider`, `path`, `shared_preferences`           | `^1.1.2` / `^2.x`                 | Chụp/chọn ảnh & lưu cài đặt cục bộ                |
| Thông báo & Thời gian | `flutter_local_notifications`, `timezone`, `flutter_timezone`, `intl`   | `^23.0.1` / `^0.11.2` / `^0.20.3` | Thông báo định kỳ, cảnh báo & định dạng ngày/tiền |
| Công cụ phát triển    | `flutter_lints`, `flutter_launcher_icons`                               | `^6.0.0` / `^0.14.3`              | Kiểm tra chuẩn code & sinh launcher icon          |

---

## Cấu trúc thư mục

```text
BTL_Your_Wallet/
├── android/                  # Cấu hình Android (Manifest, Gradle, google-services.json, Adaptive Icons)
├── ios/                      # Cấu hình iOS (Info.plist, AppIcon)
├── assets/
│   └── icon/                 # Logo ứng dụng (wallet_logo.png, wallet_logo_foreground.png)
├── lib/
│   ├── app/                  # AppRouter & AuthRouterNotifier
│   ├── models/               # TransactionModel, CategoryModel
│   ├── providers/            # TransactionProvider, ExpenseProvider
│   ├── repositories/         # TransactionRepository
│   ├── screens/              # Toàn bộ màn hình xác thực, tài chính, thống kê & hồ sơ
│   ├── services/             # AuthService, PhoneOtpService, LocalNotificationService, MomentImageService, MonthSummaryLogic, ThemeController, DefaultDataService
│   ├── theme/                # AppColors, AppTheme, YourWalletThemes
│   ├── widgets/              # AppBottomNav, FinanceCard, FinanceTitle, MomentImage, ...
│   ├── firebase_options.dart # Cấu hình Firebase cho các nền tảng
│   └── main.dart             # Điểm khởi chạy ứng dụng
├── test/                     # Unit test & Widget test
├── storage.rules             # Quy tắc bảo mật Firebase Storage
└── pubspec.yaml              # Khai báo dependencies & cấu hình launcher icons
```

---

## Hướng dẫn cài đặt & Chạy dự án

### 1. Yêu cầu môi trường

- **Flutter SDK** (Dart SDK `^3.13.4`)
- **Android Studio** / **Xcode** hoặc thiết bị thật / máy ảo Android có **Google Play Services**
- **Git**

### 2. Tải mã nguồn và cài đặt thư viện

```bash
git clone https://github.com/Baro-ctrl/BTL_Your_Wallet.git
cd BTL_Your_Wallet
flutter pub get
```

### 3. Cấu hình Firebase

1. Tạo hoặc sử dụng project Firebase và đặt file `google-services.json` vào `android/app/google-services.json` (và `GoogleService-Info.plist` cho iOS nếu build iOS).
2. Trong **Firebase Console → Authentication → Sign-in method**, bật các phương thức:
   - **Email/Password**
   - **Google**
   - **Phone** _(nếu test OTP trên gói Spark miễn phí, cấu hình thêm số test tại mục **Phone numbers for testing**)_
3. Thêm **SHA-1** và **SHA-256** của keystore máy phát triển vào **Project settings → Your apps (`com.example.chi_tieu`) → Add fingerprint**, sau đó tải lại `google-services.json` để sử dụng **Google Sign-In** và **Phone OTP**.
4. Bật **Cloud Firestore** và **Firebase Storage**, sau đó deploy quy tắc bảo mật Storage để đồng bộ ảnh khoảnh khắc giữa các thiết bị:
   ```bash
   firebase deploy --only storage
   ```

### 4. Chạy ứng dụng

```bash
flutter run
```

---

## Kiểm thử & Build

### Phân tích tĩnh & Chạy Unit / Widget Test

```bash
# Kiểm tra lỗi cú pháp & lint
flutter analyze --no-pub

# Chạy toàn bộ bộ test (bottom_nav_test, month_summary_logic_test, transaction_model_test, widget_test)
flutter test --no-pub
```

### Build file cài đặt Android (APK)

```bash
flutter build apk --release
```

### Sinh lại Launcher Icon (khi thay đổi logo trong `assets/icon/`)

```bash
dart run flutter_launcher_icons
```

---

## Thành viên thực hiện

| Thành viên           | Nhánh phát triển | Module phụ trách chính                                                                                            |
| :------------------- | :--------------- | :---------------------------------------------------------------------------------------------------------------- |
| **Bùi Châu Gia Bảo** | `Gia-Bao`        | Đặt ngân sách, Tổng kết tháng, Thông báo cục bộ (cảnh báo 90% &amp; nhắc nhở hằng ngày), Tích hợp &amp; giao diện |
| **Huỳnh Minh Thông** | `Minh-Thong`     | Trang chủ, Quản lý ví, Lịch chi tiêu, Lịch sử giao dịch, Thêm giao dịch &amp; đồng bộ ảnh khoảnh khắc             |
| **Nguyễn Tấn Đạt**   | `Tan-Dat`        | Xác thực tài khoản (Email/Google/Phone OTP), Đổi/Quên mật khẩu, Dark Mode &amp; Điều hướng                        |

---

## Hướng phát triển

- [ ] Xuất báo cáo thu chi định kỳ ra file **CSV / PDF**.
- [ ] Hỗ trợ **giao dịch định kỳ tự động** (tiền nhà, điện nước, đăng ký dịch vụ).
- [ ] Quét hóa đơn tự động bằng **OCR / AI** để điền nhanh số tiền và danh mục.
- [ ] Hỗ trợ đa tiền tệ và đồng bộ tỷ giá theo thời gian thực.
- [ ] Widget màn hình chính (Home Screen Widget) để xem nhanh số dư và chi tiêu trong ngày.
      h7
