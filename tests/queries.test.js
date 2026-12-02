import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { prepareDatabase, dropDatabase, createTestPool } from './helpers.js';
import { withTransaction } from '../src/db.js';

let pool;
let dbName;

before(async () => {
  dbName = await prepareDatabase('queries');
  pool = createTestPool(dbName);
});

after(async () => {
  if (pool) await pool.end();
  await dropDatabase('queries');
});

test('nhân sự, vai trò, ca làm và chấm công', async () => {
  await pool.query('INSERT INTO user_role (id, name) VALUES (?, ?)', ['role-waiter', 'Phục vụ']);
  await pool.query(
    'INSERT INTO shift (id, name, start_time, end_time) VALUES (?, ?, ?, ?)',
    ['shift-morning', 'Ca sáng', '07:00:00', '15:00:00'],
  );
  await pool.query(
    `INSERT INTO \`user\` (id, employee_number, login, password, first_name, last_name, user_role, user_shift)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    ['user-1', 'NV-001', 'an.nguyen', 'hash', 'An', 'Nguyễn', 'role-waiter', 'shift-morning'],
  );
  await pool.query(
    `INSERT INTO scheduled_shift (id, user, shift, work_date, start_at, end_at, status)
     VALUES (?, ?, ?, ?, ?, ?, ?)`,
    ['ss-1', 'user-1', 'shift-morning', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'scheduled'],
  );
  await pool.query(
    `INSERT INTO time_entry (id, user, scheduled_shift, clock_in, clock_out, status)
     VALUES (?, ?, ?, ?, ?, ?)`,
    ['te-1', 'user-1', 'ss-1', '2026-12-03 07:02:00', '2026-12-03 15:00:00', 'approved'],
  );

  const [rows] = await pool.query(
    `SELECT u.login, r.name AS role_name, s.name AS shift_name, te.status
     FROM \`user\` u
     JOIN user_role r ON r.id = u.user_role
     JOIN time_entry te ON te.user = u.id
     JOIN scheduled_shift ss ON ss.id = te.scheduled_shift
     JOIN shift s ON s.id = ss.shift
     WHERE u.id = ?`,
    ['user-1'],
  );
  assert.deepEqual(rows[0], {
    login: 'an.nguyen',
    role_name: 'Phục vụ',
    shift_name: 'Ca sáng',
    status: 'approved',
  });
});

test('thực đơn, món ăn, tùy chọn và sơ đồ bàn', async () => {
  await pool.query('INSERT INTO `floor` (id, name, priority) VALUES (?, ?, ?)', [
    'floor-1', 'Tầng 1', 1,
  ]);
  await pool.query(
    'INSERT INTO floor_table (id, `floor`, name, capacity, qr_token) VALUES (?, ?, ?, ?, ?)',
    ['table-1', 'floor-1', 'Bàn 01', 4, 'QR-T01'],
  );
  await pool.query('INSERT INTO order_type (id, name) VALUES (?, ?)', ['ot-dinein', 'Tại bàn']);
  await pool.query('INSERT INTO kitchen (id, name) VALUES (?, ?)', ['k-1', 'Bếp nóng']);
  await pool.query('INSERT INTO category (id, name) VALUES (?, ?)', ['cat-1', 'Món chính']);
  await pool.query(
    `INSERT INTO menu_item (id, name, category, kitchen, price, number)
     VALUES (?, ?, ?, ?, ?, ?), (?, ?, ?, ?, ?, ?)`,
    ['mi-1', 'Phở bò', 'cat-1', 'k-1', 45000, 'MI-001',
      'mi-2', 'Trà đá', 'cat-1', 'k-1', 5000, 'MI-002'],
  );
  await pool.query('INSERT INTO menu (id, name, active) VALUES (?, ?, ?)', [
    'menu-1', 'Thực đơn trưa', 1,
  ]);
  await pool.query(
    'INSERT INTO menu_menu_item (id, menu, menu_item, price, active) VALUES (?, ?, ?, ?, ?)',
    ['mmi-1', 'menu-1', 'mi-1', 45000, 1],
  );
  await pool.query('INSERT INTO modifier_group (id, name) VALUES (?, ?)', ['mg-1', 'Topping thêm']);
  await pool.query(
    'INSERT INTO modifier (id, modifier_group, name, price) VALUES (?, ?, ?, ?)',
    ['mod-1', 'mg-1', 'Thêm trứng chần', 10000],
  );
  await pool.query(
    'INSERT INTO menu_item_modifier_group (id, menu_item, modifier_group, is_required) VALUES (?, ?, ?, ?)',
    ['mimg-1', 'mi-1', 'mg-1', 0],
  );

  const [tables] = await pool.query(
    `SELECT ft.name AS table_name, f.name AS floor_name, ft.capacity
     FROM floor_table ft
     JOIN \`floor\` f ON f.id = ft.\`floor\`
     WHERE ft.id = ?`,
    ['table-1'],
  );
  assert.deepEqual(tables[0], { table_name: 'Bàn 01', floor_name: 'Tầng 1', capacity: 4 });

  const [items] = await pool.query(
    `SELECT mi.name, mmi.price
     FROM menu_menu_item mmi
     JOIN menu_item mi ON mi.id = mmi.menu_item
     JOIN menu m ON m.id = mmi.menu
     WHERE m.id = ? AND mmi.active = 1`,
    ['menu-1'],
  );
  assert.deepEqual(items, [{ name: 'Phở bò', price: 45000 }]);
});

test('đơn hàng, tùy chọn món, trạng thái bếp và thanh toán', async () => {
  await pool.query(
    'INSERT INTO `order` (id, order_number, status, covers, `table`, order_type, user) VALUES (?, ?, ?, ?, ?, ?, ?)',
    ['order-1', 'ORD-001', 'open', 2, 'table-1', 'ot-dinein', 'user-1'],
  );
  await pool.query(
    `INSERT INTO order_item (id, \`order\`, item, kitchen, quantity, price, kitchen_status)
     VALUES (?, ?, ?, ?, ?, ?, ?), (?, ?, ?, ?, ?, ?, ?)`,
    ['oi-1', 'order-1', 'mi-1', 'k-1', 2, 45000, 'pending',
      'oi-2', 'order-1', 'mi-2', 'k-1', 1, 5000, 'pending'],
  );
  await pool.query(
    'INSERT INTO order_item_modifier (id, order_item, modifier, price) VALUES (?, ?, ?, ?)',
    ['oim-1', 'oi-1', 'mod-1', 10000],
  );
  await pool.query(
    "UPDATE order_item SET kitchen_status = 'ready', prepared_by = ?, completed_at = NOW(3) WHERE id = ?",
    ['user-1', 'oi-1'],
  );
  await pool.query('INSERT INTO payment_type (id, name, type) VALUES (?, ?, ?)', [
    'pt-cash', 'Tiền mặt', 'cash',
  ]);
  await pool.query(
    'INSERT INTO order_payment (id, `order`, payment_type, amount) VALUES (?, ?, ?, ?)',
    ['op-1', 'order-1', 'pt-cash', 105000],
  );

  const [totals] = await pool.query(
    `SELECT o.id, COUNT(oi.id) AS line_count, SUM(oi.quantity * oi.price) AS items_total
     FROM \`order\` o
     JOIN order_item oi ON oi.\`order\` = o.id
     WHERE o.id = ?
     GROUP BY o.id`,
    ['order-1'],
  );
  assert.equal(totals[0].line_count, 2);
  assert.equal(Number(totals[0].items_total), 95000);

  const [paid] = await pool.query(
    `SELECT op.\`order\`, SUM(op.amount) AS paid
     FROM order_payment op
     JOIN payment_type pt ON pt.id = op.payment_type
     WHERE op.\`order\` = ? AND pt.type = 'cash'
     GROUP BY op.\`order\``,
    ['order-1'],
  );
  assert.equal(Number(paid[0].paid), 105000);

  const [kitchenRows] = await pool.query(
    `SELECT k.name AS kitchen_name, oi.kitchen_status
     FROM order_item oi
     JOIN kitchen k ON k.id = oi.kitchen
     WHERE oi.id = ?`,
    ['oi-1'],
  );
  assert.deepEqual(kitchenRows[0], { kitchen_name: 'Bếp nóng', kitchen_status: 'ready' });
});

test('kho: định lượng món, phiếu nhập hàng và phiếu xuất bếp', async () => {
  await pool.query('INSERT INTO inventory_category (id, name) VALUES (?, ?)', ['icat-1', 'Thịt tươi']);
  await pool.query('INSERT INTO inventory_supplier (id, name, phone) VALUES (?, ?, ?)', [
    'sup-1', 'Công ty Thực phẩm Sạch', '0909123456',
  ]);
  await pool.query(
    'INSERT INTO inventory_uom (id, code, name, base_factor) VALUES (?, ?, ?, ?)',
    ['uom-kg', 'kg', 'Kilôgam', 1],
  );
  await pool.query(
    'INSERT INTO inventory_item (id, code, name, category, uom, stock_quantity, average_price) VALUES (?, ?, ?, ?, ?, ?, ?)',
    ['inv-1', 'NL-001', 'Thịt bò', 'icat-1', 'uom-kg', 10, 250000],
  );
  await pool.query(
    'INSERT INTO menu_item_recipe (id, menu_item, item, quantity) VALUES (?, ?, ?, ?)',
    ['mir-1', 'mi-1', 'inv-1', 0.15],
  );
  await pool.query(
    `INSERT INTO inventory_purchase (id, invoice_number, supplier, created_by, status, total_amount)
     VALUES (?, ?, ?, ?, ?, ?)`,
    ['pur-1', 'PN-001', 'sup-1', 'user-1', 'posted', 2500000],
  );
  await pool.query(
    `INSERT INTO inventory_purchase_item (id, purchase, item, quantity, unit_price, total_cost)
     VALUES (?, ?, ?, ?, ?, ?), (?, ?, ?, ?, ?, ?)`,
    ['pi-1', 'pur-1', 'inv-1', 6, 250000, 1500000,
      'pi-2', 'pur-1', 'inv-1', 4, 250000, 1000000],
  );
  await pool.query(
    `INSERT INTO inventory_issue (id, issue_number, issue_type, kitchen, created_by, status)
     VALUES (?, ?, ?, ?, ?, ?)`,
    ['iss-1', 'PX-001', 'kitchen', 'k-1', 'user-1', 'posted'],
  );
  await pool.query(
    `INSERT INTO inventory_issue_item (id, issue, item, quantity, unit_cost)
     VALUES (?, ?, ?, ?, ?)`,
    ['ii-1', 'iss-1', 'inv-1', 2, 250000],
  );

  const [rows] = await pool.query(
    `SELECT ii.name, SUM(ipi.quantity) AS quantity, SUM(ipi.total_cost) AS amount
     FROM inventory_purchase_item ipi
     JOIN inventory_item ii ON ii.id = ipi.item
     JOIN inventory_purchase ip ON ip.id = ipi.purchase
     WHERE ip.id = ?
     GROUP BY ii.name`,
    ['pur-1'],
  );
  assert.equal(Number(rows[0].quantity), 10);
  assert.equal(Number(rows[0].amount), 2500000);
});

test('kết ca tính đúng số dư cuối ngày', async () => {
  await pool.query(
    `INSERT INTO day_closing (id, opened_by, closed_by, status, opening_balance, total_cash, total_other_payments, closed_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, NOW(3))`,
    ['dc-1', 'user-1', 'user-1', 'closed', 100000, 95000, 50000],
  );

  const [rows] = await pool.query(
    `SELECT opening_balance + total_cash + total_other_payments AS closing_balance
     FROM day_closing WHERE id = ?`,
    ['dc-1'],
  );
  assert.equal(Number(rows[0].closing_balance), 245000);
});

test('giữ nguyên tiếng Việt và ký tự UTF-8', async () => {
  const name = 'Bún chả Hà Nội – đặc biệt 🍜';
  await pool.query('INSERT INTO menu_item (id, name, price) VALUES (?, ?, ?)', [
    'mi-utf8', name, 55000,
  ]);

  const [rows] = await pool.query(
    'SELECT name, CHAR_LENGTH(name) AS len FROM menu_item WHERE id = ?',
    ['mi-utf8'],
  );
  assert.equal(rows[0].name, name);
  assert.equal(Number(rows[0].len), [...name].length);
});

test('khóa ngoại chặn dữ liệu mồ côi', async () => {
  await assert.rejects(
    pool.query('INSERT INTO order_item (id, `order`, item) VALUES (?, ?, ?)', [
      'oi-orphan', 'order-khong-ton-tai', 'mi-1',
    ]),
    /foreign key constraint/i,
  );
});

test('transaction tự rollback khi có lỗi', async () => {
  await assert.rejects(
    withTransaction(pool, async (conn) => {
      await conn.query("INSERT INTO `order` (id, status) VALUES ('order-tx', 'open')");
      throw new Error('boom');
    }),
    /boom/,
  );

  const [rows] = await pool.query("SELECT COUNT(*) AS total FROM `order` WHERE id = 'order-tx'");
  assert.equal(rows[0].total, 0);
});

test('bảng đã bỏ không còn truy vấn được', async () => {
  await assert.rejects(pool.query('SELECT * FROM account'), /doesn't exist/i);
  await assert.rejects(pool.query('SELECT * FROM payroll_snapshot'), /doesn't exist/i);
  await assert.rejects(pool.query('SELECT * FROM order__items'), /doesn't exist/i);
});
