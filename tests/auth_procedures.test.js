import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { prepareDatabase, dropDatabase, createTestPool } from './helpers.js';

let pool;
let dbName;

before(async () => {
  dbName = await prepareDatabase('auth_sp');
  pool = createTestPool(dbName);

  await pool.query(
    `INSERT INTO user_role (id, name) VALUES ('role-waiter', 'Phục vụ'), ('role-cashier', 'Thu ngân')`,
  );
  await pool.query(
    `INSERT INTO shift (id, name, start_time, end_time) VALUES
     ('shift-morning', 'Ca sáng', '07:00:00', '15:00:00'),
     ('shift-afternoon', 'Ca chiều', '15:00:00', '23:00:00')`,
  );
});

after(async () => {
  if (pool) await pool.end();
  await dropDatabase('auth_sp');
});

test('sp_bootstrap_admin tạo Admin đầu tiên và chặn gọi lần hai', async () => {
  await pool.query("CALL sp_bootstrap_admin('u-admin', 'admin', 'Admin@123', 'Hệ thống', 'Quản trị')");

  const [[rows]] = await pool.query("CALL sp_login('admin', 'Admin@123')");
  assert.equal(rows[0].id, 'u-admin');
  assert.equal(rows[0].role_id, 'role-admin');
  assert.equal(rows[0].role_name, 'Admin');

  await assert.rejects(
    pool.query("CALL sp_bootstrap_admin('u-admin-2', 'admin2', 'Admin@123', 'Fake', 'Admin')"),
    /Đã tồn tại tài khoản Admin/i,
  );
});

test('sp_login từ chối sai mật khẩu', async () => {
  await assert.rejects(
    pool.query("CALL sp_login('admin', 'SaiMatKhau')"),
    /Sai tên đăng nhập, mật khẩu hoặc tài khoản đã bị khóa/i,
  );
});

test('sp_admin_create_employee: Admin tạo nhân viên và nhân viên đăng nhập được ngay', async () => {
  await pool.query(
    `CALL sp_admin_create_employee(
       'u-admin', 'u-waiter2', 'NV006', 'phucvu2', 'Phucvu@123',
       'Linh', 'Đỗ Thùy', '0901000006', 'linh.dt@nhahang.vn',
       'role-waiter', 'shift-morning'
     )`,
  );

  const [[rows]] = await pool.query("CALL sp_login('phucvu2', 'Phucvu@123')");
  assert.equal(rows[0].id, 'u-waiter2');
  assert.equal(rows[0].role_id, 'role-waiter');
  assert.equal(rows[0].user_shift, 'shift-morning');

  // Nhân viên thường không được phép tạo tài khoản mới
  await assert.rejects(
    pool.query(
      `CALL sp_admin_create_employee(
         'u-waiter2', 'u-waiter3', 'NV007', 'phucvu3', 'Phucvu@123',
         'An', 'Trần', NULL, NULL, 'role-waiter', 'shift-morning'
       )`,
    ),
    /Chỉ Admin/i,
  );
});

test('sp_admin_set_employee_role: Admin đổi vai trò & ca làm cho nhân viên', async () => {
  await assert.rejects(
    pool.query("CALL sp_admin_set_employee_role('u-waiter2', 'u-waiter2', 'role-cashier', NULL)"),
    /Chỉ Admin/i,
  );

  await pool.query(
    "CALL sp_admin_set_employee_role('u-admin', 'u-waiter2', 'role-cashier', 'shift-afternoon')",
  );

  const [[rows]] = await pool.query("CALL sp_login('phucvu2', 'Phucvu@123')");
  assert.equal(rows[0].role_id, 'role-cashier');
  assert.equal(rows[0].role_name, 'Thu ngân');
  assert.equal(rows[0].user_shift, 'shift-afternoon');
});

test('sp_admin_set_employee_status: khóa và mở khóa tài khoản nhân viên, chặn tự khóa Admin', async () => {
  await assert.rejects(
    pool.query("CALL sp_admin_set_employee_status('u-admin', 'u-admin', 'inactive')"),
    /không thể tự khóa/i,
  );

  await pool.query("CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'inactive')");
  await assert.rejects(
    pool.query("CALL sp_login('phucvu2', 'Phucvu@123')"),
    /tài khoản đã bị khóa/i,
  );

  await pool.query("CALL sp_admin_set_employee_status('u-admin', 'u-waiter2', 'active')");
  const [[rows]] = await pool.query("CALL sp_login('phucvu2', 'Phucvu@123')");
  assert.equal(rows[0].id, 'u-waiter2');
});

test('sp_change_password: đổi mật khẩu trực tiếp trên DB', async () => {
  await assert.rejects(
    pool.query("CALL sp_change_password('u-waiter2', 'SaiMatKhauCu', 'MatKhauMoi@456')"),
    /Mật khẩu cũ không đúng/i,
  );

  await pool.query("CALL sp_change_password('u-waiter2', 'Phucvu@123', 'MatKhauMoi@456')");

  await assert.rejects(
    pool.query("CALL sp_login('phucvu2', 'Phucvu@123')"),
    /Sai tên đăng nhập/i,
  );

  const [[rows]] = await pool.query("CALL sp_login('phucvu2', 'MatKhauMoi@456')");
  assert.equal(rows[0].id, 'u-waiter2');
});
