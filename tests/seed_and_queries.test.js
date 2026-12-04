import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { prepareDatabase, dropDatabase, createTestPool } from './helpers.js';
import { applySqlFile, splitStatements } from '../src/schema.js';
import { projectRoot } from '../src/env.js';

let pool;
let dbName;
let queries;

before(async () => {
  dbName = await prepareDatabase('seed_queries');
  pool = createTestPool(dbName);
  const conn = await pool.getConnection();
  try {
    await applySqlFile(conn, '003_seed_data.sql');
  } finally {
    conn.release();
  }
  const sql = readFileSync(join(projectRoot, '004_queries.sql'), 'utf8');
  queries = splitStatements(sql);
});

after(async () => {
  if (pool) await pool.end();
  await dropDatabase('seed_queries');
});

test('toàn bộ 33 bảng đều có dữ liệu mẫu hợp lệ', async () => {
  const [tables] = await pool.query(
    `SELECT table_name AS table_name FROM information_schema.tables
     WHERE table_schema = ? AND table_type = 'BASE TABLE'
     ORDER BY table_name`,
    [dbName],
  );
  assert.equal(tables.length, 33);

  for (const row of tables) {
    const tableName = row.table_name ?? row.TABLE_NAME;
    const [[{ total }]] = await pool.query(`SELECT COUNT(*) AS total FROM \`${tableName}\``);
    assert.ok(total > 0, `Bảng ${tableName} chưa có dữ liệu mẫu`);
  }
});

test('file 004_queries.sql có đủ 14 truy vấn và đều chạy không lỗi', async () => {
  assert.equal(queries.length, 14);
  for (let i = 0; i < queries.length; i += 1) {
    const [rows] = await pool.query(queries[i]);
    assert.ok(Array.isArray(rows) && rows.length > 0, `Query Q${i + 1} không trả về dòng nào`);
  }
});

test('Q1 & Q2: danh sách món ăn, người tạo món, lợi nhuận gộp và giá theo thực đơn', async () => {
  const [q1] = await pool.query(queries[0]);
  assert.equal(q1.length, 7);
  const pho = q1.find((r) => r.ma_mon === 'M02');
  assert.equal(Number(pho.loi_nhuan_du_kien), 43000);
  assert.equal(pho.nguoi_tao_mon, 'Quản trị Hệ thống');
  assert.equal(pho.nguoi_cap_nhat_mon, 'Nguyễn Minh Quân');

  const [q2] = await pool.query(queries[1]);
  assert.equal(q2.length, 11);
  const phoLunch = q2.find((r) => r.thuc_don === 'Thực đơn Trưa ưu đãi' && r.ten_mon === 'Phở bò đặc biệt');
  assert.equal(Number(phoLunch.gia_goc), 75000);
  assert.equal(Number(phoLunch.gia_thuc_don), 70000);
});

test('Q3 & Q4: sơ đồ bàn và tính đúng tổng tiền hóa đơn + topping + phí phục vụ', async () => {
  const [q3] = await pool.query(queries[2]);
  assert.equal(q3.length, 5);

  const [q4] = await pool.query(queries[3]);
  assert.equal(q4.length, 4);
  const byOrder = Object.fromEntries(q4.map((r) => [r.order_number, r]));

  // ord-01: 2*75000 + 2*35000 = 220000 (không tính chè cancelled), topping 43000, service 10000 => 273000
  assert.equal(Number(byOrder['ORD-20261203-01'].tien_mon), 220000);
  assert.equal(Number(byOrder['ORD-20261203-01'].tien_topping), 43000);
  assert.equal(Number(byOrder['ORD-20261203-01'].tong_thanh_toan), 273000);

  // ord-02: 2*65000 + 1*30000 = 160000
  assert.equal(Number(byOrder['ORD-20261203-02'].tong_thanh_toan), 160000);
  // ord-03: 2*60000 = 120000
  assert.equal(Number(byOrder['ORD-20261203-03'].tong_thanh_toan), 120000);
  // ord-04: 55000 + 35000 = 90000
  assert.equal(Number(byOrder['ORD-20261203-04'].tong_thanh_toan), 90000);
});

test('Q5, Q6, Q7 & Q8: bếp KDS, doanh thu thanh toán, món bán chạy và đối soát kết ca', async () => {
  const [q5] = await pool.query(queries[4]);
  assert.equal(q5.length, 2); // oi-04 preparing, oi-05 ready

  const [q6] = await pool.query(queries[5]);
  const byPay = Object.fromEntries(q6.map((r) => [r.hinh_thuc_thanh_toan, Number(r.tong_tien)]));
  assert.equal(byPay['Tiền mặt'], 270000);
  assert.equal(byPay['Chuyển khoản QR'], 123000);
  assert.equal(byPay['Thẻ ATM / Visa'], 90000);

  const [q7] = await pool.query(queries[6]);
  assert.equal(q7[0].ten_mon, 'Trà đào cam sả');
  assert.equal(Number(q7[0].tong_so_luong), 3);

  const [q8] = await pool.query(queries[7]);
  assert.equal(Number(q8[0].quy_tinh_toan), Number(q8[0].quy_chot_ca));
  assert.equal(Number(q8[0].quy_chot_ca), 1428000);
});

test('Q9, Q10, Q11 & Q12: cảnh báo tồn kho, định lượng món, nhập kho và chấm công', async () => {
  const [q9] = await pool.query(queries[8]);
  assert.deepEqual(q9.map((r) => r.ma_nl), ['NL-03', 'NL-05']);

  const [q10] = await pool.query(queries[9]);
  assert.equal(q10.length, 7);

  const [q11] = await pool.query(queries[10]);
  assert.equal(q11.length, 2);
  const totalImport = q11.reduce((sum, r) => sum + Number(r.tong_gia_tri_nhap), 0);
  assert.equal(totalImport, 8238000);

  const [q12] = await pool.query(queries[11]);
  assert.equal(q12.length, 3);
  const late = q12.find((r) => r.ma_nv === 'NV003');
  assert.equal(Number(late.phut_di_muon), 10);

  const [q13] = await pool.query(queries[12]);
  assert.ok(q13.length >= 4);
  const ord1 = q13.find((r) => r.ma_don === 'ORD-20261203-01' && r.mon_goi === 'Phở bò đặc biệt');
  assert.equal(ord1.khach_hang, 'Nguyễn Văn An');
  assert.equal(ord1.thoi_gian_khach_den, '2026-12-03 08:05:00.000');
  assert.equal(ord1.nguoi_tao_don, 'Lê Hoàng Nam');
  assert.equal(ord1.nguoi_order_mon, 'Lê Hoàng Nam');
  assert.equal(ord1.dau_bep_che_bien, 'Phạm Quốc Bảo');
  assert.equal(ord1.nguoi_phuc_vu_mon, 'Lê Hoàng Nam');
  assert.equal(ord1.nguoi_thanh_toan, 'Nguyễn Văn An');
  assert.equal(ord1.nguoi_tao_thanh_toan, 'Lê Hoàng Nam');
  assert.equal(ord1.thu_ngan_nhan_tien, 'Trần Thu Hà');

  const [q14] = await pool.query(queries[13]);
  assert.equal(q14.length, 4);
  const ss1 = q14.find((r) => r.nhan_vien === 'Trần Thu Hà');
  assert.equal(ss1.nguoi_phan_ca, 'Nguyễn Minh Quân');
  assert.ok(ss1.bat_dau_lam !== null);
});

test('khớp tổng tiền từng phiếu nhập và từng đơn thanh toán với chi tiết', async () => {
  const [mismatchPur] = await pool.query(
    `SELECT ip.id, ip.total_amount, SUM(ipi.total_cost) AS sum_items
     FROM inventory_purchase ip
     JOIN inventory_purchase_item ipi ON ipi.purchase = ip.id
     GROUP BY ip.id, ip.total_amount
     HAVING ABS(ip.total_amount - sum_items) > 0.01`,
  );
  assert.deepEqual(mismatchPur, []);

  const [mismatchOrd] = await pool.query(
    `SELECT o.id,
       COALESCE(SUM(CASE WHEN oi.kitchen_status <> 'cancelled' THEN oi.quantity * oi.price ELSE 0 END), 0)
         + COALESCE((SELECT SUM(oim.price) FROM order_item_modifier oim JOIN order_item oi2 ON oi2.id = oim.order_item WHERE oi2.\`order\` = o.id AND oi2.kitchen_status <> 'cancelled'), 0)
         + o.service_charge AS expected_total,
       COALESCE((SELECT SUM(op.amount) FROM order_payment op WHERE op.\`order\` = o.id), 0) AS paid_total
     FROM \`order\` o
     JOIN order_item oi ON oi.\`order\` = o.id
     WHERE o.status IN ('completed', 'refunded')
     GROUP BY o.id, o.service_charge
     HAVING ABS(expected_total - paid_total) > 0.01`,
  );
  assert.deepEqual(mismatchOrd, []);
});
