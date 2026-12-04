import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { prepareDatabase, dropDatabase, createTestPool } from './helpers.js';

const EXPECTED_TABLES = 36;
const EXPECTED_FOREIGN_KEYS = 89;
const EXPECTED_PROCEDURES = 25;

const CORE_TABLES = [
  'user_role', 'account', 'employee', 'admin', 'shift', 'scheduled_shift', 'time_entry',
  'floor', 'floor_table', 'order_type', 'customer',
  'category', 'kitchen', 'menu_item', 'menu', 'menu_menu_item',
  'modifier_group', 'modifier', 'menu_item_modifier_group', 'menu_item_recipe',
  'order', 'order_item', 'order_item_modifier', 'payment_type', 'order_payment',
  'order_void', 'order_refund',
  'inventory_category', 'inventory_uom', 'inventory_supplier', 'inventory_item',
  'inventory_purchase', 'inventory_purchase_item', 'inventory_issue', 'inventory_issue_item',
  'day_closing',
];

let pool;
let dbName;

before(async () => {
  dbName = await prepareDatabase('schema');
  pool = createTestPool(dbName);
});

after(async () => {
  if (pool) await pool.end();
  await dropDatabase('schema');
});

test('nạp đủ 36 bảng của hệ thống quản lý nhà hàng', async () => {
  const [rows] = await pool.query(
    `SELECT COUNT(*) AS total FROM information_schema.tables
     WHERE table_schema = ? AND table_type = 'BASE TABLE'`,
    [dbName],
  );
  assert.equal(rows[0].total, EXPECTED_TABLES);

  const [found] = await pool.query(
    `SELECT table_name FROM information_schema.tables
     WHERE table_schema = ? AND table_name IN (?)`,
    [dbName, CORE_TABLES],
  );
  assert.equal(found.length, CORE_TABLES.length);
});

test('đủ 89 khóa ngoại và mọi khóa ngoại đều hợp lệ', async () => {
  const [rows] = await pool.query(
    `SELECT COUNT(*) AS total FROM information_schema.table_constraints
     WHERE table_schema = ? AND constraint_type = 'FOREIGN KEY'`,
    [dbName],
  );
  assert.equal(rows[0].total, EXPECTED_FOREIGN_KEYS);

  const [broken] = await pool.query(
    `SELECT rc.constraint_name
     FROM information_schema.referential_constraints rc
     LEFT JOIN information_schema.key_column_usage k
       ON k.constraint_schema = rc.constraint_schema
      AND k.constraint_name = rc.constraint_name
     WHERE rc.constraint_schema = ?
       AND k.referenced_table_name IS NULL`,
    [dbName],
  );
  assert.deepEqual(broken, []);
});

test('tất cả bảng dùng InnoDB, utf8mb4_bin và đều có khóa chính', async () => {
  const [badEngine] = await pool.query(
    `SELECT table_name, engine, table_collation
     FROM information_schema.tables
     WHERE table_schema = ?
       AND (engine <> 'InnoDB' OR table_collation <> 'utf8mb4_bin')`,
    [dbName],
  );
  assert.deepEqual(badEngine, []);

  const [noPk] = await pool.query(
    `SELECT t.table_name
     FROM information_schema.tables t
     LEFT JOIN information_schema.table_constraints c
       ON c.table_schema = t.table_schema
      AND c.table_name = t.table_name
      AND c.constraint_type = 'PRIMARY KEY'
     WHERE t.table_schema = ? AND t.table_type = 'BASE TABLE' AND c.constraint_name IS NULL`,
    [dbName],
  );
  assert.deepEqual(noPk, []);
});

test('bảng customer không chứa cột login/password và tách biệt với bảng user', async () => {
  const [cols] = await pool.query(
    `SELECT column_name AS col
     FROM information_schema.columns
     WHERE table_schema = ? AND table_name = 'customer'`,
    [dbName],
  );
  const colNames = cols.map((c) => c.col ?? c.COL);
  assert.ok(!colNames.includes('login'));
  assert.ok(!colNames.includes('password'));
  assert.ok(colNames.includes('name'));
  assert.ok(colNames.includes('phone'));
  assert.ok(colNames.includes('address'));
});

test('bảng employee có cột lương (salary) và bảng shift có hệ số ca (salary_multiplier)', async () => {
  const [userCols] = await pool.query(
    `SELECT column_name AS col
     FROM information_schema.columns
     WHERE table_schema = ? AND table_name = 'employee'`,
    [dbName],
  );
  const userColNames = userCols.map((c) => c.col ?? c.COL);
  assert.ok(userColNames.includes('salary'));
  assert.ok(!userColNames.includes('allowance'));

  const [shiftCols] = await pool.query(
    `SELECT column_name AS col
     FROM information_schema.columns
     WHERE table_schema = ? AND table_name = 'shift'`,
    [dbName],
  );
  const shiftColNames = shiftCols.map((c) => c.col ?? c.COL);
  assert.ok(shiftColNames.includes('salary_multiplier'));

  const [dcCols] = await pool.query(
    `SELECT column_name AS col
     FROM information_schema.columns
     WHERE table_schema = ? AND table_name = 'day_closing'`,
    [dbName],
  );
  const dcColNames = dcCols.map((c) => c.col ?? c.COL);
  assert.ok(!dcColNames.includes('total_payments'));
  assert.ok(!dcColNames.includes('total_refunds'));
  assert.ok(!dcColNames.includes('net_revenue'));
  assert.ok(!dcColNames.includes('total_cash'));
  assert.ok(!dcColNames.includes('handover_cash'));
});

test('đủ 25 Stored Procedures xác thực, phân quyền và nghiệp vụ', async () => {
  const [procs] = await pool.query(
    `SELECT routine_name AS name FROM information_schema.routines
     WHERE routine_schema = ? AND routine_type = 'PROCEDURE'`,
    [dbName],
  );
  assert.equal(procs.length, EXPECTED_PROCEDURES);
});
