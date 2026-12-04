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
  const statements = splitStatements(sql);
  const queryIds = [...sql.matchAll(/^-- Q(\d+):/gm)].map((match) => Number(match[1]));
  if (queryIds.length !== statements.length) {
    throw new Error(`Query headings (${queryIds.length}) do not match SQL statements (${statements.length})`);
  }
  queries = new Array(statements.length);
  queryIds.forEach((id, index) => {
    queries[id - 1] = statements[index];
  });
});

after(async () => {
  if (pool) await pool.end();
  await dropDatabase('seed_queries');
});

test('toàn bộ 36 bảng đều có dữ liệu mẫu hợp lệ', async () => {
  const [tables] = await pool.query(
    `SELECT table_name AS table_name FROM information_schema.tables
     WHERE table_schema = ? AND table_type = 'BASE TABLE'
     ORDER BY table_name`,
    [dbName],
  );
  assert.equal(tables.length, 36);

  for (const row of tables) {
    const tableName = row.table_name ?? row.TABLE_NAME;
    const [[{ total }]] = await pool.query(`SELECT COUNT(*) AS total FROM \`${tableName}\``);
    assert.ok(total > 0, `Bảng ${tableName} chưa có dữ liệu mẫu`);
  }
});

test('file 004_queries.sql có đủ 49 truy vấn và đều chạy không lỗi', async () => {
  assert.equal(queries.length, 49);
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
  assert.equal(adminRow.danh_sach_quyen, null);
  assert.equal(adminRow.trang_thai_truy_cap, 'HOP_LE');
  assert.ok(!q1.some((r) => r.vai_tro === 'Khách hàng'));

  const [q2] = await pool.query(queries[1]);
  assert.equal(q2.length, 6);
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
  assert.equal(Number(pho.gia_von_dinh_luong), 48040);
  assert.equal(Number(pho.loi_nhuan_theo_dinh_luong), 26960);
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
  const beefRecipe = q8.find((r) => r.ma_nl === 'NL-01');
  assert.equal(Number(beefRecipe.he_so_quy_doi), 1);
  assert.equal(Number(beefRecipe.chi_phi_uoc_tinh), 43200);
});

test('Q9–Q15: hóa đơn, bếp KDS, truy vết tác nhân, hủy/hoàn, doanh thu & top món', async () => {
  const [q9] = await pool.query(queries[8]);
  assert.equal(q9.length, 7);
  const byOrder = Object.fromEntries(q9.map((r) => [r.order_number, r]));

  assert.equal(Number(byOrder['ORD-20261203-01'].tien_mon), 220000);
  assert.equal(Number(byOrder['ORD-20261203-01'].tien_topping), 43000);
  assert.equal(Number(byOrder['ORD-20261203-01'].tong_thanh_toan), 273000);
  assert.equal(Number(byOrder['ORD-20261203-01'].da_thanh_toan), 273000);
  assert.equal(Number(byOrder['ORD-20261203-01'].con_phai_thu), 0);
  assert.equal(Number(byOrder['ORD-20261203-02'].da_thanh_toan), 10000);
  assert.equal(Number(byOrder['ORD-20261203-02'].dang_cho_thu), 50000);
  assert.equal(Number(byOrder['ORD-20261203-02'].con_phai_thu), 150000);
  assert.equal(Number(byOrder['ORD-20261203-04'].da_hoan_tien), 55000);
  assert.equal(Number(byOrder['ORD-20261203-04'].doanh_thu_rong), 35000);
  assert.equal(Number(byOrder['ORD-20261203-04'].con_phai_thu), 0);
  assert.equal(Number(byOrder['ORD-20261203-05'].tong_thanh_toan), 75000);
  assert.equal(Number(byOrder['ORD-20261203-06'].con_phai_thu), 70000);
  assert.equal(Number(byOrder['ORD-20261203-07'].tong_thanh_toan), 0);
  assert.equal(Number(byOrder['ORD-20261203-07'].con_phai_thu), 0);

  // Procedure đã giảm order_item.quantity; truy vấn hóa đơn không trừ lặp lại nhật ký order_void.
  try {
    await pool.query("UPDATE `order_item` SET quantity = 1 WHERE id = 'oi-01'");
    await pool.query("UPDATE `order_void` SET order_item = 'oi-01', quantity = 1 WHERE id = 'void-01'");
    const [q9v] = await pool.query(queries[8]);
    const ord1v = q9v.find((r) => r.order_number === 'ORD-20261203-01');
    assert.equal(Number(ord1v.tien_mon), 145000); // 75.000 phở còn lại + 70.000 trà đào

    await pool.query("UPDATE `order_item` SET quantity = 1 WHERE id = 'oi-04'");
    await pool.query(
      "INSERT INTO `order_void` (id, `order`, order_item, quantity, reason, voided_by, approved_by, created_at) VALUES ('void-q22-test', 'ord-02', 'oi-04', 1, 'Kiểm thử hủy một phần', 'u-waiter1', 'u-mgr', '2026-12-03 11:25:00')",
    );
    const [q22v] = await pool.query(queries[21]);
    const ord2v = q22v.find((r) => r.ma_don === 'ORD-20261203-02');
    assert.equal(Number(ord2v.tong_phai_thu), 95000); // 65.000 bún chả còn lại + 30.000 cà phê

    await pool.query("UPDATE `order_void` SET order_item = NULL, quantity = 2 WHERE id = 'void-01'");
    const [q9f] = await pool.query(queries[8]);
    assert.equal(Number(q9f.find((r) => r.order_number === 'ORD-20261203-01').tien_mon), 0);
    assert.equal(Number(q9f.find((r) => r.order_number === 'ORD-20261203-01').tien_topping), 0);
  } finally {
    await pool.query("DELETE FROM `order_void` WHERE id = 'void-q22-test'");
    await pool.query("UPDATE `order_item` SET quantity = 2 WHERE id IN ('oi-01', 'oi-04')");
    await pool.query("UPDATE `order_void` SET order_item = 'oi-03', quantity = 1 WHERE id = 'void-01'");
  }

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

  const ord2Pay = q11.find((r) => r.ma_don === 'ORD-20261203-02');
  assert.equal(Number(ord2Pay.tong_da_thu_don), 10000);
  assert.equal(ord2Pay.thu_ngan_nhan_tien, 'Trần Thu Hà');

  const [q12] = await pool.query(queries[11]);
  assert.equal(q12.length, 2);
  assert.equal(q12[0].nguoi_huy, 'Lê Hoàng Nam');
  assert.equal(q12[0].quan_ly_duyet_huy, 'Nguyễn Minh Quân');

  const [q13] = await pool.query(queries[12]);
  assert.equal(q13.length, 1);
  assert.equal(Number(q13[0].so_tien_hoan), 55000);
  assert.equal(q13[0].quan_ly_duyet_hoan, 'Nguyễn Minh Quân');

  const [q14] = await pool.query(queries[13]);
  const byPay = Object.fromEntries(q14.map((r) => [r.hinh_thuc_thanh_toan, r]));
  assert.equal(byPay['Tiền mặt'], undefined);
  assert.equal(Number(byPay['Chuyển khoản QR'].tong_tien_thu), 478000);
  assert.equal(Number(byPay['Chuyển khoản QR'].tong_tien_hoan), 55000);
  assert.equal(Number(byPay['Chuyển khoản QR'].doanh_thu_rong), 423000);
  assert.equal(Number(byPay['Thẻ ATM / Visa'].tong_tien_thu), 90000);

  const [q15] = await pool.query(queries[14]);
  assert.equal(q15[0].ten_mon, 'Trà đào cam sả');
  assert.equal(Number(q15[0].tong_so_luong), 5);
});

test('Q16–Q19: tồn kho cảnh báo, nhập kho, xuất kho bếp và đối soát kết ca', async () => {
  const [q16] = await pool.query(queries[15]);
  assert.equal(q16.length, 6);
  const lowAlerts = q16.filter((r) => r.trang_thai_ton === 'CAN_NHAP').map((r) => r.ma_nl).sort();
  assert.deepEqual(lowAlerts, ['NL-03', 'NL-05']);
  for (const row of q16) {
    assert.equal(Number(row.ton_dau_ky), 0);
    assert.equal(Number(row.chenh_lech_kiem_ke), 0);
    assert.equal(row.trang_thai_doi_soat, 'KHOP');
  }

  // Tồn đầu kỳ phải tham gia công thức đối soát
  try {
    await pool.query("UPDATE `inventory_item` SET opening_stock = 2 WHERE id = 'ing-beef'");
    const [q16b] = await pool.query(queries[15]);
    const beef = q16b.find((r) => r.ma_nl === 'NL-01');
    assert.equal(Number(beef.ton_dau_ky), 2);
    assert.equal(Number(beef.ton_theo_chung_tu), 20.5);
    assert.equal(Number(beef.chenh_lech_kiem_ke), -2);
    assert.equal(beef.trang_thai_doi_soat, 'LECH_TON');
  } finally {
    await pool.query("UPDATE `inventory_item` SET opening_stock = 0 WHERE id = 'ing-beef'");
  }

  const [q17] = await pool.query(queries[16]);
  assert.equal(q17.length, 2);
  const totalImport = q17.reduce((sum, r) => sum + Number(r.tong_gia_tri_nhap), 0);
  assert.equal(totalImport, 8110000);
  const beveragePurchases = q17.find((r) => r.nha_cung_cap === 'Công ty Nguyên liệu Pha chế Á Châu');
  assert.equal(Number(beveragePurchases.so_phieu_nhap), 1);
  assert.equal(Number(beveragePurchases.so_phieu_nhap_cho_duyet), 1);

  const [q18] = await pool.query(queries[17]);
  assert.equal(q18.length, 5);

  const [q19] = await pool.query(queries[18]);
  assert.equal(q19.length, 1);
  assert.equal(q19[0].trang_thai_ket_ca, 'closed');
  assert.equal(q19[0].nguoi_mo_ca, 'Trần Thu Hà');
  assert.equal(q19[0].nguoi_ket_ca, 'Trần Thu Hà');
  assert.equal(q19[0].nguoi_duyet_ca, 'Nguyễn Minh Quân');
  assert.equal(q19[0].ghi_chu, 'Kết ca sáng 03/12/2026');

  const [q20] = await pool.query(queries[19]);
  assert.equal(q20.length, 5);
  const byEmp = Object.fromEntries(q20.map((r) => [r.ma_nv, r]));
  assert.equal(Number(byEmp['NV002'].luong_gio), 40000);
  assert.equal(Number(byEmp['NV002'].tong_luong), 324667);

  assert.equal(Number(byEmp['NV003'].luong_gio), 30000);
  assert.equal(Number(byEmp['NV003'].tong_luong), 235000);

  assert.equal(Number(byEmp['NV004'].tong_phut_lam), 0);
  assert.equal(Number(byEmp['NV004'].tong_luong), 0);
  assert.equal(Number(byEmp['NV005'].tong_phut_lam), 480);
  assert.equal(Number(byEmp['NV005'].tong_luong), 364000);
  assert.equal(q20[0].ky_luong, '2026-12');
  assert.equal(String(q20[0].ky_tu_ngay).slice(0, 10), '2026-12-01');
  assert.equal(String(q20[0].ky_den_ngay).slice(0, 10), '2026-12-31');

  // Kỳ lương phải lọc đúng tháng: ca tháng 11 không được cộng, ca tháng 12 thì có
  try {
    await pool.query(
      "INSERT INTO `time_entry` (id, `user`, scheduled_shift, clock_in, clock_out, status, approved_by) VALUES ('te-nov', 'u-cashier', NULL, '2026-11-05 07:00:00', '2026-11-05 15:00:00', 'approved', 'u-mgr')",
    );
    let [q20p] = await pool.query(queries[19]);
    assert.equal(Number(q20p.find((r) => r.ma_nv === 'NV002').tong_luong), 324667);

    await pool.query("DELETE FROM `time_entry` WHERE id = 'te-nov'");
    await pool.query(
      "INSERT INTO `time_entry` (id, `user`, scheduled_shift, clock_in, clock_out, status, approved_by) VALUES ('te-dec', 'u-cashier', NULL, '2026-12-10 07:00:00', '2026-12-10 08:00:00', 'approved', 'u-mgr')",
    );
    [q20p] = await pool.query(queries[19]);
    assert.equal(Number(q20p.find((r) => r.ma_nv === 'NV002').tong_luong), 364667);
  } finally {
    await pool.query("DELETE FROM `time_entry` WHERE id IN ('te-nov', 'te-dec')");
  }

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
  assert.equal(q21.length, 3);
  const dineIn = q21.find((r) => r.loai_don === 'Tại bàn');
  assert.equal(Number(dineIn.so_don_hop_le), 2);
  assert.equal(Number(dineIn.tong_da_thu), 363000);
  assert.equal(Number(dineIn.doanh_thu_rong), 308000);
  assert.equal(Number(dineIn.gia_tri_tb_don), 154000);
  assert.ok(q21.every((r) => r.so_don_hop_le > 0));

  const [q23] = await pool.query(queries[22]);
  assert.equal(q23.length, 6);

  const [q22] = await pool.query(queries[21]);
  assert.equal(q22.length, 2);
  assert.ok(q22.every((r) => r.trang_thai_don === 'open'));
  assert.deepEqual(q22.map((r) => r.ma_don).sort(), ['ORD-20261203-02', 'ORD-20261203-06']);

  const [q24] = await pool.query(queries[23]);
  assert.equal(q24.length, 7);
  const noRecipe = q24.filter((r) => r.trang_thai_dinh_luong === 'CHUA_CO_CONG_THUC').map((r) => r.ma_mon).sort();
  assert.deepEqual(noRecipe, ['M01', 'M07']);
  const pho24 = q24.find((r) => r.ma_mon === 'M02');
  assert.equal(Number(pho24.gia_von_dinh_luong), 48040);
  assert.equal(Number(pho24.gia_von_ap_dung), 48040);
  assert.equal(pho24.kiem_tra_gia, 'CO_LAI');

  const [q25] = await pool.query(queries[24]);
  assert.ok(q25.some((r) => r.ma_giao_dich === 'pay-05' && r.ky_ket_ca === null));
  assert.ok(q25.some((r) => r.ma_giao_dich === 'pay-06' && r.trang_thai === 'pending'));

  const [q26] = await pool.query(queries[25]);
  const perf = Object.fromEntries(q26.map((r) => [r.ma_nv, r]));
  assert.equal(Number(perf.NV002.tong_tien_thu_ngan_nhan), 568000);
  assert.equal(Number(perf.NV003.so_don_tao), 3);
  assert.equal(Number(perf.NV003.so_mon_phuc_vu), 4);
  assert.equal(Number(perf.NV003.so_lan_lap_huy), 1);
  assert.equal(Number(perf.NV004.so_mon_che_bien), 5);

  // Đơn bị hủy không được tính vào hiệu suất
  try {
    await pool.query("UPDATE `order` SET status = 'voided' WHERE id = 'ord-01'");
    const [q26v] = await pool.query(queries[25]);
    assert.equal(Number(q26v.find((r) => r.ma_nv === 'NV003').so_don_tao), 2);
  } finally {
    await pool.query("UPDATE `order` SET status = 'completed' WHERE id = 'ord-01'");
  }

  const [q27] = await pool.query(queries[26]);
  assert.equal(q27.length, 3);
  const loss = Object.fromEntries(q27.map((r) => [r.nhom_that_thoat, Number(r.tong_gia_tri)]));
  assert.equal(loss['Huy mon / Huy don'], 35000);
  assert.equal(loss['Hoan tien khach hang'], 55000);
  assert.equal(loss['Xuat huy nguyen lieu kho (waste)'], 152000);

  // Hủy toàn đơn phải có giá trị, không được ghi 0
  try {
    await pool.query(
      "INSERT INTO `order_void` (id, `order`, order_item, quantity, reason, voided_by, approved_by, created_at) VALUES ('void-x', 'ord-02', NULL, 2, 'Hủy toàn bộ đơn', 'u-waiter1', 'u-mgr', '2026-12-03 16:00:00')",
    );
    const [q27v] = await pool.query(queries[26]);
    const voidLoss = q27v.find((r) => r.nhom_that_thoat === 'Huy mon / Huy don');
    assert.equal(Number(voidLoss.so_phieu), 3);
    assert.equal(Number(voidLoss.tong_gia_tri), 195000); // 35.000 hủy món + 160.000 hủy cả đơn
  } finally {
    await pool.query("DELETE FROM `order_void` WHERE id = 'void-x'");
  }

  const [q28] = await pool.query(queries[27]);
  assert.equal(q28.length, 2);
  for (const row of q28) {
    assert.equal(row.trang_thai, 'HOP_LE', `Bất thường tại ${row.hang_muc_kiem_tra}`);
  }

  // Q29–Q39: ma trận role, hồ sơ theo role và phủ field
  const [q29] = await pool.query(queries[28]);
  assert.equal(q29.length, 5);
  const roleMgr = q29.find((r) => r.vai_tro === 'Quản lý');
  assert.equal(Number(roleMgr.so_quyen), 18);
  assert.ok(q29.every((r) => Number(r.so_tai_khoan) > 0));
  assert.equal(Number(q29.find((r) => r.vai_tro === 'Pha chế').so_tai_khoan), 1);
  assert.equal(q29[0].vai_tro, 'Quản lý');

  const [q30] = await pool.query(queries[29]);
  assert.equal(q30.length, 6);
  assert.ok(q30.every((r) => Number(r.mat_khau_sha256) === 1));
  assert.equal(q30.find((r) => r.ma_nv === 'NV002').gioi_tinh, 'female');
  assert.equal(String(q30.find((r) => r.ma_nv === 'NV002').ngay_sinh).slice(0, 10), '1998-09-20');
  assert.ok(q30.every((r) => r.tao_luc && r.cap_nhat_luc));

  const [q31] = await pool.query(queries[30]);
  assert.equal(q31.length, 14);
  assert.deepEqual(
    [...new Set(q31.map((r) => r.loai_ho_so))].sort(),
    ['CHAM_CONG', 'HOAN_TIEN', 'HUY_MON', 'KET_CA', 'NHAP_KHO', 'XUAT_KHO'],
  );

  const [q32] = await pool.query(queries[31]);
  assert.equal(q32.length, 6);
  assert.equal(q32[0].gio_bat_dau, '07:00:00');
  assert.ok(q32.every((r) => r.bat_dau_thuc_te && r.ket_thuc_thuc_te));
  assert.ok(q32.some((r) => r.ghi_chu_cham_cong));

  const [q33] = await pool.query(queries[32]);
  assert.equal(q33.length, 9);
  const ord1Pay = q33.filter((r) => r.ma_don === 'ORD-20261203-01');
  assert.equal(ord1Pay.length, 2);
  assert.equal(ord1Pay[0].thu_ngan, 'Trần Thu Hà');
  assert.equal(Number(ord1Pay[0].cho_phep_phu_thu), 1);
  assert.equal(Number(q33.find((r) => r.ma_don === 'ORD-20261203-04').so_tien_hoan), 55000);

  const [q34] = await pool.query(queries[33]);
  assert.equal(q34.length, 9);
  const ban101 = q34.filter((r) => r.ban === 'Bàn 101');
  assert.equal(ban101.length, 3);
  assert.equal(ban101[0].phuc_vu_phu_trach, 'Lê Hoàng Nam');
  assert.ok(ban101.every((r) => r.ma_don === 'ORD-20261203-01'));

  const [q35] = await pool.query(queries[34]);
  assert.equal(q35.length, 9);
  assert.ok(q35.filter((r) => r.nguyen_lieu).every((r) => Number(r.he_so_quy_doi) === 1));
  assert.ok(q35.some((r) => r.anh_mon && r.anh_mon.startsWith('/images/')));

  const [q36] = await pool.query(queries[35]);
  assert.equal(q36.length, 27);
  assert.ok(q36.every((r) => Number(r.hien_tren_thuc_don) === 1));
  assert.ok(q36.some((r) => r.anh_mon && r.nhom_tuy_chon));

  const [q37] = await pool.query(queries[36]);
  assert.equal(q37.length, 7);
  assert.equal(Number(q37[0].tong_tien_nhap), 6672000);
  assert.ok(q37.some((r) => r.han_su_dung));
  assert.ok(q37.every((r) => r.nha_cung_cap));
  const draftPurchaseLine = q37.find((r) => r.so_hoa_don === 'PN-202612-03');
  assert.equal(draftPurchaseLine.trang_thai_nhap, 'draft');
  assert.equal(Number(draftPurchaseLine.tong_tien_nhap), 130000);

  const [q38] = await pool.query(queries[37]);
  assert.equal(q38.length, 36);
  assert.equal(new Set(q38.map((r) => r.bang)).size, 36);
  assert.ok(q38.every((r) => Number(r.so_dong) > 0 && r.tao_som_nhat));

  const [q39] = await pool.query(queries[38]);
  assert.equal(new Set(q39.map((r) => r.bang)).size, 36);
  assert.ok(q39.length > 300);
  assert.ok(q39.some((r) => r.field === 'password' && r.bang === 'account'));

  // Q40–Q44: giờ cao điểm, hao hụt nguyên liệu, doanh thu kỳ kết ca, SLA bếp & kiểm kê xóa mềm
  const [q40] = await pool.query(queries[39]);
  assert.equal(q40.length, 4);
  assert.equal(Number(q40.find((r) => Number(r.gio) === 8).doanh_thu_rong), 273000);
  assert.equal(Number(q40.find((r) => Number(r.gio) === 12).doanh_thu_rong), 35000);

  const [q41] = await pool.query(queries[40]);
  assert.equal(q41.length, 6);
  assert.equal(Number(q41.find((r) => r.ma_nl === 'NL-01').tieu_hao_ly_thuyet), 0.54);
  assert.equal(Number(q41.find((r) => r.ma_nl === 'NL-01').thuc_xuat_bep), 1.5);

  const [q42] = await pool.query(queries[41]);
  assert.equal(q42.length, 1);
  assert.equal(Number(q42[0].tong_da_thu), 493000);
  assert.equal(Number(q42[0].tong_da_hoan), 55000);
  assert.equal(Number(q42[0].thu_chuyen_khoan), 403000);
  assert.equal(Number(q42[0].thu_khac), 0);
  assert.equal(Number(q42[0].doanh_thu_rong_trong_ky), 438000);

  const [q43] = await pool.query(queries[42]);
  assert.equal(q43.length, 3);
  assert.equal(Number(q43.find((r) => r.tram_bep === 'Bếp nóng').da_phuc_vu), 3);

  const [q44] = await pool.query(queries[43]);
  assert.equal(q44.length, 16);
  assert.ok(q44.every((r) => Number(r.dang_hoat_dong) > 0));

  // Q45–Q49: báo cáo ngày/tháng, bảng lương, roster ca và phiếu thanh toán chi tiết.
  try {
    await pool.query(
      "INSERT INTO `order_payment` (id, `order`, payment_type, amount, status, paid_at) VALUES ('pay-next-month-test', 'ord-01', 'pt-transfer', 20000, 'paid', '2027-01-01 00:05:00')",
    );
    await pool.query(
      "INSERT INTO `order_refund` (id, `order`, order_item, order_payment, payment_type, amount, reason, created_by, approved_by, created_at) VALUES ('ref-next-month-test', 'ord-04', 'oi-07', 'pay-04', 'pt-transfer', 5000, 'Kiểm thử hoàn tháng sau', 'u-cashier', 'u-mgr', '2027-01-15 10:00:00')",
    );

    const [q45] = await pool.query(queries[44]);
    const jan1 = q45.find((r) => String(r.ngay).slice(0, 10) === '2027-01-01');
    const jan15 = q45.find((r) => String(r.ngay).slice(0, 10) === '2027-01-15');
    const dec3 = q45.find((r) => String(r.ngay).slice(0, 10) === '2026-12-03');
    assert.equal(Number(jan1.tong_thuc_thu), 20000);
    assert.equal(Number(jan1.so_don_tao), 0);
    assert.equal(Number(jan15.tong_hoan), 5000);
    assert.equal(Number(dec3.tong_thuc_thu), 568000);
    assert.equal(Number(dec3.tong_hoan), 55000);
    assert.equal(Number(dec3.doanh_thu_rong), 513000);
    assert.equal(Number(dec3.so_don_tao), 7);
    assert.equal(Number(dec3.tong_luot_khach_dat), 14);

    const [q46] = await pool.query(queries[45]);
    const jan = q46.find((r) => r.thang === '2027-01');
    const dec = q46.find((r) => r.thang === '2026-12');
    assert.equal(Number(jan.doanh_thu_rong), 15000);
    assert.equal(Number(jan.so_don_tao), 0);
    assert.equal(Number(dec.doanh_thu_rong), 513000);
    assert.equal(Number(dec.so_don_tao), 7);
    assert.equal(Number(dec.tong_luot_khach_dat), 14);
  } finally {
    await pool.query("DELETE FROM `order_refund` WHERE id = 'ref-next-month-test'");
    await pool.query("DELETE FROM `order_payment` WHERE id = 'pay-next-month-test'");
  }

  const [q47] = await pool.query(queries[46]);
  assert.equal(q47.length, 5);
  const payroll = Object.fromEntries(q47.map((r) => [r.ma_nv, r]));
  assert.equal(payroll.NV002.ky_luong, '2026-12');
  assert.equal(Number(payroll.NV002.so_ca_duyet), 1);
  assert.equal(Number(payroll.NV002.tong_phut_lam), 487);
  assert.equal(Number(payroll.NV002.tong_luong_du_kien), 324667);
  assert.equal(Number(payroll.NV004.so_ca_chua_duyet), 1);
  assert.equal(Number(payroll.NV004.tong_luong_du_kien), 0);
  assert.equal(Number(payroll.NV005.so_ca_duyet), 1);
  assert.equal(Number(payroll.NV005.tong_phut_lam), 480);
  assert.equal(Number(payroll.NV005.tong_luong_du_kien), 364000);

  const [q48] = await pool.query(queries[47]);
  assert.equal(q48.length, 6);
  const cashierShift = q48.find((r) => r.ma_nv === 'NV002');
  assert.equal(cashierShift.ca_lam, 'Ca sáng');
  assert.equal(cashierShift.trang_thai_cham_cong, 'da_cham_ra');
  assert.equal(cashierShift.trang_thai_duyet_cong, 'approved');
  const chefShift = q48.find((r) => r.ma_nv === 'NV004');
  assert.equal(chefShift.trang_thai_cham_cong, 'dang_cham_cong');
  const nightShift = q48.find((r) => r.ma_nv === 'NV005' && r.ca_lam === 'Ca đêm');
  assert.equal(nightShift.trang_thai_duyet_cong, 'approved');
  assert.equal(String(nightShift.gio_ket_thuc).slice(0, 19), '2026-12-05 06:00:00');

  const [q49] = await pool.query(queries[48]);
  const receiptLine = q49.find((r) => r.so_phieu === 'ORD-20261203-01' && r.ten_mon === 'Phở bò đặc biệt');
  assert.equal(receiptLine.khach_hang, 'Nguyễn Văn An');
  assert.equal(Number(receiptLine.so_luong), 2);
  assert.equal(Number(receiptLine.don_gia), 75000);
  assert.equal(Number(receiptLine.thanh_tien_dong), 185000);
  assert.equal(Number(receiptLine.tong_thanh_toan), 273000);
  assert.equal(Number(receiptLine.da_thu), 273000);
  assert.equal(Number(receiptLine.con_phai_thu), 0);
  assert.ok(receiptLine.cac_giao_dich.includes('Chuyển khoản QR'));
  const voidedFullOrderLine = q49.find((r) => r.so_phieu === 'ORD-20261203-07');
  assert.equal(voidedFullOrderLine.ten_mon, 'Cà phê sữa đá');
  assert.equal(Number(voidedFullOrderLine.thanh_tien_dong), 0);
  assert.equal(Number(voidedFullOrderLine.tong_thanh_toan), 0);
  try {
    await pool.query("UPDATE `order` SET status = 'voided' WHERE id = 'ord-02'");
    const [voidedReceipt] = await pool.query(queries[48]);
    const voidedLine = voidedReceipt.find((r) => r.so_phieu === 'ORD-20261203-02' && r.ten_mon === 'Bún chả Hà Nội');
    assert.equal(Number(voidedLine.thanh_tien_dong), 0);
    assert.equal(Number(voidedLine.tong_thanh_toan), 0);
  } finally {
    await pool.query("UPDATE `order` SET status = 'open' WHERE id = 'ord-02'");
  }
});

test('phiếu nhập hợp lệ, tổng thanh toán hóa đơn và cân đối tồn kho nhập - xuất', async () => {
  const [badLines] = await pool.query(
    `SELECT id, quantity, unit_price
     FROM inventory_purchase_item
     WHERE quantity <= 0 OR unit_price < 0`,
  );
  assert.deepEqual(badLines, []);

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
       (COALESCE(ii.opening_stock, 0)
        + COALESCE((SELECT SUM(pi.quantity) FROM inventory_purchase_item pi JOIN inventory_purchase p ON p.id = pi.purchase WHERE pi.item = ii.id AND p.status = 'posted'), 0)
        - COALESCE((SELECT SUM(isi.quantity) FROM inventory_issue_item isi JOIN inventory_issue iss ON iss.id = isi.issue WHERE isi.item = ii.id AND iss.status = 'posted'), 0)) AS expected_stock
     FROM inventory_item ii
     HAVING ABS(ii.stock_quantity - expected_stock) > 0.001`,
  );
  assert.deepEqual(mismatchStock, []);
});

test('Q5/Q8/Q24 quy đổi đơn vị qua inventory_uom.base_factor', async () => {
  try {
    // Định lượng lưu theo đơn vị gốc (kg) còn giá vốn theo đơn vị tồn kho (g).
    await pool.query("UPDATE `inventory_item` SET uom = 'uom-g' WHERE id = 'ing-beef'");

    const [q5] = await pool.query(queries[4]);
    const [q8] = await pool.query(queries[7]);
    const [q24] = await pool.query(queries[23]);

    assert.equal(Number(q5.find((r) => r.ma_mon === 'M02').gia_von_dinh_luong), 43204840);
    assert.equal(Number(q8.find((r) => r.ma_nl === 'NL-01').chi_phi_uoc_tinh), 43200000);
    assert.equal(Number(q24.find((r) => r.ma_mon === 'M02').gia_von_dinh_luong), 43204840);
  } finally {
    await pool.query("UPDATE `inventory_item` SET uom = 'uom-kg' WHERE id = 'ing-beef'");
  }
});
