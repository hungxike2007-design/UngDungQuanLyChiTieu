# Feature Specification: Quét Hóa đơn Tự động On-Device (Receipt OCR)

**Feature Branch**: `002-receipt-ocr`
**Created**: 2026-12-30
**Status**: Implemented

## Summary
Cho phép người dùng chụp ảnh hoặc chọn ảnh hóa đơn (siêu thị, quán cà phê, nhà hàng, nhà thuốc, chuyển khoản) ngay trong màn hình Ghi giao dịch nhanh (`QuickAddSheet`). Toàn bộ quá trình nhận diện chữ chạy hoàn toàn cục bộ trên điện thoại (miễn phí, offline) và tự điền **Tổng tiền VND**, **Ngày hóa đơn**, **Tên cửa hàng (Ghi chú)** và **Danh mục gợi ý**.

## User Stories
- **P1**: Chụp/chọn ảnh hóa đơn → tự tách tổng tiền VND (ưu tiên dòng `TỔNG CỘNG` / `TỔNG THANH TOÁN` / `THÀNH TIỀN`, bỏ qua tiền khách đưa, tiền thối, SĐT, MST) và điền ngay vào ô số tiền.
- **P2**: Tự trích xuất ngày hóa đơn (`dd/MM/yyyy`, `yyyy-MM-dd`), tên cửa hàng làm ghi chú và gợi ý danh mục phù hợp (Highlands → Cà phê, WinMart → Chợ & Siêu thị, Long Châu → Sức khỏe...).
- **P3**: Nếu ảnh mờ hoặc không có tổng tiền rõ ràng, giữ luồng mượt mà để người dùng nhập thủ công bằng bàn phím máy tính.
