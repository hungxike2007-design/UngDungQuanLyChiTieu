# Feature Specification: Nhắc nhở Thông minh (Smart Reminders)

**Feature Branch**: `001-smart-reminders`

**Created**: 2026-12-30

**Status**: Draft

**Input**: User description: "Nhắc nhở thông minh: Tự nhắc ghi chép hằng ngày lúc 21:00 nếu cả ngày chưa ghi giao dịch nào; nhắc trước 2 ngày khi sắp đến hạn thanh toán hóa đơn định kỳ (tiền nhà, điện nước...) hoặc sao kê / thanh toán thẻ tín dụng."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Nhắc ghi chép hằng ngày thông minh (Priority: P1)

Người dùng muốn nhận một thông báo nhắc nhở nhẹ nhàng vào cuối ngày (mặc định 21:00) để không quên ghi chép các khoản chi tiêu trong ngày. Tuy nhiên, nếu trong ngày hôm đó người dùng đã ghi ít nhất một giao dịch rồi thì hệ thống sẽ không làm phiền bằng thông báo nhắc nữa. Khi chạm vào thông báo, người dùng được đưa thẳng tới màn hình ghi giao dịch nhanh.

**Why this priority**: Ghi chép đều đặn mỗi ngày là thói quen cốt lõi quyết định người dùng có gắn bó với ứng dụng quản lý chi tiêu hay không; tránh gửi nhắc khi đã ghi giúp thông báo hữu ích thay vì gây phiền.

**Independent Test**: Có thể kiểm thử độc lập bằng cách bật nhắc nhở hằng ngày, thiết lập giờ nhắc, xác nhận thông báo xuất hiện khi chưa có giao dịch trong ngày và tự động bỏ qua khi đã có ít nhất 1 giao dịch trong ngày; chạm vào thông báo mở thẳng màn hình nhập giao dịch nhanh.

**Acceptance Scenarios**:

1. **Given** người dùng đã bật nhắc nhở hằng ngày lúc 21:00 và chưa ghi giao dịch nào trong ngày, **When** đến 21:00, **Then** thiết bị hiển thị thông báo nhắc ghi chép chi tiêu trong ngày.
2. **Given** người dùng đã bật nhắc nhở hằng ngày lúc 21:00 và đã ghi ít nhất 1 giao dịch trong ngày hôm đó, **When** đến 21:00, **Then** thiết bị không gửi thông báo nhắc ghi chép trong ngày đó và tự động lên lịch lại cho ngày hôm sau.
3. **Given** thông báo nhắc ghi chép đang hiển thị trên thiết bị, **When** người dùng chạm vào thông báo, **Then** ứng dụng mở ra và đi thẳng vào luồng ghi giao dịch nhanh.
4. **Given** người dùng muốn đổi khung giờ phù hợp thói quen cá nhân, **When** người dùng thay đổi giờ nhắc (ví dụ từ 21:00 sang 20:30) hoặc tắt tính năng, **Then** lịch nhắc được cập nhật ngay lập tức và lưu đồng bộ cho tài khoản.

---

### User Story 2 - Cảnh báo hóa đơn định kỳ sắp đến hạn (Priority: P2)

Người dùng có các khoản định kỳ như tiền thuê nhà, điện nước, internet hoặc gói dịch vụ hằng tháng muốn được nhắc trước ngày đến hạn (mặc định trước 2 ngày) để chuẩn bị tiền và thanh toán đúng hẹn, tránh bị phạt trễ hạn. Khi chạm vào thông báo, người dùng xem ngay danh sách giao dịch định kỳ để xác nhận ghi nhận chỉ với 1 chạm.

**Why this priority**: Quên đóng tiền nhà/điện nước gây hậu quả tài chính trực tiếp; tận dụng ngay dữ liệu giao dịch định kỳ hiện có của người dùng để mang lại giá trị rõ rệt.

**Independent Test**: Có thể kiểm thử độc lập bằng cách tạo một quy tắc giao dịch định kỳ có ngày đến hạn cách hiện tại 2 ngày, bật nhắc hóa đơn định kỳ, xác nhận thông báo nhắc hiển thị đúng nội dung tên khoản chi + số tiền + ngày đến hạn và chạm vào mở đúng màn hình giao dịch định kỳ.

**Acceptance Scenarios**:

1. **Given** người dùng đã bật nhắc hóa đơn định kỳ (mặc định trước 2 ngày) và có khoản "Tiền thuê nhà — 4.000.000 ₫" đến hạn vào ngày 05/01, **When** đến 09:00 sáng ngày 03/01, **Then** thiết bị hiển thị thông báo nêu rõ tên khoản, số tiền và còn 2 ngày đến hạn.
2. **Given** người dùng đã bấm "Ghi ngay" cho khoản định kỳ trước ngày nhắc (làm ngày đến hạn dời sang kỳ kế tiếp), **When** đến ngày nhắc của kỳ cũ, **Then** hệ thống không gửi thông báo thừa cho kỳ đã thanh toán.
3. **Given** người dùng chỉnh sửa ngày đến hạn, tắt hoạt động hoặc xóa một quy tắc định kỳ, **When** thay đổi được lưu, **Then** lịch thông báo tương ứng được cập nhật hoặc hủy tự động.

---

### User Story 3 - Nhắc ngày chốt sao kê và hạn thanh toán thẻ tín dụng (Priority: P3)

Người dùng sở hữu ví loại Thẻ tín dụng muốn khai báo ngày chốt sao kê và ngày đến hạn thanh toán, đồng thời nhận thông báo nhắc trước ngày đến hạn thanh toán (mặc định trước 2 ngày) khi thẻ đang có dư nợ chưa thanh toán, giúp tránh bị tính lãi chậm trả.

**Why this priority**: Thẻ tín dụng có lãi suất chậm trả rất cao; nhắc đúng lúc thẻ đang có dư nợ giúp người dùng tránh phí phạt mà không bị làm phiền khi thẻ không có nợ.

**Independent Test**: Có thể kiểm thử độc lập bằng cách thiết lập ngày chốt sao kê và ngày đến hạn thanh toán trên một ví Thẻ tín dụng có dư nợ âm, bật nhắc thẻ tín dụng và xác nhận thông báo hiển thị đúng số dư nợ hiện tại trước hạn thanh toán.

**Acceptance Scenarios**:

1. **Given** người dùng có ví Thẻ tín dụng đang có dư nợ (số dư < 0) với ngày hạn thanh toán là ngày 15 hằng tháng và bật nhắc trước 2 ngày, **When** đến ngày 13, **Then** thiết bị hiển thị thông báo nhắc thanh toán thẻ kèm tên thẻ và số dư nợ hiện tại.
2. **Given** ví Thẻ tín dụng có số dư bằng 0 (không phát sinh dư nợ), **When** đến ngày nhắc trước hạn thanh toán, **Then** hệ thống không gửi thông báo nhắc thanh toán.
3. **Given** người dùng lưu trữ (archive) ví Thẻ tín dụng, **When** thao tác hoàn tất, **Then** mọi lịch nhắc của thẻ đó bị hủy ngay.

---

### Edge Cases

- **Người dùng từ chối quyền thông báo hệ thống**: Màn hình Cài đặt nhắc nhở hiển thị rõ trạng thái chưa cấp quyền, giải thích lợi ích và cung cấp nút mở trang cài đặt quyền của thiết bị; ứng dụng không bị treo hoặc báo lỗi kỹ thuật.
- **Khởi động lại thiết bị hoặc đóng hẳn ứng dụng**: Các lịch nhắc đã bật vẫn được giữ nguyên và kích hoạt đúng giờ sau khi thiết bị khởi động lại.
- **Thay đổi múi giờ hoặc giờ hệ thống**: Lịch nhắc tự điều chỉnh theo giờ địa phương mới của thiết bị để tránh báo sai khung giờ (ví dụ giữa đêm).
- **Nhiều hóa đơn định kỳ trùng cùng một ngày nhắc**: Hệ thống hiển thị thông báo gọn gàng cho từng khoản hoặc gom nhóm rõ ràng, không làm tràn thanh thông báo.
- **Người dùng đăng xuất hoặc đổi tài khoản trên cùng thiết bị**: Toàn bộ lịch nhắc của tài khoản cũ phải được hủy sạch khi đăng xuất và lập lịch lại theo cấu hình của tài khoản mới khi đăng nhập.
- **Ngày đến hạn thẻ tín dụng rơi vào cuối tháng (ngày 29–31)**: Giới hạn chọn ngày trong khoảng 1–28 để đảm bảo hợp lệ cho mọi tháng kể cả tháng 2.
- **Chế độ ẩn số dư (Privacy Mode) đang bật**: Nội dung thông báo trên màn hình khóa ẩn số tiền cụ thể (hiển thị dạng che hoặc chỉ nêu tên khoản) để bảo vệ quyền riêng tư nơi công cộng.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Hệ thống MUST cung cấp màn hình **Cài đặt nhắc nhở** truy cập được từ mục Kế hoạch & Cài đặt, cho phép bật/tắt độc lập 3 nhóm nhắc nhở: (1) Nhắc ghi chép hằng ngày, (2) Nhắc hóa đơn định kỳ, và (3) Nhắc thanh toán thẻ tín dụng.
- **FR-002**: Người dùng MUST có thể tùy chỉnh khung giờ nhắc ghi chép hằng ngày (mặc định `21:00`) và số ngày nhắc trước hạn cho hóa đơn định kỳ & thẻ tín dụng (mặc định `2 ngày`, cho phép chọn từ `1` đến `7 ngày`).
- **FR-003**: Hệ thống MUST tự động bỏ qua thông báo nhắc ghi chép của ngày hôm đó nếu người dùng đã tạo ít nhất 1 giao dịch trong ngày hiện tại, và tự động duy trì lịch nhắc cho các ngày tiếp theo.
- **FR-004**: Hệ thống MUST tự động đồng bộ lại lịch thông báo mỗi khi người dùng tạo, sửa, xóa, lưu trữ hoặc bấm "Ghi ngay" đối với giao dịch định kỳ và ví Thẻ tín dụng.
- **FR-005**: Biểu mẫu tạo/sửa ví loại Thẻ tín dụng MUST cho phép người dùng nhập tùy chọn **Ngày chốt sao kê** (`1`–`28`) và **Ngày đến hạn thanh toán** (`1`–`28`).
- **FR-006**: Thông báo nhắc thanh toán thẻ tín dụng MUST chỉ kích hoạt khi ví Thẻ tín dụng đang hoạt động (không bị lưu trữ) và đang có dư nợ (`số dư < 0`).
- **FR-007**: Khi người dùng đang bật **Chế độ ẩn số dư (Privacy Mode)**, nội dung thông báo MUST ẩn giá trị số tiền cụ thể để tránh lộ thông tin tài chính trên màn hình khóa.
- **FR-008**: Khi người dùng chạm vào thông báo:
  - Thông báo nhắc ghi chép hằng ngày MUST mở ứng dụng và điều hướng thẳng tới luồng ghi giao dịch nhanh.
  - Thông báo nhắc hóa đơn định kỳ MUST mở ứng dụng và điều hướng tới màn hình Giao dịch định kỳ.
  - Thông báo nhắc thẻ tín dụng MUST mở ứng dụng và điều hướng tới màn hình Ví & Tài khoản.
- **FR-009**: Hệ thống MUST lưu cấu hình nhắc nhở gắn với hồ sơ người dùng để khôi phục nhất quán giữa các phiên sử dụng, và MUST hủy toàn bộ thông báo đã lập lịch trên thiết bị khi người dùng đăng xuất.
- **FR-010**: Hệ thống MUST xin quyền thông báo đúng ngữ cảnh (chỉ hỏi khi người dùng bật ít nhất một tùy chọn nhắc nhở) và hiển thị hướng dẫn mở cài đặt thiết bị nếu quyền bị từ chối.

### Key Entities *(include if feature involves data)*

- **Cấu hình Nhắc nhở (`ReminderPreferences`)**: Lưu trạng thái bật/tắt của 3 loại nhắc nhở, giờ/phút nhắc hằng ngày (`dailyReminderHour`, `dailyReminderMinute`), số ngày nhắc trước hạn (`daysBeforeDue`, từ 1–7), và giờ gửi nhắc hóa đơn/thẻ (`billReminderHour`, mặc định 09:00). Gắn trực tiếp với hồ sơ người dùng.
- **Lịch Thông báo Thiết bị (`ScheduledReminder`)**: Đại diện cho từng thông báo cụ thể đã lập lịch trên máy với mã định danh ổn định, loại nhắc nhở (`daily_log`, `recurring_bill`, `credit_due`), đối tượng liên kết (mã quy tắc định kỳ hoặc mã ví), thời điểm kích hoạt và đích điều hướng khi chạm.
- **Thông tin Chu kỳ Thẻ tín dụng** *(mở rộng thuộc tính đã có trên Ví)*: Gồm ngày chốt sao kê (`statementDay`: 1–28) và ngày hạn thanh toán (`dueDay`: 1–28) cho ví loại Thẻ tín dụng.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Người dùng có thể bật và tùy chỉnh đầy đủ cấu hình nhắc nhở lần đầu trong vòng dưới 30 giây.
- **SC-002**: 100% thông báo nhắc ghi chép hằng ngày được hủy/bỏ qua đúng hạn khi người dùng đã ghi ít nhất 1 giao dịch trong ngày (0 thông báo thừa gây phiền).
- **SC-003**: 100% thông báo hóa đơn định kỳ và thẻ tín dụng phản ánh đúng thay đổi (thêm/sửa/xóa/ghi ngay/lưu trữ) trong vòng dưới 5 giây kể từ khi thao tác lưu hoàn tất.
- **SC-004**: Chạm vào thông báo đưa người dùng tới đúng màn hình mục tiêu (Ghi nhanh / Giao dịch định kỳ / Ví & Tài khoản) trong 100% trường hợp khi ứng dụng đang chạy nền hoặc đã đóng.
- **SC-005**: 0 thông báo nào để lộ số tiền cụ thể khi người dùng đang bật Chế độ ẩn số dư (Privacy Mode).
- **SC-006**: 0 thông báo của tài khoản cũ còn phát ra sau khi người dùng đã đăng xuất khỏi thiết bị.

## Assumptions

- Tính năng nhắc nhở áp dụng cho các nền tảng di động (Android và iOS); trên nền tảng trình duyệt Web hoặc máy tính để bàn không hỗ trợ lịch thông báo cục bộ nền, giao diện cài đặt hiển thị thông báo rõ ràng rằng tính năng chỉ hỗ trợ trên điện thoại mà không gây lỗi.
- Giờ gửi mặc định cho thông báo nhắc hóa đơn định kỳ và thẻ tín dụng là `09:00` sáng của ngày nhắc (trước hạn `N` ngày), để tránh làm phiền vào ban đêm.
- Tính năng hoạt động hoàn toàn cục bộ trên thiết bị mà không cần máy chủ gửi thông báo từ xa, đảm bảo nhắc đúng giờ ngay cả khi điện thoại đang mất kết nối mạng.
- Hệ thống xác thực người dùng, danh sách giao dịch định kỳ, danh sách ví Thẻ tín dụng và chế độ Privacy Mode hiện có trong ứng dụng được tái sử dụng trực tiếp.
