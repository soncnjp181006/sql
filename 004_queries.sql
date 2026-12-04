-- Bộ 28 câu truy vấn nghiệp vụ & kiểm soát toàn diện cho toàn bộ 34 bảng Hệ thống quản lý nhà hàng (MySQL 8.0)

-- ============================================================================
-- NHÓM 1: NHÂN SỰ, PHÂN QUYỀN, PHÂN CA, CHẤM CÔNG & TÍNH LƯƠNG
-- ============================================================================

-- Q1: Danh sách tài khoản đăng nhập hệ thống (chỉ Admin & Nhân viên; khách hàng không login), vai trò, lương và trạng thái
SELECT
  u.employee_number AS ma_nv,
  u.login AS ten_dang_nhap,
  CONCAT(u.last_name, ' ', u.first_name) AS ho_ten,
  COALESCE(r.name, 'CHUA_GAN_VAI_TRO') AS vai_tro,
  r.permissions AS danh_sach_quyen,
  s.name AS ca_mac_dinh,
  u.salary AS luong_gio,
  u.employment_status AS trang_thai_lam_viec,
  IF(u.employment_status = 'active' AND r.id IS NOT NULL, 'HOP_LE', 'CAN_KIEM_TRA') AS trang_thai_truy_cap,
  CONCAT(uc.last_name, ' ', uc.first_name) AS admin_tao_tai_khoan,
  u.hire_date AS ngay_vao_lam
FROM `user` u
LEFT JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
LEFT JOIN `shift` s ON s.id = u.user_shift AND s.deleted_at IS NULL
LEFT JOIN `user` uc ON uc.id = u.created_by
WHERE u.deleted_at IS NULL
ORDER BY COALESCE(r.id, 'zzz'), u.employee_number;

-- Q2: Truy vết đầy đủ phân ca & chấm công (gồm cả chấm công theo lịch, vắng/chưa vào ca và chấm công tự do ngoài lịch)
SELECT
  COALESCE(ss.work_date, DATE(te.clock_in)) AS ngay_lam,
  s.name AS ca_lam,
  u.employee_number AS ma_nv,
  CONCAT(u.last_name, ' ', u.first_name) AS nhan_vien,
  r.name AS vai_tro,
  CONCAT(uas.last_name, ' ', uas.first_name) AS nguoi_phan_ca,
  COALESCE(ss.status, 'unscheduled') AS trang_thai_lich_ca,
  te.clock_in AS gio_vao_ca,
  te.clock_out AS gio_ra_ca,
  te.late_minutes AS phut_di_muon,
  te.early_leave_minutes AS phut_ve_som,
  te.work_minutes AS tong_phut_lam,
  te.status AS trang_thai_cham_cong,
  CONCAT(uap.last_name, ' ', uap.first_name) AS nguoi_duyet_cong
FROM `time_entry` te
JOIN `user` u ON u.id = te.`user` AND u.deleted_at IS NULL
LEFT JOIN `user_role` r ON r.id = u.user_role
LEFT JOIN `scheduled_shift` ss ON ss.id = te.scheduled_shift
LEFT JOIN `shift` s ON s.id = ss.shift
LEFT JOIN `user` uas ON uas.id = ss.created_by
LEFT JOIN `user` uap ON uap.id = te.approved_by
UNION ALL
SELECT
  ss.work_date AS ngay_lam,
  s.name AS ca_lam,
  u.employee_number AS ma_nv,
  CONCAT(u.last_name, ' ', u.first_name) AS nhan_vien,
  r.name AS vai_tro,
  CONCAT(uas.last_name, ' ', uas.first_name) AS nguoi_phan_ca,
  ss.status AS trang_thai_lich_ca,
  NULL AS gio_vao_ca,
  NULL AS gio_ra_ca,
  0 AS phut_di_muon,
  0 AS phut_ve_som,
  0 AS tong_phut_lam,
  'chua_cham_cong' AS trang_thai_cham_cong,
  NULL AS nguoi_duyet_cong
FROM `scheduled_shift` ss
JOIN `user` u ON u.id = ss.`user` AND u.deleted_at IS NULL
LEFT JOIN `user_role` r ON r.id = u.user_role
LEFT JOIN `shift` s ON s.id = ss.shift
LEFT JOIN `user` uas ON uas.id = ss.created_by
LEFT JOIN `time_entry` te ON te.scheduled_shift = ss.id
WHERE te.id IS NULL
ORDER BY ngay_lam, ma_nv;

-- ============================================================================
-- NHÓM 2: KHU VỰC, BÀN ĂN & KHÁCH HÀNG KHÔNG LOGIN
-- ============================================================================

-- Q3: Sơ đồ bàn theo từng khu vực, phục vụ phụ trách, mã QR, đơn mở & cảnh báo lệch trạng thái bàn
SELECT
  f.name AS khu_vuc,
  ft.name AS ban,
  ft.number AS so_ban,
  ft.capacity AS suc_chua,
  ft.status AS trang_thai_ban,
  ft.qr_token AS ma_qr_ban,
  CONCAT(uw.last_name, ' ', uw.first_name) AS phuc_vu_phu_trach_ban,
  COUNT(o.id) AS so_don_dang_mo,
  GROUP_CONCAT(DISTINCT o.order_number ORDER BY o.created_at SEPARATOR ', ') AS don_dang_mo,
  GROUP_CONCAT(DISTINCT o.order_source ORDER BY o.created_at SEPARATOR ', ') AS nguon_don_dang_mo,
  COALESCE(SUM(o.covers), 0) AS tong_so_khach_hien_tai,
  CASE
    WHEN ft.status = 'available' AND COUNT(o.id) > 0 THEN 'LECH_CO_DON_MO'
    WHEN ft.status = 'occupied' AND COUNT(o.id) = 0 THEN 'LECH_KHONG_CO_DON'
    ELSE 'DONG_BO'
  END AS trang_thai_dong_bo
FROM `floor_table` ft
JOIN `floor` f ON f.id = ft.`floor` AND f.deleted_at IS NULL
LEFT JOIN `user` uw ON uw.id = ft.assigned_waiter
LEFT JOIN `order` o ON o.`table` = ft.id AND o.status = 'open' AND o.deleted_at IS NULL
WHERE ft.deleted_at IS NULL
GROUP BY
  f.priority, f.name, ft.priority, ft.id, ft.name, ft.number,
  ft.capacity, ft.status, ft.qr_token, phuc_vu_phu_trach_ban
ORDER BY f.priority, ft.priority;

-- Q4: Hồ sơ khách hàng không login (`customer`), thống kê số đơn, đã thanh toán, đã hoàn và chi tiêu ròng
SELECT
  c.id AS ma_khach,
  c.name AS ten_khach_hang,
  c.phone AS so_dien_thoai,
  c.email,
  c.address AS dia_chi,
  COALESCE(ord_stat.so_don, 0) AS tong_so_don,
  ord_stat.lan_ghe_gan_nhat,
  COALESCE(pay_stat.tong_da_tra, 0) AS tong_tien_da_thanh_toan,
  COALESCE(ref_stat.tong_da_hoan, 0) AS tong_da_hoan,
  COALESCE(pay_stat.tong_da_tra, 0) - COALESCE(ref_stat.tong_da_hoan, 0) AS chi_tieu_rong,
  c.notes AS ghi_chu
FROM `customer` c
LEFT JOIN (
  SELECT
    `customer`,
    COUNT(*) AS so_don,
    MAX(customer_arrived_at) AS lan_ghe_gan_nhat
  FROM `order`
  WHERE `customer` IS NOT NULL AND deleted_at IS NULL AND status <> 'voided'
  GROUP BY `customer`
) ord_stat ON ord_stat.`customer` = c.id
LEFT JOIN (
  SELECT
    COALESCE(op.`customer`, o.`customer`) AS cust_id,
    SUM(op.amount) AS tong_da_tra
  FROM `order_payment` op
  JOIN `order` o ON o.id = op.`order` AND o.deleted_at IS NULL AND o.status <> 'voided'
  WHERE op.status = 'paid' AND COALESCE(op.`customer`, o.`customer`) IS NOT NULL
  GROUP BY COALESCE(op.`customer`, o.`customer`)
) pay_stat ON pay_stat.cust_id = c.id
LEFT JOIN (
  SELECT
    o.`customer` AS cust_id,
    SUM(rf.amount) AS tong_da_hoan
  FROM `order_refund` rf
  JOIN `order` o ON o.id = rf.`order` AND o.deleted_at IS NULL
  WHERE o.`customer` IS NOT NULL
  GROUP BY o.`customer`
) ref_stat ON ref_stat.cust_id = c.id
WHERE c.deleted_at IS NULL
ORDER BY chi_tieu_rong DESC, tong_tien_da_thanh_toan DESC, c.id;

-- ============================================================================
-- NHÓM 3: THỰC ĐƠN, MÓN ĂN, TÙY CHỌN & ĐỊNH LƯỢNG
-- ============================================================================

-- Q5: Danh sách món ăn theo danh mục cha-con, trạm bếp, giá gốc, giá vốn tĩnh vs giá vốn định lượng và lợi nhuận dự kiến
SELECT
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  cp.name AS danh_muc_cha,
  c.name AS danh_muc,
  k.name AS tram_bep,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_tao_mon,
  CONCAT(uu.last_name, ' ', uu.first_name) AS nguoi_cap_nhat_mon,
  mi.price AS gia_ban_goc,
  mi.cost AS gia_von,
  COALESCE(rc.gia_von_dinh_luong, 0) AS gia_von_dinh_luong,
  (mi.price - mi.cost) AS loi_nhuan_du_kien,
  (mi.price - COALESCE(rc.gia_von_dinh_luong, mi.cost)) AS loi_nhuan_theo_dinh_luong,
  mi.is_available AS dang_ban
FROM `menu_item` mi
LEFT JOIN `category` c ON c.id = mi.category AND c.deleted_at IS NULL
LEFT JOIN `category` cp ON cp.id = c.parent AND cp.deleted_at IS NULL
LEFT JOIN `kitchen` k ON k.id = mi.kitchen AND k.deleted_at IS NULL
LEFT JOIN `user` uc ON uc.id = mi.created_by
LEFT JOIN `user` uu ON uu.id = mi.updated_by
LEFT JOIN (
  SELECT mir.menu_item, ROUND(SUM(mir.quantity * ii.average_price), 0) AS gia_von_dinh_luong
  FROM `menu_item_recipe` mir
  JOIN `inventory_item` ii ON ii.id = mir.item
  GROUP BY mir.menu_item
) rc ON rc.menu_item = mi.id
WHERE mi.deleted_at IS NULL
ORDER BY COALESCE(c.priority, 999), mi.priority;

-- Q6: Giá bán áp dụng theo từng thực đơn khung giờ đang hoạt động (chỉ món đang mở bán)
SELECT
  m.name AS thuc_don,
  m.start_from AS gio_bat_dau,
  m.end_time AS gio_ket_thuc,
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  mi.price AS gia_goc,
  mmi.price AS gia_thuc_don,
  (mmi.price - mi.price) AS chenh_lech_gia,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_tao_thuc_don,
  CONCAT(uu.last_name, ' ', uu.first_name) AS nguoi_cap_nhat_gia
FROM `menu_menu_item` mmi
JOIN `menu` m ON m.id = mmi.menu AND m.deleted_at IS NULL
JOIN `menu_item` mi ON mi.id = mmi.menu_item AND mi.deleted_at IS NULL
LEFT JOIN `user` uc ON uc.id = m.created_by
LEFT JOIN `user` uu ON uu.id = mmi.updated_by
WHERE m.active = 1 AND mmi.active = 1 AND mi.is_available = 1
ORDER BY m.name, mi.priority;

-- Q7: Cấu hình nhóm tùy chọn / topping gắn với từng món ăn
SELECT
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  mg.name AS nhom_tuy_chon,
  mimg.is_required AS bat_buoc_chon,
  mg.min_select AS chon_toi_thieu,
  mg.max_select AS chon_toi_da,
  md.name AS tuy_chon_cu_the,
  md.price AS gia_cong_them,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_cau_hinh
FROM `menu_item_modifier_group` mimg
JOIN `menu_item` mi ON mi.id = mimg.menu_item AND mi.deleted_at IS NULL
JOIN `modifier_group` mg ON mg.id = mimg.modifier_group AND mg.deleted_at IS NULL
JOIN `modifier` md ON md.modifier_group = mg.id AND md.deleted_at IS NULL
LEFT JOIN `user` uc ON uc.id = mimg.created_by
ORDER BY mi.priority, mimg.priority, md.price;

-- Q8: Định lượng nguyên liệu và chi phí ước tính cho từng món ăn kèm người lập/cập nhật công thức
SELECT
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  ii.code AS ma_nl,
  ii.name AS nguyen_lieu,
  mir.quantity AS dinh_luong,
  u.code AS dvt,
  ROUND(mir.quantity * ii.average_price, 0) AS chi_phi_uoc_tinh,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_lap_dinh_luong,
  CONCAT(uu.last_name, ' ', uu.first_name) AS nguoi_duyet_cap_nhat
FROM `menu_item_recipe` mir
JOIN `menu_item` mi ON mi.id = mir.menu_item AND mi.deleted_at IS NULL
JOIN `inventory_item` ii ON ii.id = mir.item
LEFT JOIN `inventory_uom` u ON u.id = ii.uom
LEFT JOIN `user` uc ON uc.id = mir.created_by
LEFT JOIN `user` uu ON uu.id = mir.updated_by
ORDER BY mi.priority, ii.code;

-- ============================================================================
-- NHÓM 4: ĐƠN HÀNG, BẾP (KDS), THANH TOÁN & HỦY / HOÀN
-- ============================================================================

-- Q9: Chi tiết tổng hợp hóa đơn (đúng khi voided = 0đ, tách đã thu / chờ thu / đã hoàn / doanh thu ròng / còn phải thu)
SELECT
  o.order_number,
  o.order_source AS nguon_don,
  ot.name AS loai_don,
  COALESCE(ft.name, ot.name) AS vi_tri_hoac_loai,
  COALESCE(cust.name, o.customer_name) AS khach_hang,
  COALESCE(cust.phone, o.customer_phone) AS sdt_khach,
  o.delivery_address AS dia_chi_giao,
  o.customer_arrived_at AS thoi_gian_khach,
  o.status,
  COALESCE(item_sum.tien_mon, 0) AS tien_mon,
  COALESCE(mod_sum.tien_topping, 0) AS tien_topping,
  IF(o.status = 'voided', 0, o.service_charge) AS phi_phuc_vu,
  IF(
    o.status = 'voided',
    0,
    COALESCE(item_sum.tien_mon, 0) + COALESCE(mod_sum.tien_topping, 0) + o.service_charge
  ) AS tong_thanh_toan,
  COALESCE(pay_sum.da_thanh_toan, 0) AS da_thanh_toan,
  COALESCE(pay_sum.dang_cho_thu, 0) AS dang_cho_thu,
  COALESCE(ref_sum.da_hoan_tien, 0) AS da_hoan_tien,
  COALESCE(pay_sum.da_thanh_toan, 0) - COALESCE(ref_sum.da_hoan_tien, 0) AS doanh_thu_rong,
  IF(
    o.status = 'voided',
    0,
    GREATEST(
      0,
      (COALESCE(item_sum.tien_mon, 0) + COALESCE(mod_sum.tien_topping, 0) + o.service_charge)
        - COALESCE(pay_sum.da_thanh_toan, 0)
    )
  ) AS con_phai_thu
FROM `order` o
LEFT JOIN `customer` cust ON cust.id = o.`customer`
LEFT JOIN `floor_table` ft ON ft.id = o.`table`
LEFT JOIN `order_type` ot ON ot.id = o.order_type
LEFT JOIN (
  SELECT `order`, SUM(quantity * price) AS tien_mon
  FROM `order_item`
  WHERE deleted_at IS NULL AND kitchen_status <> 'cancelled'
  GROUP BY `order`
) item_sum ON item_sum.`order` = o.id
LEFT JOIN (
  SELECT oi2.`order`, SUM(oim.price) AS tien_topping
  FROM `order_item_modifier` oim
  JOIN `order_item` oi2 ON oi2.id = oim.order_item
  WHERE oi2.deleted_at IS NULL AND oi2.kitchen_status <> 'cancelled'
  GROUP BY oi2.`order`
) mod_sum ON mod_sum.`order` = o.id
LEFT JOIN (
  SELECT
    `order`,
    SUM(CASE WHEN status = 'paid' THEN amount ELSE 0 END) AS da_thanh_toan,
    SUM(CASE WHEN status = 'pending' THEN amount ELSE 0 END) AS dang_cho_thu
  FROM `order_payment`
  GROUP BY `order`
) pay_sum ON pay_sum.`order` = o.id
LEFT JOIN (
  SELECT `order`, SUM(amount) AS da_hoan_tien
  FROM `order_refund`
  GROUP BY `order`
) ref_sum ON ref_sum.`order` = o.id
WHERE o.deleted_at IS NULL
ORDER BY o.created_at;

-- Q10: Màn hình KDS bếp — Danh sách món đang chờ / đang nấu / sẵn sàng tại từng trạm bếp kèm tùy chọn
SELECT
  k.name AS tram_bep,
  o.order_number,
  o.order_source AS nguon_don,
  COALESCE(ft.name, ot.name) AS ban_hoac_loai,
  mi.name AS ten_mon,
  oi.quantity AS so_luong,
  COALESCE(GROUP_CONCAT(md.name ORDER BY md.id SEPARATOR ', '), '') AS tuy_chon_kem,
  oi.kitchen_status AS trang_thai_bep,
  CONCAT(uprep.last_name, ' ', uprep.first_name) AS dau_bep_nhan,
  TIMESTAMPDIFF(MINUTE, o.created_at, NOW(3)) AS phut_cho,
  oi.comments AS ghi_chu
FROM `order_item` oi
JOIN `order` o ON o.id = oi.`order` AND o.deleted_at IS NULL
JOIN `menu_item` mi ON mi.id = oi.item
LEFT JOIN `kitchen` k ON k.id = oi.kitchen
LEFT JOIN `floor_table` ft ON ft.id = o.`table`
LEFT JOIN `order_type` ot ON ot.id = o.order_type
LEFT JOIN `order_item_modifier` oim ON oim.order_item = oi.id
LEFT JOIN `modifier` md ON md.id = oim.modifier
LEFT JOIN `user` uprep ON uprep.id = oi.prepared_by
WHERE oi.deleted_at IS NULL
  AND o.status = 'open'
  AND oi.kitchen_status IN ('pending', 'preparing', 'ready')
GROUP BY
  k.priority, k.name, o.created_at, o.order_number, o.order_source,
  ban_hoac_loai, mi.name, oi.quantity, oi.kitchen_status, dau_bep_nhan, oi.comments, oi.id
ORDER BY o.created_at, k.priority, oi.id;

-- Q11: Truy vết đầy đủ tác nhân trên từng dòng món & tổng hợp thanh toán của đơn (không bị nhân chéo M x P dòng)
SELECT
  o.order_number AS ma_don,
  o.order_source AS nguon_don,
  COALESCE(ft.name, ot.name) AS ban_hoac_loai,
  COALESCE(cust.name, o.customer_name) AS khach_hang,
  COALESCE(cust.phone, o.customer_phone) AS sdt_khach,
  o.customer_arrived_at AS thoi_gian_khach_den,
  o.customer_type AS loai_khach,
  CONCAT(ucr.last_name, ' ', ucr.first_name) AS nguoi_tao_don,
  CONCAT(uw.last_name, ' ', uw.first_name) AS phuc_vu_phu_trach,
  m.name AS ap_dung_thuc_don,
  mi.name AS mon_goi,
  oi.quantity AS so_luong,
  oi.kitchen_status AS trang_thai_mon,
  CONCAT(uoi.last_name, ' ', uoi.first_name) AS nguoi_order_mon,
  CONCAT(uprep.last_name, ' ', uprep.first_name) AS dau_bep_che_bien,
  CONCAT(userv.last_name, ' ', userv.first_name) AS nguoi_phuc_vu_mon,
  pay_info.hinh_thuc_thanh_toan,
  COALESCE(pay_info.tong_da_thu_don, 0) AS tong_da_thu_don,
  pay_info.nguoi_thanh_toan,
  pay_info.sdt_nguoi_thanh_toan,
  pay_info.nguoi_tao_thanh_toan,
  pay_info.thu_ngan_nhan_tien,
  pay_info.thoi_gian_thanh_toan
FROM `order` o
LEFT JOIN `customer` cust ON cust.id = o.`customer`
LEFT JOIN `floor_table` ft ON ft.id = o.`table`
LEFT JOIN `order_type` ot ON ot.id = o.order_type
LEFT JOIN `user` ucr ON ucr.id = o.created_by
LEFT JOIN `user` uw ON uw.id = o.waiter
LEFT JOIN `order_item` oi ON oi.`order` = o.id AND oi.deleted_at IS NULL
LEFT JOIN `menu` m ON m.id = oi.menu
LEFT JOIN `menu_item` mi ON mi.id = oi.item
LEFT JOIN `user` uoi ON uoi.id = oi.created_by
LEFT JOIN `user` uprep ON uprep.id = oi.prepared_by
LEFT JOIN `user` userv ON userv.id = oi.served_by
LEFT JOIN (
  SELECT
    op.`order`,
    GROUP_CONCAT(DISTINCT pt.name ORDER BY op.paid_at SEPARATOR ', ') AS hinh_thuc_thanh_toan,
    SUM(CASE WHEN op.status = 'paid' THEN op.amount ELSE 0 END) AS tong_da_thu_don,
    MAX(COALESCE(cust_pay.name, op.payer_name)) AS nguoi_thanh_toan,
    MAX(COALESCE(cust_pay.phone, op.payer_phone)) AS sdt_nguoi_thanh_toan,
    GROUP_CONCAT(DISTINCT CONCAT(upaycr.last_name, ' ', upaycr.first_name) SEPARATOR ', ') AS nguoi_tao_thanh_toan,
    GROUP_CONCAT(DISTINCT CONCAT(urec.last_name, ' ', urec.first_name) SEPARATOR ', ') AS thu_ngan_nhan_tien,
    MAX(op.paid_at) AS thoi_gian_thanh_toan
  FROM `order_payment` op
  LEFT JOIN `customer` cust_pay ON cust_pay.id = op.`customer`
  LEFT JOIN `payment_type` pt ON pt.id = op.payment_type
  LEFT JOIN `user` upaycr ON upaycr.id = op.created_by
  LEFT JOIN `user` urec ON urec.id = op.received_by
  WHERE op.status = 'paid'
  GROUP BY op.`order`
) pay_info ON pay_info.`order` = o.id
WHERE o.deleted_at IS NULL
ORDER BY o.created_at, oi.id;

-- Q12: Theo dõi phiếu hủy món / hủy đơn (`order_void`) kèm giá trị bị hủy, người lập và quản lý duyệt
SELECT
  ov.id AS ma_phieu_huy,
  o.order_number AS ma_don,
  o.status AS trang_thai_don,
  COALESCE(mi.name, 'Hủy toàn bộ đơn') AS mon_bi_huy,
  ov.quantity AS so_luong_huy,
  COALESCE(ov.quantity * oi.price, 0) AS gia_tri_uoc_tinh_huy,
  ov.reason AS ly_do_huy,
  CONCAT(uv.last_name, ' ', uv.first_name) AS nguoi_huy,
  CONCAT(ua.last_name, ' ', ua.first_name) AS quan_ly_duyet_huy,
  ov.created_at AS thoi_gian_huy
FROM `order_void` ov
JOIN `order` o ON o.id = ov.`order` AND o.deleted_at IS NULL
LEFT JOIN `order_item` oi ON oi.id = ov.order_item
LEFT JOIN `menu_item` mi ON mi.id = oi.item
LEFT JOIN `user` uv ON uv.id = ov.voided_by
LEFT JOIN `user` ua ON ua.id = ov.approved_by
ORDER BY ov.created_at;

-- Q13: Theo dõi phiếu hoàn tiền (`order_refund`) kèm giao dịch gốc, phương thức hoàn, kỳ kết ca và người duyệt
SELECT
  rf.id AS ma_phieu_hoan,
  o.order_number AS ma_don,
  COALESCE(cust.name, o.customer_name) AS khach_hang,
  mi.name AS mon_hoan_tien,
  rf.order_payment AS ma_giao_dich_goc,
  op.amount AS so_tien_giao_dich_goc,
  pt.name AS hinh_thuc_hoan,
  rf.amount AS so_tien_hoan,
  rf.reason AS ly_do_hoan,
  rf.day_closing AS ky_ket_ca,
  dc.status AS trang_thai_ky_ket_ca,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_lap_hoan,
  CONCAT(ua.last_name, ' ', ua.first_name) AS quan_ly_duyet_hoan,
  rf.created_at AS thoi_gian_hoan
FROM `order_refund` rf
JOIN `order` o ON o.id = rf.`order` AND o.deleted_at IS NULL
LEFT JOIN `customer` cust ON cust.id = o.`customer`
LEFT JOIN `order_item` oi ON oi.id = rf.order_item
LEFT JOIN `menu_item` mi ON mi.id = oi.item
LEFT JOIN `order_payment` op ON op.id = rf.order_payment
LEFT JOIN `payment_type` pt ON pt.id = rf.payment_type
LEFT JOIN `day_closing` dc ON dc.id = rf.day_closing
LEFT JOIN `user` uc ON uc.id = rf.created_by
LEFT JOIN `user` ua ON ua.id = rf.approved_by
ORDER BY rf.created_at;

-- Q14: Doanh thu và hoàn tiền theo từng hình thức thanh toán (lọc chặt đơn hợp lệ chưa hủy)
SELECT
  pt.name AS hinh_thuc_thanh_toan,
  pt.type AS nhom_phuong_thuc,
  COALESCE(pay.so_giao_dich, 0) AS so_giao_dich_thu,
  COALESCE(pay.tong_thu, 0) AS tong_tien_thu,
  COALESCE(ref.tong_hoan, 0) AS tong_tien_hoan,
  COALESCE(pay.tong_thu, 0) - COALESCE(ref.tong_hoan, 0) AS doanh_thu_rong
FROM `payment_type` pt
LEFT JOIN (
  SELECT op.payment_type, COUNT(*) AS so_giao_dich, SUM(op.amount) AS tong_thu
  FROM `order_payment` op
  JOIN `order` o ON o.id = op.`order` AND o.deleted_at IS NULL AND o.status <> 'voided'
  WHERE op.status = 'paid'
  GROUP BY op.payment_type
) pay ON pay.payment_type = pt.id
LEFT JOIN (
  SELECT rf.payment_type, SUM(rf.amount) AS tong_hoan
  FROM `order_refund` rf
  JOIN `order` o ON o.id = rf.`order` AND o.deleted_at IS NULL
  WHERE rf.payment_type IS NOT NULL
  GROUP BY rf.payment_type
) ref ON ref.payment_type = pt.id
WHERE pt.deleted_at IS NULL
ORDER BY tong_tien_thu DESC;

-- Q15: Top món bán chạy (không tính món/đơn hủy, trừ đúng phần hoàn tiền gắn theo món)
SELECT
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  SUM(oi.quantity) AS tong_so_luong,
  SUM(oi.quantity * oi.price) AS doanh_thu_mon,
  COALESCE(SUM(mod_by_oi.tien_topping), 0) AS doanh_thu_topping,
  COALESCE(SUM(ref_by_oi.tien_hoan), 0) AS tien_hoan_theo_mon,
  SUM(oi.quantity * oi.price) + COALESCE(SUM(mod_by_oi.tien_topping), 0) - COALESCE(SUM(ref_by_oi.tien_hoan), 0) AS doanh_thu_rong_mon
FROM `order_item` oi
JOIN `menu_item` mi ON mi.id = oi.item
JOIN `order` o ON o.id = oi.`order`
LEFT JOIN (
  SELECT order_item, SUM(price) AS tien_topping
  FROM `order_item_modifier`
  GROUP BY order_item
) mod_by_oi ON mod_by_oi.order_item = oi.id
LEFT JOIN (
  SELECT order_item, SUM(amount) AS tien_hoan
  FROM `order_refund`
  WHERE order_item IS NOT NULL
  GROUP BY order_item
) ref_by_oi ON ref_by_oi.order_item = oi.id
WHERE oi.deleted_at IS NULL
  AND oi.kitchen_status <> 'cancelled'
  AND o.deleted_at IS NULL
  AND o.status <> 'voided'
GROUP BY mi.id, mi.number, mi.name
ORDER BY tong_so_luong DESC, doanh_thu_rong_mon DESC;

-- ============================================================================
-- NHÓM 5: KHO NGUYÊN LIỆU, NHẬP KHO, XUẤT KHO & HẠN SỬ DỤNG
-- ============================================================================

-- Q16: Giám sát tồn kho nguyên liệu, đối soát nhập - xuất, phát hiện lệch tồn và cảnh báo dưới ngưỡng min_stock
SELECT
  ii.code AS ma_nl,
  ii.name AS ten_nguyen_lieu,
  ic.name AS nhom,
  u.code AS dvt,
  COALESCE(pur.tong_nhap, 0) AS tong_da_nhap,
  COALESCE(iss.tong_xuat, 0) AS tong_da_xuat,
  (COALESCE(pur.tong_nhap, 0) - COALESCE(iss.tong_xuat, 0)) AS ton_theo_chung_tu,
  ii.stock_quantity AS ton_hien_tai,
  ROUND(ii.stock_quantity - (COALESCE(pur.tong_nhap, 0) - COALESCE(iss.tong_xuat, 0)), 4) AS chenh_lech_kiem_ke,
  ii.min_stock AS nguong_toi_thieu,
  GREATEST(0, ii.min_stock - ii.stock_quantity) AS can_nhap_them,
  IF(ii.stock_quantity < ii.min_stock, 'CAN_NHAP', 'ON_DINH') AS trang_thai_ton
FROM `inventory_item` ii
LEFT JOIN `inventory_category` ic ON ic.id = ii.category
LEFT JOIN `inventory_uom` u ON u.id = ii.uom
LEFT JOIN (
  SELECT pi.item, SUM(pi.quantity) AS tong_nhap
  FROM `inventory_purchase_item` pi
  JOIN `inventory_purchase` p ON p.id = pi.purchase AND p.status = 'posted'
  GROUP BY pi.item
) pur ON pur.item = ii.id
LEFT JOIN (
  SELECT isi.item, SUM(isi.quantity) AS tong_xuat
  FROM `inventory_issue_item` isi
  JOIN `inventory_issue` iss2 ON iss2.id = isi.issue AND iss2.status = 'posted'
  GROUP BY isi.item
) iss ON iss.item = ii.id
ORDER BY can_nhap_them DESC, ii.code;

-- Q17: Tổng hợp nhập kho theo nhà cung cấp (phân tách đã ghi sổ posted và phiếu nháp draft)
SELECT
  s.name AS nha_cung_cap,
  COUNT(DISTINCT CASE WHEN ip.status = 'posted' THEN ip.id END) AS so_phieu_nhap,
  COUNT(DISTINCT CASE WHEN ip.status = 'draft' THEN ip.id END) AS so_phieu_nhap_cho_duyet,
  COALESCE(SUM(CASE WHEN ip.status = 'posted' THEN ipi.total_cost ELSE 0 END), 0) AS tong_gia_tri_nhap,
  GROUP_CONCAT(DISTINCT CONCAT(uc.last_name, ' ', uc.first_name) SEPARATOR ', ') AS nguoi_lap_phieu,
  GROUP_CONCAT(DISTINCT CONCAT(ua.last_name, ' ', ua.first_name) SEPARATOR ', ') AS nguoi_duyet_nhap
FROM `inventory_purchase` ip
JOIN `inventory_supplier` s ON s.id = ip.supplier
JOIN `inventory_purchase_item` ipi ON ipi.purchase = ip.id
LEFT JOIN `user` uc ON uc.id = ip.created_by
LEFT JOIN `user` ua ON ua.id = ip.approved_by
GROUP BY s.id, s.name
ORDER BY tong_gia_tri_nhap DESC;

-- Q18: Chi tiết xuất kho cho trạm bếp / xuất hủy gắn đơn hàng, người xuất và quản lý duyệt
SELECT
  iss.issue_number AS ma_phieu_xuat,
  iss.issue_type AS loai_xuat,
  k.name AS tram_bep_nhan,
  o.order_number AS don_hang_lien_quan,
  ii.code AS ma_nl,
  ii.name AS nguyen_lieu,
  isi.quantity AS so_luong_xuat,
  u.code AS dvt,
  isi.unit_cost AS don_gia_xuat,
  (isi.quantity * isi.unit_cost) AS gia_tri_xuat,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_xuat_kho,
  CONCAT(ua.last_name, ' ', ua.first_name) AS quan_ly_duyet_xuat,
  iss.status AS trang_thai_phieu,
  iss.created_at AS thoi_gian_xuat
FROM `inventory_issue` iss
JOIN `inventory_issue_item` isi ON isi.issue = iss.id
JOIN `inventory_item` ii ON ii.id = isi.item
LEFT JOIN `inventory_uom` u ON u.id = ii.uom
LEFT JOIN `kitchen` k ON k.id = iss.kitchen
LEFT JOIN `order` o ON o.id = iss.`order`
LEFT JOIN `user` uc ON uc.id = iss.created_by
LEFT JOIN `user` ua ON ua.id = iss.approved_by
ORDER BY iss.created_at, isi.id;

-- ============================================================================
-- NHÓM 6: KẾT CA, BÀN GIAO CA & BẢNG TÍNH LƯƠNG
-- ============================================================================

-- Q19: Đối chiếu kết ca & bàn giao ca cuối ngày (tái đối chiếu trực tiếp từ order_payment paid & order_refund)
SELECT
  dc.id AS ma_ket_ca,
  s.name AS ca_lam,
  dc.date_from AS tu_thoi_diem,
  dc.date_to AS den_thoi_diem,
  CONCAT(uo.last_name, ' ', uo.first_name) AS nguoi_mo_ca,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_ket_ca,
  CONCAT(ua.last_name, ' ', ua.first_name) AS nguoi_duyet_ca,
  CONCAT(uh.last_name, ' ', uh.first_name) AS nguoi_nhan_ban_giao,
  dc.opening_balance AS quy_dau_ca,
  dc.total_cash AS tien_mat_ghi_nhan,
  dc.total_other_payments AS thanh_toan_khac,
  dc.expenses AS chi_phi_hoan_tien,
  (dc.opening_balance + dc.total_cash + dc.total_other_payments - dc.expenses) AS quy_tinh_toan,
  dc.closing_balance AS quy_chot_ca,
  dc.actual_cash AS tien_mat_thuc_kiem,
  dc.cash_variance AS chenh_lech_ket,
  dc.cash_withdrawn AS tien_nop_quy,
  dc.handover_cash AS tien_ban_giao_ca,
  (dc.actual_cash - dc.cash_withdrawn - dc.handover_cash) AS chenh_lech_ban_giao,
  COALESCE(pay_cnt.so_giao_dich, 0) AS so_giao_dich_da_chot,
  COALESCE(ref_cnt.so_phieu_hoan, 0) AS so_phieu_hoan_da_chot,
  dc.status AS trang_thai_ket_ca,
  dc.closed_at AS thoi_gian_chot
FROM `day_closing` dc
LEFT JOIN `shift` s ON s.id = dc.shift
LEFT JOIN `user` uo ON uo.id = dc.opened_by
LEFT JOIN `user` uc ON uc.id = dc.closed_by
LEFT JOIN `user` ua ON ua.id = dc.approved_by
LEFT JOIN `user` uh ON uh.id = dc.handover_to
LEFT JOIN (
  SELECT day_closing, COUNT(*) AS so_giao_dich
  FROM `order_payment`
  WHERE day_closing IS NOT NULL AND status = 'paid'
  GROUP BY day_closing
) pay_cnt ON pay_cnt.day_closing = dc.id
LEFT JOIN (
  SELECT day_closing, COUNT(*) AS so_phieu_hoan
  FROM `order_refund`
  WHERE day_closing IS NOT NULL
  GROUP BY day_closing
) ref_cnt ON ref_cnt.day_closing = dc.id
ORDER BY dc.date_from;

-- Q20: Bảng tính lương nhân viên theo công thức: ca x số giờ làm việc x lương (không lương thưởng)
-- Công thức: tong_luong = ROUND(SUM(he_so_ca * (work_minutes / 60) * user.salary), 0)
SELECT
  u.employee_number AS ma_nv,
  CONCAT(u.last_name, ' ', u.first_name) AS ho_ten,
  r.name AS vai_tro,
  u.salary AS luong_gio,
  COUNT(CASE WHEN te.status = 'approved' THEN 1 END) AS so_ca_duyet,
  COUNT(CASE WHEN te.status IN ('open', 'pending_approval') THEN 1 END) AS so_ca_chua_duyet,
  COALESCE(SUM(CASE WHEN te.status = 'approved' THEN te.work_minutes ELSE 0 END), 0) AS tong_phut_lam,
  ROUND(COALESCE(SUM(CASE WHEN te.status = 'approved' THEN te.work_minutes ELSE 0 END), 0) / 60, 2) AS tong_gio_lam,
  ROUND(
    COALESCE(
      SUM(
        CASE
          WHEN te.status = 'approved'
            THEN COALESCE(s.salary_multiplier, 1) * (te.work_minutes / 60) * u.salary
          ELSE 0
        END
      ),
      0
    ),
    0
  ) AS tong_luong
FROM `user` u
JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
LEFT JOIN `time_entry` te ON te.`user` = u.id
LEFT JOIN `scheduled_shift` ss ON ss.id = te.scheduled_shift
LEFT JOIN `shift` s ON s.id = ss.shift
WHERE u.deleted_at IS NULL
GROUP BY u.id, u.employee_number, u.last_name, u.first_name, r.name, u.salary
ORDER BY u.employee_number;

-- ============================================================================
-- NHÓM 7: BÁO CÁO MỞ RỘNG & KIỂM SOÁT VẬN HÀNH / RỦI RO (Q21 - Q28)
-- ============================================================================

-- Q21: Thống kê doanh thu, số lượng khách và giá trị trung bình đơn theo ngày, loại đơn và nguồn đơn
SELECT
  DATE(o.created_at) AS ngay,
  ot.name AS loai_don,
  o.order_source AS nguon_don,
  COUNT(o.id) AS so_don_hop_le,
  SUM(o.covers) AS tong_luot_khach,
  COALESCE(SUM(ord_pay.da_thu), 0) AS tong_da_thu,
  COALESCE(SUM(ord_ref.da_hoan), 0) AS tong_da_hoan,
  COALESCE(SUM(ord_pay.da_thu), 0) - COALESCE(SUM(ord_ref.da_hoan), 0) AS doanh_thu_rong,
  ROUND((COALESCE(SUM(ord_pay.da_thu), 0) - COALESCE(SUM(ord_ref.da_hoan), 0)) / NULLIF(COUNT(o.id), 0), 0) AS gia_tri_tb_don
FROM `order` o
LEFT JOIN `order_type` ot ON ot.id = o.order_type
LEFT JOIN (
  SELECT `order`, SUM(amount) AS da_thu
  FROM `order_payment`
  WHERE status = 'paid'
  GROUP BY `order`
) ord_pay ON ord_pay.`order` = o.id
LEFT JOIN (
  SELECT `order`, SUM(amount) AS da_hoan
  FROM `order_refund`
  GROUP BY `order`
) ord_ref ON ord_ref.`order` = o.id
WHERE o.deleted_at IS NULL AND o.status <> 'voided'
GROUP BY DATE(o.created_at), ot.id, ot.name, o.order_source
ORDER BY ngay DESC, doanh_thu_rong DESC;

-- Q22: Theo dõi đơn đang mở chưa thanh toán đủ, đơn mang đi và đơn giao hàng
SELECT
  o.order_number AS ma_don,
  ot.name AS loai_don,
  o.order_source AS nguon_don,
  ft.name AS ban,
  COALESCE(c.name, o.customer_name) AS khach_hang,
  COALESCE(c.phone, o.customer_phone) AS sdt_nhan_hang,
  o.delivery_address AS dia_chi_giao,
  o.status AS trang_thai_don,
  COALESCE(item_sum.tien_mon, 0) + COALESCE(mod_sum.tien_topping, 0) + o.service_charge AS tong_phai_thu,
  COALESCE(pay_sum.da_thu, 0) AS da_thu,
  GREATEST(
    0,
    (COALESCE(item_sum.tien_mon, 0) + COALESCE(mod_sum.tien_topping, 0) + o.service_charge)
      - COALESCE(pay_sum.da_thu, 0)
  ) AS con_thieu,
  o.created_at AS thoi_gian_tao
FROM `order` o
LEFT JOIN `order_type` ot ON ot.id = o.order_type
LEFT JOIN `floor_table` ft ON ft.id = o.`table`
LEFT JOIN `customer` c ON c.id = o.`customer`
LEFT JOIN (
  SELECT `order`, SUM(quantity * price) AS tien_mon
  FROM `order_item`
  WHERE deleted_at IS NULL AND kitchen_status <> 'cancelled'
  GROUP BY `order`
) item_sum ON item_sum.`order` = o.id
LEFT JOIN (
  SELECT oi2.`order`, SUM(oim.price) AS tien_topping
  FROM `order_item_modifier` oim
  JOIN `order_item` oi2 ON oi2.id = oim.order_item
  WHERE oi2.deleted_at IS NULL AND oi2.kitchen_status <> 'cancelled'
  GROUP BY oi2.`order`
) mod_sum ON mod_sum.`order` = o.id
LEFT JOIN (
  SELECT `order`, SUM(amount) AS da_thu
  FROM `order_payment`
  WHERE status = 'paid'
  GROUP BY `order`
) pay_sum ON pay_sum.`order` = o.id
WHERE o.deleted_at IS NULL
  AND (o.status = 'open' OR ot.id IN ('ot-delivery', 'ot-takeaway'))
ORDER BY o.status, o.created_at;

-- Q23: Cảnh báo hạn sử dụng nguyên liệu theo các lô đã nhập kho (`inventory_purchase_item.expiry_date`)
SELECT
  ip.invoice_number AS ma_phieu_nhap,
  s.name AS nha_cung_cap,
  ii.code AS ma_nl,
  ii.name AS ten_nguyen_lieu,
  ipi.quantity AS so_luong_lo_nhap,
  u.code AS dvt,
  ii.stock_quantity AS ton_hien_tai_kho,
  ipi.expiry_date AS han_su_dung,
  DATEDIFF(ipi.expiry_date, CURDATE()) AS so_ngay_con_lai,
  CASE
    WHEN ipi.expiry_date IS NULL THEN 'KHONG_THEO_DOI_HSD'
    WHEN ipi.expiry_date < CURDATE() THEN 'DA_HET_HAN'
    WHEN DATEDIFF(ipi.expiry_date, CURDATE()) <= 3 THEN 'SAP_HET_HAN'
    ELSE 'CON_HAN'
  END AS canh_bao_hsd
FROM `inventory_purchase_item` ipi
JOIN `inventory_purchase` ip ON ip.id = ipi.purchase AND ip.status = 'posted'
JOIN `inventory_supplier` s ON s.id = ip.supplier
JOIN `inventory_item` ii ON ii.id = ipi.item
LEFT JOIN `inventory_uom` u ON u.id = ii.uom
ORDER BY ipi.expiry_date IS NULL, ipi.expiry_date ASC, ii.code;

-- Q24: Kiểm tra thiếu cấu hình thực đơn, định lượng nguyên liệu và cảnh báo món bán lỗ
SELECT
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  mi.price AS gia_ban,
  mi.cost AS gia_von,
  mi.is_available AS dang_ban,
  COALESCE(mmi_cnt.so_thuc_don, 0) AS so_thuc_don_dang_ban,
  COALESCE(mir_cnt.so_nguyen_lieu, 0) AS so_nguyen_lieu_dinh_luong,
  IF(COALESCE(mir_cnt.so_nguyen_lieu, 0) = 0, 'CHUA_CO_CONG_THUC', 'DA_CO_CONG_THUC') AS trang_thai_dinh_luong,
  IF(COALESCE(mmi_cnt.so_thuc_don, 0) = 0, 'CHUA_GAN_THUC_DON', 'DA_GAN_THUC_DON') AS trang_thai_thuc_don,
  IF(mi.price <= mi.cost, 'CANH_BAO_LO', 'CO_LAI') AS kiem_tra_gia
FROM `menu_item` mi
LEFT JOIN (
  SELECT mmi.menu_item, COUNT(*) AS so_thuc_don
  FROM `menu_menu_item` mmi
  JOIN `menu` m ON m.id = mmi.menu AND m.active = 1 AND m.deleted_at IS NULL
  WHERE mmi.active = 1
  GROUP BY mmi.menu_item
) mmi_cnt ON mmi_cnt.menu_item = mi.id
LEFT JOIN (
  SELECT menu_item, COUNT(*) AS so_nguyen_lieu
  FROM `menu_item_recipe`
  GROUP BY menu_item
) mir_cnt ON mir_cnt.menu_item = mi.id
WHERE mi.deleted_at IS NULL
ORDER BY so_nguyen_lieu_dinh_luong ASC, so_thuc_don_dang_ban ASC, mi.priority;

-- Q25: Giao dịch thanh toán / hoàn tiền chưa chốt vào kỳ kết ca hoặc đang chờ thu (`pending` / `day_closing IS NULL`)
SELECT
  'THANH_TOAN' AS loai_giao_dich,
  op.id AS ma_giao_dich,
  o.order_number AS ma_don,
  pt.name AS hinh_thuc,
  op.amount AS so_tien,
  op.status AS trang_thai,
  op.day_closing AS ky_ket_ca,
  op.paid_at AS thoi_diem
FROM `order_payment` op
JOIN `order` o ON o.id = op.`order` AND o.deleted_at IS NULL
JOIN `payment_type` pt ON pt.id = op.payment_type
WHERE op.status = 'pending' OR (op.status = 'paid' AND op.day_closing IS NULL)
UNION ALL
SELECT
  'HOAN_TIEN' AS loai_giao_dich,
  rf.id AS ma_giao_dich,
  o.order_number AS ma_don,
  pt.name AS hinh_thuc,
  rf.amount AS so_tien,
  'approved' AS trang_thai,
  rf.day_closing AS ky_ket_ca,
  rf.created_at AS thoi_diem
FROM `order_refund` rf
JOIN `order` o ON o.id = rf.`order` AND o.deleted_at IS NULL
LEFT JOIN `payment_type` pt ON pt.id = rf.payment_type
WHERE rf.day_closing IS NULL
ORDER BY thoi_diem;

-- Q26: Tổng hợp hiệu suất vận hành theo từng nhân sự (lên đơn, chế biến bếp, phục vụ món, thu tiền & lập hủy)
SELECT
  u.employee_number AS ma_nv,
  CONCAT(u.last_name, ' ', u.first_name) AS ho_ten,
  r.name AS vai_tro,
  COALESCE(ord_st.so_don_tao, 0) AS so_don_tao,
  COALESCE(prep_st.so_mon_che_bien, 0) AS so_mon_che_bien,
  COALESCE(srv_st.so_mon_phuc_vu, 0) AS so_mon_phuc_vu,
  COALESCE(pay_st.tong_tien_da_thu, 0) AS tong_tien_thu_ngan_nhan,
  COALESCE(void_st.so_lan_huy, 0) AS so_lan_lap_huy
FROM `user` u
JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
LEFT JOIN (
  SELECT created_by, COUNT(*) AS so_don_tao
  FROM `order`
  WHERE created_by IS NOT NULL AND deleted_at IS NULL
  GROUP BY created_by
) ord_st ON ord_st.created_by = u.id
LEFT JOIN (
  SELECT prepared_by, COUNT(*) AS so_mon_che_bien
  FROM `order_item`
  WHERE prepared_by IS NOT NULL AND deleted_at IS NULL
  GROUP BY prepared_by
) prep_st ON prep_st.prepared_by = u.id
LEFT JOIN (
  SELECT served_by, COUNT(*) AS so_mon_phuc_vu
  FROM `order_item`
  WHERE served_by IS NOT NULL AND deleted_at IS NULL
  GROUP BY served_by
) srv_st ON srv_st.served_by = u.id
LEFT JOIN (
  SELECT received_by, SUM(amount) AS tong_tien_da_thu
  FROM `order_payment`
  WHERE status = 'paid' AND received_by IS NOT NULL
  GROUP BY received_by
) pay_st ON pay_st.received_by = u.id
LEFT JOIN (
  SELECT voided_by, COUNT(*) AS so_lan_huy
  FROM `order_void`
  WHERE voided_by IS NOT NULL
  GROUP BY voided_by
) void_st ON void_st.voided_by = u.id
WHERE u.deleted_at IS NULL
ORDER BY u.employee_number;

-- Q27: Báo cáo kiểm soát thất thoát (tổng hợp hủy món/đơn, hoàn tiền khách & xuất hủy kho `waste`)
SELECT
  'Huy mon / Huy don' AS nhom_that_thoat,
  COUNT(ov.id) AS so_phieu,
  COALESCE(SUM(ov.quantity * COALESCE(oi.price, 0)), 0) AS tong_gia_tri
FROM `order_void` ov
LEFT JOIN `order_item` oi ON oi.id = ov.order_item
UNION ALL
SELECT
  'Hoan tien khach hang' AS nhom_that_thoat,
  COUNT(rf.id) AS so_phieu,
  COALESCE(SUM(rf.amount), 0) AS tong_gia_tri
FROM `order_refund` rf
UNION ALL
SELECT
  'Xuat huy nguyen lieu kho (waste)' AS nhom_that_thoat,
  COUNT(DISTINCT iss.id) AS so_phieu,
  COALESCE(SUM(isi.quantity * isi.unit_cost), 0) AS tong_gia_tri
FROM `inventory_issue` iss
JOIN `inventory_issue_item` isi ON isi.issue = iss.id
WHERE iss.issue_type = 'waste' AND iss.status = 'posted';

-- Q28: Kiểm tra toàn vẹn & phát hiện bất thường dữ liệu toàn hệ thống (Audit Check)
SELECT
  chk.hang_muc_kiem_tra,
  chk.so_loi,
  IF(chk.so_loi = 0, 'HOP_LE', 'CO_BAT_THUONG') AS trang_thai
FROM (
  SELECT
    'Ban an vs Don dang mo' AS hang_muc_kiem_tra,
    (
      SELECT COUNT(*)
      FROM `floor_table` ft
      WHERE ft.deleted_at IS NULL
        AND (
          (ft.status = 'available' AND EXISTS (SELECT 1 FROM `order` o WHERE o.`table` = ft.id AND o.status = 'open' AND o.deleted_at IS NULL))
          OR (ft.status = 'occupied' AND NOT EXISTS (SELECT 1 FROM `order` o WHERE o.`table` = ft.id AND o.status = 'open' AND o.deleted_at IS NULL))
        )
    ) AS so_loi
  UNION ALL
  SELECT
    'Don completed/refunded vs Tong tien da thu' AS hang_muc_kiem_tra,
    (
      SELECT COUNT(*)
      FROM (
        SELECT
          o.id,
          COALESCE((SELECT SUM(oi.quantity * oi.price) FROM `order_item` oi WHERE oi.`order` = o.id AND oi.deleted_at IS NULL AND oi.kitchen_status <> 'cancelled'), 0)
            + COALESCE((SELECT SUM(oim.price) FROM `order_item_modifier` oim JOIN `order_item` oi2 ON oi2.id = oim.order_item WHERE oi2.`order` = o.id AND oi2.deleted_at IS NULL AND oi2.kitchen_status <> 'cancelled'), 0)
            + o.service_charge AS expected_total,
          COALESCE((SELECT SUM(op.amount) FROM `order_payment` op WHERE op.`order` = o.id AND op.status = 'paid'), 0) AS paid_total
        FROM `order` o
        WHERE o.deleted_at IS NULL AND o.status IN ('completed', 'refunded')
        HAVING ABS(expected_total - paid_total) > 0.01
      ) bad_ord
    ) AS so_loi
  UNION ALL
  SELECT
    'Ton kho vs Nhap - Xuat da ghi so' AS hang_muc_kiem_tra,
    (
      SELECT COUNT(*)
      FROM (
        SELECT
          ii.id,
          ii.stock_quantity,
          COALESCE((SELECT SUM(pi.quantity) FROM `inventory_purchase_item` pi JOIN `inventory_purchase` p ON p.id = pi.purchase WHERE pi.item = ii.id AND p.status = 'posted'), 0)
            - COALESCE((SELECT SUM(isi.quantity) FROM `inventory_issue_item` isi JOIN `inventory_issue` iss ON iss.id = isi.issue WHERE isi.item = ii.id AND iss.status = 'posted'), 0) AS expected_stock
        FROM `inventory_item` ii
        HAVING ABS(ii.stock_quantity - expected_stock) > 0.001
      ) bad_inv
    ) AS so_loi
  UNION ALL
  SELECT
    'Ket ca vs Nop quy & Ban giao ca' AS hang_muc_kiem_tra,
    (
      SELECT COUNT(*)
      FROM `day_closing` dc
      WHERE dc.status = 'closed'
        AND (
          ABS(dc.closing_balance - (dc.opening_balance + dc.total_cash + dc.total_other_payments - dc.expenses)) > 0.01
          OR ABS((dc.actual_cash - dc.cash_withdrawn) - dc.handover_cash) > 0.01
        )
    ) AS so_loi
) chk;
