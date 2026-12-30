# Feature Specification: Ví chung Gia đình & Nhóm bạn (Shared Wallets)

**Feature Branch**: `003-shared-wallets`
**Created**: 2026-12-30
**Status**: Implemented

## Summary
Cho phép nhiều người dùng cùng tham gia một quỹ/ví chung (gia đình, phòng trọ, nhóm đi du lịch) với đồng bộ realtime qua Cloud Firestore, tham gia dễ dàng bằng mã mời 6 ký tự, theo dõi bảng đóng góp/chi tiêu từng thành viên và gợi ý chia đều số tiền cần chuyển khoản tối thiểu.

## User Stories
- **P1**: Tạo ví chung mới sinh mã mời 6 ký tự và tham gia ví chung bằng mã mời.
- **P2**: Ghi khoản **Đóng quỹ** hoặc **Chi chung** đồng bộ realtime giữa mọi thành viên bằng thao tác nguyên tử (`WriteBatch` + `FieldValue.increment()`).
- **P3**: Xem bảng thành viên (ai đã đóng bao nhiêu, chi bao nhiêu) và danh sách **Gợi ý chia đều đóng góp** tối giản số lượt chuyển khoản.
- **Security**: Bảo vệ bằng `firestore.rules` trên `shared_wallets/{walletId}` và subcollection `transactions` (chỉ thành viên được đọc/ghi giao dịch; người mới chỉ được tự thêm `uid` của chính mình khi tham gia).
