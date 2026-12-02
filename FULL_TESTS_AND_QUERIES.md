# TỔNG HỢP FULL CÁC BỘ TEST & LỆNH QUERY DB HỆ THỐNG QUẢN LÝ NHÀ HÀNG

Tài liệu này tổng hợp đầy đủ các câu lệnh **SQL query chạy trực tiếp trên MySQL** xoay quanh đúng **33 bảng**, **51 khóa ngoại** và **6 Stored Procedures** hiện có của hệ thống Quản lý nhà hàng (theo trình tự: kiểm tra cấu trúc DB → tạo Admin & phân quyền → nghiệp vụ bán hàng/bếp/kho/kết ca → toàn vẹn dữ liệu → 12 truy vấn báo cáo `Q1`–`Q12`).

---

## Phần 1: Kiểm thử Cấu trúc Schema (33 bảng, 51 khóa ngoại)

Thay `'restaurant_management'` bằng tên database bạn đang kiểm tra nếu khác.

### 1.1 — Kiểm tra đủ 33 bảng hiện có
```sql
SELECT COUNT(*) AS total
FROM information_schema.tables
WHERE table_schema = 'restaurant_management'
  AND table_type = 'BASE TABLE';
-- Kỳ vọng: 33

SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'restaurant_management'
  AND table_name IN (
    'user_role', 'user', 'shift', 'scheduled_shift', 'time_entry',
    'floor', 'floor_table', 'order_type',
    'category', 'kitchen', 'menu_item', 'menu', 'menu_menu_item',
    'modifier_group', 'modifier', 'menu_item_modifier_group', 'menu_item_recipe',
    'order', 'order_item', 'order_item_modifier', 'payment_type', 'order_payment',
    'order_void', 'order_refund',
    'inventory_category', 'inventory_uom', 'inventory_supplier', 'inventory_item',
    'inventory_purchase', 'inventory_purchase_item', 'inventory_issue', 'inventory_issue_item',
    'day_closing'
  )
ORDER BY table_name;
-- Kỳ vọng: 33 rows
```

### 1.2 — Kiểm tra đủ 51 khóa ngoại và toàn bộ đều hợp lệ
```sql
SELECT COUNT(*) AS total
FROM information_schema.table_constraints
WHERE table_schema = 'restaurant_management'
  AND constraint_type = 'FOREIGN KEY';
-- Kỳ vọng: 51

SELECT rc.constraint_name
FROM information_schema.referential_constraints rc
LEFT JOIN information_schema.key_column_usage k
  ON k.constraint_schema = rc.constraint_schema
 AND k.constraint_name = rc.constraint_name
WHERE rc.constraint_schema = 'restaurant_management'
  AND k.referenced_table_name IS NULL;
-- Kỳ vọng: 0 rows
```

### 1.3 — Kiểm tra Engine `InnoDB`, Collation `utf8mb4_bin` và Khóa chính trên cả 33 bảng
```sql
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
```

### 1.4 — Kiểm tra các khóa ngoại liên kết trọng tâm và 6 Stored Procedures
```sql
SELECT table_name, column_name, referenced_table_name
FROM information_schema.key_column_usage
WHERE table_schema = 'restaurant_management'
  AND referenced_table_name IS NOT NULL
  AND (
    (table_name = 'order_payment' AND column_name = 'order')
    OR (table_name = 'menu_menu_item' AND column_name = 'menu')
    OR (table_name = 'modifier' AND column_name = 'modifier_group')
    OR (table_name = 'menu_item_modifier_group' AND column_name = 'menu_item')
    OR (table_name = 'order_item_modifier' AND column_name = 'modifier')
  );
-- Kỳ vọng: 5 rows

SHOW PROCEDURE STATUS WHERE Db = 'restaurant_management';
-- Kỳ vọng: 6 procedures (sp_bootstrap_admin, sp_login, sp_admin_create_employee,
--          sp_admin_set_employee_role, sp_admin_set_employee_status, sp_change_password)
```

---

## Phần 2: Kiểm thử Tạo Admin, Đăng nhập & Quản lý Nhân viên (`005_auth_procedures.sql`)

Chuẩn bị danh mục vai trò và ca làm trước khi chạy kiểm thử tài khoản trên DB trống:
```sql
INSERT INTO user_role (id, name) VALUES ('role-waiter', 'Phục vụ'), ('role-cashier', 'Thu ngân');
INSERT INTO shift (id, name, start_time, end_time) VALUES
  ('shift-morning', 'Ca sáng', '07:00:00', '15:00:00'),
  ('shift-afternoon', 'Ca chiều', '15:00:00', '23:00:00');
```

### 2.1 — Khởi tạo Admin đầu tiên & chặn tạo trùng (`sp_bootstrap_admin`)
```sql
CALL sp_bootstrap_admin('u-admin', 'admin', 'Admin@123', 'Hệ thống', 'Quản trị');
CALL sp_login('admin', 'Admin@123');
-- Kỳ vọng: id='u-admin', role_id='role-admin', role_name='Admin'

-- Gọi lại lần 2 phải báo lỗi chặn trùng Admin
CALL sp_bootstrap_admin('u-admin-2', 'admin2', 'Admin@123', 'Fake', 'Admin');
-- Kỳ vọng lỗi 45000: Đã tồn tại tài khoản Admin trong hệ thống
```

### 2.2 — Từ chối đăng nhập sai mật khẩu (`sp_login`)
```sql
CALL sp_login('admin', 'SaiMatKhau');
-- Kỳ vọng lỗi 45000: Sai tên đăng nhập, mật khẩu hoặc tài khoản đã bị khóa
```

### 2.3 — Admin tạo tài khoản nhân viên & chặn nhân viên tự tạo (`sp_admin_create_employee`)
```sql
CALL sp_admin_create_employee(
  'u-admin', 'u-waiter2', 'NV006', 'phucvu2', 'Phucvu@123',
  'Linh', 'Đỗ Thùy', '0901000006', 'linh.dt@nhahang.vn',
  'role-waiter', 'shift-morning'
);
CALL sp_login('phucvu2', 'Phucvu@123');
-- Kỳ vọng: id='u-waiter2', role_id='role-waiter', user_shift='shift-morning'

-- Nhân viên thường không được phép tạo tài khoản
CALL sp_admin_create_employee(
  'u-waiter2', 'u-waiter3', 'NV007', 'phucvu3', 'Phucvu@123',
  'An', 'Trần', NULL, NULL, 'role-waiter', 'shift-morning'
);
-- Kỳ vọng lỗi 45000: Chỉ Admin đang hoạt động mới có quyền tạo tài khoản nhân viên
```

### 2.4 — Admin đổi vai trò & chuyển ca làm (`sp_admin_set_employee_role`)
```sql
-- Nhân viên tự đổi vai trò (bị chặn)
CALL sp_admin_set_employee_role('u-waiter2', 'u-waiter2', 'role-cashier', NULL);
-- Kỳ vọng lỗi 45000: Chỉ Admin mới có quyền phân quyền nhân viên

-- Admin nâng vai trò sang Thu ngân và đổi ca chiều
CALL sp_admin_set_employee_role('u-admin', 'u-waiter2', 'role-cashier', 'shift-afternoon');
CALL sp_login('phucvu2', 'Phucvu@123');
-- Kỳ vọng: role_id='role-cashier', role_name='Thu ngân', user_shift='shift-afternoon'
```

### 2.5 — Admin khóa/mở khóa tài khoản & chặn Admin tự khóa mình (`sp_admin_set_employee_status`)
```sql
-- Admin tự khóa chính mình (bị chặn)
CALL sp_admin_set_employee_status('u-admin', 'u-admin', 'inactive');
-- Kỳ vọng lỗi 45000: Admin không thể tự khóa tài khoản của chính mình

-- Khóa mềm tài khoản nhân viên
CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'inactive');
CALL sp_login('phucvu2', 'Phucvu@123');
-- Kỳ vọng lỗi 45000: Sai tên đăng nhập, mật khẩu hoặc tài khoản đã bị khóa

-- Mở khóa lại tài khoản nhân viên
CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'active');
CALL sp_login('phucvu2', 'Phucvu@123');
-- Kỳ vọng: đăng nhập lại thành công (id='u-waiter2')
```

### 2.6 — Đổi mật khẩu (`sp_change_password`)
```sql
CALL sp_change_password('u-waiter2', 'SaiMatKhauCu', 'MatKhauMoi@456');
-- Kỳ vọng lỗi 45000: Mật khẩu cũ không đúng hoặc tài khoản đã bị khóa

CALL sp_change_password('u-waiter2', 'Phucvu@123', 'MatKhauMoi@456');
CALL sp_login('phucvu2', 'Phucvu@123');      -- Kỳ vọng lỗi 45000
CALL sp_login('phucvu2', 'MatKhauMoi@456');  -- Kỳ vọng thành công (id='u-waiter2')
```

---

## Phần 3: Kiểm thử Nghiệp vụ CRUD, Toàn vẹn Khóa ngoại & Transaction

### 3.1 — Nhân sự, vai trò, ca làm và chấm công
```sql
INSERT INTO user_role (id, name) VALUES ('role-waiter', 'Phục vụ');
INSERT INTO shift (id, name, start_time, end_time) VALUES ('shift-morning', 'Ca sáng', '07:00:00', '15:00:00');
INSERT INTO `user` (id, employee_number, login, password, first_name, last_name, user_role, user_shift)
VALUES ('user-1', 'NV-001', 'an.nguyen', SHA2('123456', 256), 'An', 'Nguyễn', 'role-waiter', 'shift-morning');
INSERT INTO scheduled_shift (id, user, shift, work_date, start_at, end_at, status)
VALUES ('ss-1', 'user-1', 'shift-morning', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'scheduled');
INSERT INTO time_entry (id, user, scheduled_shift, clock_in, clock_out, status)
VALUES ('te-1', 'user-1', 'ss-1', '2026-12-03 07:02:00', '2026-12-03 15:00:00', 'approved');

SELECT u.login, r.name AS role_name, s.name AS shift_name, te.status
FROM `user` u
JOIN user_role r ON r.id = u.user_role
JOIN time_entry te ON te.user = u.id
JOIN scheduled_shift ss ON ss.id = te.scheduled_shift
JOIN shift s ON s.id = ss.shift
WHERE u.id = 'user-1';
-- Kỳ vọng: an.nguyen | Phục vụ | Ca sáng | approved
```

### 3.2 — Thực đơn, món ăn, tùy chọn và sơ đồ bàn
```sql
INSERT INTO `floor` (id, name, priority) VALUES ('floor-1', 'Tầng 1', 1);
INSERT INTO floor_table (id, `floor`, name, capacity, qr_token) VALUES ('table-1', 'floor-1', 'Bàn 01', 4, 'QR-T01');
INSERT INTO order_type (id, name) VALUES ('ot-dinein', 'Tại bàn');
INSERT INTO kitchen (id, name) VALUES ('k-1', 'Bếp nóng');
INSERT INTO category (id, name) VALUES ('cat-1', 'Món chính');
INSERT INTO menu_item (id, name, category, kitchen, price, number) VALUES
  ('mi-1', 'Phở bò', 'cat-1', 'k-1', 45000, 'MI-001'),
  ('mi-2', 'Trà đá', 'cat-1', 'k-1', 5000, 'MI-002');
INSERT INTO menu (id, name, active) VALUES ('menu-1', 'Thực đơn trưa', 1);
INSERT INTO menu_menu_item (id, menu, menu_item, price, active) VALUES ('mmi-1', 'menu-1', 'mi-1', 45000, 1);
INSERT INTO modifier_group (id, name) VALUES ('mg-1', 'Topping thêm');
INSERT INTO modifier (id, modifier_group, name, price) VALUES ('mod-1', 'mg-1', 'Thêm trứng chần', 10000);
INSERT INTO menu_item_modifier_group (id, menu_item, modifier_group, is_required) VALUES ('mimg-1', 'mi-1', 'mg-1', 0);

SELECT ft.name AS table_name, f.name AS floor_name, ft.capacity
FROM floor_table ft
JOIN `floor` f ON f.id = ft.`floor`
WHERE ft.id = 'table-1';

SELECT mi.name, mmi.price
FROM menu_menu_item mmi
JOIN menu_item mi ON mi.id = mmi.menu_item
JOIN menu m ON m.id = mmi.menu
WHERE m.id = 'menu-1' AND mmi.active = 1;
```

### 3.3 — Đơn hàng, tùy chọn món, trạng thái bếp, hủy/hoàn & thanh toán
```sql
INSERT INTO `order` (id, order_number, status, covers, `table`, order_type, user)
VALUES ('order-1', 'ORD-001', 'open', 2, 'table-1', 'ot-dinein', 'user-1');
INSERT INTO order_item (id, `order`, item, kitchen, quantity, price, kitchen_status) VALUES
  ('oi-1', 'order-1', 'mi-1', 'k-1', 2, 45000, 'pending'),
  ('oi-2', 'order-1', 'mi-2', 'k-1', 1, 5000, 'pending');
INSERT INTO order_item_modifier (id, order_item, modifier, price) VALUES ('oim-1', 'oi-1', 'mod-1', 10000);
UPDATE order_item SET kitchen_status = 'ready', prepared_by = 'user-1', completed_at = NOW(3) WHERE id = 'oi-1';
INSERT INTO payment_type (id, name, type) VALUES ('pt-cash', 'Tiền mặt', 'cash');
INSERT INTO order_payment (id, `order`, payment_type, amount) VALUES ('op-1', 'order-1', 'pt-cash', 105000);

SELECT o.id, COUNT(oi.id) AS line_count, SUM(oi.quantity * oi.price) AS items_total
FROM `order` o
JOIN order_item oi ON oi.`order` = o.id
WHERE o.id = 'order-1'
GROUP BY o.id;
-- Kỳ vọng: line_count = 2, items_total = 95000

SELECT op.`order`, SUM(op.amount) AS paid
FROM order_payment op
JOIN payment_type pt ON pt.id = op.payment_type
WHERE op.`order` = 'order-1' AND pt.type = 'cash'
GROUP BY op.`order`;
-- Kỳ vọng: paid = 105000

SELECT k.name AS kitchen_name, oi.kitchen_status
FROM order_item oi
JOIN kitchen k ON k.id = oi.kitchen
WHERE oi.id = 'oi-1';
-- Kỳ vọng: Bếp nóng | ready
```

### 3.4 — Kho: định lượng món, phiếu nhập hàng và phiếu xuất bếp
```sql
INSERT INTO inventory_category (id, name) VALUES ('icat-1', 'Thịt tươi');
INSERT INTO inventory_supplier (id, name, phone) VALUES ('sup-1', 'Công ty Thực phẩm Sạch', '0909123456');
INSERT INTO inventory_uom (id, code, name, base_factor) VALUES ('uom-kg', 'kg', 'Kilôgam', 1);
INSERT INTO inventory_item (id, code, name, category, uom, stock_quantity, average_price)
VALUES ('inv-1', 'NL-001', 'Thịt bò', 'icat-1', 'uom-kg', 10, 250000);
INSERT INTO menu_item_recipe (id, menu_item, item, quantity) VALUES ('mir-1', 'mi-1', 'inv-1', 0.15);
INSERT INTO inventory_purchase (id, invoice_number, supplier, created_by, status, total_amount)
VALUES ('pur-1', 'PN-001', 'sup-1', 'user-1', 'posted', 2500000);
INSERT INTO inventory_purchase_item (id, purchase, item, quantity, unit_price, total_cost) VALUES
  ('pi-1', 'pur-1', 'inv-1', 6, 250000, 1500000),
  ('pi-2', 'pur-1', 'inv-1', 4, 250000, 1000000);
INSERT INTO inventory_issue (id, issue_number, issue_type, kitchen, created_by, status)
VALUES ('iss-1', 'PX-001', 'kitchen', 'k-1', 'user-1', 'posted');
INSERT INTO inventory_issue_item (id, issue, item, quantity, unit_cost)
VALUES ('ii-1', 'iss-1', 'inv-1', 2, 250000);

SELECT ii.name, SUM(ipi.quantity) AS quantity, SUM(ipi.total_cost) AS amount
FROM inventory_purchase_item ipi
JOIN inventory_item ii ON ii.id = ipi.item
JOIN inventory_purchase ip ON ip.id = ipi.purchase
WHERE ip.id = 'pur-1'
GROUP BY ii.name;
-- Kỳ vọng: Thịt bò | 10 | 2500000
```

### 3.5 — Kết ca tính đúng số dư cuối ngày
```sql
INSERT INTO day_closing (id, opened_by, closed_by, status, opening_balance, total_cash, total_other_payments, closed_at)
VALUES ('dc-1', 'user-1', 'user-1', 'closed', 100000, 95000, 50000, NOW(3));

SELECT opening_balance + total_cash + total_other_payments AS closing_balance
FROM day_closing WHERE id = 'dc-1';
-- Kỳ vọng: 245000
```

### 3.6 — Giữ nguyên tiếng Việt và ký tự UTF-8
```sql
INSERT INTO menu_item (id, name, price) VALUES ('mi-utf8', 'Bún chả Hà Nội – đặc biệt 🍜', 55000);
SELECT name, CHAR_LENGTH(name) AS len FROM menu_item WHERE id = 'mi-utf8';
-- Kỳ vọng: giữ nguyên tiếng Việt + emoji, len = 28
```

### 3.7 — Khóa ngoại chặn dữ liệu mồ côi & Transaction Rollback
```sql
-- Chặn dữ liệu mồ côi (PHẢI BÁO LỖI FK 1452)
INSERT INTO order_item (id, `order`, item) VALUES ('oi-orphan', 'order-khong-ton-tai', 'mi-1');

-- Transaction tự rollback khi hủy giao dịch
START TRANSACTION;
INSERT INTO `order` (id, status) VALUES ('order-tx', 'open');
ROLLBACK;

SELECT COUNT(*) AS total FROM `order` WHERE id = 'order-tx';
-- Kỳ vọng: 0
```

---

## Phần 4: Full 12 Truy vấn Báo cáo & Kiểm chứng Toàn vẹn (`004_queries.sql` trên `003_seed_data.sql`)

### `Q1` — Danh sách món ăn theo danh mục, trạm bếp và lợi nhuận gộp dự kiến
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

### `Q2` — Giá bán áp dụng theo từng thực đơn (so sánh giá gốc và giá theo khung giờ)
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

### `Q3` — Sơ đồ bàn theo từng tầng và trạng thái hiện tại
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

### `Q4` — Chi tiết hóa đơn (tiền món hợp lệ + tiền topping/tùy chọn + phí phục vụ)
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

### `Q5` — Danh sách món đang chờ / đang nấu tại từng trạm bếp (màn hình KDS bếp)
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

### `Q6` — Doanh thu theo từng hình thức thanh toán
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

### `Q7` — Top món bán chạy (không tính món bị hủy)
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

### `Q8` — Đối chiếu tiền thu thực tế theo hình thức thanh toán so với phiếu kết ca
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

### `Q9` — Cảnh báo nguyên liệu tồn kho dưới ngưỡng tối thiểu (`min_stock`)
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

### `Q10` — Định lượng nguyên liệu cần dùng và chi phí nguyên liệu ước tính cho từng món ăn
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

### `Q11` — Tổng hợp nhập kho theo nhà cung cấp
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

### `Q12` — Thống kê chấm công, đi muộn và thời lượng làm việc của nhân viên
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

### Đối soát chéo tổng tiền phiếu nhập & hóa đơn thanh toán
```sql
-- Kiểm tra không có phiếu nhập nào lệch tổng chi tiết
SELECT ip.id, ip.total_amount, SUM(ipi.total_cost) AS sum_items
FROM inventory_purchase ip
JOIN inventory_purchase_item ipi ON ipi.purchase = ip.id
GROUP BY ip.id, ip.total_amount
HAVING ABS(ip.total_amount - sum_items) > 0.01;
-- Kỳ vọng: 0 rows

-- Kiểm tra không có hóa đơn đã hoàn tất/hoàn tiền nào lệch tổng tiền phải trả và tổng order_payment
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
