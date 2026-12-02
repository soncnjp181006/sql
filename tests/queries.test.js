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

test('thực đơn, danh mục và sơ đồ bàn', async () => {
  await pool.query('INSERT INTO `floor` (id, name, priority) VALUES (?, ?, ?)', [
    'floor-1', 'Tầng 1', 1,
  ]);
  await pool.query(
    'INSERT INTO floor_table (id, `floor`, name, capacity) VALUES (?, ?, ?, ?)',
    ['table-1', 'floor-1', 'Bàn 01', 4],
  );
  await pool.query('INSERT INTO category (id, name) VALUES (?, ?)', ['cat-1', 'Món chính']);
  await pool.query(
    'INSERT INTO menu_item (id, name, price, number) VALUES (?, ?, ?, ?)',
    ['mi-1', 'Phở bò', 45000, 'MI-001'],
  );
  await pool.query(
    'INSERT INTO menu_item (id, name, price, number) VALUES (?, ?, ?, ?)',
    ['mi-2', 'Trà đá', 5000, 'MI-002'],
  );
  await pool.query('INSERT INTO menu_item__categories (parent_id, ord, ref_id) VALUES (?, ?, ?)', [
    'mi-1', 0, 'cat-1',
  ]);
  await pool.query('INSERT INTO menu (id, name, active) VALUES (?, ?, ?)', [
    'menu-1', 'Thực đơn trưa', 1,
  ]);
  await pool.query(
    'INSERT INTO menu_menu_item (id, menu_item, price, active) VALUES (?, ?, ?, ?)',
    ['mmi-1', 'mi-1', 45000, 1],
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
     JOIN menu m ON m.id = ? 
     WHERE mmi.active = 1
     ORDER BY mmi.price DESC`,
    ['menu-1'],
  );
  assert.deepEqual(items, [{ name: 'Phở bò', price: 45000 }]);
});

test('đơn hàng, món trong đơn và thanh toán', async () => {
  await pool.query(
    'INSERT INTO `order` (id, status, covers, `table`, created_at) VALUES (?, ?, ?, ?, NOW(3))',
    ['order-1', 'open', 2, 'table-1'],
  );
  await pool.query(
    `INSERT INTO order_item (id, \`order\`, item, quantity, price, workflow_status)
     VALUES (?, ?, ?, ?, ?, ?), (?, ?, ?, ?, ?, ?)`,
    ['oi-1', 'order-1', 'mi-1', 2, 45000, 'pending',
      'oi-2', 'order-1', 'mi-2', 1, 5000, 'pending'],
  );
  await pool.query('INSERT INTO payment_type (id, name, type) VALUES (?, ?, ?)', [
    'pt-cash', 'Tiền mặt', 'cash',
  ]);
  await pool.query(
    'INSERT INTO order_payment (id, payment_type, amount, payable) VALUES (?, ?, ?, ?)',
    ['op-1', 'pt-cash', 95000, 95000],
  );

  const [totals] = await pool.query(
    `SELECT o.id, COUNT(oi.id) AS line_count, SUM(oi.quantity * oi.price) AS total
     FROM \`order\` o
     JOIN order_item oi ON oi.\`order\` = o.id
     WHERE o.id = ?
     GROUP BY o.id`,
    ['order-1'],
  );
  assert.equal(totals[0].line_count, 2);
  assert.equal(Number(totals[0].total), 95000);

  const [paid] = await pool.query(
    `SELECT op.payment_type, SUM(op.amount) AS paid
     FROM order_payment op
     JOIN payment_type pt ON pt.id = op.payment_type
     WHERE pt.type = 'cash'
     GROUP BY op.payment_type`,
  );
  assert.equal(Number(paid[0].paid), 95000);
});

test('luồng bếp: trạm chế biến cập nhật trạng thái món', async () => {
  await pool.query('INSERT INTO kitchen (id, name) VALUES (?, ?)', ['k-1', 'Bếp nóng']);
  await pool.query('INSERT INTO workflow (id, name) VALUES (?, ?)', ['wf-1', 'Quy trình chuẩn']);
  await pool.query(
    'INSERT INTO workflow_stage (id, workflow, kitchen, name, sequence) VALUES (?, ?, ?, ?, ?)',
    ['ws-1', 'wf-1', 'k-1', 'Đang nấu', 2],
  );
  await pool.query(
    `INSERT INTO order_item_kitchen (id, order_item, kitchen, workflow, stage, status)
     VALUES (?, ?, ?, ?, ?, ?)`,
    ['oik-1', 'oi-1', 'k-1', 'wf-1', 'ws-1', 'pending'],
  );
  await pool.query(
    "UPDATE order_item_kitchen SET status = 'done', completed_at = NOW(3) WHERE id = ?",
    ['oik-1'],
  );

  const [statuses] = await pool.query(
    `SELECT k.name AS kitchen_name, oik.status, COUNT(*) AS total
     FROM order_item_kitchen oik
     JOIN kitchen k ON k.id = oik.kitchen
     WHERE oik.order_item = ?
     GROUP BY k.name, oik.status`,
    ['oi-1'],
  );
  assert.deepEqual(statuses, [{ kitchen_name: 'Bếp nóng', status: 'done', total: 1 }]);
});

test('kho: phiếu nhập hàng và sổ kho', async () => {
  await pool.query('INSERT INTO inventory_store (id, name) VALUES (?, ?)', ['store-1', 'Kho trung tâm']);
  await pool.query(
    'INSERT INTO inventory_location (id, name, linked_store) VALUES (?, ?, ?)',
    ['loc-1', 'Kệ A1', 'store-1'],
  );
  await pool.query('INSERT INTO inventory_supplier (id, name, phone) VALUES (?, ?, ?)', [
    'sup-1', 'Công ty Thực phẩm Sạch', '0909123456',
  ]);
  await pool.query(
    'INSERT INTO inventory_uom (id, code, name, base_factor) VALUES (?, ?, ?, ?)',
    ['uom-kg', 'kg', 'Kilôgam', 1],
  );
  await pool.query('INSERT INTO inventory_item (id, name, price, uom) VALUES (?, ?, ?, ?)', [
    'inv-1', 'Thịt bò', 250000, 'uom-kg',
  ]);
  await pool.query(
    `INSERT INTO inventory_purchase (id, store, location, supplier, status, created_at)
     VALUES (?, ?, ?, ?, ?, NOW(3))`,
    ['pur-1', 'store-1', 'loc-1', 'sup-1', 'posted'],
  );
  await pool.query(
    `INSERT INTO inventory_purchase_item (id, purchase, item, quantity, price, total_inventory_cost)
     VALUES (?, ?, ?, ?, ?, ?), (?, ?, ?, ?, ?, ?)`,
    ['pi-1', 'pur-1', 'inv-1', 6, 250000, 1500000,
      'pi-2', 'pur-1', 'inv-1', 4, 250000, 1000000],
  );
  await pool.query(
    `INSERT INTO inventory_ledger
       (id, inventory_item, inventory_location, quantity_change, unit_cost, reference_type, reference_id, ledger_key)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    ['led-1', 'inv-1', 'loc-1', 10, 250000, 'purchase', 'pur-1', 'purchase:pur-1:inv-1'],
  );

  const [rows] = await pool.query(
    `SELECT ii.name, SUM(ipi.quantity) AS quantity, SUM(ipi.total_inventory_cost) AS amount
     FROM inventory_purchase_item ipi
     JOIN inventory_item ii ON ii.id = ipi.item
     JOIN inventory_purchase ip ON ip.id = ipi.purchase
     WHERE ip.id = ?
     GROUP BY ii.name`,
    ['pur-1'],
  );
  assert.equal(Number(rows[0].quantity), 10);
  assert.equal(Number(rows[0].amount), 2500000);

  const [ledger] = await pool.query(
    'SELECT quantity_change FROM inventory_ledger WHERE reference_id = ?',
    ['pur-1'],
  );
  assert.equal(Number(ledger[0].quantity_change), 10);
});

test('kết ca tính đúng số dư cuối ngày', async () => {
  await pool.query(
    `INSERT INTO day_closing (id, status, opening_balance, total_cash, total_other_payments, closed_at)
     VALUES (?, ?, ?, ?, ?, NOW(3))`,
    ['dc-1', 'closed', 100000, 95000, 50000],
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
  // MySQL đếm theo ký tự (code point), JS .length đếm theo UTF-16 code unit nên emoji là 2.
  assert.equal(Number(rows[0].len), [...name].length);
});

test('khóa ngoại chặn dữ liệu mồ côi', async () => {
  await assert.rejects(
    pool.query("INSERT INTO order_item (id, `order`) VALUES (?, ?)", [
      'oi-orphan', 'order-khong-ton-tai',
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
  await assert.rejects(pool.query('SELECT * FROM customer'), /doesn't exist/i);
  await assert.rejects(pool.query('SELECT * FROM tax'), /doesn't exist/i);
});
