# CƠ SỞ DỮ LIỆU HỆ THỐNG QUẢN LÝ NHÀ HÀNG

Schema quan hệ cho hệ thống quản lý nhà hàng trên MySQL 8.0: **33 bảng vật lý**, **68 khóa ngoại**, **6 Stored Procedures**, toàn bộ dùng `InnoDB` và `utf8mb4_bin`.

- `001_tables.sql`: định nghĩa 33 bảng (cột, khóa chính, khóa duy nhất, chỉ mục).
- `002_foreign_keys.sql`: 68 khóa ngoại liên kết các bảng (`ON DELETE CASCADE / RESTRICT / SET NULL`, `ON UPDATE CASCADE`).
- `003_seed_data.sql`: dữ liệu mẫu đầy đủ cho toàn bộ 33 bảng (gồm tài khoản `admin`, nhân viên dùng hàm băm `SHA2`, tài khoản khách hàng `role-customer` và thông tin khách hàng/tác nhân trên đơn hàng, thanh toán, kết ca).
- `004_queries.sql`: 14 câu truy vấn báo cáo & truy vết nghiệp vụ (`Q1`–`Q14`).
- `005_auth_procedures.sql`: 6 Stored Procedures xử lý tạo Admin, quản lý tài khoản nhân viên và đăng nhập **100% trực tiếp trên MySQL**.
- `TESTING.md`: tài liệu kiểm thử **100% bằng lệnh SQL thuần trên MySQL** theo đúng trình tự nghiệp vụ (tạo Admin → Admin tạo nhân viên → Login → Quản lý nhà hàng → Full `Q1`–`Q12`).
- `VAN_DAP.md`: bộ **22 câu hỏi & trả lời vấn đáp** (ERD, lược đồ Logic, khóa/quan hệ 1–1/1–N/N–N, kỹ thuật tạo bảng và các câu truy vấn SQL thực hành trên DB).
- `ER_DIAGRAM.md` kèm **4 bộ lược đồ** chuẩn **1 mặt A4 dọc** theo đúng thứ tự thiết kế:
  - `00_er.png` / `00_er.svg`: Lược đồ **ER (mô hình Chen)** — đầy đủ **33 thực thể** (26 thực thể chính + 7 thực thể phụ thuộc/liên kết N–N), Thuộc tính elip, Mối kết hợp hình thoi & bản số `1`/`N`/`0..1`.
  - `01_erd.png` / `01_erd.svg`: Lược đồ **ERD** (33 thực thể, đầy đủ thuộc tính nghiệp vụ, `PK`/`UK` & 68 đường nối Crow's Foot, chưa sinh cột `FK`).
  - `02_logic.png` / `02_logic.svg`: Lược đồ **Logic / Quan hệ** (33 quan hệ dải ô ngang, `PK` nền vàng gạch chân liền, `FK` gạch chân nét đứt, 68 mũi tên chỉ từ `FK` → `PK`).
  - `03_db_implemented.png` / `03_db_implemented.svg`: Lược đồ **DB được Implement trên MySQL** (33 bảng, 322 cột vật lý kèm kiểu dữ liệu MySQL, 68 khóa ngoại).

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

1. **`user_role`**: Vai trò hệ thống (Admin, Quản lý, Thu ngân, Phục vụ, Đầu bếp, Khách hàng).
2. **`user`**: Tài khoản đăng nhập kiêm hồ sơ nhân viên / khách hàng thành viên (`employee_number`, `login`, `password`, họ tên, `gender`, `date_of_birth`, liên hệ, `address`, `user_role`, ca mặc định `user_shift`, `created_by`, ngày vào làm, trạng thái `employment_status`).
3. **`shift`**: Danh mục ca làm chuẩn (`name`, `start_time`, `end_time`, `ends_next_day`).
4. **`scheduled_shift`**: Lịch phân công ca làm theo ngày (`user`, `shift`, `created_by`, `work_date`, `start_at`, `end_at`, `status`).
5. **`time_entry`**: Chấm công thực tế (`user`, `scheduled_shift`, `clock_in`, `clock_out`, `late_minutes`, `early_leave_minutes`, `status`, `approved_by`).

## Nhóm 2: Khu vực & Bàn ăn (3 Bảng)

6. **`floor`**: Khu vực / Tầng trong nhà hàng (`name`, `priority`).
7. **`floor_table`**: Bàn ăn (`floor`, `assigned_waiter`, `name`, `number`, `capacity`, `status`, `qr_token`).
8. **`order_type`**: Loại đơn phục vụ (Tại bàn, Mang đi, Giao hàng).

## Nhóm 3: Thực đơn, Món ăn, Tùy chọn & Định lượng (8 Bảng)

9. **`category`**: Danh mục món ăn / đồ uống (hỗ trợ phân cấp `parent` cha–con, `created_by`).
10. **`menu_item`**: Món ăn / đồ uống (`number`, `name`, `category`, `kitchen`, `created_by`, `updated_by`, `price`, `cost`, `image_url`, `is_available`).
11. **`menu`**: Thực đơn theo khung giờ (`name`, `created_by`, `start_from`, `end_time`, `active`).
12. **`menu_menu_item`**: Bảng nối N–N giữa `menu` và `menu_item`, lưu giá bán riêng theo thực đơn.
13. **`modifier_group`**: Nhóm tùy chọn đi kèm (Mức đường, Mức đá, Topping thêm, `min_select`, `max_select`).
14. **`modifier`**: Từng tùy chọn thuộc `modifier_group` (`name`, `price`).
15. **`menu_item_modifier_group`**: Bảng nối N–N gán `modifier_group` cho `menu_item`.
16. **`menu_item_recipe`**: Định lượng nguyên liệu (`inventory_item`, `quantity`, `created_by`) cho một phần `menu_item`.

## Nhóm 4: Đơn hàng, Bếp, Thanh toán & Hủy/Hoàn (8 Bảng)

17. **`kitchen`**: Trạm chế biến (Bếp nóng, Bếp lạnh, Quầy pha chế).
18. **`order`**: Đơn hàng (`order_number`, `table`, `order_type`, `user`, `created_by`, `cashier`, `customer_user`, `customer_name`, `customer_phone`, `customer_email`, `customer_address`, `customer_type`, `covers`, `status`, `service_charge`).
19. **`order_item`**: Dòng món trong đơn (`order`, `item`, `kitchen`, `quantity`, `price`, `kitchen_status`, `created_by`, `prepared_by`, `served_by`, `completed_at`).
20. **`order_item_modifier`**: Tùy chọn đã chọn cho từng `order_item` (`order_item`, `modifier`, `price`).
21. **`payment_type`**: Hình thức thanh toán (Tiền mặt, Chuyển khoản QR, Thẻ).
22. **`order_payment`**: Giao dịch thanh toán của `order` (`order`, `payment_type`, `received_by`, `paid_by`, `payer_name`, `payer_phone`, `amount`, `paid_at`).
23. **`order_void`**: Phiếu hủy đơn hoặc hủy món (`order`, `order_item`, `quantity`, `reason`, `voided_by`, `approved_by`).
24. **`order_refund`**: Phiếu hoàn tiền đơn hoặc món (`order`, `order_item`, `amount`, `reason`, `created_by`, `approved_by`).

## Nhóm 5: Kho nguyên liệu & Nhà cung cấp (8 Bảng)

25. **`inventory_category`**: Nhóm nguyên liệu / hàng hóa.
26. **`inventory_uom`**: Đơn vị tính (`code`, `name`, `base_factor`).
27. **`inventory_supplier`**: Nhà cung cấp (`name`, `phone`, `email`, `address`).
28. **`inventory_item`**: Nguyên liệu / hàng tồn kho (`code`, `name`, `category`, `uom`, `stock_quantity`, `min_stock`, `average_price`).
29. **`inventory_purchase`**: Phiếu nhập kho từ nhà cung cấp (`invoice_number`, `supplier`, `created_by`, `approved_by`, `status`, `total_amount`).
30. **`inventory_purchase_item`**: Chi tiết dòng hàng nhập (`purchase`, `item`, `quantity`, `unit_price`, `total_cost`, `expiry_date`).
31. **`inventory_issue`**: Phiếu xuất kho cho bếp hoặc xuất hủy (`issue_number`, `issue_type`, `kitchen`, `created_by`, `approved_by`, `status`).
32. **`inventory_issue_item`**: Chi tiết dòng hàng xuất (`issue`, `item`, `quantity`, `unit_cost`).

## Nhóm 6: Kết ca cuối ngày (1 Bảng)

33. **`day_closing`**: Tổng kết quỹ cuối ca / cuối ngày (`shift`, `opened_by`, `closed_by`, `approved_by`, `opening_balance`, `total_cash`, `total_other_payments`, `expenses`, `closing_balance`, `status`, `closed_at`).

---

## Quy trình Nghiệp vụ & Xác thực trên MySQL (Theo đúng thứ tự)

### 1. Tạo tài khoản Admin (`sp_bootstrap_admin`)
```sql
CALL sp_bootstrap_admin('u-admin', 'admin', 'Admin@123', 'Hệ thống', 'Quản trị');
```
- Tự tạo vai trò `role-admin` nếu chưa có và lưu mật khẩu băm `SHA2(..., 256)`.
- Chỉ cho phép tạo khi hệ thống chưa có Admin đang hoạt động.

### 2. Admin tạo, phân quyền & khóa tài khoản nhân viên
```sql
-- Tạo tài khoản nhân viên mới
CALL sp_admin_create_employee(
  'u-admin', 'u-waiter2', 'NV006', 'phucvu2', 'Phucvu@123',
  'Linh', 'Đỗ Thùy', '0901000006', 'linh.dt@nhahang.vn',
  'role-waiter', 'shift-morning'
);

-- Đổi vai trò / chuyển ca làm
CALL sp_admin_set_employee_role('u-admin', 'u-waiter2', 'role-cashier', 'shift-afternoon');

-- Khóa mềm hoặc mở khóa tài khoản nhân viên (chặn Admin tự khóa chính mình)
CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'inactive');
CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'active');
```

### 3. Đăng nhập & Đổi mật khẩu (`sp_login`, `sp_change_password`)
```sql
CALL sp_login('admin', 'Admin@123');
CALL sp_login('phucvu2', 'Phucvu@123');
CALL sp_change_password('u-waiter2', 'Phucvu@123', 'MatKhauMoi@456');
```
- Kiểm tra `login`, `password = SHA2(p_password, 256)`, `employment_status = 'active'` và `deleted_at IS NULL`, trả về thông tin nhân viên kèm `role_id`, `role_name`.

### 4. Vận hành Quản lý nhà hàng
- **Nhân sự & Ca làm:** `user_role` → `user` → `shift` → `scheduled_shift` → `time_entry`.
- **Thực đơn & Định lượng:** `category` → `menu_item` → `menu_menu_item` (giá theo `menu`) → `menu_item_modifier_group` / `modifier` → `menu_item_recipe` gắn `inventory_item`.
- **Kho nguyên liệu:** `inventory_supplier` → `inventory_purchase` + `inventory_purchase_item`; xuất cho `kitchen` hoặc xuất hủy qua `inventory_issue` + `inventory_issue_item`.
- **Bán hàng, Bếp & Kết ca:** `floor_table` mở `order` → `order_item` (kèm `order_item_modifier`) → `kitchen` cập nhật `kitchen_status` → thu ngân ghi `order_payment` theo `payment_type` (hoặc `order_void` / `order_refund`) → cuối ngày lập `day_closing`.

---

## Cài đặt & Kiểm thử nhanh trên MySQL

Chạy trực tiếp trong MySQL CLI / Workbench (chi tiết kịch bản xem tại `TESTING.md`):

```sql
CREATE DATABASE `restaurant_management` CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
USE `restaurant_management`;
SOURCE 001_tables.sql;
SOURCE 002_foreign_keys.sql;
SOURCE 005_auth_procedures.sql;
SOURCE 003_seed_data.sql;
SOURCE 004_queries.sql;
```

Hoặc chạy bằng script Node.js có sẵn:
```bash
node src/schema.js && node src/seed.js && node --test tests/
```
