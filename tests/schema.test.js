import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { prepareDatabase, dropDatabase, createTestPool } from './helpers.js';

const EXPECTED_TABLES = 176;
const EXPECTED_FOREIGN_KEYS = 391; // 322 lệnh ALTER + 69 khóa ngoại khai báo trong CREATE TABLE

const REMOVED_TABLES = [
  // khách hàng & hội viên
  'customer', 'customer_address', 'customer__addresses', 'customer__tags',
  // khuyến mãi, mã giảm giá, quà tặng
  'coupon', 'coupon__valid_days', 'coupon_redemption',
  'discount', 'discount__applicable_floors', 'discount__schedules', 'discount_reason',
  'order_coupon', 'order_discount', 'order_discount__order_items', 'order_discount__attrs',
  'order__order_discounts', 'payment_type__discounts',
  'role_discount_policy', 'role_discount_policy__allowed_categories',
  'kitchen_complimentary_item',
  // audit & log
  'audit_log', 'audit_log__actor_roles', 'audit_log__changed_fields', 'audit_log__attrs',
  'labor_audit_log', 'labor_audit_log__attrs',
  'security_alert_rules', 'security_alerts', 'security_alerts__actor_roles', 'security_alerts__attrs',
  'tracking', 'tracking__attrs', 'notes',
  'buffet_consumption_log', 'buffet_waste_log',
  'buffet_menu', 'buffet_menu_item', 'buffet_session', 'buffet_guest_count',
  'buffet_production_batch', 'buffet_stock_snapshot',
  // đồng bộ online/offline
  'sync_accepted_operation', 'sync_branch', 'sync_catalog_down_cursor', 'sync_cloud_cursor',
  'sync_conflict', 'sync_cursor', 'sync_event', 'sync_event__attrs', 'sync_event_seq',
  'sync_number_counter', 'sync_number_reservation', 'sync_terminal', 'sync_terminal__attrs',
  'catalog_branch_override', 'catalog_branch_override__attrs',
  'catalog_release', 'catalog_release__branch_ids', 'catalog_release__tables',
  // thuế
  'tax', 'order_tax', 'order__order_taxes', 'order_item__taxes',
  'menu_menu_item__taxes', 'menu_menu_item_tax',
  // liên kết tài khoản / tích hợp
  'integration_entity_mapping', 'integration_entity_mapping__attrs',
  'integration_execution_history', 'integration_execution_history__attrs',
  'integration_installed_provider', 'integration_oauth_credential', 'integration_oauth_state',
  'integration_order_fiscal', 'integration_order_fiscal__attrs',
  'integration_provider', 'integration_provider__attrs', 'integration_provider_certificate',
  'integration_provider_config', 'integration_provider_config__attrs',
  'integration_provider_health', 'integration_provider_health__attrs',
  'integration_provider_secret', 'integration_provider_webhook',
  'integration_provider_webhook__attrs', 'integration_queue', 'integration_queue__attrs',
  'integration_queue_attempt', 'integration_schedule', 'integration_sync_failure',
  'integration_sync_run',
  // cấu hình phụ thu không còn đường dẫn tới đơn
  'extra', 'extra__tables', 'extra__order_types', 'extra__payment_types',
  'extras', 'extras__order_types', 'extras__payment_types', 'extras__tables', 'extras__attrs',
  // bảng không còn cột nghiệp vụ / danh sách chi nhánh không có bảng chi nhánh
  'self_order_checkout', 'user__branch_ids',
];

const REMOVED_COLUMNS = [
  'tax', 'tax_mode', 'tax_amount', 'tax_rate', 'taxable',
  'coupon', 'customer', 'discount', 'discount_type', 'discount_amount',
  'discount_rate', 'discount_manager', 'has_discount',
  'allocated_discount', 'allocated_tax',
  'branch_id', 'complimentary_qty', 'entered_complimentary_qty',
  'journal_template_id', 'posting_rule_id', 'issue_return',
];

const CORE_TABLES = [
  'order', 'order_item', 'order_payment', 'order_refund', 'order_void',
  'menu', 'menu_item', 'menu_menu_item', 'category', 'modifier', 'recipe',
  'floor', 'floor_table', 'kitchen', 'workflow', 'workflow_stage',
  'inventory_item', 'inventory_purchase', 'inventory_purchase_item', 'inventory_ledger',
  'employee', 'shift', 'scheduled_shift', 'time_entry', 'payroll_run',
  'payment_type', 'day_closing', 'user', 'setting',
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

test('nạp đủ số bảng mong đợi', async () => {
  const [rows] = await pool.query(
    `SELECT COUNT(*) AS total FROM information_schema.tables
     WHERE table_schema = ? AND table_type = 'BASE TABLE'`,
    [dbName],
  );
  assert.equal(rows[0].total, EXPECTED_TABLES);
});

test('đủ số khóa ngoại và mọi khóa ngoại đều hợp lệ', async () => {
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

test('các bảng của module đã bỏ không còn tồn tại', async () => {
  const [rows] = await pool.query(
    `SELECT table_name FROM information_schema.tables
     WHERE table_schema = ? AND table_name IN (?)`,
    [dbName, REMOVED_TABLES],
  );
  assert.deepEqual(rows.map((r) => r.table_name), []);
});

test('các cột thuộc module đã bỏ không còn tồn tại', async () => {
  const [rows] = await pool.query(
    `SELECT table_name, column_name FROM information_schema.columns
     WHERE table_schema = ? AND column_name IN (?)`,
    [dbName, REMOVED_COLUMNS],
  );
  assert.deepEqual(rows, []);
});

test('các tham chiếu treo đã được nối khóa ngoại', async () => {
  const [rows] = await pool.query(
    `SELECT table_name, column_name, referenced_table_name
     FROM information_schema.key_column_usage
     WHERE table_schema = ? AND referenced_table_name IS NOT NULL
       AND ((table_name = 'employee' AND column_name = 'user')
         OR (table_name = 'self_order_table' AND column_name = 'table')
         OR (table_name = 'inventory_item' AND column_name = 'uom'))`,
    [dbName],
  );
  assert.equal(rows.length, 3);
});

test('các bảng lõi của quản lý nhà hàng vẫn còn', async () => {
  const [rows] = await pool.query(
    `SELECT table_name FROM information_schema.tables
     WHERE table_schema = ? AND table_name IN (?)`,
    [dbName, CORE_TABLES],
  );
  assert.equal(rows.length, CORE_TABLES.length);
});
