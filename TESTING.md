# TÀI LIỆU KỊCH BẢN KIỂM THỬ CƠ SỞ DỮ LIỆU (TỪ ĐẦU ĐẾN CUỐI)

Tài liệu này mô tả đầy đủ **32 ca kiểm thử** chạy trực tiếp trên MySQL 8.0 (`InnoDB`, `utf8mb4_bin`) cho **33 bảng**, **51 khóa ngoại** và **6 Stored Procedures**, được tổ chức theo trình tự từ lúc khởi tạo CSDL, tạo tài khoản Admin, vận hành nghiệp vụ đến đối soát báo cáo cuối ngày.

## Cách chạy toàn bộ bộ test tự động

```bash
# 1. Kiểm tra kết nối MySQL
node src/check-connection.js

# 2. Tạo database, 33 bảng, 51 khóa ngoại và 6 Stored Procedures
node src/schema.js

# 3. Nạp dữ liệu mẫu tiếng Việt cho đủ 33 bảng
node src/seed.js

# 4. Chạy toàn bộ 32 test cases trên MySQL thật
node --test tests/
```

---

## Phần 1: Kiểm thử cấu trúc Schema (`tests/schema.test.js` — 10 test)

Xác minh CSDL sau khi chạy `001_tables.sql`, `002_foreign_keys.sql` và `005_auth_procedures.sql` đạt chuẩn thiết kế 3NF, không còn bảng/cột thừa:

| STT | Tên test case | Mục tiêu & Điều kiện đạt |
| --- | --- | --- |
| 1 | Nạp đủ 33 bảng mong đợi | `information_schema.tables` có đúng `33` bảng `BASE TABLE`. |
| 2 | Đủ 51 khóa ngoại và mọi khóa ngoại đều hợp lệ | `table_constraints` có đúng `51` `FOREIGN KEY`, không có tham chiếu treo (`referenced_table_name IS NULL`). |
| 3 | Tất cả bảng dùng `InnoDB` và `utf8mb4_bin` | Không có bảng nào khác engine `InnoDB` hoặc collation `utf8mb4_bin`. |
| 4 | Mọi bảng đều có khóa chính | Không có bảng nào thiếu `PRIMARY KEY`. |
| 5 | Không còn bảng EAV (`__attrs`) hoặc bảng mảng ORM (`*__*`) | Truy vấn `table_name LIKE '%\_\_%'` trả về rỗng `[]`. |
| 6 | Không còn cột `longblob` lưu nhị phân trong DB | Không có cột nào kiểu `longblob` (ảnh món ăn đã chuyển sang `image_url`). |
| 7 | Các bảng phức tạp đã loại bỏ không còn tồn tại | Toàn bộ bảng kế toán (`account*`), tính lương (`payroll*`, `labor_*`, `leave_*`), đối soát/sơ chế bếp (`kitchen_reconciliation*`, `production_batch*`, `recipe*`), kho đa chứng từ (`inventory_ledger`, `inventory_store`, ...) đều không tồn tại. |
| 8 | Các cột dư thừa / từ khóa SQL đã loại bỏ không còn tồn tại | Không còn `in`, `out`, `entered_price`, `entered_quantity`, `entered_uom`, `photo`, `dish_photo`, `gateway_config`, `gateway_config_encrypted`. |
| 9 | Các quan hệ khóa ngoại mới đã được nối chuẩn xác | Xác nhận 5 FK đã chuẩn hóa: `order_payment.order`, `menu_menu_item.menu`, `modifier.modifier_group`, `menu_item_modifier_group.menu_item`, `order_item_modifier.modifier`. |
| 10 | Đủ toàn bộ 33 bảng lõi của quản lý nhà hàng | Khớp đủ tên toàn bộ 33 bảng từ `user_role` đến `day_closing`. |

---

## Phần 2: Kiểm thử Tạo Admin, Đăng nhập & Phân quyền 100% trên DB (`tests/auth_procedures.test.js` — 6 test)

Kiểm thử tuần tự toàn bộ vòng đời tài khoản bằng **Stored Procedures** trực tiếp trong MySQL (`005_auth_procedures.sql`).

### Bước 2.1 — Tạo tài khoản Admin đầu tiên & chặn tạo trùng (`sp_bootstrap_admin`)
- **Thao tác SQL:**
  ```sql
  -- Lần 1: tạo Admin đầu tiên (thành công)
  CALL sp_bootstrap_admin('u-admin', 'admin', 'Admin@123', 'Hệ thống', 'Quản trị');

  -- Kiểm tra đăng nhập Admin vừa tạo
  CALL sp_login('admin', 'Admin@123');

  -- Lần 2: cố tình gọi lại để tạo thêm Admin thứ hai (phải bị chặn)
  CALL sp_bootstrap_admin('u-admin-2', 'admin2', 'Admin@123', 'Fake', 'Admin');
  ```
- **Kết quả mong đợi:**
  - Lần 1 tạo được vai trò `role-admin` và tài khoản `u-admin` với mật khẩu băm `SHA2('Admin@123', 256)`.
  - `sp_login` trả về `id = 'u-admin'`, `role_id = 'role-admin'`, `role_name = 'Admin'`.
  - Lần 2 báo lỗi `SQLSTATE '45000'`: *`Đã tồn tại tài khoản Admin trong hệ thống`*.

### Bước 2.2 — Đăng nhập sai mật khẩu (`sp_login`)
- **Thao tác SQL:**
  ```sql
  CALL sp_login('admin', 'SaiMatKhau');
  ```
- **Kết quả mong đợi:** Báo lỗi `SQLSTATE '45000'`: *`Sai tên đăng nhập, mật khẩu hoặc tài khoản đã bị khóa`*.

### Bước 2.3 — Admin tạo tài khoản nhân viên & chặn nhân viên thường tự tạo (`sp_admin_create_employee`)
- **Thao tác SQL:**
  ```sql
  -- Admin tạo tài khoản nhân viên phục vụ
  CALL sp_admin_create_employee(
    'u-admin', 'u-waiter2', 'NV006', 'phucvu2', 'Phucvu@123',
    'Linh', 'Đỗ Thùy', '0901000006', 'linh.dt@nhahang.vn',
    'role-waiter', 'shift-morning'
  );

  -- Nhân viên mới đăng nhập thử ngay
  CALL sp_login('phucvu2', 'Phucvu@123');

  -- Thử lấy tài khoản nhân viên (u-waiter2) gọi tạo tài khoản khác (phải bị chặn)
  CALL sp_admin_create_employee(
    'u-waiter2', 'u-waiter3', 'NV007', 'phucvu3', 'Phucvu@123',
    'An', 'Trần', NULL, NULL, 'role-waiter', 'shift-morning'
  );
  ```
- **Kết quả mong đợi:**
  - Nhân viên `u-waiter2` đăng nhập thành công (`role_id = 'role-waiter'`, `user_shift = 'shift-morning'`).
  - Lời gọi từ `u-waiter2` bị chặn với lỗi *`Chỉ Admin đang hoạt động mới có quyền tạo tài khoản nhân viên`*.

### Bước 2.4 — Admin đổi vai trò & chuyển ca cho nhân viên (`sp_admin_set_employee_role`)
- **Thao tác SQL:**
  ```sql
  -- Nhân viên thường tự đổi quyền (bị chặn)
  CALL sp_admin_set_employee_role('u-waiter2', 'u-waiter2', 'role-cashier', NULL);

  -- Admin nâng vai trò sang Thu ngân và chuyển sang Ca chiều
  CALL sp_admin_set_employee_role('u-admin', 'u-waiter2', 'role-cashier', 'shift-afternoon');
  CALL sp_login('phucvu2', 'Phucvu@123');
  ```
- **Kết quả mong đợi:**
  - Nhân viên tự gọi bị chặn (*`Chỉ Admin mới có quyền phân quyền nhân viên`*).
  - Sau khi Admin cập nhật, `sp_login` trả về `role_id = 'role-cashier'`, `role_name = 'Thu ngân'`, `user_shift = 'shift-afternoon'`.

### Bước 2.5 — Admin khóa/mở khóa tài khoản & chặn Admin tự khóa mình (`sp_admin_set_employee_status`)
- **Thao tác SQL:**
  ```sql
  -- Admin tự khóa chính mình (bị chặn)
  CALL sp_admin_set_employee_status('u-admin', 'u-admin', 'inactive');

  -- Admin khóa mềm tài khoản nhân viên nghỉ việc
  CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'inactive');
  CALL sp_login('phucvu2', 'Phucvu@123'); -- phải bị từ chối

  -- Admin mở khóa lại tài khoản
  CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'active');
  CALL sp_login('phucvu2', 'Phucvu@123'); -- đăng nhập lại thành công
  ```
- **Kết quả mong đợi:**
  - Admin tự khóa bị chặn (*`Admin không thể tự khóa tài khoản của chính mình`*).
  - Khi `inactive`, `deleted_at` được gán thời điểm khóa và `sp_login` từ chối đăng nhập; khi `active`, `deleted_at` về `NULL` và đăng nhập lại bình thường.

### Bước 2.6 — Nhân viên tự đổi mật khẩu (`sp_change_password`)
- **Thao tác SQL:**
  ```sql
  -- Nhập sai mật khẩu cũ (bị chặn)
  CALL sp_change_password('u-waiter2', 'SaiMatKhauCu', 'MatKhauMoi@456');

  -- Đổi mật khẩu đúng
  CALL sp_change_password('u-waiter2', 'Phucvu@123', 'MatKhauMoi@456');
  CALL sp_login('phucvu2', 'Phucvu@123');      -- mật khẩu cũ thất bại
  CALL sp_login('phucvu2', 'MatKhauMoi@456');  -- mật khẩu mới thành công
  ```
- **Kết quả mong đợi:** Mật khẩu cũ không còn đăng nhập được, mật khẩu mới đăng nhập thành công.

---

## Phần 3: Kiểm thử Nghiệp vụ cốt lõi, Toàn vẹn & Transaction (`tests/queries.test.js` — 9 test)

Chạy tuần tự các thao tác thêm/sửa/truy vấn nghiệp vụ nhà hàng trên DB sạch:

1. **Nhân sự, vai trò, ca làm và chấm công:**
   - Thêm `user_role` (`Phục vụ`), `shift` (`Ca sáng`), `user`, `scheduled_shift`, `time_entry`.
   - `JOIN` 5 bảng kiểm tra trả về đúng `login`, `role_name = 'Phục vụ'`, `shift_name = 'Ca sáng'`, `status = 'approved'`.
2. **Thực đơn, món ăn, tùy chọn và sơ đồ bàn:**
   - Thêm `floor` (`Tầng 1`), `floor_table` (`Bàn 01`, `qr_token = 'QR-T01'`), `order_type`, `kitchen`, `category`, `menu_item` (`Phở bò`, `Trà đá`), `menu`, `menu_menu_item`, `modifier_group`, `modifier` (`Thêm trứng chần`), `menu_item_modifier_group`.
   - Kiểm tra truy vấn sơ đồ bàn và món thuộc thực đơn trưa trả về đúng bản ghi.
3. **Đơn hàng, tùy chọn món, trạng thái bếp và thanh toán:**
   - Mở `order`, thêm 2 `order_item` (`Phở bò` x 2, `Trà đá` x 1), gắn `order_item_modifier` (`10,000`), cập nhật `kitchen_status = 'ready'` trên `order_item`, thu tiền `order_payment` (`105,000` tiền mặt).
   - Kiểm tra tổng dòng món (`2`), tiền món (`95,000`), tiền đã thu (`105,000`) và trạng thái bếp (`ready`).
4. **Kho: định lượng món, phiếu nhập hàng và phiếu xuất bếp:**
   - Thêm `inventory_category`, `inventory_supplier`, `inventory_uom`, `inventory_item` (`Thịt bò`), `menu_item_recipe` (`0.15 kg`), `inventory_purchase` + 2 dòng `inventory_purchase_item` (`6 + 4 = 10 kg`, tổng `2,500,000`), `inventory_issue` + `inventory_issue_item` (`2 kg` cho bếp).
   - Kiểm tra `SUM(quantity) = 10` và `SUM(total_cost) = 2500000`.
5. **Kết ca tính đúng số dư cuối ngày:**
   - Thêm `day_closing` (`opening_balance = 100,000`, `total_cash = 95,000`, `total_other_payments = 50,000`) → kiểm tra `closing_balance = 245,000`.
6. **Giữ nguyên tiếng Việt và ký tự UTF-8:**
   - Lưu chuỗi `'Bún chả Hà Nội – đặc biệt 🍜'`, đối chiếu `CHAR_LENGTH(name)` khớp số ký tự Unicode thực tế (`[...name].length`).
7. **Khóa ngoại chặn dữ liệu mồ côi:**
   - Chèn `order_item` trỏ vào `order = 'order-khong-ton-tai'` → MySQL từ chối với lỗi `/foreign key constraint/`.
8. **Transaction tự rollback khi có lỗi:**
   - Mở transaction (`withTransaction`), chèn `order` rồi ném lỗi giữa chừng → kiểm tra `COUNT(*) = 0`, không còn dữ liệu rác.
9. **Bảng đã bỏ không còn truy vấn được:**
   - `SELECT * FROM account`, `SELECT * FROM payroll_snapshot`, `SELECT * FROM order__items` đều báo lỗi `doesn't exist`.

---

## Phần 4: Kiểm thử Dữ liệu mẫu toàn diện & 12 Truy vấn báo cáo (`tests/seed_and_queries.test.js` — 7 test)

Nạp toàn bộ `003_seed_data.sql` và chạy toàn bộ 12 truy vấn `Q1`–`Q12` trong `004_queries.sql`:

| STT | Test case | Kiểm chứng cụ thể |
| --- | --- | --- |
| 1 | Toàn bộ 33 bảng đều có dữ liệu mẫu hợp lệ | Duyệt cả 33 bảng trong `information_schema.tables`, bảng nào cũng có `COUNT(*) > 0`. |
| 2 | `004_queries.sql` có đủ 12 truy vấn và chạy không lỗi | Cả `Q1` → `Q12` đều thực thi thành công và trả về ít nhất 1 dòng dữ liệu. |
| 3 | `Q1` & `Q2`: Danh sách món, lợi nhuận & giá theo thực đơn | `Q1` trả về 7 món (Phở bò lãi dự kiến `43,000`); `Q2` trả về 9 dòng (Phở bò thực đơn Trưa `70,000` so với giá gốc `75,000`). |
| 4 | `Q3` & `Q4`: Sơ đồ bàn & tổng tiền hóa đơn | `Q3` có 5 bàn; `Q4` tính đúng 4 đơn: `ORD-01 = 273,000` (đã loại chè bị hủy `35,000`, cộng `43,000` topping + `10,000` phí phục vụ), `ORD-02 = 160,000`, `ORD-03 = 120,000`, `ORD-04 = 90,000`. |
| 5 | `Q5`, `Q6`, `Q7`, `Q8`: Bếp KDS, doanh thu, top món & kết ca | `Q5` còn 2 món đang làm/chờ ra; `Q6` thu Tiền mặt `270,000`, Chuyển khoản `123,000`, Thẻ `90,000`; `Q7` món chạy nhất là `Trà đào cam sả` (3 ly); `Q8` quỹ tính toán khớp quỹ chốt ca `1,428,000`. |
| 6 | `Q9`, `Q10`, `Q11`, `Q12`: Tồn kho thấp, định lượng, nhập kho & chấm công | `Q9` cảnh báo đúng 2 nguyên liệu dưới ngưỡng (`NL-03`, `NL-05`); `Q10` trả về 7 định lượng; `Q11` tổng nhập 2 NCC = `8,238,000`; `Q12` có 3 bản chấm công (`NV003` đi muộn `10` phút). |
| 7 | Khớp tổng tiền phiếu nhập & hóa đơn thanh toán | Dùng `HAVING ABS(...) > 0.01` kiểm tra không có phiếu nhập nào lệch tổng chi tiết và không có đơn `completed`/`refunded` nào lệch giữa tổng tiền phải trả và tổng `order_payment`. |
