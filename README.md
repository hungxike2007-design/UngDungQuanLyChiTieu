# Quản Lý Chi Tiêu (`quanlychitieu_app`)

Ứng dụng quản lý chi tiêu cá nhân xây dựng bằng **Flutter** và **Firebase (Cloud Firestore + Firebase Auth)** theo định hướng **Offline-First**, **ghi chép siêu tốc (< 5 giây)** và **đồng bộ đa thiết bị realtime**.

---

## Tính năng nổi bật

- **Xác thực linh hoạt (Firebase Auth)**:
  - Đăng nhập / Đăng ký bằng **Email & Mật khẩu**.
  - Chế độ **Dùng thử ngay (Anonymous Auth)** không cần đăng ký, có thể liên kết sang tài khoản Email sau này mà vẫn giữ nguyên toàn bộ dữ liệu.
  - Tự động khởi tạo dữ liệu mặc định chuẩn Việt Nam (3 ví + 12 danh mục chi + 5 danh mục thu) cho tài khoản mới.
- **Ghi chép siêu tốc (Quick Add < 5 giây)**:
  - Hỗ trợ 3 loại giao dịch: **Chi tiêu**, **Thu nhập** và **Chuyển khoản nội bộ** (không làm sai lệch thống kê thu/chi).
  - Tích hợp **bàn phím máy tính nhanh** (`+ - × ÷ =`, phím tắt `000`) kèm phản hồi rung nhẹ.
  - Gắn ghi chú, thẻ nhãn (`#tags`), cảnh báo nhẹ khi chi vượt số dư ví.
- **Quản lý Ví & Tài khoản**:
  - Hỗ trợ Tiền mặt, Tài khoản ngân hàng, Ví điện tử, Thẻ tín dụng (theo dõi hạn mức còn lại) và Tiết kiệm.
  - Tùy chọn ví cộng vào *Tổng tài sản*, lưu trữ (`archive`) ví cũ mà không làm mất lịch sử giao dịch.
- **Sổ giao dịch thông minh**:
  - Nhóm giao dịch theo ngày kèm tổng ròng trong ngày.
  - Tìm kiếm tức thì (theo ghi chú, danh mục, ví, `#tag`, số tiền), lọc theo loại giao dịch và ví.
  - Hỗ trợ chỉnh sửa, nhân bản và xóa kèm **Hoàn tác (Undo) trong 5 giây**.
- **Ngân sách & Cảnh báo 3 ngưỡng**:
  - Thiết lập hạn mức chi tiêu theo tháng (tổng tháng hoặc từng danh mục), hỗ trợ tự động lặp lại hằng tháng.
  - Thanh tiến độ cảnh báo trực quan: **An toàn** (< ngưỡng), **Sắp vượt mức**, **Vượt hạn mức** (≥ 100%).
- **Báo cáo & Thống kê trực quan**:
  - Biểu đồ **Donut** phân bổ Thu/Chi theo danh mục (chạm để xem chi tiết & drilldown danh sách giao dịch).
  - Biểu đồ **Cột (Bar Chart)** so sánh Thu – Chi trong 6 tháng gần nhất.
  - Bảng xếp hạng Top danh mục kèm tỷ trọng phần trăm.
- **Kế hoạch, Tiện ích & Giao diện**:
  - **Mục tiêu tiết kiệm** (nạp thêm & theo dõi tiến độ) và **Giao dịch định kỳ** (ghi nhận 1 chạm tự động đẩy kỳ tiếp theo).
  - Hỗ trợ đầy đủ **Light Mode / Dark Mode / Theo hệ thống**, chế độ **Ẩn số dư (Privacy Mode)** và tùy chỉnh **Ngày bắt đầu chu kỳ lương** (1–28).
  - Công cụ **Đối soát lại số dư & báo cáo** từ lịch sử giao dịch, **Xuất CSV** (UTF-8 BOM tương thích Excel tiếng Việt).

---

## Công nghệ & Thư viện

| Thành phần | Công nghệ / Package |
| :--- | :--- |
| **Framework & SDK** | Flutter (`material_ui`), Dart `^3.14.0` |
| **Backend & Database** | Firebase (`firebase_core`, `cloud_firestore`, `firebase_auth`) |
| **State Management** | `flutter_riverpod` (Riverpod 3) |
| **Điều hướng (Routing)** | `go_router` (`StatefulShellRoute.indexedStack`) |
| **Biểu đồ** | `fl_chart` |
| **Typography & Định dạng** | `google_fonts` (`IBM Plex Sans` + Tabular Figures), `intl` (`vi_VN`) |
| **Tiện ích** | `uuid`, `csv`, `share_plus` |

---

## Kiến trúc Cơ sở dữ liệu (Cloud Firestore)

Toàn bộ dữ liệu người dùng được cô lập tuyệt đối dưới `users/{uid}/...` và bảo vệ bằng [`firestore.rules`](firestore.rules):

```text
users/{uid}                         # Hồ sơ, cài đặt (themeMode, hideBalance, firstDayOfMonth, isSeeded)
├── wallets/{walletId}              # Ví / Tài khoản (initialBalance, currentBalance lưu số nguyên VND)
├── categories/{categoryId}         # Danh mục Thu / Chi (iconKey, colorHex, isArchived)
├── transactions/{txId}             # Giao dịch (expense | income | transfer, yearMonth, tags)
├── monthly_summaries/{YYYY-MM}     # Bảng tổng hợp tháng (totalIncome, totalExpense, expenseByCategory)
├── budgets/{budgetId}              # Hạn mức ngân sách tháng / lặp lại
├── recurring_rules/{ruleId}        # Quy tắc giao dịch định kỳ
└── savings_goals/{goalId}          # Quỹ mục tiêu tiết kiệm
```

### Nguyên tắc kỹ thuật nổi bật
- **Offline-First Atomic Writes**: Mọi thao tác Thêm / Sửa / Xóa giao dịch sử dụng `WriteBatch` kết hợp `FieldValue.increment()` (tính toán qua `TransactionDeltaCalculator`) để cập nhật đồng thời `transactions`, `wallets` và `monthly_summaries` — hoạt động mượt ngay cả khi ngoại tuyến.
- **Tối ưu chi phí đọc Firestore**: Màn hình Tổng quan, Ngân sách và Biểu đồ 6 tháng đọc trực tiếp từ `monthly_summaries/{YYYY-MM}` (chỉ tốn 1–6 reads thay vì quét toàn bộ lịch sử giao dịch).
- **Không dùng số thực cho tiền tệ**: Toàn bộ số tiền được lưu bằng `int` (đơn vị VND nguyên) tránh sai số dấu phẩy động.

---

## Cấu trúc Thư mục

```text
lib/
├── main.dart                                  # Điểm khởi chạy (intl vi_VN + Firebase + ProviderScope)
├── firebase_options.dart                      # Cấu hình đa nền tảng từ FlutterFire CLI
├── app/
│   ├── app.dart                               # Root MaterialApp.router + ThemeMode
│   ├── app_shell.dart                         # BottomAppBar 4 tab + FAB trung tâm (hỗ trợ SafeArea Android 15)
│   ├── router.dart                            # GoRouter + Auth redirect
│   └── theme/
│       ├── app_colors.dart                    # Semantic Color Tokens (Light / Dark)
│       ├── app_typography.dart                # IBM Plex Sans + tabularFigures
│       ├── app_theme.dart                     # Material 3 ThemeData
│       └── icon_registry.dart                 # Ánh xạ iconKey -> Material Rounded Icons & bảng màu
├── core/
│   ├── firebase/
│   │   ├── firebase_initializer.dart          # Khởi tạo Firebase + bật Firestore Offline Persistence
│   │   ├── firestore_paths.dart               # Đường dẫn chuẩn các collection theo uid
│   │   └── seed_service.dart                  # Seed 3 ví & 17 danh mục mặc định
│   ├── models/                                # UserProfile, Wallet, Category, Transaction, Summary, Budget, Recurring, Goal
│   ├── providers/app_providers.dart           # Tập trung Riverpod Providers & Notifiers
│   ├── utils/                                 # CurrencyFormatter, DateRangeHelper, MathEvaluator
│   └── widgets/                               # AmountText, CategoryIconBadge, CustomNumpad, StateViews
└── features/
    ├── auth/                                  # Đăng nhập, Đăng ký, Dùng thử, Liên kết Email
    ├── dashboard/                             # Màn hình Tổng quan (Home)
    ├── transactions/                          # Quick Add Sheet, Sổ giao dịch, WriteBatch Delta Calculator
    ├── wallets/                               # Quản lý Ví & Đối soát số dư
    ├── categories/                            # Quản lý Danh mục Thu - Chi
    ├── budgets/                               # Quản lý Ngân sách & Cảnh báo
    ├── analytics/                             # Biểu đồ Donut & Bar Chart 6 tháng
    ├── plan/                                  # Mục tiêu tiết kiệm & Giao dịch định kỳ
    └── settings/                              # Cài đặt hệ thống, Theme, Chu kỳ lương, Xuất CSV

test/
├── core_utils_test.dart                       # Test MathEvaluator, CurrencyFormatter, DateRangeHelper
├── transaction_delta_calculator_test.dart     # Test 8 kịch bản WriteBatch (thêm/sửa/xóa/chuyển ví/đổi tháng)
└── widget_test.dart                           # Test AmountText (Privacy Mode) & CustomNumpad
```

---

## Hướng dẫn Cài đặt & Chạy Dự án

### 1. Yêu cầu môi trường
- Flutter SDK tương thích Dart `^3.14.0`
- Firebase CLI & FlutterFire CLI *(nếu muốn trỏ sang Firebase Project riêng)*

### 2. Cài đặt dependencies
```bash
flutter pub get
```

### 3. Cấu hình Firebase
Dự án hiện đã được liên kết với Firebase project `quanlychitieu-app-2412` (gồm `lib/firebase_options.dart`, `android/app/google-services.json`, `firestore.rules` và `firestore.indexes.json`).

- **Bật Authentication trên Firebase Console**:
  1. Truy cập **Firebase Console → Authentication → Get started**.
  2. Trong tab **Sign-in method**, bật **Email/Password** và **Anonymous**.
- **Nếu muốn đổi sang Firebase Project khác**:
  ```bash
  flutterfire configure --project=<YOUR_PROJECT_ID>
  firebase deploy --only firestore --project=<YOUR_PROJECT_ID>
  ```

### 4. Chạy ứng dụng
```bash
# Chạy trên thiết bị / máy ảo Android hoặc iOS
flutter run

# Hoặc chạy trên trình duyệt Chrome
flutter run -d chrome
```

> **Lưu ý trên Windows Desktop**: Nếu build trực tiếp bản Windows desktop với plugin Firebase, cần bật **Developer Mode** trong Windows Settings (`start ms-settings:developers`).

---

## Kiểm thử & Phân tích mã nguồn

```bash
# Kiểm tra tĩnh (0 lỗi / 0 cảnh báo)
flutter analyze

# Chạy toàn bộ 15 unit & widget tests
flutter test
```

---

## Định hướng Mở rộng (Roadmap)

- [ ] Đính kèm ảnh hóa đơn với Firebase Storage (nén ảnh trước khi upload + `storage.rules`).
- [ ] Khóa ứng dụng bằng sinh trắc học (FaceID / Vân tay) & mã PIN (`local_auth`).
- [ ] Nhắc nhở ghi chép cuối ngày và thông báo hóa đơn định kỳ (`flutter_local_notifications`).
- [ ] Đăng nhập Google Sign-In và tính năng Ví chung gia đình (`shared_wallets`).
