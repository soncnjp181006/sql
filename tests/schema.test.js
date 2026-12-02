import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { prepareDatabase, dropDatabase, createTestPool } from './helpers.js';

const EXPECTED_TABLES = 33;
const EXPECTED_FOREIGN_KEYS = 51;

const REMOVED_TABLES = [
  // Kế toán kép
  'account', 'account_group', 'account_journal_entry', 'account_journal_line', 'cost_center',
  // Nhân sự, nghỉ phép & tính lương phức tạp
  'department', 'position', 'employee', 'employee_assignment_history', 'employee_document',
  'employee_pay_profile', 'employee_performance_note', 'schedule_template', 'work_schedule',
  'shift_swap_request', 'time_entry_break', 'leave_type', 'leave_balance', 'leave_request',
  'public_holiday', 'payroll_period', 'payroll_run', 'payroll_snapshot',
  'labor_adjustment', 'labor_cost_event', 'labor_pay_rule', 'labor_policy',
  // Đối soát bếp, sơ chế & quy trình nhiều tầng
  'kitchen_reconciliation', 'kitchen_reconciliation_item', 'kitchen_reconciliation_revision',
  'kitchen_staff_meal', 'kitchen_stock_count', 'kitchen_waste',
  'production_batch', 'production_batch_input', 'production_batch_output',
  'recipe', 'recipe_item', 'recipe_output', 'workflow', 'workflow_stage', 'order_item_kitchen',
  // Kho đa chứng từ & đa kho/kệ
  'inventory_store', 'inventory_location', 'inventory_ledger', 'inventory_item_group',
  'inventory_purchase_order', 'inventory_purchase_payment', 'inventory_purchase_return',
  'inventory_issue_return', 'inventory_item_waste', 'inventory_adjustment', 'stock_transfer',
  // Hạ tầng kỹ thuật, thiết bị & bảng phụ ORM
  '_schema_migration', 'revoked_session', 'auth_permission', 'setting', 'document',
  'printer', 'order_print', 'order_meta', 'order_number_seq', 'order_merge', 'order_split',
  'order_extras', 'payment_type_gateway_config', 'payment_webhook', 'self_order_table',
  'order__items', 'order__payments', 'menu__items', 'modifier_group__modifiers',
  'menu_item__attrs', 'employee__attrs',
];

const REMOVED_COLUMNS = [
  'in', 'out', 'entered_price', 'entered_quantity', 'entered_uom',
  'photo', 'dish_photo', 'gateway_config', 'gateway_config_encrypted',
];

const CORE_TABLES = [
  'user_role', 'user', 'shift', 'scheduled_shift', 'time_entry',
  'floor', 'floor_table', 'order_type',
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

test('nạp đủ 33 bảng mong đợi', async () => {
  const [rows] = await pool.query(
    `SELECT COUNT(*) AS total FROM information_schema.tables
     WHERE table_schema = ? AND table_type = 'BASE TABLE'`,
    [dbName],
  );
  assert.equal(rows[0].total, EXPECTED_TABLES);
});

test('đủ 51 khóa ngoại và mọi khóa ngoại đều hợp lệ', async () => {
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

test('tất cả bảng dùng InnoDB và utf8mb4_bin', async () => {
  const [rows] = await pool.query(
    `SELECT table_name, engine, table_collation
     FROM information_schema.tables
     WHERE table_schema = ?
       AND (engine <> 'InnoDB' OR table_collation <> 'utf8mb4_bin')`,
    [dbName],
  );
  assert.deepEqual(rows, []);
});

test('mọi bảng đều có khóa chính', async () => {
  const [rows] = await pool.query(
    `SELECT t.table_name
     FROM information_schema.tables t
     LEFT JOIN information_schema.table_constraints c
       ON c.table_schema = t.table_schema
      AND c.table_name = t.table_name
      AND c.constraint_type = 'PRIMARY KEY'
     WHERE t.table_schema = ? AND t.table_type = 'BASE TABLE' AND c.constraint_name IS NULL`,
    [dbName],
  );
  assert.deepEqual(rows, []);
});

test('không còn bảng EAV (__attrs) hoặc bảng mảng ORM (*__*)', async () => {
  const [rows] = await pool.query(
    `SELECT table_name FROM information_schema.tables
     WHERE table_schema = ? AND table_name LIKE '%\\_\\_%'`,
    [dbName],
  );
  assert.deepEqual(rows, []);
});

test('không còn cột longblob lưu nhị phân trong DB', async () => {
  const [rows] = await pool.query(
    `SELECT table_name, column_name FROM information_schema.columns
     WHERE table_schema = ? AND data_type = 'longblob'`,
    [dbName],
  );
  assert.deepEqual(rows, []);
});

test('các bảng phức tạp đã loại bỏ không còn tồn tại', async () => {
  const [rows] = await pool.query(
    `SELECT table_name FROM information_schema.tables
     WHERE table_schema = ? AND table_name IN (?)`,
    [dbName, REMOVED_TABLES],
  );
  assert.deepEqual(rows.map((r) => r.table_name), []);
});

test('các cột dư thừa / từ khóa SQL đã loại bỏ không còn tồn tại', async () => {
  const [rows] = await pool.query(
    `SELECT table_name, column_name FROM information_schema.columns
     WHERE table_schema = ? AND column_name IN (?)`,
    [dbName, REMOVED_COLUMNS],
  );
  assert.deepEqual(rows, []);
});

test('các quan hệ khóa ngoại mới đã được nối chuẩn xác', async () => {
  const [rows] = await pool.query(
    `SELECT table_name, column_name, referenced_table_name
     FROM information_schema.key_column_usage
     WHERE table_schema = ? AND referenced_table_name IS NOT NULL
       AND ((table_name = 'order_payment' AND column_name = 'order')
         OR (table_name = 'menu_menu_item' AND column_name = 'menu')
         OR (table_name = 'modifier' AND column_name = 'modifier_group')
         OR (table_name = 'menu_item_modifier_group' AND column_name = 'menu_item')
         OR (table_name = 'order_item_modifier' AND column_name = 'modifier'))`,
    [dbName],
  );
  assert.equal(rows.length, 5);
});

test('đủ toàn bộ 33 bảng lõi của quản lý nhà hàng', async () => {
  const [rows] = await pool.query(
    `SELECT table_name FROM information_schema.tables
     WHERE table_schema = ? AND table_name IN (?)`,
    [dbName, CORE_TABLES],
  );
  assert.equal(rows.length, CORE_TABLES.length);
});
