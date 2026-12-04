# Hướng dẫn nghiệp vụ từ schema SQL

Tài liệu này mô tả hành vi đang có trong `001_tables.sql`, `004_queries.sql` và `005_auth_procedures.sql`. Các câu `CALL` dùng ID mẫu; khi chạy thật hãy thay ID, ngày giờ và mật khẩu.

## Admin, vai trò và tạo nhân viên

Admin được lưu ở bảng `admin`, tách khỏi bảng `employee`. Vì vậy Admin không cần một dòng trong `user_role` và thường không có `employee.salary` hay ca mặc định. View `v_actor` đánh dấu tài khoản này bằng `is_admin = 1`; các thủ tục kiểm tra quyền coi Admin là quản trị toàn quyền. Q1 hiển thị nhãn “Admin” để người dùng dễ đọc, nhưng đây không phải role trong `user_role`.

Tạo Admin đầu tiên sau khi nạp schema:

```sql
CALL sp_bootstrap_admin(
  'u-admin', 'admin', 'ThayBangMatKhauManh', 'Quản trị', 'Hệ thống'
);
```

Thủ tục chỉ chạy khi chưa có Admin còn hoạt động. Seed mẫu cũng tạo `admin` với mật khẩu mẫu `Admin@123`; chỉ dùng dữ liệu đó trong môi trường demo/test. Hiện chưa có thủ tục riêng để tạo Admin thứ hai.

Quyền nhân viên được định nghĩa trong JSON `user_role.permissions`; tài khoản nhân viên trỏ tới role bằng `employee.user_role`. Role mẫu được nạp trong `003_seed_data.sql`. Nếu cần role mới, thêm role bằng migration/SQL quản trị rồi tạo nhân viên:

```sql
INSERT INTO user_role (id, name, description, permissions)
VALUES (
  'role-cashier-extra', 'Thu ngân phụ', 'Lên đơn và thu tiền',
  JSON_ARRAY('order.create', 'payment.create', 'payment.receive',
             'day_closing.open', 'day_closing.close')
);

CALL sp_admin_create_employee(
  'u-admin', 'u-cashier-2', 'NV006', 'thungan2', 'MatKhauMoi',
  'Thu', 'Nguyễn', '0900000006', NULL,
  'role-cashier-extra', 'shift-morning'
);
```

Thủ tục này tự băm mật khẩu và tạo cả `account` lẫn `employee`. Đổi role/ca mặc định của một nhân viên bằng:

```sql
CALL sp_admin_set_employee_role('u-admin', 'u-cashier-2', 'role-cashier', 'shift-afternoon');
```

Các lịch làm cụ thể nằm ở `scheduled_shift`; ca mặc định trong `employee.user_shift` không tự tạo lịch phân ca.

## Khách không đăng nhập, đặt món và thanh toán

Khách không cần tài khoản. Nhân viên tạo đơn POS/quầy bằng `sp_create_order` với `created_by` là tài khoản nhân viên; `customer_id` có thể để `NULL` cho khách vãng lai. Khách quét QR tạo đơn tại bàn với `order_source = 'qr'`, `created_by = NULL`, rồi thêm món bằng `sp_add_order_item`:

```sql
CALL sp_create_order(
  'ord-qr-001', 'ORD-001', 'tbl-101', 'ot-dinein', NULL,
  NULL, NULL, NULL, 'qr', 'Khách bàn 101', NULL, NULL,
  NOW(3), 'qr_guest', 2, 0, NULL
);
CALL sp_add_order_item('oi-qr-001', 'ord-qr-001', 'mi-pho', 'menu-lunch', 1, 'Ít hành', NULL);
```

Đơn giao hàng bắt buộc có số điện thoại và địa chỉ; hồ sơ khách trong `customer` vẫn là tùy chọn. Thủ tục QR hiện chỉ kiểm tra bàn có `qr_token`, không nhận token để đối chiếu. Ứng dụng phải xác thực token quét được và ánh xạ đúng bàn trước khi gọi thủ tục.

Q9 là truy vấn xem hóa đơn/đối soát theo đơn, không phải bảng hóa đơn phát hành. Tổng tiền hiện tính như sau:

```text
tổng món còn lại = SUM(order_item.quantity × order_item.price)
tổng topping     = SUM(order_item_modifier.price) trên các dòng món còn hiệu lực
tổng đơn         = tổng món còn lại + tổng topping + phí phục vụ
còn phải thu     = MAX(0, tổng đơn − tiền đã thu + tiền đã hoàn)
doanh thu ròng   = tiền đã thu − tiền đã hoàn
```

Đơn bị hủy có tổng tiền bằng 0. `order_item.price` là giá đã chốt trên đơn; topping được lưu theo dòng tùy chọn, không có số lượng riêng. Thủ tục hủy món giảm số lượng còn lại trong `order_item.quantity`; nhật ký `order_void` dùng để kiểm toán và Q9/Q22 không trừ lại lần nữa. Hiện chưa có bảng số hóa đơn, mẫu in/biên lai hay hóa đơn điện tử.

`payment_type` lưu phương thức (tiền mặt, thẻ, chuyển khoản...), còn `order_payment` lưu giao dịch. Nhân viên có quyền `payment.create` lập giao dịch. Phục vụ có thể tạo yêu cầu `pending`; Thu ngân/Quản lý/Admin có quyền `payment.receive` xác nhận bằng `sp_settle_order_payment`. Giao dịch tạo trực tiếp ở trạng thái `paid` phải có người nhận tiền hợp lệ. Khi tổng các giao dịch `paid` đủ tổng đơn, thủ tục tự chuyển đơn sang `completed`.

Các bảng này ghi nhận nghiệp vụ và người tạo/người nhận, không kết nối cổng thẻ hay ngân hàng. Việc khách quét mã chuyển khoản/đưa tiền/quẹt thẻ và xác thực giao dịch thực tế phải do ứng dụng hoặc nhân viên xử lý; SQL chỉ ghi nhận kết quả. Q9 hiển thị đối soát đơn.

## Doanh thu ngày và tháng

Q21 nhóm đơn theo ngày **tạo đơn** và cộng tiền thu/hoàn gắn với các đơn đó; dùng để phân tích nhóm đơn theo ngày bán. Do ngày thu có thể khác ngày tạo đơn, không dùng Q21 thay cho sổ tiền thực nhận.

Q45 cộng giao dịch `paid` theo `order_payment.paid_at` trừ hoàn theo `order_refund.created_at`, từng ngày. Q46 áp dụng cùng nguyên tắc theo tháng. Giao dịch `pending` không được tính là tiền thực thu. Q42 phân tích tiền thu/hoàn đã được gắn vào từng phiếu kết ca.

## Mở ca, kết ca và chấm công

`scheduled_shift` là lịch làm của nhân viên; `day_closing` là kỳ vận hành/đối soát thu ngân. Mở kỳ bằng `sp_open_day`, kết ca bằng `sp_close_day`. Nếu `approved_by` để `NULL`, phiếu sang `pending_approval`; Quản lý/Admin duyệt bằng `sp_approve_day_closing`. Sau khi đóng kỳ, có thể mở kỳ mới với ID khác:

```sql
CALL sp_open_day('dc-20261204-am', 'shift-morning', 'ss-20261204-am',
                 'u-cashier', '2026-12-04 07:00:00', 'Mở ca sáng');
CALL sp_close_day('dc-20261204-am', 'shift-morning', 'ss-20261204-am',
                  'u-cashier', 'u-cashier', NULL,
                  '2026-12-04 07:00:00', '2026-12-04 15:00:00', 'Kết ca sáng');
CALL sp_approve_day_closing('dc-20261204-am', 'u-mgr');
CALL sp_open_day('dc-20261204-pm', 'shift-afternoon', 'ss-20261204-pm',
                 'u-cashier', '2026-12-04 15:00:00', 'Mở ca chiều');
```

Thu ngân/Quản lý/Admin có thể mở và kết ca theo quyền; Quản lý/Admin duyệt. `day_closing` hiện lưu thời gian, người mở/kết/duyệt và ghi chú; không lưu tiền mặt bàn giao, tiền đầu/cuối ca hay chênh lệch quỹ. Q42 tổng hợp giao dịch theo kỳ.

Nhân viên chấm vào/ra bằng `sp_clock_in` và `sp_clock_out`; Quản lý/Admin duyệt bằng `sp_approve_time_entry` sau khi đã chấm ra. Không được tự duyệt. Hai thủ tục vào/ra nhận ID nhân viên làm tham số nhưng không tự xác thực danh tính người gọi; ứng dụng cần buộc ID đó khớp với tài khoản đang đăng nhập.

## Lương và trả lương cuối tháng

Mức lương nằm ở `employee.salary` và đang được hiểu là lương theo giờ. `shift.salary_multiplier` mặc định là 1; seed mẫu đặt ca đêm là 1.3. Chỉ công đã duyệt được tính:

```text
lương ca = ROUND(hệ số ca × số phút thực tế / 60 × lương giờ, 0)
lương tháng = SUM(lương ca đã duyệt)
```

Q20 hiển thị kỳ gần nhất có dữ liệu chấm công. Q47 là bảng lương dự kiến theo tháng; đổi ngày `2026-12-01` trong CTE thành ngày đầu tháng cần tính. `sp_calculate_payroll(actor, from, to)` là thủ tục được quyền kiểm soát để tính cho khoảng thời gian chỉ Admin/Quản lý được gọi.

Hiện hệ thống **tính dự kiến**, nhưng không lưu phiếu lương đã chốt, thuế/khấu trừ, phụ cấp, tạm ứng hay giao dịch trả lương. Vì thế chưa thể xác nhận từ SQL nhân viên đã được trả lương cuối tháng hay chưa. Lương hiện tại cũng không có lịch sử hiệu lực; đổi `employee.salary` có thể làm thay đổi kết quả tính lại kỳ cũ. Ca được xếp theo tháng của `clock_in` và toàn bộ phút của ca được tính vào tháng đó. Công thức hiện chưa trừ giờ nghỉ hoặc tự tính tăng ca.
