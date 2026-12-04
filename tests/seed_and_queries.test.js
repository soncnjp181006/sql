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

test('toàn bộ 34 bảng đều có dữ liệu mẫu hợp lệ', async () => {
  const [tables] = await pool.query(
    `SELECT table_name AS table_name FROM information_schema.tables
     WHERE table_schema = ? AND table_type = 'BASE TABLE'
     ORDER BY table_name`,
    [dbName],
  );
  assert.equal(tables.length, 34);

  for (const row of tables) {
    const tableName = row.table_name ?? row.TABLE_NAME;
    const [[{ total }]] = await pool.query(`SELECT COUNT(*) AS total FROM \`${tableName}\``);
    assert.ok(total > 0, `Bảng ${tableName} chưa có dữ liệu mẫu`);
  }
});

test('file 004_queries.sql có đủ 28 truy vấn và đều chạy không lỗi', async () => {
  assert.equal(queries.length, 28);
  for (let i = 0; i < queries.length; i += 1) {
    const [rows] = await pool.query(queries[i]);
    assert.ok(Array.isArray(rows) && rows.length > 0, `Query Q${i + 1} không trả về dòng nào`);
  }
});

test('Q1–Q4: nhân sự login, phân ca chấm công, sơ đồ bàn và khách hàng không login', async () => {
  const [q1] = await pool.query(queries[0]);
  assert.equal(q1.length, 6);
  const adminRow = q1.find((r) => r.ten_dang_nhap === 'admin');
  assert.equal(adminRow.vai_tro, 'Admin');
  assert.ok(!q1.some((r) => r.vai_tro === 'Khách hàng'));

  const [q2] = await pool.query(queries[1]);
  assert.equal(q2.length, 5);
  const late = q2.find((r) => r.ma_nv === 'NV003');
  assert.equal(Number(late.phut_di_muon), 10);
  assert.equal(late.nguoi_duyet_cong, 'Nguyễn Minh Quân');

  const [q3] = await pool.query(queries[2]);
  assert.equal(q3.length, 5);
  const tbl202 = q3.find((r) => r.so_ban === '202');
  assert.equal(tbl202.don_dang_mo, 'ORD-20261203-06');
  assert.equal(tbl202.nguon_don_dang_mo, 'qr');

  const [q4] = await pool.query(queries[3]);
  assert.equal(q4.length, 5);
  const custAn = q4.find((r) => r.ma_khach === 'cust-01');
  assert.equal(custAn.so_dien_thoai, '0912345001');
  assert.equal(Number(custAn.tong_so_don), 1);
  assert.equal(Number(custAn.tong_tien_da_thanh_toan), 273000);
});

test('Q5–Q8: thực đơn, món ăn, người tạo món, tùy chọn và định lượng nguyên liệu', async () => {
  const [q5] = await pool.query(queries[4]);
  assert.equal(q5.length, 7);
  const pho = q5.find((r) => r.ma_mon === 'M02');
  assert.equal(Number(pho.loi_nhuan_du_kien), 43000);
  assert.equal(pho.nguoi_tao_mon, 'Quản trị Hệ thống');
  assert.equal(pho.nguoi_cap_nhat_mon, 'Nguyễn Minh Quân');

  const [q6] = await pool.query(queries[5]);
  assert.equal(q6.length, 11);
  const phoLunch = q6.find((r) => r.thuc_don === 'Thực đơn Trưa ưu đãi' && r.ten_mon === 'Phở bò đặc biệt');
  assert.equal(Number(phoLunch.gia_goc), 75000);
  assert.equal(Number(phoLunch.gia_thuc_don), 70000);

  const [q7] = await pool.query(queries[6]);
  assert.ok(q7.length >= 10);

  const [q8] = await pool.query(queries[7]);
  assert.equal(q8.length, 7);
});

test('Q9–Q15: hóa đơn, bếp KDS, truy vết tác nhân, hủy/hoàn, doanh thu & top món', async () => {
  const [q9] = await pool.query(queries[8]);
  assert.equal(q9.length, 6);
  const byOrder = Object.fromEntries(q9.map((r) => [r.order_number, r]));

  assert.equal(Number(byOrder['ORD-20261203-01'].tien_mon), 220000);
  assert.equal(Number(byOrder['ORD-20261203-01'].tien_topping), 43000);
  assert.equal(Number(byOrder['ORD-20261203-01'].tong_thanh_toan), 273000);
  assert.equal(Number(byOrder['ORD-20261203-01'].da_thanh_toan), 273000);
  assert.equal(Number(byOrder['ORD-20261203-01'].con_phai_thu), 0);
  assert.equal(Number(byOrder['ORD-20261203-02'].con_phai_thu), 160000);
  assert.equal(Number(byOrder['ORD-20261203-04'].da_hoan_tien), 55000);
  assert.equal(Number(byOrder['ORD-20261203-05'].tong_thanh_toan), 75000);
  assert.equal(Number(byOrder['ORD-20261203-06'].con_phai_thu), 70000);

  const [q10] = await pool.query(queries[9]);
  assert.equal(q10.length, 3);
  const kdsCoffee = q10.find((r) => r.ten_mon === 'Cà phê sữa đá');
  assert.ok(kdsCoffee.tuy_chon_kem.includes('50% đường'));

  const [q11] = await pool.query(queries[10]);
  const ord1 = q11.find((r) => r.ma_don === 'ORD-20261203-01' && r.mon_goi === 'Phở bò đặc biệt');
  assert.equal(ord1.khach_hang, 'Nguyễn Văn An');
  assert.equal(ord1.sdt_khach, '0912345001');
  assert.equal(ord1.nguoi_tao_don, 'Lê Hoàng Nam');
  assert.equal(ord1.dau_bep_che_bien, 'Phạm Quốc Bảo');
  assert.equal(ord1.nguoi_phuc_vu_mon, 'Lê Hoàng Nam');
  assert.equal(ord1.nguoi_thanh_toan, 'Nguyễn Văn An');
  assert.equal(ord1.nguoi_tao_thanh_toan, 'Lê Hoàng Nam');
  assert.equal(ord1.thu_ngan_nhan_tien, 'Trần Thu Hà');

  const ord6Qr = q11.find((r) => r.ma_don === 'ORD-20261203-06');
  assert.equal(ord6Qr.nguon_don, 'qr');
  assert.equal(ord6Qr.nguoi_tao_don, null);

  const [q12] = await pool.query(queries[11]);
  assert.equal(q12.length, 1);
  assert.equal(q12[0].nguoi_huy, 'Lê Hoàng Nam');
  assert.equal(q12[0].quan_ly_duyet_huy, 'Nguyễn Minh Quân');

  const [q13] = await pool.query(queries[12]);
  assert.equal(q13.length, 1);
  assert.equal(Number(q13[0].so_tien_hoan), 55000);
  assert.equal(q13[0].quan_ly_duyet_hoan, 'Nguyễn Minh Quân');

  const [q14] = await pool.query(queries[13]);
  const byPay = Object.fromEntries(q14.map((r) => [r.hinh_thuc_thanh_toan, r]));
  assert.equal(Number(byPay['Tiền mặt'].tong_tien_thu), 270000);
  assert.equal(Number(byPay['Tiền mặt'].tong_tien_hoan), 55000);
  assert.equal(Number(byPay['Tiền mặt'].doanh_thu_rong), 215000);
  assert.equal(Number(byPay['Chuyển khoản QR'].tong_tien_thu), 198000);

  const [q15] = await pool.query(queries[14]);
  assert.equal(q15[0].ten_mon, 'Trà đào cam sả');
  assert.equal(Number(q15[0].tong_so_luong), 5);
});

test('Q16–Q19: tồn kho cảnh báo, nhập kho, xuất kho bếp và đối soát kết ca', async () => {
  const [q16] = await pool.query(queries[15]);
  assert.equal(q16.length, 6);
  const lowAlerts = q16.filter((r) => r.trang_thai_ton === 'CAN_NHAP').map((r) => r.ma_nl).sort();
  assert.deepEqual(lowAlerts, ['NL-03', 'NL-05']);

  const [q17] = await pool.query(queries[16]);
  assert.equal(q17.length, 2);
  const totalImport = q17.reduce((sum, r) => sum + Number(r.tong_gia_tri_nhap), 0);
  assert.equal(totalImport, 8110000);

  const [q18] = await pool.query(queries[17]);
  assert.equal(q18.length, 5);

  const [q19] = await pool.query(queries[18]);
  assert.equal(q19.length, 1);
  assert.equal(Number(q19[0].quy_tinh_toan), Number(q19[0].quy_chot_ca));
  assert.equal(Number(q19[0].quy_chot_ca), 1428000);
  assert.equal(Number(q19[0].so_giao_dich_da_chot), 4);
  assert.equal(Number(q19[0].so_phieu_hoan_da_chot), 1);
  assert.equal(Number(q19[0].tien_nop_quy), 215000);
  assert.equal(Number(q19[0].tien_ban_giao_ca), 1000000);
  assert.equal(q19[0].nguoi_nhan_ban_giao, 'Trần Thu Hà');

  const [q20] = await pool.query(queries[19]);
  assert.equal(q20.length, 6);
  const byEmp = Object.fromEntries(q20.map((r) => [r.ma_nv, r]));
  assert.equal(Number(byEmp['NV002'].luong_gio), 40000);
  assert.equal(Number(byEmp['NV002'].tong_luong), 324667);

  assert.equal(Number(byEmp['NV003'].luong_gio), 30000);
  assert.equal(Number(byEmp['NV003'].tong_luong), 235000);

  assert.equal(Number(byEmp['NV004'].tong_phut_lam), 0);
  assert.equal(Number(byEmp['NV004'].tong_luong), 0);

  // Q4 kiểm tra chi tiêu ròng khách hàng (cust-04 trả 90k, hoàn 55k -> ròng 35k)
  const [q4] = await pool.query(queries[3]);
  const custLan = q4.find((r) => r.ma_khach === 'cust-04');
  assert.equal(Number(custLan.tong_da_hoan), 55000);
  assert.equal(Number(custLan.chi_tieu_rong), 35000);

  // Q11 kiểm tra không bị nhân dòng khi đơn có nhiều thanh toán (ord-01 có đúng 3 dòng món)
  const [q11] = await pool.query(queries[10]);
  const ord1Rows = q11.filter((r) => r.ma_don === 'ORD-20261203-01');
  assert.equal(ord1Rows.length, 3);

  // Q21–Q28: báo cáo mở rộng & kiểm soát vận hành
  const [q21] = await pool.query(queries[20]);
  assert.ok(q21.length >= 4);

  const [q23] = await pool.query(queries[22]);
  assert.equal(q23.length, 6);

  const [q24] = await pool.query(queries[23]);
  assert.equal(q24.length, 7);
  const noRecipe = q24.filter((r) => r.trang_thai_dinh_luong === 'CHUA_CO_CONG_THUC').map((r) => r.ma_mon).sort();
  assert.deepEqual(noRecipe, ['M01', 'M07']);

  const [q25] = await pool.query(queries[24]);
  assert.ok(q25.some((r) => r.ma_giao_dich === 'pay-05' && r.ky_ket_ca === null));

  const [q27] = await pool.query(queries[26]);
  assert.equal(q27.length, 3);

  const [q28] = await pool.query(queries[27]);
  assert.equal(q28.length, 4);
  for (const row of q28) {
    assert.equal(row.trang_thai, 'HOP_LE', `Bất thường tại ${row.hang_muc_kiem_tra}`);
  }
});

test('khớp tổng tiền phiếu nhập, tổng thanh toán hóa đơn và cân đối tồn kho nhập - xuất', async () => {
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

  const [mismatchStock] = await pool.query(
    `SELECT ii.id, ii.stock_quantity,
       (COALESCE((SELECT SUM(pi.quantity) FROM inventory_purchase_item pi JOIN inventory_purchase p ON p.id = pi.purchase WHERE pi.item = ii.id AND p.status = 'posted'), 0)
        - COALESCE((SELECT SUM(isi.quantity) FROM inventory_issue_item isi JOIN inventory_issue iss ON iss.id = isi.issue WHERE isi.item = ii.id AND iss.status = 'posted'), 0)) AS expected_stock
     FROM inventory_item ii
     HAVING ABS(ii.stock_quantity - expected_stock) > 0.001`,
  );
  assert.deepEqual(mismatchStock, []);
});
