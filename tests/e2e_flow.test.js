import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { prepareDatabase, dropDatabase, createTestPool } from './helpers.js';
import { withTransaction } from '../src/db.js';

let pool;
let dbName;

before(async () => {
  dbName = await prepareDatabase('e2e_flow');
  pool = createTestPool(dbName);

  // Danh mục vai trò & ca làm cơ bản để Admin cấp cho nhân viên (khách hàng không login)
  await pool.query(
    `INSERT INTO user_role (id, name, description, permissions) VALUES
     ('role-mgr', 'Quản lý', 'Quản lý vận hành, duyệt công, duyệt hủy/hoàn/kho và kết ca', JSON_ARRAY('menu.manage', 'recipe.manage', 'shift.schedule', 'attendance.approve', 'order.create', 'order.serve', 'order.void', 'order.void_approve', 'order.refund', 'order.refund_approve', 'payment.create', 'payment.receive', 'day_closing.open', 'day_closing.close', 'day_closing.approve', 'inventory.purchase', 'inventory.issue', 'inventory.approve')),
     ('role-cashier', 'Thu ngân', 'Lên đơn tại quầy, thu tiền, hoàn tiền và kết ca', JSON_ARRAY('order.create', 'order.serve', 'order.void', 'payment.create', 'payment.receive', 'order.refund', 'day_closing.open', 'day_closing.close')),
     ('role-waiter', 'Phục vụ', 'Nhận bàn, ghi order, phục vụ món, lập hủy/thanh toán', JSON_ARRAY('order.create', 'order.serve', 'order.void', 'payment.create')),
     ('role-chef', 'Đầu bếp', 'Chế biến món tại bếp, định lượng và xuất kho', JSON_ARRAY('kitchen.prepare', 'recipe.manage', 'inventory.issue'))`,
  );
  await pool.query(
    `INSERT INTO shift (id, name, start_time, end_time, ends_next_day, salary_multiplier) VALUES
     ('shift-morning', 'Ca sáng', '07:00:00', '15:00:00', 0, 1),
     ('shift-afternoon', 'Ca chiều', '15:00:00', '23:00:00', 0, 1),
     ('shift-night', 'Ca đêm', '22:00:00', '06:00:00', 1, 1.3)`,
  );
});

after(async () => {
  if (pool) await pool.end();
  await dropDatabase('e2e_flow');
});

test('Bước 1: Tạo tài khoản Admin đầu tiên và chặn tạo trùng Admin', async () => {
  await pool.query("CALL sp_bootstrap_admin('u-admin', 'admin', 'Admin@123', 'Hệ thống', 'Quản trị')");

  const [rows] = await pool.query(
    "SELECT id, login, user_role, employment_status FROM `user` WHERE id = 'u-admin'",
  );
  assert.deepEqual(rows[0], {
    id: 'u-admin',
    login: 'admin',
    user_role: 'role-admin',
    employment_status: 'active',
  });

  await assert.rejects(
    pool.query("CALL sp_bootstrap_admin('u-admin-2', 'admin2', 'Admin@123', 'Fake', 'Admin')"),
    /Đã tồn tại tài khoản Admin/i,
  );
});

test('Bước 2: Admin tạo tài khoản nhân viên, đổi vai trò và quản lý trạng thái khóa/mở khóa', async () => {
  await pool.query(
    `CALL sp_admin_create_employee(
       'u-admin', 'u-mgr', 'NV001', 'quanly', 'Quanly@123',
       'Quân', 'Nguyễn Minh', '0901000001', 'quan.nm@nhahang.vn',
       'role-mgr', 'shift-morning'
     )`,
  );
  await pool.query(
    `CALL sp_admin_create_employee(
       'u-admin', 'u-cashier', 'NV002', 'thungan1', 'Thungan@123',
       'Hà', 'Trần Thu', '0901000002', 'ha.tt@nhahang.vn',
       'role-cashier', 'shift-morning'
     )`,
  );
  await pool.query(
    `CALL sp_admin_create_employee(
       'u-admin', 'u-waiter1', 'NV003', 'phucvu1', 'Phucvu@123',
       'Nam', 'Lê Hoàng', '0901000003', 'nam.lh@nhahang.vn',
       'role-waiter', 'shift-morning'
     )`,
  );
  await pool.query(
    `CALL sp_admin_create_employee(
       'u-admin', 'u-chef1', 'NV004', 'bep1', 'Bep@123',
       'Bảo', 'Phạm Quốc', '0901000004', 'bao.pq@nhahang.vn',
       'role-chef', 'shift-morning'
     )`,
  );

  // Nhân viên thường không được tạo tài khoản khác
  await assert.rejects(
    pool.query(
      `CALL sp_admin_create_employee(
         'u-waiter1', 'u-waiter2', 'NV005', 'phucvu2', 'Phucvu@123',
         'Linh', 'Đỗ Thùy', NULL, NULL, 'role-waiter', 'shift-morning'
       )`,
    ),
    /Chỉ Admin/i,
  );

  await pool.query(
    `CALL sp_admin_create_employee(
       'u-admin', 'u-waiter2', 'NV005', 'phucvu2', 'Phucvu@123',
       'Linh', 'Đỗ Thùy', NULL, NULL, 'role-waiter', 'shift-morning'
     )`,
  );
  await pool.query(
    "CALL sp_admin_set_employee_role('u-admin', 'u-waiter2', 'role-cashier', 'shift-afternoon')",
  );
  await assert.rejects(
    pool.query("CALL sp_admin_set_employee_status('u-admin', 'u-admin', 'inactive')"),
    /không thể tự khóa/i,
  );
  await pool.query("CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'inactive')");
});

test('Bước 3: Login kiểm tra tài khoản Admin và các tài khoản nhân viên vừa tạo', async () => {
  const [[adminLogin]] = await pool.query("CALL sp_login('admin', 'Admin@123')");
  assert.equal(adminLogin[0].id, 'u-admin');
  assert.equal(adminLogin[0].role_id, 'role-admin');

  const [[mgrLogin]] = await pool.query("CALL sp_login('quanly', 'Quanly@123')");
  assert.equal(mgrLogin[0].role_name, 'Quản lý');

  const [[cashierLogin]] = await pool.query("CALL sp_login('thungan1', 'Thungan@123')");
  assert.equal(cashierLogin[0].role_name, 'Thu ngân');

  const [[waiterLogin]] = await pool.query("CALL sp_login('phucvu1', 'Phucvu@123')");
  assert.equal(waiterLogin[0].role_name, 'Phục vụ');

  const [[chefLogin]] = await pool.query("CALL sp_login('bep1', 'Bep@123')");
  assert.equal(chefLogin[0].role_name, 'Đầu bếp');

  await assert.rejects(
    pool.query("CALL sp_login('phucvu1', 'SaiMatKhau')"),
    /Sai tên đăng nhập, mật khẩu hoặc tài khoản đã bị khóa/i,
  );

  await assert.rejects(
    pool.query("CALL sp_login('phucvu2', 'Phucvu@123')"),
    /tài khoản đã bị khóa/i,
  );
  await pool.query("CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'active')");
  await pool.query("CALL sp_change_password('u-waiter2', 'Phucvu@123', 'MatKhauMoi@456')");
  const [[changedLogin]] = await pool.query("CALL sp_login('phucvu2', 'MatKhauMoi@456')");
  assert.equal(changedLogin[0].id, 'u-waiter2');
  assert.equal(changedLogin[0].role_id, 'role-cashier');
});

test('Bước 4.1: Quản lý nhà hàng — Phân ca, chấm công và chặn tự duyệt / duyệt ca chưa clock-out', async () => {
  await pool.query(
    `INSERT INTO scheduled_shift (id, user, shift, created_by, work_date, start_at, end_at, status) VALUES
     ('ss-01', 'u-cashier', 'shift-morning', 'u-mgr', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'scheduled'),
     ('ss-02', 'u-waiter1', 'shift-morning', 'u-mgr', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'scheduled'),
     ('ss-03', 'u-mgr', 'shift-morning', 'u-admin', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'scheduled')`,
  );

  await pool.query("CALL sp_clock_in('te-01', 'u-cashier', 'ss-01', '2026-12-03 06:58:00', 'Đúng giờ')");
  await pool.query("CALL sp_clock_out('u-cashier', 'te-01', '2026-12-03 15:05:00', NULL)");
  await pool.query("CALL sp_approve_time_entry('u-mgr', 'te-01', 'approved')");

  await pool.query("CALL sp_clock_in('te-02', 'u-waiter1', 'ss-02', '2026-12-03 07:10:00', 'Đi muộn 10 phút')");
  // Chặn duyệt khi chưa clock-out
  await assert.rejects(
    pool.query("CALL sp_approve_time_entry('u-mgr', 'te-02', 'approved')"),
    /chưa chấm công ra ca/i,
  );
  await pool.query("CALL sp_clock_out('u-waiter1', 'te-02', '2026-12-03 15:00:00', NULL)");
  await pool.query("CALL sp_approve_time_entry('u-mgr', 'te-02', 'approved')");

  // Quản lý không được tự duyệt chấm công của chính mình
  await pool.query("CALL sp_clock_in('te-03', 'u-mgr', 'ss-03', '2026-12-03 07:00:00', NULL)");
  await pool.query("CALL sp_clock_out('u-mgr', 'te-03', '2026-12-03 15:00:00', NULL)");
  await assert.rejects(
    pool.query("CALL sp_approve_time_entry('u-mgr', 'te-03', 'approved')"),
    /không thể tự duyệt/i,
  );
  await pool.query("CALL sp_approve_time_entry('u-admin', 'te-03', 'approved')");

  // Nhân viên thường không được duyệt công
  await assert.rejects(
    pool.query("CALL sp_approve_time_entry('u-waiter1', 'te-02', 'approved')"),
    /Chỉ Admin hoặc Quản lý/i,
  );

  const [rows] = await pool.query(
    `SELECT u.login, r.name AS role_name, s.name AS shift_name, te.late_minutes, te.work_minutes, ss.status AS shift_status
     FROM time_entry te
     JOIN \`user\` u ON u.id = te.user
     JOIN user_role r ON r.id = u.user_role
     JOIN scheduled_shift ss ON ss.id = te.scheduled_shift
     JOIN shift s ON s.id = ss.shift
     WHERE u.id = 'u-waiter1'`,
  );
  assert.deepEqual(rows[0], {
    login: 'phucvu1',
    role_name: 'Phục vụ',
    shift_name: 'Ca sáng',
    late_minutes: 10,
    work_minutes: 470,
    shift_status: 'completed',
  });

  // Thiết lập lương và kiểm tra công thức tính lương: ca x số giờ làm việc x lương
  await pool.query(
    `INSERT INTO scheduled_shift (id, user, shift, created_by, work_date, start_at, end_at, status) VALUES
     ('ss-04', 'u-chef1', 'shift-night', 'u-mgr', '2026-12-03', '2026-12-03 22:00:00', '2026-12-04 06:00:00', 'scheduled')`,
  );
  await pool.query("CALL sp_clock_in('te-04', 'u-chef1', 'ss-04', '2026-12-03 22:00:00', NULL)");
  await pool.query("CALL sp_clock_out('u-chef1', 'te-04', '2026-12-04 06:00:00', NULL)");
  await pool.query("CALL sp_approve_time_entry('u-mgr', 'te-04', 'approved')");

  await assert.rejects(
    pool.query("CALL sp_admin_set_employee_salary('u-waiter1', 'u-waiter1', 50000)"),
    /Chỉ Admin/i,
  );
  await assert.rejects(
    pool.query("CALL sp_admin_set_employee_salary('u-admin', 'u-waiter1', -1000)"),
    /lớn hơn hoặc bằng 0/i,
  );

  await pool.query("CALL sp_admin_set_employee_salary('u-admin', 'u-cashier', 40000)");
  await pool.query("CALL sp_admin_set_employee_salary('u-admin', 'u-waiter1', 30000)");
  await pool.query("CALL sp_admin_set_employee_salary('u-admin', 'u-chef1', 60000)");

  await assert.rejects(
    pool.query("CALL sp_calculate_payroll('u-waiter1', '2026-12-01 00:00:00', '2026-12-31 23:59:59')"),
    /Chỉ Admin hoặc Quản lý/i,
  );

  const [[payrollRows]] = await pool.query(
    "CALL sp_calculate_payroll('u-mgr', '2026-12-01 00:00:00', '2026-12-31 23:59:59')",
  );
  const byEmp = Object.fromEntries(payrollRows.map((r) => [r.user_id, r]));
  assert.equal(Number(byEmp['u-cashier'].tong_luong), 324667);
  assert.equal(Number(byEmp['u-waiter1'].tong_luong), 235000);
  // Ca đêm hệ số 1.3 * 8 giờ * 60.000 = 624.000
  assert.equal(Number(byEmp['u-chef1'].tong_luong), 624000);
});

test('Bước 4.2: Khu vực, bàn ăn, khách hàng không login và Admin/Quản lý tạo thực đơn & món tách biệt giá gốc', async () => {
  await pool.query("INSERT INTO `floor` (id, name, priority) VALUES ('floor-1', 'Tầng 1', 1)");
  await pool.query(
    "INSERT INTO floor_table (id, `floor`, assigned_waiter, name, number, capacity, qr_token) VALUES ('tbl-101', 'floor-1', 'u-waiter1', 'Bàn 101', '101', 4, 'QR-101'), ('tbl-102', 'floor-1', 'u-waiter1', 'Bàn 102', '102', 4, 'QR-102')",
  );
  await pool.query(
    "INSERT INTO order_type (id, name, allow_service_charges) VALUES ('ot-dinein', 'Tại bàn', 1), ('ot-takeaway', 'Mang đi', 0), ('ot-delivery', 'Giao hàng', 0)",
  );
  await pool.query(
    "INSERT INTO customer (id, name, phone, address) VALUES ('cust-01', 'Nguyễn Văn Khách', '0912345678', '123 Đường Láng, Hà Nội')",
  );
  await pool.query("INSERT INTO kitchen (id, name, priority) VALUES ('kit-hot', 'Bếp nóng', 1), ('kit-cold', 'Bếp lạnh', 2)");
  await pool.query("INSERT INTO category (id, name, created_by, updated_by, priority) VALUES ('cat-main', 'Món chính', 'u-admin', 'u-admin', 1)");

  // Phục vụ hoặc đầu bếp không có quyền tạo thực đơn
  await assert.rejects(
    pool.query("CALL sp_admin_upsert_menu('u-waiter1', 'menu-fake', 'Menu lậu', '10:00:00', '14:00:00', 1)"),
    /Chỉ Admin hoặc người có quyền quản lý thực đơn/i,
  );

  // Admin tạo thực đơn trưa và món Phở bò giá gốc 75k nhưng giá thực đơn trưa 70k
  await pool.query("CALL sp_admin_upsert_menu('u-admin', 'menu-lunch', 'Thực đơn Trưa', '10:00:00', '14:00:00', 1)");
  await pool.query(
    "CALL sp_admin_save_menu_item('u-admin', 'menu-lunch', 'mi-pho', 'M01', 'Phở bò đặc biệt 🍜', 'cat-main', 'kit-hot', 75000, 32000, 'mmi-01', 70000)",
  );
  await pool.query(
    "CALL sp_admin_save_menu_item('u-admin', NULL, 'mi-che', 'M02', 'Chè khúc bạch', 'cat-main', 'kit-cold', 35000, 12000, NULL, NULL)",
  );

  await pool.query("INSERT INTO modifier_group (id, name, created_by, updated_by) VALUES ('mg-topping', 'Topping thêm', 'u-admin', 'u-admin')");
  await pool.query(
    "INSERT INTO modifier (id, modifier_group, name, price, created_by, updated_by) VALUES ('mod-egg', 'mg-topping', 'Trứng chần', 10000, 'u-admin', 'u-admin')",
  );
  await pool.query(
    "INSERT INTO menu_item_modifier_group (id, menu_item, modifier_group, is_required, created_by) VALUES ('mimg-01', 'mi-pho', 'mg-topping', 0, 'u-admin')",
  );

  const [menuRows] = await pool.query(
    `SELECT mi.name, mi.price AS base_price, mmi.price AS menu_price, m.created_by AS menu_creator
     FROM menu_menu_item mmi
     JOIN menu m ON m.id = mmi.menu
     JOIN menu_item mi ON mi.id = mmi.menu_item
     WHERE mmi.menu = 'menu-lunch' AND mmi.active = 1`,
  );
  assert.deepEqual(menuRows[0], {
    name: 'Phở bò đặc biệt 🍜',
    base_price: 75000,
    menu_price: 70000,
    menu_creator: 'u-admin',
  });
});

test('Bước 4.3: Kho nguyên liệu — Định lượng, duyệt nhập kho cộng tồn và xuất bếp kiểm tra đủ tồn', async () => {
  await pool.query("INSERT INTO inventory_category (id, name) VALUES ('ic-meat', 'Thịt tươi')");
  await pool.query("INSERT INTO inventory_uom (id, code, name, base_factor) VALUES ('uom-kg', 'kg', 'Kilôgam', 1)");
  await pool.query("INSERT INTO inventory_supplier (id, name, phone) VALUES ('sup-01', 'Thực phẩm Sạch Việt', '0909111222')");
  await pool.query(
    `INSERT INTO inventory_item (id, code, name, category, uom, stock_quantity, min_stock, average_price)
     VALUES ('ing-beef', 'NL-01', 'Thịt bò thăn', 'ic-meat', 'uom-kg', 0, 5, 0)`,
  );
  await pool.query(
    "INSERT INTO menu_item_recipe (id, menu_item, item, quantity, created_by, updated_by) VALUES ('mir-01', 'mi-pho', 'ing-beef', 0.18, 'u-chef1', 'u-mgr')",
  );

  await pool.query(
    `INSERT INTO inventory_purchase (id, invoice_number, supplier, created_by, status, total_amount)
     VALUES ('pur-01', 'PN-001', 'sup-01', 'u-mgr', 'draft', 0)`,
  );
  await pool.query(
    `INSERT INTO inventory_purchase_item (id, purchase, item, quantity, unit_price, total_cost)
     VALUES ('pi-01', 'pur-01', 'ing-beef', 20, 240000, 4800000)`,
  );

  // Ghi sổ phiếu nhập tự cộng tồn và tính giá bình quân
  await pool.query("CALL sp_post_inventory_purchase('pur-01', 'u-mgr', 'u-admin')");
  const [[beefAfterPur]] = await pool.query("SELECT stock_quantity, average_price FROM inventory_item WHERE id = 'ing-beef'");
  assert.deepEqual(beefAfterPur, { stock_quantity: 20, average_price: 240000 });

  // Xuất vượt tồn kho bị chặn
  await pool.query(
    `INSERT INTO inventory_issue (id, issue_number, issue_type, kitchen, created_by, status)
     VALUES ('iss-bad', 'PX-BAD', 'kitchen', 'kit-hot', 'u-chef1', 'draft')`,
  );
  await pool.query(
    "INSERT INTO inventory_issue_item (id, issue, item, quantity, unit_cost) VALUES ('ii-bad', 'iss-bad', 'ing-beef', 99, 240000)",
  );
  await assert.rejects(
    pool.query("CALL sp_post_inventory_issue('iss-bad', 'u-chef1', 'u-mgr')"),
    /không đủ số lượng/i,
  );

  await pool.query(
    `INSERT INTO inventory_issue (id, issue_number, issue_type, kitchen, created_by, status)
     VALUES ('iss-01', 'PX-001', 'kitchen', 'kit-hot', 'u-chef1', 'draft')`,
  );
  await pool.query(
    "INSERT INTO inventory_issue_item (id, issue, item, quantity, unit_cost) VALUES ('ii-01', 'iss-01', 'ing-beef', 1.5, 240000)",
  );
  await pool.query("CALL sp_post_inventory_issue('iss-01', 'u-chef1', 'u-mgr')");

  const [[beefAfterIss]] = await pool.query("SELECT stock_quantity FROM inventory_item WHERE id = 'ing-beef'");
  assert.equal(beefAfterIss.stock_quantity, 18.5);
});

test('Bước 4.4: Lên đơn (POS & QR không login), bếp chế biến, hủy/hoàn, thanh toán & kết ca tự động', async () => {
  await pool.query(
    `INSERT INTO payment_type (id, name, type) VALUES
     ('pt-cash', 'Tiền mặt', 'cash'),
     ('pt-transfer', 'Chuyển khoản QR', 'bank_transfer')`,
  );

  // Đầu bếp không được lên đơn cho khách
  await assert.rejects(
    pool.query(
      "CALL sp_create_order('ord-bad', 'ORD-BAD', 'tbl-101', 'ot-dinein', 'ss-02', NULL, 'u-waiter1', 'u-chef1', 'pos', 'Khách', NULL, NULL, NULL, 'walk_in', 2, 0, NULL)",
    ),
    /quyền lên đơn/i,
  );

  // Giao hàng thiếu SĐT/địa chỉ bị chặn
  await assert.rejects(
    pool.query(
      "CALL sp_create_order('ord-bad-del', 'ORD-DEL', NULL, 'ot-delivery', 'ss-01', NULL, NULL, 'u-cashier', 'phone', 'Khách giao', NULL, NULL, NULL, 'delivery', 1, 0, NULL)",
    ),
    /số điện thoại và địa chỉ/i,
  );

  // Phục vụ lên đơn tại bàn cho khách hàng cust-01 (không login)
  await pool.query(
    "CALL sp_create_order('ord-01', 'ORD-001', 'tbl-101', 'ot-dinein', 'ss-02', 'cust-01', 'u-waiter1', 'u-waiter1', 'pos', NULL, NULL, NULL, '2026-12-03 11:10:00', 'walk_in', 2, 10000, NULL)",
  );
  const [[tbl101]] = await pool.query("SELECT status FROM floor_table WHERE id = 'tbl-101'");
  assert.equal(tbl101.status, 'occupied');

  // Khách quét QR bàn 102 tự gọi món không cần login (created_by = NULL)
  await pool.query(
    "CALL sp_create_order('ord-qr', 'ORD-QR1', 'tbl-102', 'ot-dinein', NULL, NULL, NULL, NULL, 'qr', 'Khách bàn 102', NULL, NULL, '2026-12-03 11:15:00', 'qr_guest', 2, 0, NULL)",
  );
  await pool.query("CALL sp_add_order_item('oi-qr', 'ord-qr', 'mi-pho', 'menu-lunch', 1, 'Ít hành', NULL)");

  // Món không thuộc thực đơn trưa bị từ chối khi gắn menu-lunch
  await assert.rejects(
    pool.query("CALL sp_add_order_item('oi-bad', 'ord-01', 'mi-che', 'menu-lunch', 1, NULL, 'u-waiter1')"),
    /không nằm trong thực đơn/i,
  );

  await pool.query("CALL sp_add_order_item('oi-01', 'ord-01', 'mi-pho', 'menu-lunch', 2, NULL, 'u-waiter1')");
  await pool.query("CALL sp_add_order_item('oi-02', 'ord-01', 'mi-che', NULL, 2, NULL, 'u-waiter1')");
  await pool.query(
    "INSERT INTO order_item_modifier (id, order_item, modifier, price) VALUES ('oim-01', 'oi-01', 'mod-egg', 10000)",
  );

  // Phục vụ không được cập nhật chế biến bếp; Đầu bếp nấu xong; Phục vụ bưng lên bàn
  await assert.rejects(
    pool.query("CALL sp_update_order_item_status('u-waiter1', 'oi-01', 'preparing')"),
    /Chỉ Đầu bếp/i,
  );
  await pool.query("CALL sp_update_order_item_status('u-chef1', 'oi-01', 'preparing')");
  await pool.query("CALL sp_update_order_item_status('u-chef1', 'oi-01', 'ready')");
  await pool.query("CALL sp_update_order_item_status('u-waiter1', 'oi-01', 'served')");

  // Hủy món một phần (2 -> còn 1), rồi hủy nốt phần còn lại -> thành cancelled
  await assert.rejects(
    pool.query("CALL sp_void_order_item('void-bad', 'ord-01', 'oi-qr', 1, 'Nhầm đơn', 'u-waiter1', 'u-mgr')"),
    /không thuộc đơn hàng này/i,
  );
  await pool.query("CALL sp_void_order_item('void-01a', 'ord-01', 'oi-02', 1, 'Khách giảm bớt 1 phần', 'u-waiter1', 'u-mgr')");
  const [[oi02Mid]] = await pool.query("SELECT quantity, kitchen_status FROM order_item WHERE id = 'oi-02'");
  assert.deepEqual(oi02Mid, { quantity: 1, kitchen_status: 'pending' });
  await pool.query("CALL sp_void_order_item('void-01b', 'ord-01', 'oi-02', 1, 'Khách hủy phần còn lại', 'u-waiter1', 'u-mgr')");
  const [[oi02After]] = await pool.query("SELECT kitchen_status FROM order_item WHERE id = 'oi-02'");
  assert.equal(oi02After.kitchen_status, 'cancelled');

  // Đầu bếp không được tạo thanh toán; Phục vụ không được tự xác nhận thu tiền; Chặn thu vượt quá tổng đơn
  await assert.rejects(
    pool.query(
      "CALL sp_create_order_payment('pay-bad', 'ord-01', 'pt-cash', NULL, 'u-chef1', 'u-cashier', NULL, NULL, 10000, 'paid', '2026-12-03 12:00:00', NULL)",
    ),
    /không có quyền tạo thanh toán/i,
  );
  await assert.rejects(
    pool.query(
      "CALL sp_create_order_payment('pay-bad2', 'ord-01', 'pt-cash', NULL, 'u-waiter1', 'u-waiter1', NULL, NULL, 10000, 'paid', '2026-12-03 12:00:00', NULL)",
    ),
    /quyền xác nhận thu tiền/i,
  );
  await assert.rejects(
    pool.query(
      "CALL sp_create_order_payment('pay-over', 'ord-01', 'pt-cash', NULL, 'u-cashier', 'u-cashier', NULL, NULL, 999999, 'paid', '2026-12-03 12:00:00', NULL)",
    ),
    /vượt quá số tiền còn phải thu/i,
  );

  // Phục vụ tạo yêu cầu thanh toán pending 90k -> Thu ngân xác nhận thu 90k + thu thêm 70k CK = 160k => tự chốt đơn & trả bàn 101
  await pool.query(
    "CALL sp_create_order_payment('pay-01', 'ord-01', 'pt-cash', NULL, 'u-waiter1', NULL, NULL, NULL, 90000, 'pending', '2026-12-03 11:59:00', 'Yêu cầu thu tiền mặt')",
  );
  await pool.query("CALL sp_settle_order_payment('pay-01', 'u-cashier', '2026-12-03 12:00:00')");
  await pool.query(
    "CALL sp_create_order_payment('pay-02', 'ord-01', 'pt-transfer', NULL, 'u-waiter1', 'u-cashier', NULL, NULL, 70000, 'paid', '2026-12-03 12:02:00', 'Chuyển khoản')",
  );

  const [[ordAfterPay]] = await pool.query("SELECT status, cashier, customer FROM `order` WHERE id = 'ord-01'");
  assert.deepEqual(ordAfterPay, { status: 'completed', cashier: 'u-cashier', customer: 'cust-01' });
  const [[tbl101After]] = await pool.query("SELECT status FROM floor_table WHERE id = 'tbl-101'");
  assert.equal(tbl101After.status, 'available');

  // Lập & duyệt hoàn tiền topping 10k (chặn hoàn vượt tổng đã thu)
  await assert.rejects(
    pool.query(
      "CALL sp_create_order_refund('ref-bad', 'ord-01', 'oi-01', 'pay-01', 'pt-cash', 999999, 'Hoàn quá số thu', 'u-cashier', 'u-mgr', '2026-12-03 12:05:00')",
    ),
    /vượt quá số tiền khách đã thanh toán/i,
  );
  await pool.query(
    "CALL sp_create_order_refund('ref-01', 'ord-01', 'oi-01', 'pay-01', 'pt-cash', 10000, 'Hoàn lại tiền topping trứng', 'u-cashier', 'u-mgr', '2026-12-03 12:05:00')",
  );

  // Đầu bếp không được kết ca
  await assert.rejects(
    pool.query(
      "CALL sp_close_day('dc-bad', 'shift-morning', 'ss-01', 'u-cashier', 'u-chef1', 'u-mgr', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 1000000, 1080000, 80000, 'u-cashier', NULL)",
    ),
    /quyền kết ca/i,
  );

  // Thu ngân kết ca sáng, rút/nộp quỹ 80k, bàn giao lại két 1.000k cho u-cashier, Quản lý duyệt
  await pool.query(
    "CALL sp_close_day('dc-01', 'shift-morning', 'ss-01', 'u-cashier', 'u-cashier', 'u-mgr', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 1000000, 1080000, 80000, 'u-cashier', 'Kết ca sáng')",
  );

  const [dcRows] = await pool.query(
    `SELECT total_cash, total_other_payments, expenses, closing_balance, actual_cash, cash_variance, cash_withdrawn, handover_cash, handover_to, status
     FROM day_closing WHERE id = 'dc-01'`,
  );
  assert.deepEqual(dcRows[0], {
    total_cash: 90000,
    total_other_payments: 70000,
    expenses: 10000,
    closing_balance: 1150000,
    actual_cash: 1080000,
    cash_variance: 0,
    cash_withdrawn: 80000,
    handover_cash: 1000000,
    handover_to: 'u-cashier',
    status: 'closed',
  });

  // Kiểm tra bàn giao ca: mở ca chiều sai tiền bàn giao hoặc sai người nhận đều bị chặn
  await assert.rejects(
    pool.query("CALL sp_open_day('dc-02-bad', 'shift-afternoon', NULL, 'u-cashier', '2026-12-03 15:00:00', 500000, NULL)"),
    /khớp với tiền bàn giao/i,
  );
  await assert.rejects(
    pool.query("CALL sp_open_day('dc-02-bad2', 'shift-afternoon', NULL, 'u-mgr', '2026-12-03 15:00:00', 1000000, NULL)"),
    /nhân viên nhận bàn giao/i,
  );
  await pool.query("CALL sp_open_day('dc-02', 'shift-afternoon', NULL, 'u-cashier', '2026-12-03 15:00:00', 1000000, 'Nhận bàn giao ca chiều')");

  // Chặn ghi nhận thanh toán lọt vào ca sáng đã chốt quỹ (13:00:00 < 15:00:00)
  await assert.rejects(
    pool.query(
      "CALL sp_create_order_payment('pay-late', 'ord-qr', 'pt-cash', NULL, 'u-cashier', 'u-cashier', 'Khách bàn 102', NULL, 70000, 'paid', '2026-12-03 13:00:00', NULL)",
    ),
    /ca đã chốt quỹ kết ca/i,
  );

  // Thanh toán đơn QR đúng mốc 15:00:00 (thuộc ca chiều, không bị ca sáng chặn) và đóng/duyệt ca chiều 2 bước
  await pool.query(
    "CALL sp_create_order_payment('pay-qr-afternoon', 'ord-qr', 'pt-cash', NULL, 'u-cashier', 'u-cashier', 'Khách bàn 102', NULL, 70000, 'paid', '2026-12-03 15:00:00', NULL)",
  );
  await pool.query(
    "CALL sp_close_day('dc-02', 'shift-afternoon', NULL, 'u-cashier', 'u-cashier', NULL, '2026-12-03 15:00:00', '2026-12-03 23:00:00', 1000000, 1070000, 70000, 'u-mgr', 'Chờ duyệt kết ca chiều')",
  );
  await pool.query("CALL sp_approve_day_closing('dc-02', 'u-mgr')");

  const [[dc2]] = await pool.query("SELECT status, total_cash, handover_cash FROM day_closing WHERE id = 'dc-02'");
  assert.deepEqual(dc2, { status: 'closed', total_cash: 70000, handover_cash: 1000000 });

  // Chặn thu tiền thêm khi đơn đã completed
  await assert.rejects(
    pool.query(
      "CALL sp_create_order_payment('pay-after-done', 'ord-qr', 'pt-cash', NULL, 'u-cashier', 'u-cashier', 'Khách bàn 102', NULL, 1000, 'paid', '2026-12-03 15:05:00', NULL)",
    ),
    /không ở trạng thái mở/i,
  );
});

test('Bước 4.5: Kiểm tra ràng buộc khóa ngoại và Transaction Rollback', async () => {
  await assert.rejects(
    pool.query("INSERT INTO order_item (id, `order`, item) VALUES ('oi-orphan', 'order-khong-ton-tai', 'mi-pho')"),
    /foreign key constraint/i,
  );

  await assert.rejects(
    withTransaction(pool, async (conn) => {
      await conn.query("INSERT INTO `order` (id, status) VALUES ('ord-tx-test', 'open')");
      throw new Error('rollback_test');
    }),
    /rollback_test/,
  );

  const [rows] = await pool.query("SELECT COUNT(*) AS total FROM `order` WHERE id = 'ord-tx-test'");
  assert.equal(rows[0].total, 0);
});
