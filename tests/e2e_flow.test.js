import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { prepareDatabase, dropDatabase, createTestPool } from './helpers.js';
import { withTransaction } from '../src/db.js';

let pool;
let dbName;

before(async () => {
  dbName = await prepareDatabase('e2e_flow');
  pool = createTestPool(dbName);

  // Danh mục vai trò & ca làm cơ bản để Admin cấp cho nhân viên
  await pool.query(
    `INSERT INTO user_role (id, name, description) VALUES
     ('role-cashier', 'Thu ngân', 'Lập hóa đơn và thu tiền'),
     ('role-waiter', 'Phục vụ', 'Nhận bàn và ghi order'),
     ('role-chef', 'Đầu bếp', 'Chế biến món tại bếp'),
     ('role-customer', 'Khách hàng', 'Tài khoản khách hàng thành viên')`,
  );
  await pool.query(
    `INSERT INTO shift (id, name, start_time, end_time) VALUES
     ('shift-morning', 'Ca sáng', '07:00:00', '15:00:00'),
     ('shift-afternoon', 'Ca chiều', '15:00:00', '23:00:00')`,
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
  // Admin tạo 3 nhân viên: Thu ngân, Phục vụ, Đầu bếp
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

  // Admin tạo thêm nhân viên rồi thử đổi vai trò, khóa/mở khóa, chặn Admin tự khóa mình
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
  // Login Admin
  const [[adminLogin]] = await pool.query("CALL sp_login('admin', 'Admin@123')");
  assert.equal(adminLogin[0].id, 'u-admin');
  assert.equal(adminLogin[0].role_id, 'role-admin');

  // Login nhân viên Thu ngân, Phục vụ, Đầu bếp
  const [[cashierLogin]] = await pool.query("CALL sp_login('thungan1', 'Thungan@123')");
  assert.equal(cashierLogin[0].role_name, 'Thu ngân');

  const [[waiterLogin]] = await pool.query("CALL sp_login('phucvu1', 'Phucvu@123')");
  assert.equal(waiterLogin[0].role_name, 'Phục vụ');

  const [[chefLogin]] = await pool.query("CALL sp_login('bep1', 'Bep@123')");
  assert.equal(chefLogin[0].role_name, 'Đầu bếp');

  // Sai mật khẩu bị từ chối
  await assert.rejects(
    pool.query("CALL sp_login('phucvu1', 'SaiMatKhau')"),
    /Sai tên đăng nhập, mật khẩu hoặc tài khoản đã bị khóa/i,
  );

  // Tài khoản đã bị Admin khóa (u-waiter2) bị từ chối, mở khóa lại và đổi mật khẩu thành công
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

test('Bước 4.1: Quản lý nhà hàng — Phân ca và chấm công nhân viên', async () => {
  await pool.query(
    `INSERT INTO scheduled_shift (id, user, shift, created_by, work_date, start_at, end_at, status) VALUES
     ('ss-01', 'u-cashier', 'shift-morning', 'u-admin', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'completed'),
     ('ss-02', 'u-waiter1', 'shift-morning', 'u-admin', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'completed')`,
  );
  await pool.query(
    `INSERT INTO time_entry (id, user, scheduled_shift, clock_in, clock_out, late_minutes, status, approved_by) VALUES
     ('te-01', 'u-cashier', 'ss-01', '2026-12-03 06:58:00', '2026-12-03 15:05:00', 0, 'approved', 'u-admin'),
     ('te-02', 'u-waiter1', 'ss-02', '2026-12-03 07:10:00', '2026-12-03 15:00:00', 10, 'approved', 'u-admin')`,
  );

  const [rows] = await pool.query(
    `SELECT u.login, r.name AS role_name, s.name AS shift_name, te.late_minutes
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
  });
});

test('Bước 4.2: Quản lý nhà hàng — Khu vực, bàn ăn, thực đơn, món ăn và tùy chọn', async () => {
  await pool.query("INSERT INTO `floor` (id, name, priority) VALUES ('floor-1', 'Tầng 1', 1)");
  await pool.query(
    "INSERT INTO floor_table (id, `floor`, name, number, capacity, qr_token) VALUES ('tbl-101', 'floor-1', 'Bàn 101', '101', 4, 'QR-101')",
  );
  await pool.query("INSERT INTO order_type (id, name) VALUES ('ot-dinein', 'Tại bàn')");
  await pool.query("INSERT INTO kitchen (id, name, priority) VALUES ('kit-hot', 'Bếp nóng', 1)");
  await pool.query("INSERT INTO category (id, name, created_by, priority) VALUES ('cat-main', 'Món chính', 'u-admin', 1)");
  await pool.query(
    `INSERT INTO menu_item (id, number, name, category, kitchen, created_by, updated_by, price, cost) VALUES
     ('mi-pho', 'M01', 'Phở bò đặc biệt 🍜', 'cat-main', 'kit-hot', 'u-chef1', 'u-admin', 75000, 32000),
     ('mi-che', 'M02', 'Chè khúc bạch', 'cat-main', 'kit-hot', 'u-admin', 'u-admin', 35000, 12000)`,
  );
  await pool.query(
    "INSERT INTO menu (id, name, created_by, start_from, end_time, active) VALUES ('menu-lunch', 'Thực đơn Trưa', 'u-admin', '10:00:00', '14:00:00', 1)",
  );
  await pool.query(
    "INSERT INTO menu_menu_item (id, menu, menu_item, price, active) VALUES ('mmi-01', 'menu-lunch', 'mi-pho', 70000, 1)",
  );
  await pool.query("INSERT INTO modifier_group (id, name) VALUES ('mg-topping', 'Topping thêm')");
  await pool.query(
    "INSERT INTO modifier (id, modifier_group, name, price) VALUES ('mod-egg', 'mg-topping', 'Trứng chần', 10000)",
  );
  await pool.query(
    "INSERT INTO menu_item_modifier_group (id, menu_item, modifier_group, is_required) VALUES ('mimg-01', 'mi-pho', 'mg-topping', 0)",
  );

  const [menuRows] = await pool.query(
    `SELECT mi.name, mmi.price
     FROM menu_menu_item mmi
     JOIN menu_item mi ON mi.id = mmi.menu_item
     WHERE mmi.menu = 'menu-lunch' AND mmi.active = 1`,
  );
  assert.deepEqual(menuRows[0], { name: 'Phở bò đặc biệt 🍜', price: 70000 });
});

test('Bước 4.3: Quản lý nhà hàng — Kho nguyên liệu, định lượng món, nhập kho và xuất bếp', async () => {
  await pool.query("INSERT INTO inventory_category (id, name) VALUES ('ic-meat', 'Thịt tươi')");
  await pool.query("INSERT INTO inventory_uom (id, code, name, base_factor) VALUES ('uom-kg', 'kg', 'Kilôgam', 1)");
  await pool.query("INSERT INTO inventory_supplier (id, name, phone) VALUES ('sup-01', 'Thực phẩm Sạch Việt', '0909111222')");
  await pool.query(
    `INSERT INTO inventory_item (id, code, name, category, uom, stock_quantity, min_stock, average_price)
     VALUES ('ing-beef', 'NL-01', 'Thịt bò thăn', 'ic-meat', 'uom-kg', 20, 5, 240000)`,
  );
  await pool.query(
    "INSERT INTO menu_item_recipe (id, menu_item, item, quantity) VALUES ('mir-01', 'mi-pho', 'ing-beef', 0.18)",
  );
  await pool.query(
    `INSERT INTO inventory_purchase (id, invoice_number, supplier, created_by, status, total_amount)
     VALUES ('pur-01', 'PN-001', 'sup-01', 'u-admin', 'posted', 4800000)`,
  );
  await pool.query(
    `INSERT INTO inventory_purchase_item (id, purchase, item, quantity, unit_price, total_cost)
     VALUES ('pi-01', 'pur-01', 'ing-beef', 20, 240000, 4800000)`,
  );
  await pool.query(
    `INSERT INTO inventory_issue (id, issue_number, issue_type, kitchen, created_by, status)
     VALUES ('iss-01', 'PX-001', 'kitchen', 'kit-hot', 'u-chef1', 'posted')`,
  );
  await pool.query(
    `INSERT INTO inventory_issue_item (id, issue, item, quantity, unit_cost)
     VALUES ('ii-01', 'iss-01', 'ing-beef', 1.5, 240000)`,
  );

  const [purchaseCheck] = await pool.query(
    `SELECT ip.total_amount, SUM(ipi.total_cost) AS sum_items
     FROM inventory_purchase ip
     JOIN inventory_purchase_item ipi ON ipi.purchase = ip.id
     WHERE ip.id = 'pur-01'
     GROUP BY ip.id, ip.total_amount`,
  );
  assert.equal(Number(purchaseCheck[0].total_amount), Number(purchaseCheck[0].sum_items));
});

test('Bước 4.4: Quản lý nhà hàng — Order, bếp chế biến, hủy món, thanh toán, hoàn tiền và kết ca', async () => {
  await pool.query(
    `INSERT INTO payment_type (id, name, type) VALUES
     ('pt-cash', 'Tiền mặt', 'cash'),
     ('pt-transfer', 'Chuyển khoản QR', 'bank_transfer')`,
  );
  await pool.query(
    `INSERT INTO \`order\` (id, order_number, \`table\`, order_type, user, created_by, cashier, customer_name, customer_phone, customer_type, covers, status, service_charge)
     VALUES ('ord-01', 'ORD-001', 'tbl-101', 'ot-dinein', 'u-waiter1', 'u-waiter1', 'u-cashier', 'Nguyễn Văn Khách', '0911222333', 'walk_in', 2, 'open', 10000)`,
  );
  await pool.query(
    `INSERT INTO order_item (id, \`order\`, item, kitchen, quantity, price, kitchen_status, created_by) VALUES
     ('oi-01', 'ord-01', 'mi-pho', 'kit-hot', 2, 75000, 'pending', 'u-waiter1'),
     ('oi-02', 'ord-01', 'mi-che', 'kit-hot', 1, 35000, 'cancelled', 'u-waiter1')`,
  );
  await pool.query(
    "INSERT INTO order_item_modifier (id, order_item, modifier, price) VALUES ('oim-01', 'oi-01', 'mod-egg', 10000)",
  );

  // Đầu bếp (u-chef1) chế biến xong, phục vụ (u-waiter1) bưng lên bàn
  await pool.query(
    "UPDATE order_item SET kitchen_status = 'served', prepared_by = 'u-chef1', served_by = 'u-waiter1', completed_at = NOW(3) WHERE id = 'oi-01'",
  );

  // Ghi nhận hủy món & hoàn tiền
  await pool.query(
    `INSERT INTO order_void (id, \`order\`, order_item, quantity, reason, voided_by, approved_by)
     VALUES ('void-01', 'ord-01', 'oi-02', 1, 'Khách hủy trước khi làm', 'u-waiter1', 'u-admin')`,
  );

  // Thu ngân (u-cashier) thanh toán 2*75000 + 10000 topping + 10000 phí = 170000
  await pool.query(
    `INSERT INTO order_payment (id, \`order\`, payment_type, received_by, payer_name, payer_phone, amount) VALUES
     ('pay-01', 'ord-01', 'pt-cash', 'u-cashier', 'Nguyễn Văn Khách', '0911222333', 100000),
     ('pay-02', 'ord-01', 'pt-transfer', 'u-cashier', 'Nguyễn Văn Khách', '0911222333', 70000)`,
  );
  await pool.query("UPDATE `order` SET status = 'completed', completed_at = NOW(3) WHERE id = 'ord-01'");

  await pool.query(
    `INSERT INTO order_refund (id, \`order\`, order_item, amount, reason, created_by, approved_by)
     VALUES ('ref-01', 'ord-01', 'oi-01', 10000, 'Hoàn lại tiền topping trứng', 'u-cashier', 'u-admin')`,
  );
  await pool.query(
    `INSERT INTO day_closing (id, shift, opened_by, closed_by, approved_by, opening_balance, total_cash, total_other_payments, expenses, closing_balance, status, closed_at)
     VALUES ('dc-01', 'shift-morning', 'u-cashier', 'u-cashier', 'u-admin', 1000000, 100000, 70000, 10000, 1160000, 'closed', NOW(3))`,
  );

  const [dcRows] = await pool.query(
    `SELECT (opening_balance + total_cash + total_other_payments - expenses) AS expected_closing, closing_balance
     FROM day_closing WHERE id = 'dc-01'`,
  );
  assert.equal(Number(dcRows[0].expected_closing), Number(dcRows[0].closing_balance));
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
