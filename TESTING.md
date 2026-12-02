# KỊCH BẢN KIỂM THỬ DB QUẢN LÝ NHÀ HÀNG (100% SQL TRÊN MYSQL)

Tài liệu gồm toàn bộ câu lệnh **SQL thuần chạy trực tiếp trên MySQL** cho **33 bảng**, **51 khóa ngoại** và **6 Stored Procedures**, sắp xếp theo đúng trình tự nghiệp vụ:

**Chuẩn bị DB → Bước 1: Tạo tài khoản Admin → Bước 2: Admin tạo tài khoản nhân viên → Bước 3: Login → Bước 4: Quản lý nhà hàng & Full 12 Báo cáo (`Q1`–`Q12`)**

---

## Chuẩn bị Database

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

---

## Bước 1: Tạo tài khoản Admin

Khởi tạo danh mục vai trò, ca làm chuẩn và tạo tài khoản Admin đầu tiên bằng `sp_bootstrap_admin`:

```sql
INSERT INTO `user_role` (`id`, `name`, `description`) VALUES
  ('role-cashier', 'Thu ngân', 'Lập hóa đơn và thu tiền'),
  ('role-waiter', 'Phục vụ', 'Nhận bàn và ghi order'),
  ('role-chef', 'Đầu bếp', 'Chế biến món tại bếp');

INSERT INTO `shift` (`id`, `name`, `start_time`, `end_time`, `ends_next_day`) VALUES
  ('shift-morning', 'Ca sáng', '07:00:00', '15:00:00', 0),
  ('shift-afternoon', 'Ca chiều', '15:00:00', '23:00:00', 0);

-- Tạo tài khoản Admin đầu tiên (tự tạo vai trò role-admin và băm SHA2 mật khẩu)
CALL sp_bootstrap_admin('u-admin', 'admin', 'Admin@123', 'Hệ thống', 'Quản trị');

SELECT id, login, user_role, employment_status
FROM `user`
WHERE id = 'u-admin';
-- Kỳ vọng: u-admin | admin | role-admin | active

-- Thử tạo thêm Admin thứ hai (PHẢI BÁO LỖI chặn tạo trùng)
CALL sp_bootstrap_admin('u-admin-2', 'admin2', 'Admin@123', 'Fake', 'Admin');
-- Kỳ vọng lỗi 45000: Đã tồn tại tài khoản Admin trong hệ thống
```

---

## Bước 2: Admin tạo tài khoản nhân viên & phân quyền

Admin (`u-admin`) tạo tài khoản cho Thu ngân, Phục vụ, Đầu bếp; kiểm tra phân quyền, đổi vai trò và khóa/mở khóa tài khoản:

```sql
-- Admin tạo 3 tài khoản nhân viên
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

CALL sp_admin_create_employee(
  'u-admin', 'u-chef1', 'NV004', 'bep1', 'Bep@123',
  'Bảo', 'Phạm Quốc', '0901000004', 'bao.pq@nhahang.vn',
  'role-chef', 'shift-morning'
);

-- Nhân viên thường không được tự tạo tài khoản mới (PHẢI BÁO LỖI)
CALL sp_admin_create_employee(
  'u-waiter1', 'u-waiter2', 'NV005', 'phucvu2', 'Phucvu@123',
  'Linh', 'Đỗ Thùy', NULL, NULL, 'role-waiter', 'shift-morning'
);
-- Kỳ vọng lỗi 45000: Chỉ Admin đang hoạt động mới có quyền tạo tài khoản nhân viên

-- Admin tạo thêm u-waiter2, đổi vai trò sang Thu ngân ca chiều và khóa tạm thời
CALL sp_admin_create_employee(
  'u-admin', 'u-waiter2', 'NV005', 'phucvu2', 'Phucvu@123',
  'Linh', 'Đỗ Thùy', NULL, NULL, 'role-waiter', 'shift-morning'
);
CALL sp_admin_set_employee_role('u-admin', 'u-waiter2', 'role-cashier', 'shift-afternoon');
CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'inactive');

-- Chặn Admin tự khóa chính mình (PHẢI BÁO LỖI)
CALL sp_admin_set_employee_status('u-admin', 'u-admin', 'inactive');
-- Kỳ vọng lỗi 45000: Admin không thể tự khóa tài khoản của chính mình
```

---

## Bước 3: Login (Admin & Nhân viên)

Kiểm tra đăng nhập cho tài khoản Admin và các tài khoản nhân viên đã tạo ở Bước 2:

```sql
-- 1. Đăng nhập Admin
CALL sp_login('admin', 'Admin@123');
-- Kỳ vọng: id='u-admin', role_id='role-admin', role_name='Admin'

-- 2. Đăng nhập nhân viên Thu ngân, Phục vụ, Đầu bếp
CALL sp_login('thungan1', 'Thungan@123'); -- role_name='Thu ngân'
CALL sp_login('phucvu1', 'Phucvu@123');   -- role_name='Phục vụ'
CALL sp_login('bep1', 'Bep@123');         -- role_name='Đầu bếp'

-- 3. Đăng nhập sai mật khẩu (PHẢI BÁO LỖI)
CALL sp_login('phucvu1', 'SaiMatKhau');
-- Kỳ vọng lỗi 45000: Sai tên đăng nhập, mật khẩu hoặc tài khoản đã bị khóa

-- 4. Đăng nhập tài khoản đang bị Admin khóa (PHẢI BÁO LỖI)
CALL sp_login('phucvu2', 'Phucvu@123');
-- Kỳ vọng lỗi 45000: Sai tên đăng nhập, mật khẩu hoặc tài khoản đã bị khóa

-- 5. Admin mở khóa lại, nhân viên tự đổi mật khẩu và đăng nhập bằng mật khẩu mới
CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'active');
CALL sp_change_password('u-waiter2', 'Phucvu@123', 'MatKhauMoi@456');
CALL sp_login('phucvu2', 'MatKhauMoi@456');
-- Kỳ vọng: id='u-waiter2', role_id='role-cashier', user_shift='shift-afternoon'
```

---

## Bước 4: Quản lý nhà hàng

Sử dụng chính các tài khoản đã được tạo và đăng nhập ở Bước 1–3 để thực hiện trọn vẹn nghiệp vụ:

### 4.1. Phân ca & Chấm công nhân viên
```sql
INSERT INTO `scheduled_shift` (`id`, `user`, `shift`, `work_date`, `start_at`, `end_at`, `status`) VALUES
  ('ss-01', 'u-cashier', 'shift-morning', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'completed'),
  ('ss-02', 'u-waiter1', 'shift-morning', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'completed');

INSERT INTO `time_entry` (`id`, `user`, `scheduled_shift`, `clock_in`, `clock_out`, `late_minutes`, `status`, `approved_by`) VALUES
  ('te-01', 'u-cashier', 'ss-01', '2026-12-03 06:58:00', '2026-12-03 15:05:00', 0, 'approved', 'u-admin'),
  ('te-02', 'u-waiter1', 'ss-02', '2026-12-03 07:10:00', '2026-12-03 15:00:00', 10, 'approved', 'u-admin');

SELECT u.login, r.name AS role_name, s.name AS shift_name, te.late_minutes
FROM `time_entry` te
JOIN `user` u ON u.id = te.user
JOIN `user_role` r ON r.id = u.user_role
JOIN `scheduled_shift` ss ON ss.id = te.scheduled_shift
JOIN `shift` s ON s.id = ss.shift
WHERE u.id = 'u-waiter1';
-- Kỳ vọng: phucvu1 | Phục vụ | Ca sáng | 10
```

### 4.2. Khu vực, Bàn ăn, Thực đơn, Món ăn & Tùy chọn
```sql
INSERT INTO `floor` (`id`, `name`, `priority`) VALUES ('floor-1', 'Tầng 1', 1);
INSERT INTO `floor_table` (`id`, `floor`, `name`, `number`, `capacity`, `status`, `qr_token`) VALUES
  ('tbl-101', 'floor-1', 'Bàn 101', '101', 4, 'available', 'QR-101');
INSERT INTO `order_type` (`id`, `name`, `allow_service_charges`) VALUES ('ot-dinein', 'Tại bàn', 1);

INSERT INTO `category` (`id`, `name`, `priority`) VALUES ('cat-main', 'Món chính', 1);
INSERT INTO `kitchen` (`id`, `name`, `priority`) VALUES ('kit-hot', 'Bếp nóng', 1);

INSERT INTO `menu_item` (`id`, `number`, `name`, `category`, `kitchen`, `price`, `cost`) VALUES
  ('mi-pho', 'M01', 'Phở bò đặc biệt 🍜', 'cat-main', 'kit-hot', 75000, 32000),
  ('mi-che', 'M02', 'Chè khúc bạch', 'cat-main', 'kit-hot', 35000, 12000);

INSERT INTO `menu` (`id`, `name`, `start_from`, `end_time`, `active`) VALUES
  ('menu-lunch', 'Thực đơn Trưa', '10:00:00', '14:00:00', 1);
INSERT INTO `menu_menu_item` (`id`, `menu`, `menu_item`, `price`, `active`) VALUES
  ('mmi-01', 'menu-lunch', 'mi-pho', 70000, 1);

INSERT INTO `modifier_group` (`id`, `name`) VALUES ('mg-topping', 'Topping thêm');
INSERT INTO `modifier` (`id`, `modifier_group`, `name`, `price`) VALUES ('mod-egg', 'mg-topping', 'Trứng chần', 10000);
INSERT INTO `menu_item_modifier_group` (`id`, `menu_item`, `modifier_group`, `is_required`) VALUES ('mimg-01', 'mi-pho', 'mg-topping', 0);

SELECT mi.name, mmi.price
FROM `menu_menu_item` mmi
JOIN `menu_item` mi ON mi.id = mmi.menu_item
WHERE mmi.menu = 'menu-lunch' AND mmi.active = 1;
-- Kỳ vọng: Phở bò đặc biệt 🍜 | 70000
```

### 4.3. Kho nguyên liệu, Định lượng, Nhập kho & Xuất bếp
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
  ('iss-01', 'PX-001', 'kitchen', 'kit-hot', 'u-chef1', 'posted');
INSERT INTO `inventory_issue_item` (`id`, `issue`, `item`, `quantity`, `unit_cost`) VALUES
  ('ii-01', 'iss-01', 'ing-beef', 1.5, 240000);

SELECT ip.total_amount, SUM(ipi.total_cost) AS sum_items
FROM `inventory_purchase` ip
JOIN `inventory_purchase_item` ipi ON ipi.purchase = ip.id
WHERE ip.id = 'pur-01'
GROUP BY ip.id, ip.total_amount;
-- Kỳ vọng: 4800000 | 4800000
```

### 4.4. Mở đơn, Gọi món, Bếp chế biến, Hủy món, Thanh toán, Hoàn tiền & Kết ca
```sql
INSERT INTO `payment_type` (`id`, `name`, `type`) VALUES
  ('pt-cash', 'Tiền mặt', 'cash'),
  ('pt-transfer', 'Chuyển khoản QR', 'bank_transfer');

-- Phục vụ (u-waiter1) mở đơn, Thu ngân (u-cashier) phụ trách thanh toán
INSERT INTO `order` (`id`, `order_number`, `table`, `order_type`, `user`, `cashier`, `covers`, `status`, `service_charge`) VALUES
  ('ord-01', 'ORD-001', 'tbl-101', 'ot-dinein', 'u-waiter1', 'u-cashier', 2, 'open', 10000);

INSERT INTO `order_item` (`id`, `order`, `item`, `kitchen`, `quantity`, `price`, `kitchen_status`, `created_by`) VALUES
  ('oi-01', 'ord-01', 'mi-pho', 'kit-hot', 2, 75000, 'pending', 'u-waiter1'),
  ('oi-02', 'ord-01', 'mi-che', 'kit-hot', 1, 35000, 'cancelled', 'u-waiter1');

INSERT INTO `order_item_modifier` (`id`, `order_item`, `modifier`, `price`) VALUES
  ('oim-01', 'oi-01', 'mod-egg', 10000);

-- Đầu bếp (u-chef1) chế biến xong
UPDATE `order_item`
SET `kitchen_status` = 'served', `prepared_by` = 'u-chef1', `completed_at` = NOW(3)
WHERE `id` = 'oi-01';

-- Ghi nhận hủy món (Admin duyệt)
INSERT INTO `order_void` (`id`, `order`, `order_item`, `quantity`, `reason`, `voided_by`, `approved_by`) VALUES
  ('void-01', 'ord-01', 'oi-02', 1, 'Khách hủy trước khi làm', 'u-waiter1', 'u-admin');

-- Thu ngân (u-cashier) thu tiền hỗn hợp (2*75,000 + 10,000 topping + 10,000 phí = 170,000)
INSERT INTO `order_payment` (`id`, `order`, `payment_type`, `amount`) VALUES
  ('pay-01', 'ord-01', 'pt-cash', 100000),
  ('pay-02', 'ord-01', 'pt-transfer', 70000);

UPDATE `order` SET `status` = 'completed', `completed_at` = NOW(3) WHERE `id` = 'ord-01';

-- Ghi nhận hoàn tiền & Kết ca cuối ngày
INSERT INTO `order_refund` (`id`, `order`, `order_item`, `amount`, `reason`, `created_by`, `approved_by`) VALUES
  ('ref-01', 'ord-01', 'oi-01', 10000, 'Hoàn lại tiền topping trứng', 'u-cashier', 'u-admin');

INSERT INTO `day_closing` (`id`, `opened_by`, `closed_by`, `opening_balance`, `total_cash`, `total_other_payments`, `expenses`, `closing_balance`, `status`, `closed_at`) VALUES
  ('dc-01', 'u-cashier', 'u-admin', 1000000, 100000, 70000, 10000, 1160000, 'closed', NOW(3));

SELECT (opening_balance + total_cash + total_other_payments - expenses) AS expected_closing, closing_balance
FROM `day_closing` WHERE `id` = 'dc-01';
-- Kỳ vọng: 1160000 | 1160000
```

### 4.5. Ràng buộc Khóa ngoại & Transaction Rollback
```sql
-- Chặn dữ liệu mồ côi (PHẢI BÁO LỖI FK 1452)
INSERT INTO `order_item` (`id`, `order`, `item`, `quantity`, `price`)
VALUES ('oi-orphan', 'order-khong-ton-tai', 'mi-pho', 1, 75000);

-- Transaction tự rollback khi hủy giao dịch
START TRANSACTION;
INSERT INTO `order` (`id`, `order_number`, `status`) VALUES ('ord-tx-test', 'ORD-TX', 'open');
ROLLBACK;

SELECT COUNT(*) AS so_don_sau_rollback FROM `order` WHERE `id` = 'ord-tx-test';
-- Kỳ vọng: 0
```

### 4.6. Nạp toàn bộ dữ liệu mẫu chạy tay & Chạy Full 12 Truy vấn Báo cáo (`Q1`–`Q12`)

Nếu chạy tay trực tiếp trong **MySQL Workbench / DBeaver / phpMyAdmin**, reset lại DB sạch (`001_tables.sql` + `002_foreign_keys.sql` + `005_auth_procedures.sql`) rồi copy-paste toàn bộ khối `INSERT` bên dưới (tương đương file `003_seed_data.sql` phủ đủ **33/33 bảng**):

```sql
SET NAMES utf8mb4;

-- 1. NHÂN SỰ, PHÂN QUYỀN & CA LÀM (5 bảng)
INSERT INTO `user_role` (`id`, `name`, `description`) VALUES
  ('role-admin', 'Admin', 'Quản trị hệ thống, tạo và phân quyền tài khoản nhân viên'),
  ('role-mgr', 'Quản lý', 'Quản lý toàn bộ vận hành, duyệt hủy/hoàn và kết ca'),
  ('role-cashier', 'Thu ngân', 'Lập hóa đơn, thu tiền và kết ca'),
  ('role-waiter', 'Phục vụ', 'Nhận bàn, ghi order và phục vụ khách'),
  ('role-chef', 'Đầu bếp', 'Nhận phiếu bếp, chế biến và xuất kho');

INSERT INTO `shift` (`id`, `name`, `start_time`, `end_time`, `ends_next_day`) VALUES
  ('shift-morning', 'Ca sáng', '07:00:00', '15:00:00', 0),
  ('shift-afternoon', 'Ca chiều', '15:00:00', '23:00:00', 0),
  ('shift-night', 'Ca đêm', '22:00:00', '06:00:00', 1);

INSERT INTO `user` (`id`, `employee_number`, `login`, `password`, `first_name`, `last_name`, `phone`, `email`, `user_role`, `user_shift`, `hire_date`, `employment_status`) VALUES
  ('u-admin', 'ADMIN01', 'admin', SHA2('Admin@123', 256), 'Hệ thống', 'Quản trị', '0901000000', 'admin@nhahang.vn', 'role-admin', NULL, '2024-01-01', 'active'),
  ('u-mgr', 'NV001', 'quanly', SHA2('Quanly@123', 256), 'Quân', 'Nguyễn Minh', '0901000001', 'quan.nm@nhahang.vn', 'role-mgr', 'shift-morning', '2024-01-10', 'active'),
  ('u-cashier', 'NV002', 'thungan1', SHA2('Thungan@123', 256), 'Hà', 'Trần Thu', '0901000002', 'ha.tt@nhahang.vn', 'role-cashier', 'shift-morning', '2024-03-15', 'active'),
  ('u-waiter1', 'NV003', 'phucvu1', SHA2('Phucvu@123', 256), 'Nam', 'Lê Hoàng', '0901000003', 'nam.lh@nhahang.vn', 'role-waiter', 'shift-morning', '2025-02-01', 'active'),
  ('u-chef1', 'NV004', 'bep1', SHA2('Bep@123', 256), 'Bảo', 'Phạm Quốc', '0901000004', 'bao.pq@nhahang.vn', 'role-chef', 'shift-morning', '2024-06-20', 'active'),
  ('u-bar1', 'NV005', 'phache1', SHA2('Phache@123', 256), 'Anh', 'Võ Lan', '0901000005', 'anh.vl@nhahang.vn', 'role-chef', 'shift-afternoon', '2025-05-12', 'active');

INSERT INTO `scheduled_shift` (`id`, `user`, `shift`, `work_date`, `start_at`, `end_at`, `status`, `notes`) VALUES
  ('ss-01', 'u-cashier', 'shift-morning', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'completed', 'Ca mở hàng sáng'),
  ('ss-02', 'u-waiter1', 'shift-morning', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'completed', 'Phụ trách tầng 1'),
  ('ss-03', 'u-chef1', 'shift-morning', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'scheduled', 'Trực bếp nóng'),
  ('ss-04', 'u-bar1', 'shift-afternoon', '2026-12-03', '2026-12-03 15:00:00', '2026-12-03 23:00:00', 'scheduled', 'Quầy pha chế ca chiều');

INSERT INTO `time_entry` (`id`, `user`, `scheduled_shift`, `clock_in`, `clock_out`, `late_minutes`, `early_leave_minutes`, `status`, `approved_by`, `notes`) VALUES
  ('te-01', 'u-cashier', 'ss-01', '2026-12-03 06:58:00', '2026-12-03 15:05:00', 0, 0, 'approved', 'u-mgr', 'Đúng giờ'),
  ('te-02', 'u-waiter1', 'ss-02', '2026-12-03 07:10:00', '2026-12-03 15:00:00', 10, 0, 'approved', 'u-mgr', 'Đi muộn 10 phút do kẹt xe'),
  ('te-03', 'u-chef1', 'ss-03', '2026-12-03 06:55:00', NULL, 0, 0, 'open', NULL, 'Đang trong ca làm');

-- 2. KHU VỰC & BÀN ĂN (3 bảng)
INSERT INTO `floor` (`id`, `name`, `priority`) VALUES
  ('floor-1', 'Tầng 1 - Sảnh chính', 1),
  ('floor-2', 'Tầng 2 - Phòng VIP', 2);

INSERT INTO `floor_table` (`id`, `floor`, `name`, `number`, `capacity`, `status`, `qr_token`, `priority`) VALUES
  ('tbl-101', 'floor-1', 'Bàn 101', '101', 4, 'available', 'QR-101', 1),
  ('tbl-102', 'floor-1', 'Bàn 102', '102', 4, 'occupied', 'QR-102', 2),
  ('tbl-103', 'floor-1', 'Bàn 103', '103', 6, 'available', 'QR-103', 3),
  ('tbl-201', 'floor-2', 'VIP 201', '201', 8, 'reserved', 'QR-201', 1),
  ('tbl-202', 'floor-2', 'VIP 202', '202', 10, 'available', 'QR-202', 2);

INSERT INTO `order_type` (`id`, `name`, `allow_service_charges`, `priority`) VALUES
  ('ot-dinein', 'Tại bàn', 1, 1),
  ('ot-takeaway', 'Mang đi', 0, 2),
  ('ot-delivery', 'Giao hàng', 0, 3);

-- 3. THỰC ĐƠN, MÓN ĂN, TÙY CHỌN & BẾP
INSERT INTO `category` (`id`, `name`, `parent`, `priority`, `show_in_menu`) VALUES
  ('cat-food', 'Món ăn', NULL, 1, 1),
  ('cat-appetizer', 'Khai vị', 'cat-food', 2, 1),
  ('cat-main', 'Món chính', 'cat-food', 3, 1),
  ('cat-drink', 'Đồ uống', NULL, 4, 1),
  ('cat-dessert', 'Tráng miệng', NULL, 5, 1);

INSERT INTO `kitchen` (`id`, `name`, `priority`) VALUES
  ('kit-hot', 'Bếp nóng', 1),
  ('kit-cold', 'Bếp lạnh', 2),
  ('kit-bar', 'Quầy pha chế', 3);

INSERT INTO `menu_item` (`id`, `number`, `name`, `category`, `kitchen`, `price`, `cost`, `image_url`, `is_available`, `priority`) VALUES
  ('mi-goi', 'M01', 'Gỏi cuốn tôm thịt', 'cat-appetizer', 'kit-cold', 55000, 22000, '/images/goi-cuon.jpg', 1, 1),
  ('mi-pho', 'M02', 'Phở bò đặc biệt', 'cat-main', 'kit-hot', 75000, 32000, '/images/pho-bo.jpg', 1, 2),
  ('mi-buncha', 'M03', 'Bún chả Hà Nội', 'cat-main', 'kit-hot', 65000, 28000, '/images/bun-cha.jpg', 1, 3),
  ('mi-comtam', 'M04', 'Cơm tấm sườn bì chả', 'cat-main', 'kit-hot', 60000, 25000, '/images/com-tam.jpg', 1, 4),
  ('mi-tradao', 'M05', 'Trà đào cam sả', 'cat-drink', 'kit-bar', 35000, 10000, '/images/tra-dao.jpg', 1, 5),
  ('mi-caphe', 'M06', 'Cà phê sữa đá', 'cat-drink', 'kit-bar', 30000, 8000, '/images/ca-phe.jpg', 1, 6),
  ('mi-che', 'M07', 'Chè khúc bạch', 'cat-dessert', 'kit-cold', 35000, 12000, '/images/che-khuc-bach.jpg', 1, 7);

INSERT INTO `menu` (`id`, `name`, `start_from`, `end_time`, `active`) VALUES
  ('menu-lunch', 'Thực đơn Trưa ưu đãi', '10:00:00', '14:00:00', 1),
  ('menu-all', 'Thực đơn Cả ngày', '07:00:00', '22:00:00', 1);

INSERT INTO `menu_menu_item` (`id`, `menu`, `menu_item`, `price`, `active`) VALUES
  ('mmi-01', 'menu-lunch', 'mi-pho', 70000, 1),
  ('mmi-02', 'menu-lunch', 'mi-buncha', 60000, 1),
  ('mmi-03', 'menu-lunch', 'mi-comtam', 55000, 1),
  ('mmi-04', 'menu-lunch', 'mi-tradao', 35000, 1),
  ('mmi-05', 'menu-all', 'mi-goi', 55000, 1),
  ('mmi-06', 'menu-all', 'mi-pho', 75000, 1),
  ('mmi-07', 'menu-all', 'mi-tradao', 35000, 1),
  ('mmi-08', 'menu-all', 'mi-caphe', 30000, 1),
  ('mmi-09', 'menu-all', 'mi-che', 35000, 1);

INSERT INTO `modifier_group` (`id`, `name`, `min_select`, `max_select`, `priority`) VALUES
  ('mg-topping', 'Topping thêm', 0, 3, 1),
  ('mg-ice', 'Mức đá', 1, 1, 2),
  ('mg-sugar', 'Mức đường', 1, 1, 3);

INSERT INTO `modifier` (`id`, `modifier_group`, `name`, `price`) VALUES
  ('mod-egg', 'mg-topping', 'Trứng chần', 10000),
  ('mod-beef', 'mg-topping', 'Thêm thịt bò', 25000),
  ('mod-pearl', 'mg-topping', 'Trân châu trắng', 8000),
  ('mod-ice-less', 'mg-ice', 'Ít đá', 0),
  ('mod-ice-normal', 'mg-ice', 'Đá bình thường', 0),
  ('mod-sugar-50', 'mg-sugar', '50% đường', 0);

INSERT INTO `menu_item_modifier_group` (`id`, `menu_item`, `modifier_group`, `is_required`, `priority`) VALUES
  ('mimg-01', 'mi-pho', 'mg-topping', 0, 1),
  ('mimg-02', 'mi-tradao', 'mg-topping', 0, 1),
  ('mimg-03', 'mi-tradao', 'mg-ice', 1, 2),
  ('mimg-04', 'mi-tradao', 'mg-sugar', 1, 3),
  ('mimg-05', 'mi-caphe', 'mg-ice', 1, 1),
  ('mimg-06', 'mi-caphe', 'mg-sugar', 1, 2);

-- 4. KHO NGUYÊN LIỆU, ĐỊNH LƯỢNG & NHẬP/XUẤT KHO
INSERT INTO `inventory_category` (`id`, `name`, `priority`) VALUES
  ('ic-meat', 'Thịt & Hải sản', 1),
  ('ic-veg', 'Rau củ & Gia vị', 2),
  ('ic-dry', 'Gạo, Bún & Bánh phở', 3),
  ('ic-bev', 'Trà, Cà phê & Sữa', 4);

INSERT INTO `inventory_uom` (`id`, `code`, `name`, `base_factor`, `is_active`) VALUES
  ('uom-kg', 'kg', 'Kilôgam', 1, 1),
  ('uom-g', 'g', 'Gam', 0.001, 1),
  ('uom-l', 'l', 'Lít', 1, 1),
  ('uom-hop', 'hop', 'Hộp', 1, 1);

INSERT INTO `inventory_supplier` (`id`, `name`, `phone`, `email`, `address`) VALUES
  ('sup-meat', 'Công ty Thực phẩm Sạch Việt', '0909111222', 'sales@tpviet.vn', '123 Nguyễn Trãi, Thanh Xuân, Hà Nội'),
  ('sup-bev', 'Công ty Nguyên liệu Pha chế Á Châu', '0909333444', 'order@achau.vn', '45 Lê Văn Lương, Cầu Giấy, Hà Nội');

INSERT INTO `inventory_item` (`id`, `code`, `name`, `category`, `uom`, `stock_quantity`, `min_stock`, `average_price`) VALUES
  ('ing-beef', 'NL-01', 'Thịt bò thăn', 'ic-meat', 'uom-kg', 18.5, 5.0, 240000),
  ('ing-pork', 'NL-02', 'Thịt ba chỉ', 'ic-meat', 'uom-kg', 12.0, 5.0, 145000),
  ('ing-noodle', 'NL-03', 'Bánh phở tươi', 'ic-dry', 'uom-kg', 3.0, 5.0, 22000),
  ('ing-tea', 'NL-04', 'Trà đen túi lọc', 'ic-bev', 'uom-hop', 20.0, 5.0, 65000),
  ('ing-peach', 'NL-05', 'Đào ngâm hộp', 'ic-bev', 'uom-hop', 2.0, 4.0, 52000),
  ('ing-milk', 'NL-06', 'Sữa đặc', 'ic-bev', 'uom-hop', 15.0, 5.0, 24000);

INSERT INTO `menu_item_recipe` (`id`, `menu_item`, `item`, `quantity`) VALUES
  ('mir-01', 'mi-pho', 'ing-beef', 0.18),
  ('mir-02', 'mi-pho', 'ing-noodle', 0.22),
  ('mir-03', 'mi-buncha', 'ing-pork', 0.16),
  ('mir-04', 'mi-comtam', 'ing-pork', 0.15),
  ('mir-05', 'mi-tradao', 'ing-tea', 0.05),
  ('mir-06', 'mi-tradao', 'ing-peach', 0.10),
  ('mir-07', 'mi-caphe', 'ing-milk', 0.08);

INSERT INTO `inventory_purchase` (`id`, `invoice_number`, `supplier`, `created_by`, `status`, `total_amount`, `comments`, `created_at`) VALUES
  ('pur-01', 'PN-202612-01', 'sup-meat', 'u-mgr', 'posted', 6540000, 'Nhập thịt tươi đầu ngày', '2026-12-03 06:30:00'),
  ('pur-02', 'PN-202612-02', 'sup-bev', 'u-mgr', 'posted', 1698000, 'Nhập nguyên liệu quầy bar', '2026-12-03 06:45:00');

INSERT INTO `inventory_purchase_item` (`id`, `purchase`, `item`, `quantity`, `unit_price`, `total_cost`, `expiry_date`) VALUES
  ('pi-01', 'pur-01', 'ing-beef', 20, 240000, 4800000, '2026-12-06'),
  ('pi-02', 'pur-01', 'ing-pork', 12, 145000, 1740000, '2026-12-05'),
  ('pi-03', 'pur-02', 'ing-tea', 10, 65000, 650000, '2027-06-01'),
  ('pi-04', 'pur-02', 'ing-peach', 10, 52000, 520000, '2027-03-01'),
  ('pi-05', 'pur-02', 'ing-milk', 22, 24000, 528000, '2027-05-01');

INSERT INTO `inventory_issue` (`id`, `issue_number`, `issue_type`, `kitchen`, `created_by`, `status`, `comments`, `created_at`) VALUES
  ('iss-01', 'PX-202612-01', 'kitchen', 'kit-hot', 'u-chef1', 'posted', 'Xuất thịt bò và bánh phở cho ca sáng', '2026-12-03 07:15:00'),
  ('iss-02', 'PX-202612-02', 'waste', 'kit-bar', 'u-bar1', 'posted', 'Hủy 1 hộp đào bị móp', '2026-12-03 09:00:00');

INSERT INTO `inventory_issue_item` (`id`, `issue`, `item`, `quantity`, `unit_cost`, `comments`) VALUES
  ('ii-01', 'iss-01', 'ing-beef', 1.5, 240000, 'Nấu phở sáng'),
  ('ii-02', 'iss-01', 'ing-noodle', 4.0, 22000, 'Bánh phở trong ngày'),
  ('ii-03', 'iss-02', 'ing-peach', 1.0, 52000, 'Hỏng bao bì');

-- 5. ĐƠN HÀNG, THANH TOÁN, HỦY/HOÀN & KẾT CA
INSERT INTO `payment_type` (`id`, `name`, `type`) VALUES
  ('pt-cash', 'Tiền mặt', 'cash'),
  ('pt-transfer', 'Chuyển khoản QR', 'bank_transfer'),
  ('pt-card', 'Thẻ ATM / Visa', 'card');

INSERT INTO `order` (`id`, `order_number`, `table`, `order_type`, `user`, `cashier`, `covers`, `status`, `service_charge`, `notes`, `created_at`, `completed_at`) VALUES
  ('ord-01', 'ORD-20261203-01', 'tbl-101', 'ot-dinein', 'u-waiter1', 'u-cashier', 3, 'completed', 10000, 'Khách bàn 101 ăn sáng', '2026-12-03 08:10:00', '2026-12-03 09:05:00'),
  ('ord-02', 'ORD-20261203-02', 'tbl-102', 'ot-dinein', 'u-waiter1', NULL, 2, 'open', 0, 'Đang phục vụ bàn 102', '2026-12-03 11:20:00', NULL),
  ('ord-03', 'ORD-20261203-03', NULL, 'ot-takeaway', 'u-cashier', 'u-cashier', 1, 'completed', 0, 'Khách đặt mang về', '2026-12-03 11:45:00', '2026-12-03 12:00:00'),
  ('ord-04', 'ORD-20261203-04', 'tbl-103', 'ot-dinein', 'u-waiter1', 'u-cashier', 2, 'refunded', 0, 'Hoàn tiền 1 món gỏi cuốn', '2026-12-03 12:15:00', '2026-12-03 12:50:00');

INSERT INTO `order_item` (`id`, `order`, `item`, `kitchen`, `quantity`, `price`, `kitchen_status`, `comments`, `created_by`, `prepared_by`, `completed_at`) VALUES
  ('oi-01', 'ord-01', 'mi-pho', 'kit-hot', 2, 75000, 'served', 'Không hành', 'u-waiter1', 'u-chef1', '2026-12-03 08:22:00'),
  ('oi-02', 'ord-01', 'mi-tradao', 'kit-bar', 2, 35000, 'served', NULL, 'u-waiter1', 'u-bar1', '2026-12-03 08:16:00'),
  ('oi-03', 'ord-01', 'mi-che', 'kit-cold', 1, 35000, 'cancelled', 'Khách hủy trước khi làm', 'u-waiter1', NULL, NULL),
  ('oi-04', 'ord-02', 'mi-buncha', 'kit-hot', 2, 65000, 'preparing', NULL, 'u-waiter1', 'u-chef1', NULL),
  ('oi-05', 'ord-02', 'mi-caphe', 'kit-bar', 1, 30000, 'ready', NULL, 'u-waiter1', 'u-bar1', '2026-12-03 11:25:00'),
  ('oi-06', 'ord-03', 'mi-comtam', 'kit-hot', 2, 60000, 'served', 'Đóng hộp riêng', 'u-cashier', 'u-chef1', '2026-12-03 11:55:00'),
  ('oi-07', 'ord-04', 'mi-goi', 'kit-cold', 1, 55000, 'served', 'Ra món chậm', 'u-waiter1', 'u-chef1', '2026-12-03 12:40:00'),
  ('oi-08', 'ord-04', 'mi-tradao', 'kit-bar', 1, 35000, 'served', NULL, 'u-waiter1', 'u-bar1', '2026-12-03 12:22:00');

INSERT INTO `order_item_modifier` (`id`, `order_item`, `modifier`, `price`) VALUES
  ('oim-01', 'oi-01', 'mod-egg', 10000),
  ('oim-02', 'oi-01', 'mod-beef', 25000),
  ('oim-03', 'oi-02', 'mod-ice-less', 0),
  ('oim-04', 'oi-02', 'mod-pearl', 8000),
  ('oim-05', 'oi-05', 'mod-ice-normal', 0),
  ('oim-06', 'oi-05', 'mod-sugar-50', 0);

INSERT INTO `order_payment` (`id`, `order`, `payment_type`, `amount`, `paid_at`, `comments`) VALUES
  ('pay-01', 'ord-01', 'pt-cash', 150000, '2026-12-03 09:05:00', 'Tiền mặt'),
  ('pay-02', 'ord-01', 'pt-transfer', 123000, '2026-12-03 09:05:00', 'Chuyển khoản phần còn lại'),
  ('pay-03', 'ord-03', 'pt-cash', 120000, '2026-12-03 12:00:00', 'Thanh toán mang đi'),
  ('pay-04', 'ord-04', 'pt-card', 90000, '2026-12-03 12:45:00', 'Quẹt thẻ trước khi hoàn món');

INSERT INTO `order_void` (`id`, `order`, `order_item`, `quantity`, `reason`, `voided_by`, `approved_by`, `created_at`) VALUES
  ('void-01', 'ord-01', 'oi-03', 1, 'Khách đổi ý trước khi bếp chế biến', 'u-waiter1', 'u-mgr', '2026-12-03 08:25:00');

INSERT INTO `order_refund` (`id`, `order`, `order_item`, `amount`, `reason`, `created_by`, `approved_by`, `created_at`) VALUES
  ('ref-01', 'ord-04', 'oi-07', 55000, 'Món ra chậm khách yêu cầu hoàn tiền', 'u-cashier', 'u-mgr', '2026-12-03 12:50:00');

INSERT INTO `day_closing` (`id`, `opened_by`, `closed_by`, `date_from`, `date_to`, `opening_balance`, `total_cash`, `total_other_payments`, `expenses`, `closing_balance`, `status`, `notes`, `closed_at`) VALUES
  ('dc-20261203', 'u-cashier', 'u-mgr', '2026-12-03 07:00:00', '2026-12-03 23:00:00', 1000000, 270000, 213000, 55000, 1428000, 'closed', 'Kết ca ngày 03/12/2026: trừ 55k hoàn tiền đơn 04', '2026-12-03 23:05:00');

-- Test nhanh đăng nhập từ dữ liệu mẫu vừa nạp
CALL sp_login('admin', 'Admin@123');
CALL sp_login('phucvu1', 'Phucvu@123');
```

#### `Q1` — Danh sách món ăn theo danh mục, trạm bếp và lợi nhuận gộp dự kiến
```sql
SELECT
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  c.name AS danh_muc,
  k.name AS tram_bep,
  mi.price AS gia_ban,
  mi.cost AS gia_von,
  (mi.price - mi.cost) AS loi_nhuan_du_kien
FROM menu_item mi
LEFT JOIN category c ON c.id = mi.category
LEFT JOIN kitchen k ON k.id = mi.kitchen
WHERE mi.deleted_at IS NULL
ORDER BY c.priority, mi.priority;
```

#### `Q2` — Giá bán áp dụng theo từng thực đơn (so sánh giá gốc và giá theo khung giờ)
```sql
SELECT
  m.name AS thuc_don,
  mi.name AS ten_mon,
  mi.price AS gia_goc,
  mmi.price AS gia_thuc_don
FROM menu_menu_item mmi
JOIN menu m ON m.id = mmi.menu
JOIN menu_item mi ON mi.id = mmi.menu_item
WHERE m.active = 1 AND mmi.active = 1
ORDER BY m.name, mi.name;
```

#### `Q3` — Sơ đồ bàn theo từng tầng và trạng thái hiện tại
```sql
SELECT
  f.name AS khu_vuc,
  ft.name AS ban,
  ft.capacity AS suc_chua,
  ft.status AS trang_thai,
  ft.qr_token
FROM floor_table ft
JOIN `floor` f ON f.id = ft.`floor`
WHERE ft.deleted_at IS NULL
ORDER BY f.priority, ft.priority;
```

#### `Q4` — Chi tiết hóa đơn (tiền món hợp lệ + tiền topping/tùy chọn + phí phục vụ)
```sql
SELECT
  o.order_number,
  COALESCE(ft.name, ot.name) AS vi_tri_hoac_loai,
  o.status,
  COALESCE(SUM(CASE WHEN oi.kitchen_status <> 'cancelled' THEN oi.quantity * oi.price ELSE 0 END), 0) AS tien_mon,
  COALESCE(mod_sum.tien_topping, 0) AS tien_topping,
  o.service_charge AS phi_phuc_vu,
  COALESCE(SUM(CASE WHEN oi.kitchen_status <> 'cancelled' THEN oi.quantity * oi.price ELSE 0 END), 0)
    + COALESCE(mod_sum.tien_topping, 0) + o.service_charge AS tong_thanh_toan
FROM `order` o
LEFT JOIN floor_table ft ON ft.id = o.`table`
LEFT JOIN order_type ot ON ot.id = o.order_type
LEFT JOIN order_item oi ON oi.`order` = o.id
LEFT JOIN (
  SELECT oi2.`order`, SUM(oim.price) AS tien_topping
  FROM order_item_modifier oim
  JOIN order_item oi2 ON oi2.id = oim.order_item
  WHERE oi2.kitchen_status <> 'cancelled'
  GROUP BY oi2.`order`
) mod_sum ON mod_sum.`order` = o.id
GROUP BY o.id, o.order_number, vi_tri_hoac_loai, o.status, mod_sum.tien_topping, o.service_charge
ORDER BY o.created_at;
```

#### `Q5` — Danh sách món đang chờ / đang nấu tại từng trạm bếp (màn hình KDS bếp)
```sql
SELECT
  k.name AS tram_bep,
  o.order_number,
  ft.name AS ban,
  mi.name AS ten_mon,
  oi.quantity AS so_luong,
  oi.kitchen_status AS trang_thai_bep,
  oi.comments AS ghi_chu
FROM order_item oi
JOIN `order` o ON o.id = oi.`order`
JOIN menu_item mi ON mi.id = oi.item
LEFT JOIN kitchen k ON k.id = oi.kitchen
LEFT JOIN floor_table ft ON ft.id = o.`table`
WHERE oi.kitchen_status IN ('pending', 'preparing', 'ready')
ORDER BY o.created_at, k.priority;
```

#### `Q6` — Doanh thu theo từng hình thức thanh toán
```sql
SELECT
  pt.name AS hinh_thuc_thanh_toan,
  COUNT(op.id) AS so_giao_dich,
  SUM(op.amount) AS tong_tien
FROM order_payment op
JOIN payment_type pt ON pt.id = op.payment_type
GROUP BY pt.id, pt.name
ORDER BY tong_tien DESC;
```

#### `Q7` — Top món bán chạy (không tính món bị hủy)
```sql
SELECT
  mi.name AS ten_mon,
  SUM(oi.quantity) AS tong_so_luong,
  SUM(oi.quantity * oi.price) AS doanh_thu_mon
FROM order_item oi
JOIN menu_item mi ON mi.id = oi.item
JOIN `order` o ON o.id = oi.`order`
WHERE oi.kitchen_status <> 'cancelled' AND o.status <> 'voided'
GROUP BY mi.id, mi.name
ORDER BY tong_so_luong DESC, doanh_thu_mon DESC;
```

#### `Q8` — Đối chiếu tiền thu thực tế theo hình thức thanh toán so với phiếu kết ca
```sql
SELECT
  dc.id AS ma_ket_ca,
  dc.opening_balance AS quy_dau_ca,
  dc.total_cash AS tien_mat_ghi_nhan,
  dc.total_other_payments AS thanh_toan_khac,
  dc.expenses AS chi_phi_hoan_tien,
  (dc.opening_balance + dc.total_cash + dc.total_other_payments - dc.expenses) AS quy_tinh_toan,
  dc.closing_balance AS quy_chot_ca
FROM day_closing dc;
```

#### `Q9` — Cảnh báo nguyên liệu tồn kho dưới ngưỡng tối thiểu (`min_stock`)
```sql
SELECT
  ii.code AS ma_nl,
  ii.name AS ten_nguyen_lieu,
  ic.name AS nhom,
  u.code AS dvt,
  ii.stock_quantity AS ton_hien_tai,
  ii.min_stock AS nguong_toi_thieu,
  (ii.min_stock - ii.stock_quantity) AS can_nhap_them
FROM inventory_item ii
LEFT JOIN inventory_category ic ON ic.id = ii.category
LEFT JOIN inventory_uom u ON u.id = ii.uom
WHERE ii.stock_quantity < ii.min_stock
ORDER BY can_nhap_them DESC;
```

#### `Q10` — Định lượng nguyên liệu cần dùng và chi phí nguyên liệu ước tính cho từng món ăn
```sql
SELECT
  mi.name AS ten_mon,
  ii.name AS nguyen_lieu,
  mir.quantity AS dinh_luong,
  u.code AS dvt,
  ROUND(mir.quantity * ii.average_price, 0) AS chi_phi_uoc_tinh
FROM menu_item_recipe mir
JOIN menu_item mi ON mi.id = mir.menu_item
JOIN inventory_item ii ON ii.id = mir.item
LEFT JOIN inventory_uom u ON u.id = ii.uom
ORDER BY mi.name, ii.name;
```

#### `Q11` — Tổng hợp nhập kho theo nhà cung cấp
```sql
SELECT
  s.name AS nha_cung_cap,
  COUNT(DISTINCT ip.id) AS so_phieu_nhap,
  SUM(ipi.total_cost) AS tong_gia_tri_nhap
FROM inventory_purchase ip
JOIN inventory_supplier s ON s.id = ip.supplier
JOIN inventory_purchase_item ipi ON ipi.purchase = ip.id
WHERE ip.status = 'posted'
GROUP BY s.id, s.name;
```

#### `Q12` — Thống kê chấm công, đi muộn và thời lượng làm việc của nhân viên
```sql
SELECT
  u.employee_number AS ma_nv,
  CONCAT(u.last_name, ' ', u.first_name) AS ho_ten,
  r.name AS vai_tro,
  s.name AS ca_lam,
  te.clock_in,
  te.clock_out,
  te.late_minutes AS phut_di_muon,
  te.status AS trang_thai_cham_cong
FROM time_entry te
JOIN `user` u ON u.id = te.user
LEFT JOIN user_role r ON r.id = u.user_role
LEFT JOIN scheduled_shift ss ON ss.id = te.scheduled_shift
LEFT JOIN shift s ON s.id = ss.shift
ORDER BY te.clock_in;
```

### 4.7. Kiểm tra cấu trúc 33 bảng, 51 khóa ngoại & Đối soát toàn vẹn số liệu
```sql
-- 1. Đủ 33 bảng BASE TABLE, Engine InnoDB, Collation utf8mb4_bin, đủ khóa chính
SELECT COUNT(*) AS tong_bang
FROM information_schema.tables
WHERE table_schema = 'restaurant_management' AND table_type = 'BASE TABLE';
-- Kỳ vọng: 33

SELECT table_name, engine, table_collation
FROM information_schema.tables
WHERE table_schema = 'restaurant_management'
  AND (engine <> 'InnoDB' OR table_collation <> 'utf8mb4_bin');
-- Kỳ vọng: 0 rows

SELECT t.table_name
FROM information_schema.tables t
LEFT JOIN information_schema.table_constraints c
  ON c.table_schema = t.table_schema
 AND c.table_name = t.table_name
 AND c.constraint_type = 'PRIMARY KEY'
WHERE t.table_schema = 'restaurant_management'
  AND t.table_type = 'BASE TABLE'
  AND c.constraint_name IS NULL;
-- Kỳ vọng: 0 rows

-- 2. Đủ 51 khóa ngoại và không có khóa ngoại gãy
SELECT COUNT(*) AS tong_khoa_ngoai
FROM information_schema.table_constraints
WHERE table_schema = 'restaurant_management' AND constraint_type = 'FOREIGN KEY';
-- Kỳ vọng: 51

SELECT rc.constraint_name
FROM information_schema.referential_constraints rc
LEFT JOIN information_schema.key_column_usage k
  ON k.constraint_schema = rc.constraint_schema
 AND k.constraint_name = rc.constraint_name
WHERE rc.constraint_schema = 'restaurant_management'
  AND k.referenced_table_name IS NULL;
-- Kỳ vọng: 0 rows

-- 3. Đủ 6 Stored Procedures xác thực và quản lý tài khoản
SHOW PROCEDURE STATUS WHERE Db = 'restaurant_management';
-- Kỳ vọng: 6 procedures

-- 4. Đối soát không có phiếu nhập nào lệch tổng chi tiết
SELECT ip.id, ip.total_amount, SUM(ipi.total_cost) AS sum_items
FROM inventory_purchase ip
JOIN inventory_purchase_item ipi ON ipi.purchase = ip.id
GROUP BY ip.id, ip.total_amount
HAVING ABS(ip.total_amount - sum_items) > 0.01;
-- Kỳ vọng: 0 rows

-- 5. Đối soát không có hóa đơn đã hoàn tất/hoàn tiền nào lệch tổng thanh toán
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
-- Kỳ vọng: 0 rows
```

---

## Phụ lục: Giải thích lệnh `CALL` (Stored Procedure) & bản SQL thuần tương đương

- Trong MySQL, `CALL ten_thu_tuc(...)` dùng để chạy **Stored Procedure** lưu sẵn trong DB (`005_auth_procedures.sql`), giúp MySQL tự kiểm tra quyền `role-admin`, tự băm mật khẩu bằng `SHA2(..., 256)` và chặn thao tác sai quyền ngay trên DB mà không cần backend.
- Bản SQL cơ bản tương đương cho từng thủ tục:
  - `sp_login`: `SELECT ... FROM user u LEFT JOIN user_role r ON r.id = u.user_role WHERE u.login = ? AND u.password = SHA2(?, 256) AND u.employment_status = 'active' AND u.deleted_at IS NULL;`
  - `sp_bootstrap_admin` / `sp_admin_create_employee`: `INSERT INTO user (..., password, user_role, ...) VALUES (..., SHA2(?, 256), ...);`
  - `sp_admin_set_employee_role`: `UPDATE user SET user_role = ?, user_shift = ? WHERE id = ?;`
  - `sp_admin_set_employee_status`: `UPDATE user SET employment_status = 'inactive', deleted_at = NOW(3) WHERE id = ?;` (hoặc `'active', NULL`)
  - `sp_change_password`: `UPDATE user SET password = SHA2(?, 256) WHERE id = ? AND password = SHA2(?, 256);`

---

## Tổng hợp Danh mục 19 Test Cases Tự động (`tests/`)

| Bộ test | STT | Tên test case | Kết quả mong đợi |
| --- | ---: | --- | --- |
| `e2e_flow.test.js` | 1 | Bước 1: Tạo tài khoản Admin đầu tiên và chặn tạo trùng Admin | Tạo được `u-admin` (`role-admin`), gọi lần 2 bị chặn |
| `e2e_flow.test.js` | 2 | Bước 2: Admin tạo tài khoản nhân viên, đổi vai trò và quản lý trạng thái khóa/mở khóa | Tạo 4 NV, đổi vai trò/ca, chặn NV thường tự tạo, chặn Admin tự khóa |
| `e2e_flow.test.js` | 3 | Bước 3: Login kiểm tra tài khoản Admin và các tài khoản nhân viên vừa tạo | Admin & NV login đúng vai trò; từ chối sai pass/tài khoản khóa; đổi pass thành công |
| `e2e_flow.test.js` | 4 | Bước 4.1: Phân ca và chấm công nhân viên | `JOIN` 5 bảng khớp `phucvu1`, `Phục vụ`, `Ca sáng`, đi muộn `10` phút |
| `e2e_flow.test.js` | 5 | Bước 4.2: Khu vực, bàn ăn, thực đơn, món ăn và tùy chọn | Lưu UTF-8 + emoji; giá thực đơn Trưa `Phở bò` = `70,000` |
| `e2e_flow.test.js` | 6 | Bước 4.3: Kho nguyên liệu, định lượng món, nhập kho và xuất bếp | Khớp `total_amount = SUM(total_cost) = 4,800,000` |
| `e2e_flow.test.js` | 7 | Bước 4.4: Order, bếp chế biến, hủy món, thanh toán, hoàn tiền và kết ca | Tổng thanh toán `170,000`; `closing_balance = 1,160,000` |
| `e2e_flow.test.js` | 8 | Bước 4.5: Kiểm tra ràng buộc khóa ngoại và Transaction Rollback | Chặn dòng mồ côi (`1452`); rollback về `0` bản ghi |
| `schema.test.js` | 9 | Nạp đủ 33 bảng của hệ thống quản lý nhà hàng | Đủ `33` bảng `BASE TABLE` |
| `schema.test.js` | 10 | Đủ 51 khóa ngoại và mọi khóa ngoại đều hợp lệ | `51` FK, `0` tham chiếu gãy |
| `schema.test.js` | 11 | Tất cả bảng dùng `InnoDB`, `utf8mb4_bin` và đều có khóa chính | `0` bảng sai engine/collation hoặc thiếu `PRIMARY KEY` |
| `schema.test.js` | 12 | Đủ 6 Stored Procedures xác thực và quản lý tài khoản | Đủ `6` procedures trong `information_schema.routines` |
| `seed_and_queries.test.js` | 13 | Toàn bộ 33 bảng đều có dữ liệu mẫu hợp lệ | Cả 33 bảng đều có `COUNT(*) > 0` |
| `seed_and_queries.test.js` | 14 | File `004_queries.sql` có đủ 12 truy vấn và đều chạy không lỗi | `Q1`–`Q12` chạy thành công và đều có dữ liệu |
| `seed_and_queries.test.js` | 15 | `Q1` & `Q2`: danh sách món ăn, lợi nhuận gộp và giá theo thực đơn | 7 món (`M02` lãi `43,000`); 9 dòng giá thực đơn |
| `seed_and_queries.test.js` | 16 | `Q3` & `Q4`: sơ đồ bàn và tính đúng tổng tiền hóa đơn + topping + phí phục vụ | 5 bàn; `ORD-01 = 273,000`, `ORD-02 = 160,000`, `ORD-03 = 120,000`, `ORD-04 = 90,000` |
| `seed_and_queries.test.js` | 17 | `Q5`, `Q6`, `Q7` & `Q8`: bếp KDS, doanh thu thanh toán, món bán chạy và đối soát kết ca | 2 món KDS; tiền mặt `270k` / QR `123k` / thẻ `90k`; kết ca `1,428,000` |
| `seed_and_queries.test.js` | 18 | `Q9`, `Q10`, `Q11` & `Q12`: cảnh báo tồn kho, định lượng món, nhập kho và chấm công | Cảnh báo `NL-03`, `NL-05`; tổng nhập `8,238,000`; 3 bản chấm công |
| `seed_and_queries.test.js` | 19 | Khớp tổng tiền từng phiếu nhập và từng đơn thanh toán với chi tiết | `0` phiếu nhập và `0` hóa đơn lệch số tiền |
