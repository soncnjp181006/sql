# CƠ SỞ DỮ LIỆU HỆ THỐNG QUẢN LÝ NHÀ HÀNG

Schema quan hệ cho hệ thống quản lý nhà hàng trên MySQL 8.0: **33 bảng vật lý**, **51 khóa ngoại**, **6 Stored Procedures**, toàn bộ dùng `InnoDB` và `utf8mb4_bin`.

- `001_tables.sql`: định nghĩa 33 bảng (cột, khóa chính, khóa duy nhất, chỉ mục).
- `002_foreign_keys.sql`: 51 khóa ngoại liên kết các bảng với quy tắc `ON DELETE` (`CASCADE` / `RESTRICT` / `SET NULL`) và `ON UPDATE CASCADE`.
- `003_seed_data.sql`: dữ liệu mẫu đầy đủ cho toàn bộ 33 bảng (gồm tài khoản `admin` và nhân viên dùng hàm băm `SHA2`).
- `004_queries.sql`: 12 câu truy vấn báo cáo & kiểm thử điển hình (hóa đơn, bếp KDS, doanh thu, định lượng, cảnh báo tồn kho, kết ca, chấm công).
- `005_auth_procedures.sql`: 6 Stored Procedures xử lý đăng nhập, khởi tạo Admin và quản lý tài khoản nhân viên **100% trực tiếp trên MySQL**.
- `TESTING.md`: kịch bản kiểm thử **100% bằng lệnh SQL thuần trên MySQL** từ đầu đến cuối (tạo DB, tạo Admin, đăng nhập, phân quyền, vận hành và 12 báo cáo).
- `FULL_TESTS_AND_QUERIES.md`: tổng hợp nguyên văn toàn bộ câu lệnh SQL kiểm thử cho 33 bảng hiện tại, 6 Stored Procedures, luồng nghiệp vụ và 12 truy vấn báo cáo `Q1`–`Q12`.

Quy ước chung:
- Khóa chính `id` kiểu `varchar(512)` (hỗ trợ UUID hoặc mã chuỗi minh họa).
- Dấu thời gian chuẩn `row_created_at`, `row_updated_at`; xóa mềm bằng `deleted_at` ở các bảng danh mục/chính.
- Thiết kế đạt chuẩn 3NF, phân tách rõ ràng quan hệ 1–N và N–N, ảnh món ăn lưu đường dẫn qua `image_url`.

| Nhóm | Nội dung | Số bảng |
| --- | --- | ---: |
| 1 | Nhân sự, Phân quyền & Ca làm | 5 |
| 2 | Khu vực & Bàn ăn | 3 |
| 3 | Thực đơn, Món ăn, Tùy chọn & Định lượng | 8 |
| 4 | Đơn hàng, Bếp, Thanh toán & Hủy/Hoàn | 8 |
| 5 | Kho nguyên liệu & Nhà cung cấp | 8 |
| 6 | Kết ca cuối ngày | 1 |
| **Tổng** | | **33** |

---

## Nhóm 1: Nhân sự, Phân quyền & Ca làm (5 Bảng)

Quản lý tài khoản nhân viên, vai trò sử dụng, lịch phân ca và chấm công vào/ra.

1. **`user_role`**: Vai trò hệ thống (Admin, Quản lý, Thu ngân, Phục vụ, Đầu bếp).
2. **`user`**: Tài khoản đăng nhập kiêm hồ sơ nhân viên (`employee_number`, `login`, `password`, họ tên, liên hệ, `user_role`, ca mặc định `user_shift`, ngày vào làm, trạng thái).
3. **`shift`**: Danh mục ca làm chuẩn (`name`, `start_time`, `end_time`, `ends_next_day`).
4. **`scheduled_shift`**: Lịch phân công ca làm cho từng nhân viên theo ngày (`user`, `shift`, `work_date`, `start_at`, `end_at`, `status`).
5. **`time_entry`**: Bản ghi chấm công thực tế (`user`, `scheduled_shift`, `clock_in`, `clock_out`, `late_minutes`, `early_leave_minutes`, `status`, `approved_by`).

---

## Nhóm 2: Khu vực & Bàn ăn (3 Bảng)

Sơ đồ khu vực, bàn ăn và hình thức phục vụ.

6. **`floor`**: Khu vực / Tầng trong nhà hàng (`name`, `priority`).
7. **`floor_table`**: Bàn ăn (`floor`, `name`, `number`, `capacity`, `status`, `qr_token` để khách quét QR gọi món).
8. **`order_type`**: Loại đơn phục vụ (Tại bàn, Mang đi, Giao hàng).

---

## Nhóm 3: Thực đơn, Món ăn, Tùy chọn & Định lượng (8 Bảng)

9. **`category`**: Danh mục món ăn / đồ uống (hỗ trợ phân cấp `parent` cha–con).
10. **`menu_item`**: Món ăn / đồ uống (`number`, `name`, `category`, `kitchen` đảm nhận chế biến, `price`, `cost`, `image_url`, `is_available`).
11. **`menu`**: Thực đơn áp dụng theo khung giờ (`name`, `start_from`, `end_time`, `active`).
12. **`menu_menu_item`**: Bảng nối N–N giữa `menu` và `menu_item`, lưu giá bán riêng theo thực đơn.
13. **`modifier_group`**: Nhóm tùy chọn đi kèm (Mức đường, Mức đá, Topping thêm, `min_select`, `max_select`).
14. **`modifier`**: Từng tùy chọn thuộc `modifier_group` (`name`, `price`).
15. **`menu_item_modifier_group`**: Bảng nối N–N gán `modifier_group` cho `menu_item`.
16. **`menu_item_recipe`**: Định lượng nguyên liệu (`inventory_item`, `quantity`) để chế biến một phần `menu_item`.

---

## Nhóm 4: Đơn hàng, Bếp, Thanh toán & Hủy/Hoàn (8 Bảng)

17. **`kitchen`**: Trạm chế biến (Bếp nóng, Bếp lạnh, Quầy bar).
18. **`order`**: Đơn hàng (`order_number`, `table`, `order_type`, `user` phục vụ, `cashier` thu ngân, số khách `covers`, `status`, `service_charge`).
19. **`order_item`**: Dòng món trong đơn (`order`, `item`, `kitchen`, `quantity`, `price`, trạng thái bếp `kitchen_status`, `prepared_by`, `completed_at`).
20. **`order_item_modifier`**: Tùy chọn đã chọn cho từng `order_item` (`order_item`, `modifier`, `price`).
21. **`payment_type`**: Hình thức thanh toán (Tiền mặt, Chuyển khoản, Thẻ, Ví điện tử).
22. **`order_payment`**: Giao dịch thanh toán của `order` (`order`, `payment_type`, `amount`, `paid_at`).
23. **`order_void`**: Phiếu hủy đơn hoặc hủy món (`order`, `order_item`, `quantity`, `reason`, `voided_by`, `approved_by`).
24. **`order_refund`**: Phiếu hoàn tiền đơn hoặc món (`order`, `order_item`, `amount`, `reason`, `created_by`, `approved_by`).

---

## Nhóm 5: Kho nguyên liệu & Nhà cung cấp (8 Bảng)

25. **`inventory_category`**: Nhóm nguyên liệu / hàng hóa (Thịt cá, Rau củ, Gia vị, Đồ uống).
26. **`inventory_uom`**: Đơn vị tính (`code`, `name`, `base_factor`).
27. **`inventory_supplier`**: Nhà cung cấp (`name`, `phone`, `email`, `address`).
28. **`inventory_item`**: Nguyên liệu / hàng tồn kho (`code`, `name`, `category`, `uom`, `stock_quantity`, `min_stock`, `average_price`).
29. **`inventory_purchase`**: Phiếu nhập kho từ nhà cung cấp (`invoice_number`, `supplier`, `created_by`, `status`, `total_amount`).
30. **`inventory_purchase_item`**: Chi tiết dòng hàng nhập (`purchase`, `item`, `quantity`, `unit_price`, `total_cost`, `expiry_date`).
31. **`inventory_issue`**: Phiếu xuất kho cho bếp hoặc xuất hủy (`issue_number`, `issue_type`, `kitchen`, `created_by`, `status`).
32. **`inventory_issue_item`**: Chi tiết dòng hàng xuất (`issue`, `item`, `quantity`, `unit_cost`).

---

## Nhóm 6: Kết ca cuối ngày (1 Bảng)

33. **`day_closing`**: Tổng kết quỹ cuối ca / cuối ngày (`opened_by`, `closed_by`, `opening_balance`, `total_cash`, `total_other_payments`, `expenses`, `closing_balance`, `status`, `closed_at`).

---

## Luồng nghiệp vụ chính

- **Bán hàng tại bàn & Bếp:** `floor_table` mở `order` → thêm `order_item` (kèm `order_item_modifier`) → trạm `kitchen` cập nhật `kitchen_status` trên `order_item` → thu ngân ghi `order_payment` theo `payment_type` → cuối ngày lập `day_closing`. Khi có sự cố có thể lập `order_void` hoặc `order_refund`.
- **Thực đơn & Định lượng:** `category` → `menu_item` → `menu_menu_item` (giá theo khung giờ `menu`) → `menu_item_modifier_group` / `modifier` → `menu_item_recipe` liên kết tới `inventory_item`.
- **Kho nguyên liệu:** `inventory_supplier` → `inventory_purchase` + `inventory_purchase_item` (tăng `stock_quantity` trên `inventory_item`); xuất cho `kitchen` hoặc xuất hủy qua `inventory_issue` + `inventory_issue_item` (giảm `stock_quantity`).
- **Nhân sự & Ca làm:** `user_role` → `user` → `shift` → `scheduled_shift` → `time_entry`.

---

## Cơ chế Đăng nhập, Set Admin & Quản lý Tài khoản Nhân viên (100% trên MySQL)

Toàn bộ nghiệp vụ xác thực và quản lý tài khoản chạy trực tiếp trên MySQL qua mật khẩu băm `SHA2(..., 256)` và **6 Stored Procedures** trong `005_auth_procedures.sql` (không cần backend).

### 1. Đăng nhập (`sp_login`)

```sql
CALL sp_login('admin', 'Admin@123');
CALL sp_login('phucvu1', 'Phucvu@123');
```

- Kiểm tra `login`, `password = SHA2(p_password, 256)`, `employment_status = 'active'` và `deleted_at IS NULL`.
- Trả về thông tin nhân viên kèm `role_id`, `role_name`; nếu sai hoặc bị khóa sẽ báo lỗi `SQLSTATE '45000'`.

### 2. Khởi tạo tài khoản Admin đầu tiên (`sp_bootstrap_admin`)

Khi DB chưa có tài khoản Admin nào (`role-admin`), chạy 1 lần duy nhất để tạo tài khoản Admin đầu tiên:

```sql
CALL sp_bootstrap_admin('u-admin', 'admin', 'Admin@123', 'Hệ thống', 'Quản trị');
```

- Tự động đảm bảo có vai trò `role-admin` và chèn tài khoản Admin với mật khẩu băm `SHA2(..., 256)`.
- Nếu hệ thống đã có Admin đang hoạt động, thủ tục sẽ chặn (`SQLSTATE '45000'`) để tránh tạo Admin trái phép.
- *(Khi chạy `003_seed_data.sql`, tài khoản mẫu `admin` / `Admin@123` đã được tạo sẵn.)*

### 3. Admin tạo, phân quyền, khóa tài khoản & đổi mật khẩu nhân viên

Mọi thao tác dưới đây đều kiểm tra `p_admin_id` phải là tài khoản đang `active` có vai trò `role-admin`:

- **Admin tạo tài khoản nhân viên mới (`sp_admin_create_employee`):**

```sql
CALL sp_admin_create_employee(
  'u-admin', 'u-waiter2', 'NV006', 'phucvu2', 'Phucvu@123',
  'Linh', 'Đỗ Thùy', '0901000006', 'linh.dt@nhahang.vn',
  'role-waiter', 'shift-morning'
);
```

- **Admin đổi vai trò / chuyển ca làm (`sp_admin_set_employee_role`):** *(truyền `NULL` ở tham số ca nếu giữ nguyên ca cũ)*

```sql
CALL sp_admin_set_employee_role('u-admin', 'u-waiter2', 'role-cashier', 'shift-afternoon');
```

- **Admin khóa hoặc mở khóa tài khoản (`sp_admin_set_employee_status`):** *(khóa mềm qua `employment_status = 'inactive'` và `deleted_at` để giữ lịch sử đơn hàng; chặn Admin tự khóa chính mình)*

```sql
CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'inactive');
CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'active');
```

- **Nhân viên tự đổi mật khẩu (`sp_change_password`):**

```sql
CALL sp_change_password('u-waiter2', 'Phucvu@123', 'MatKhauMoi@456');
```

## Kiểm thử trên MySQL

```bash
node src/check-connection.js
node src/schema.js
node src/seed.js
node --test tests/
```
