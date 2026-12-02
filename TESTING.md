# KỊCH BẢN KIỂM THỬ 100% BẰNG SQL TRÊN MYSQL (TỪ ĐẦU ĐẾN CUỐI)

Tài liệu này gồm toàn bộ câu lệnh **SQL thuần** chạy trực tiếp trong **MySQL Workbench / DBeaver / DataGrip / `mysql` CLI** (không cần backend), theo đúng trình tự từ khởi tạo DB, tạo tài khoản Admin, đăng nhập, phân quyền nhân viên, vận hành bán hàng – bếp – kho – kết ca đến 12 truy vấn báo cáo.

---

## Phần 1: Tạo Database, Nạp Bảng, Khóa Ngoại & Stored Procedures

Chạy trong MySQL CLI (hoặc mở lần lượt các file trong MySQL Workbench):

```sql
DROP DATABASE IF EXISTS `restaurant_management`;
CREATE DATABASE `restaurant_management`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_bin;
USE `restaurant_management`;

SOURCE 001_tables.sql;
SOURCE 002_foreign_keys.sql;
SOURCE 005_auth_procedures.sql;
```

Kiểm tra nhanh cấu trúc DB vừa tạo bằng SQL:

```sql
-- 1. Kiểm tra đủ 33 bảng
SELECT COUNT(*) AS tong_bang
FROM information_schema.tables
WHERE table_schema = 'restaurant_management' AND table_type = 'BASE TABLE';
-- Kỳ vọng: 33

-- 2. Kiểm tra đủ 51 khóa ngoại
SELECT COUNT(*) AS tong_khoa_ngoai
FROM information_schema.table_constraints
WHERE table_schema = 'restaurant_management' AND constraint_type = 'FOREIGN KEY';
-- Kỳ vọng: 51

-- 3. Kiểm tra 6 Stored Procedures xác thực
SHOW PROCEDURE STATUS WHERE Db = 'restaurant_management';
-- Kỳ vọng: sp_admin_create_employee, sp_admin_set_employee_role,
--          sp_admin_set_employee_status, sp_bootstrap_admin, sp_change_password, sp_login
```

---

## Phần 2: Test Tạo Admin, Đăng nhập & Quản lý Nhân viên (100% trên DB)

### 2.1. Tạo vai trò & ca làm mẫu, sau đó tạo tài khoản Admin đầu tiên

```sql
INSERT INTO `user_role` (`id`, `name`, `description`) VALUES
  ('role-mgr', 'Quản lý', 'Quản lý vận hành nhà hàng'),
  ('role-cashier', 'Thu ngân', 'Lập hóa đơn và thu tiền'),
  ('role-waiter', 'Phục vụ', 'Ghi order và phục vụ bàn'),
  ('role-chef', 'Đầu bếp', 'Chế biến món tại bếp');

INSERT INTO `shift` (`id`, `name`, `start_time`, `end_time`, `ends_next_day`) VALUES
  ('shift-morning', 'Ca sáng', '07:00:00', '15:00:00', 0),
  ('shift-afternoon', 'Ca chiều', '15:00:00', '23:00:00', 0);

-- Tạo tài khoản Admin đầu tiên (tự động tạo role-admin và hash SHA2 mật khẩu)
CALL sp_bootstrap_admin('u-admin', 'admin', 'Admin@123', 'Hệ thống', 'Quản trị');

-- Đăng nhập bằng tài khoản Admin vừa tạo
CALL sp_login('admin', 'Admin@123');
-- Kỳ vọng: trả về id='u-admin', role_id='role-admin', role_name='Admin'

-- Thử tạo thêm Admin lần 2 (PHẢI BÁO LỖI chặn tạo trùng)
CALL sp_bootstrap_admin('u-admin-2', 'admin2', 'Admin@123', 'Fake', 'Admin');
-- Kỳ vọng lỗi 45000: Đã tồn tại tài khoản Admin trong hệ thống

-- Thử đăng nhập sai mật khẩu (PHẢI BÁO LỖI)
CALL sp_login('admin', 'SaiMatKhau');
-- Kỳ vọng lỗi 45000: Sai tên đăng nhập, mật khẩu hoặc tài khoản đã bị khóa
```

### 2.2. Admin tạo tài khoản nhân viên & kiểm tra đăng nhập

```sql
-- Admin tạo nhân viên thu ngân và nhân viên phục vụ
CALL sp_admin_create_employee(
  'u-admin', 'u-cashier', 'NV002', 'thungan1', 'Thungan@123',
  'Hà', 'Trần Thu', '0901000002', 'ha.tt@nhahang.vn',
  'role-cashier', 'shift-morning'
);

CALL sp_admin_create_employee(
  'u-admin', 'u-waiter1', 'NV003', 'phucvu1', 'Phucvu@123',
  'Nam', 'Lê Hoàng', '0901000003', 'nam.lh@nhahang.vn',
  'role-waiter', 'shift-morning'
);

-- Nhân viên mới đăng nhập thử ngay
CALL sp_login('phucvu1', 'Phucvu@123');
-- Kỳ vọng: trả về role_id='role-waiter', role_name='Phục vụ'

-- Thử lấy tài khoản nhân viên tự tạo tài khoản khác (PHẢI BÁO LỖI)
CALL sp_admin_create_employee(
  'u-waiter1', 'u-waiter2', 'NV004', 'phucvu2', 'Phucvu@123',
  'Linh', 'Đỗ Thùy', NULL, NULL, 'role-waiter', 'shift-morning'
);
-- Kỳ vọng lỗi 45000: Chỉ Admin đang hoạt động mới có quyền tạo tài khoản nhân viên
```

### 2.3. Admin đổi vai trò, khóa/mở khóa & đổi mật khẩu

```sql
-- Admin đổi vai trò phục vụ -> thu ngân, chuyển sang ca chiều
CALL sp_admin_set_employee_role('u-admin', 'u-waiter1', 'role-cashier', 'shift-afternoon');
CALL sp_login('phucvu1', 'Phucvu@123');
-- Kỳ vọng: role_id='role-cashier', user_shift='shift-afternoon'

-- Thử để Admin tự khóa chính mình (PHẢI BÁO LỖI)
CALL sp_admin_set_employee_status('u-admin', 'u-admin', 'inactive');
-- Kỳ vọng lỗi 45000: Admin không thể tự khóa tài khoản của chính mình

-- Admin khóa mềm tài khoản nhân viên
CALL sp_admin_set_employee_status('u-admin', 'u-waiter1', 'inactive');
CALL sp_login('phucvu1', 'Phucvu@123');
-- Kỳ vọng lỗi 45000: Sai tên đăng nhập, mật khẩu hoặc tài khoản đã bị khóa

-- Admin mở khóa lại và nhân viên tự đổi mật khẩu
CALL sp_admin_set_employee_status('u-admin', 'u-waiter1', 'active');
CALL sp_change_password('u-waiter1', 'Phucvu@123', 'MatKhauMoi@456');
CALL sp_login('phucvu1', 'MatKhauMoi@456');
-- Kỳ vọng: đăng nhập thành công bằng mật khẩu mới
```

---

## Phần 3: Test Nghiệp vụ Nhà hàng (Phân ca → Thực đơn → Bàn → Order → Bếp → Kho → Kết ca)

### 3.1. Phân ca & Chấm công

```sql
INSERT INTO `scheduled_shift` (`id`, `user`, `shift`, `work_date`, `start_at`, `end_at`, `status`) VALUES
  ('ss-01', 'u-waiter1', 'shift-morning', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'completed');

INSERT INTO `time_entry` (`id`, `user`, `scheduled_shift`, `clock_in`, `clock_out`, `late_minutes`, `status`, `approved_by`) VALUES
  ('te-01', 'u-waiter1', 'ss-01', '2026-12-03 07:10:00', '2026-12-03 15:00:00', 10, 'approved', 'u-admin');
```

### 3.2. Khu vực, Bàn ăn, Thực đơn, Món ăn & Tùy chọn

```sql
INSERT INTO `floor` (`id`, `name`, `priority`) VALUES ('floor-1', 'Tầng 1', 1);
INSERT INTO `floor_table` (`id`, `floor`, `name`, `number`, `capacity`, `status`, `qr_token`) VALUES
  ('tbl-101', 'floor-1', 'Bàn 101', '101', 4, 'available', 'QR-101');
INSERT INTO `order_type` (`id`, `name`, `allow_service_charges`) VALUES ('ot-dinein', 'Tại bàn', 1);

INSERT INTO `category` (`id`, `name`, `priority`) VALUES ('cat-main', 'Món chính', 1);
INSERT INTO `kitchen` (`id`, `name`, `priority`) VALUES ('kit-hot', 'Bếp nóng', 1);

INSERT INTO `menu_item` (`id`, `number`, `name`, `category`, `kitchen`, `price`, `cost`) VALUES
  ('mi-pho', 'M01', 'Phở bò đặc biệt', 'cat-main', 'kit-hot', 75000, 32000),
  ('mi-che', 'M02', 'Chè khúc bạch', 'cat-main', 'kit-hot', 35000, 12000);

INSERT INTO `menu` (`id`, `name`, `start_from`, `end_time`, `active`) VALUES
  ('menu-lunch', 'Thực đơn Trưa', '10:00:00', '14:00:00', 1);
INSERT INTO `menu_menu_item` (`id`, `menu`, `menu_item`, `price`, `active`) VALUES
  ('mmi-01', 'menu-lunch', 'mi-pho', 70000, 1);

INSERT INTO `modifier_group` (`id`, `name`, `min_select`, `max_select`) VALUES
  ('mg-topping', 'Topping thêm', 0, 3);
INSERT INTO `modifier` (`id`, `modifier_group`, `name`, `price`) VALUES
  ('mod-egg', 'mg-topping', 'Trứng chần', 10000);
INSERT INTO `menu_item_modifier_group` (`id`, `menu_item`, `modifier_group`, `is_required`) VALUES
  ('mimg-01', 'mi-pho', 'mg-topping', 0);
```

### 3.3. Kho nguyên liệu, Định lượng món, Nhập kho & Xuất kho

```sql
INSERT INTO `inventory_category` (`id`, `name`) VALUES ('ic-meat', 'Thịt tươi');
INSERT INTO `inventory_uom` (`id`, `code`, `name`, `base_factor`) VALUES ('uom-kg', 'kg', 'Kilôgam', 1);
INSERT INTO `inventory_supplier` (`id`, `name`, `phone`) VALUES ('sup-01', 'Thực phẩm Sạch Việt', '0909111222');

INSERT INTO `inventory_item` (`id`, `code`, `name`, `category`, `uom`, `stock_quantity`, `min_stock`, `average_price`) VALUES
  ('ing-beef', 'NL-01', 'Thịt bò thăn', 'ic-meat', 'uom-kg', 20, 5, 240000);

INSERT INTO `menu_item_recipe` (`id`, `menu_item`, `item`, `quantity`) VALUES
  ('mir-01', 'mi-pho', 'ing-beef', 0.18);

INSERT INTO `inventory_purchase` (`id`, `invoice_number`, `supplier`, `created_by`, `status`, `total_amount`) VALUES
  ('pur-01', 'PN-001', 'sup-01', 'u-admin', 'posted', 4800000);
INSERT INTO `inventory_purchase_item` (`id`, `purchase`, `item`, `quantity`, `unit_price`, `total_cost`) VALUES
  ('pi-01', 'pur-01', 'ing-beef', 20, 240000, 4800000);

INSERT INTO `inventory_issue` (`id`, `issue_number`, `issue_type`, `kitchen`, `created_by`, `status`) VALUES
  ('iss-01', 'PX-001', 'kitchen', 'kit-hot', 'u-admin', 'posted');
INSERT INTO `inventory_issue_item` (`id`, `issue`, `item`, `quantity`, `unit_cost`) VALUES
  ('ii-01', 'iss-01', 'ing-beef', 1.5, 240000);
```

### 3.4. Mở đơn, Gọi món, Bếp chế biến, Thanh toán, Hủy/Hoàn & Kết ca

```sql
INSERT INTO `payment_type` (`id`, `name`, `type`) VALUES
  ('pt-cash', 'Tiền mặt', 'cash'),
  ('pt-transfer', 'Chuyển khoản QR', 'bank_transfer');

-- Mở đơn bàn 101
INSERT INTO `order` (`id`, `order_number`, `table`, `order_type`, `user`, `cashier`, `covers`, `status`, `service_charge`) VALUES
  ('ord-01', 'ORD-001', 'tbl-101', 'ot-dinein', 'u-waiter1', 'u-cashier', 2, 'open', 10000);

-- Thêm món & topping
INSERT INTO `order_item` (`id`, `order`, `item`, `kitchen`, `quantity`, `price`, `kitchen_status`, `created_by`) VALUES
  ('oi-01', 'ord-01', 'mi-pho', 'kit-hot', 2, 75000, 'pending', 'u-waiter1'),
  ('oi-02', 'ord-01', 'mi-che', 'kit-hot', 1, 35000, 'cancelled', 'u-waiter1');

INSERT INTO `order_item_modifier` (`id`, `order_item`, `modifier`, `price`) VALUES
  ('oim-01', 'oi-01', 'mod-egg', 10000);

-- Bếp cập nhật trạng thái chế biến xong và phục vụ
UPDATE `order_item`
SET `kitchen_status` = 'served', `prepared_by` = 'u-admin', `completed_at` = NOW(3)
WHERE `id` = 'oi-01';

-- Ghi nhận hủy món oi-02
INSERT INTO `order_void` (`id`, `order`, `order_item`, `quantity`, `reason`, `voided_by`, `approved_by`) VALUES
  ('void-01', 'ord-01', 'oi-02', 1, 'Khách hủy trước khi làm', 'u-waiter1', 'u-admin');

-- Thanh toán hỗn hợp (2*75,000 + 10,000 topping + 10,000 phí = 170,000)
INSERT INTO `order_payment` (`id`, `order`, `payment_type`, `amount`) VALUES
  ('pay-01', 'ord-01', 'pt-cash', 100000),
  ('pay-02', 'ord-01', 'pt-transfer', 70000);

UPDATE `order` SET `status` = 'completed', `completed_at` = NOW(3) WHERE `id` = 'ord-01';

-- Ghi nhận hoàn tiền ví dụ (nếu có) & Kết ca cuối ngày
INSERT INTO `order_refund` (`id`, `order`, `order_item`, `amount`, `reason`, `created_by`, `approved_by`) VALUES
  ('ref-01', 'ord-01', 'oi-01', 10000, 'Hoàn lại tiền topping trứng', 'u-cashier', 'u-admin');

INSERT INTO `day_closing` (`id`, `opened_by`, `closed_by`, `opening_balance`, `total_cash`, `total_other_payments`, `expenses`, `closing_balance`, `status`, `closed_at`) VALUES
  ('dc-01', 'u-cashier', 'u-admin', 1000000, 100000, 70000, 10000, 1160000, 'closed', NOW(3));
```

### 3.5. Test Ràng buộc Khóa ngoại & Transaction Rollback

```sql
-- Test 1: Chèn dòng món trỏ vào đơn không tồn tại (PHẢI BÁO LỖI FK 1452)
INSERT INTO `order_item` (`id`, `order`, `item`, `quantity`, `price`)
VALUES ('oi-orphan', 'order-khong-ton-tai', 'mi-pho', 1, 75000);

-- Test 2: Transaction tự rollback khi hủy giao dịch
START TRANSACTION;
INSERT INTO `order` (`id`, `order_number`, `status`) VALUES ('ord-tx-test', 'ORD-TX', 'open');
ROLLBACK;

SELECT COUNT(*) AS so_don_sau_rollback FROM `order` WHERE `id` = 'ord-tx-test';
-- Kỳ vọng: 0
```

---

## Phần 4: Test Toàn bộ Dữ liệu mẫu & 12 Truy vấn Báo cáo (`003_seed_data.sql` + `004_queries.sql`)

Để test nhanh trên bộ dữ liệu mẫu đầy đủ cho cả **33 bảng**, chạy lại từ đầu bằng SQL:

```sql
DROP DATABASE IF EXISTS `restaurant_management`;
CREATE DATABASE `restaurant_management` CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
USE `restaurant_management`;

SOURCE 001_tables.sql;
SOURCE 002_foreign_keys.sql;
SOURCE 005_auth_procedures.sql;
SOURCE 003_seed_data.sql;

-- Test đăng nhập bằng tài khoản có sẵn trong 003_seed_data.sql
CALL sp_login('admin', 'Admin@123');
CALL sp_login('quanly', 'Quanly@123');
CALL sp_login('thungan1', 'Thungan@123');
CALL sp_login('phucvu1', 'Phucvu@123');
CALL sp_login('bep1', 'Bep@123');

-- Chạy toàn bộ 12 câu truy vấn báo cáo Q1 -> Q12
SOURCE 004_queries.sql;
```

### Kết quả kỳ vọng cho 12 truy vấn trong `004_queries.sql`

| Truy vấn | Nội dung báo cáo | Kết quả mong đợi trên `003_seed_data.sql` |
| --- | --- | --- |
| `Q1` | Danh sách món ăn & lợi nhuận dự kiến | 7 món; `Phở bò đặc biệt` lãi dự kiến `43,000` |
| `Q2` | Giá theo từng thực đơn vs giá gốc | 9 dòng; `Phở bò đặc biệt` trong `Thực đơn Trưa ưu đãi` là `70,000` |
| `Q3` | Sơ đồ bàn theo từng tầng | 5 bàn (Tầng 1: 3 bàn, Tầng 2: 2 bàn VIP) |
| `Q4` | Chi tiết tổng tiền hóa đơn (+ topping + phí) | `ORD-20261203-01 = 273,000`, `ORD-02 = 160,000`, `ORD-03 = 120,000`, `ORD-04 = 90,000` |
| `Q5` | Màn hình KDS bếp (món đang chờ/nấu/xong) | 2 món của `ORD-02` (`Bún chả` `preparing`, `Cà phê` `ready`) |
| `Q6` | Doanh thu theo hình thức thanh toán | Tiền mặt `270,000`, Chuyển khoản QR `123,000`, Thẻ `90,000` |
| `Q7` | Top món bán chạy (trừ món hủy) | `Trà đào cam sả` dẫn đầu với `3` ly |
| `Q8` | Đối soát phiếu kết ca cuối ngày | `quy_tinh_toan = quy_chot_ca = 1,428,000` |
| `Q9` | Cảnh báo nguyên liệu dưới `min_stock` | 2 nguyên liệu: `NL-03` (`Bánh phở tươi`: 3/5) và `NL-05` (`Đào ngâm hộp`: 2/4) |
| `Q10` | Định lượng & chi phí nguyên liệu từng món | 7 dòng định lượng kèm giá vốn ước tính |
| `Q11` | Tổng hợp nhập kho theo nhà cung cấp | 2 NCC, tổng giá trị nhập `8,238,000` (`6,540,000 + 1,698,000`) |
| `Q12` | Thống kê chấm công & đi muộn | 3 bản ghi chấm công (`NV003` đi muộn `10` phút) |

### Câu SQL đối soát chéo toàn vẹn số liệu cuối cùng

```sql
-- Kiểm tra không có phiếu nhập nào lệch tổng tiền chi tiết
SELECT ip.id, ip.total_amount, SUM(ipi.total_cost) AS sum_items
FROM inventory_purchase ip
JOIN inventory_purchase_item ipi ON ipi.purchase = ip.id
GROUP BY ip.id, ip.total_amount
HAVING ABS(ip.total_amount - sum_items) > 0.01;
-- Kỳ vọng: Empty set (0 rows)

-- Kiểm tra không có hóa đơn đã hoàn tất nào lệch giữa tổng tiền phải trả và tổng order_payment
SELECT
  o.id,
  COALESCE(SUM(CASE WHEN oi.kitchen_status <> 'cancelled' THEN oi.quantity * oi.price ELSE 0 END), 0)
    + COALESCE((
        SELECT SUM(oim.price)
        FROM order_item_modifier oim
        JOIN order_item oi2 ON oi2.id = oim.order_item
        WHERE oi2.`order` = o.id AND oi2.kitchen_status <> 'cancelled'
      ), 0)
    + o.service_charge AS expected_total,
  COALESCE((SELECT SUM(op.amount) FROM order_payment op WHERE op.`order` = o.id), 0) AS paid_total
FROM `order` o
JOIN order_item oi ON oi.`order` = o.id
WHERE o.status IN ('completed', 'refunded')
GROUP BY o.id, o.service_charge
HAVING ABS(expected_total - paid_total) > 0.01;
-- Kỳ vọng: Empty set (0 rows)
```

---

## Phần 5: Giải thích lệnh `CALL` (Stored Procedure) & bản SQL thuần tương đương

### 5.1. `CALL` là gì và tại sao lại dùng `CALL`?

- Trong MySQL, `CALL ten_thu_tuc(...)` dùng để **chạy một Stored Procedure (Thủ tục lưu trữ)** đã được định nghĩa sẵn trong `005_auth_procedures.sql`.
- Nói đơn giản, Stored Procedure giống như một "hàm" viết bằng SQL và lưu ngay bên trong MySQL Server.
- **Lý do dùng `CALL` khi chạy 100% trên DB (không có backend):**
  - Các nghiệp vụ như **Đăng nhập**, **Tạo Admin đầu tiên**, hay **Admin tạo/phân quyền/khóa nhân viên** cần làm **nhiều bước kiểm tra cùng lúc** (kiểm tra người gọi có đúng vai trò `role-admin` không, vai trò mới có tồn tại không, tự băm mật khẩu bằng `SHA2(..., 256)`, không cho Admin tự khóa chính mình...).
  - Nếu chỉ dùng `INSERT` / `UPDATE` trần, bất kỳ ai kết nối DB cũng chạy `INSERT` được mà DB không tự kiểm tra quyền Admin được. Nhờ Stored Procedure, toàn bộ kiểm tra quyền và báo lỗi (`SIGNAL SQLSTATE '45000'`) được xử lý tự động ngay trên MySQL.

### 5.2. Bên trong từng lệnh `CALL` thực chất chạy SQL gì? (Bản SQL thuần tương đương)

Nếu bạn muốn trình bày theo kiểu **SQL cơ bản** (`SELECT`, `INSERT`, `UPDATE`) không qua `CALL`, dưới đây là các câu lệnh tương đương mà từng Stored Procedure đang thực hiện:

- **`CALL sp_login('admin', 'Admin@123')`** ↔ Kiểm tra đăng nhập & lấy vai trò:
  ```sql
  SELECT u.id, u.employee_number, u.login, u.first_name, u.last_name,
         u.user_shift, r.id AS role_id, r.name AS role_name
  FROM `user` u
  LEFT JOIN `user_role` r ON r.id = u.user_role
  WHERE u.login = 'admin'
    AND u.password = SHA2('Admin@123', 256)
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL;
  ```

- **`CALL sp_bootstrap_admin(...)`** ↔ Tạo vai trò `role-admin` & tài khoản Admin đầu tiên:
  ```sql
  INSERT IGNORE INTO `user_role` (`id`, `name`, `description`)
  VALUES ('role-admin', 'Admin', 'Quản trị hệ thống, tạo và phân quyền tài khoản nhân viên');

  INSERT INTO `user` (`id`, `employee_number`, `login`, `password`, `first_name`, `last_name`, `user_role`, `employment_status`)
  VALUES ('u-admin', 'ADMIN01', 'admin', SHA2('Admin@123', 256), 'Hệ thống', 'Quản trị', 'role-admin', 'active');
  ```

- **`CALL sp_admin_create_employee(...)`** ↔ Tạo tài khoản nhân viên mới:
  ```sql
  INSERT INTO `user` (`id`, `employee_number`, `login`, `password`, `first_name`, `last_name`, `phone`, `email`, `user_role`, `user_shift`, `hire_date`, `employment_status`)
  VALUES ('u-waiter2', 'NV006', 'phucvu2', SHA2('Phucvu@123', 256), 'Linh', 'Đỗ Thùy', '0901000006', 'linh.dt@nhahang.vn', 'role-waiter', 'shift-morning', CURRENT_DATE(), 'active');
  ```

- **`CALL sp_admin_set_employee_role(...)`** ↔ Đổi vai trò & ca làm cho nhân viên:
  ```sql
  UPDATE `user`
  SET `user_role` = 'role-cashier', `user_shift` = 'shift-afternoon'
  WHERE `id` = 'u-waiter1';
  ```

- **`CALL sp_admin_set_employee_status(...)`** ↔ Khóa mềm / mở khóa tài khoản nhân viên:
  ```sql
  -- Khóa tài khoản (giữ lại lịch sử hóa đơn/chấm công)
  UPDATE `user` SET `employment_status` = 'inactive', `deleted_at` = NOW(3) WHERE `id` = 'u-waiter1';

  -- Mở khóa lại tài khoản
  UPDATE `user` SET `employment_status` = 'active', `deleted_at` = NULL WHERE `id` = 'u-waiter1';
  ```

- **`CALL sp_change_password(...)`** ↔ Đổi mật khẩu:
  ```sql
  UPDATE `user`
  SET `password` = SHA2('MatKhauMoi@456', 256)
  WHERE `id` = 'u-waiter1'
    AND `password` = SHA2('Phucvu@123', 256)
    AND `employment_status` = 'active'
    AND `deleted_at` IS NULL;
  ```
