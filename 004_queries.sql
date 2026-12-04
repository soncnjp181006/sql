-- Bộ 49 câu truy vấn nghiệp vụ, phân quyền, kiểm soát & phủ field cho toàn bộ 36 bảng Hệ thống quản lý nhà hàng (MySQL 8.0)

-- ============================================================================
-- NHÓM 1: NHÂN SỰ, PHÂN QUYỀN, PHÂN CA, CHẤM CÔNG & TÍNH LƯƠNG
-- ============================================================================

-- Q1: Danh sách tài khoản đăng nhập hệ thống (chỉ Admin & Nhân viên; khách hàng không login), vai trò, lương và trạng thái
SELECT
  u.employee_number AS ma_nv,
  u.login AS ten_dang_nhap,
  CONCAT(u.last_name, ' ', u.first_name) AS ho_ten,
  IF(u.is_admin = 1, 'Admin', COALESCE(r.name, 'CHUA_GAN_VAI_TRO')) AS vai_tro,
  r.permissions AS danh_sach_quyen,
  s.name AS ca_mac_dinh,
  u.salary AS luong_gio,
  u.employment_status AS trang_thai_lam_viec,
  IF(u.employment_status = 'active' AND (u.is_admin = 1 OR r.id IS NOT NULL), 'HOP_LE', 'CAN_KIEM_TRA') AS trang_thai_truy_cap,
  CONCAT(uc.last_name, ' ', uc.first_name) AS admin_tao_tai_khoan,
  u.hire_date AS ngay_vao_lam
FROM `v_actor` u
LEFT JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
LEFT JOIN `shift` s ON s.id = u.user_shift AND s.deleted_at IS NULL
LEFT JOIN `v_actor` uc ON uc.id = u.created_by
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
  GREATEST(TIMESTAMPDIFF(MINUTE, ss.start_at, te.clock_in), 0) AS phut_di_muon,
  GREATEST(TIMESTAMPDIFF(MINUTE, te.clock_out, ss.end_at), 0) AS phut_ve_som,
  IFNULL(TIMESTAMPDIFF(MINUTE, te.clock_in, te.clock_out), 0) AS tong_phut_lam,
  te.status AS trang_thai_cham_cong,
  CONCAT(uap.last_name, ' ', uap.first_name) AS nguoi_duyet_cong
FROM `time_entry` te
JOIN `v_actor` u ON u.id = te.`user` AND u.deleted_at IS NULL
LEFT JOIN `user_role` r ON r.id = u.user_role
LEFT JOIN `scheduled_shift` ss ON ss.id = te.scheduled_shift
LEFT JOIN `shift` s ON s.id = ss.shift
LEFT JOIN `v_actor` uas ON uas.id = ss.created_by
LEFT JOIN `v_actor` uap ON uap.id = te.approved_by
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
JOIN `v_actor` u ON u.id = ss.`user` AND u.deleted_at IS NULL
LEFT JOIN `user_role` r ON r.id = u.user_role
LEFT JOIN `shift` s ON s.id = ss.shift
LEFT JOIN `v_actor` uas ON uas.id = ss.created_by
LEFT JOIN `time_entry` te ON te.scheduled_shift = ss.id
WHERE te.id IS NULL
ORDER BY ngay_lam, ma_nv;

-- ============================================================================
-- NHÓM 2: KHU VỰC, BÀN ĂN & KHÁCH HÀNG KHÔNG LOGIN
-- ============================================================================

-- Q3: Sơ đồ bàn theo từng khu vực, phục vụ phụ trách, mã QR và đơn mở
SELECT
  f.name AS khu_vuc,
  ft.name AS ban,
  ft.number AS so_ban,
  ft.capacity AS suc_chua,
  IF(COUNT(o.id) > 0, 'occupied', 'available') AS trang_thai_ban,
  ft.qr_token AS ma_qr_ban,
  CONCAT(uw.last_name, ' ', uw.first_name) AS phuc_vu_phu_trach_ban,
  COUNT(o.id) AS so_don_dang_mo,
  GROUP_CONCAT(DISTINCT o.order_number ORDER BY o.created_at SEPARATOR ', ') AS don_dang_mo,
  GROUP_CONCAT(DISTINCT o.order_source ORDER BY o.created_at SEPARATOR ', ') AS nguon_don_dang_mo,
  COALESCE(SUM(o.covers), 0) AS tong_so_khach_hien_tai
FROM `floor_table` ft
JOIN `floor` f ON f.id = ft.`floor` AND f.deleted_at IS NULL
LEFT JOIN `v_actor` uw ON uw.id = ft.assigned_waiter
LEFT JOIN `order` o ON o.`table` = ft.id AND o.status = 'open' AND o.deleted_at IS NULL
WHERE ft.deleted_at IS NULL
GROUP BY
  f.priority, f.name, ft.priority, ft.id, ft.name, ft.number,
  ft.capacity, ft.qr_token, phuc_vu_phu_trach_ban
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
LEFT JOIN `v_actor` uc ON uc.id = mi.created_by
LEFT JOIN `v_actor` uu ON uu.id = mi.updated_by
LEFT JOIN (
  SELECT mir.menu_item,
    ROUND(SUM(mir.quantity / COALESCE(iu.base_factor, 1) * ii.average_price), 0) AS gia_von_dinh_luong
  FROM `menu_item_recipe` mir
  JOIN `inventory_item` ii ON ii.id = mir.item
  LEFT JOIN `inventory_uom` iu ON iu.id = ii.uom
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
LEFT JOIN `v_actor` uc ON uc.id = m.created_by
LEFT JOIN `v_actor` uu ON uu.id = mmi.updated_by
WHERE m.active = 1 AND mmi.active = 1 AND mi.is_available = 1
ORDER BY m.name, mi.priority;

-- Q7: Cấu hình nhóm tùy chọn / topping gắn với từng món ăn
SELECT
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  mg.name AS nhom_tuy_chon,
  IF(mg.min_select > 0, 1, 0) AS bat_buoc_chon,
  mg.min_select AS chon_toi_thieu,
  mg.max_select AS chon_toi_da,
  md.name AS tuy_chon_cu_the,
  md.price AS gia_cong_them,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_cau_hinh
FROM `menu_item_modifier_group` mimg
JOIN `menu_item` mi ON mi.id = mimg.menu_item AND mi.deleted_at IS NULL
JOIN `modifier_group` mg ON mg.id = mimg.modifier_group AND mg.deleted_at IS NULL
JOIN `modifier` md ON md.modifier_group = mg.id AND md.deleted_at IS NULL
LEFT JOIN `v_actor` uc ON uc.id = mimg.created_by
ORDER BY mi.priority, mimg.priority, md.price;

-- Q8: Định lượng nguyên liệu và chi phí ước tính cho từng món ăn kèm người lập/cập nhật công thức
SELECT
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  ii.code AS ma_nl,
  ii.name AS nguyen_lieu,
  mir.quantity AS dinh_luong,
  u.code AS dvt,
  COALESCE(u.base_factor, 1) AS he_so_quy_doi,
  ROUND(mir.quantity / COALESCE(u.base_factor, 1) * ii.average_price, 0) AS chi_phi_uoc_tinh,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_lap_dinh_luong,
  CONCAT(uu.last_name, ' ', uu.first_name) AS nguoi_duyet_cap_nhat
FROM `menu_item_recipe` mir
JOIN `menu_item` mi ON mi.id = mir.menu_item AND mi.deleted_at IS NULL
JOIN `inventory_item` ii ON ii.id = mir.item
LEFT JOIN `inventory_uom` u ON u.id = ii.uom
LEFT JOIN `v_actor` uc ON uc.id = mir.created_by
LEFT JOIN `v_actor` uu ON uu.id = mir.updated_by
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
  -- Hoàn tiền làm giảm cả giá trị đơn lẫn tiền đã thu; phần còn lại mới là công nợ thực tế.
  IF(
    o.status = 'voided',
    0,
    GREATEST(
      0,
      (COALESCE(item_sum.tien_mon, 0) + COALESCE(mod_sum.tien_topping, 0) + o.service_charge
        - COALESCE(ref_sum.da_hoan_tien, 0))
        - GREATEST(COALESCE(pay_sum.da_thanh_toan, 0) - COALESCE(ref_sum.da_hoan_tien, 0), 0)
    )
  ) AS con_phai_thu,
  IF(
    o.status = 'voided',
    0,
    GREATEST(
      0,
      GREATEST(COALESCE(pay_sum.da_thanh_toan, 0) - COALESCE(ref_sum.da_hoan_tien, 0), 0)
        - (COALESCE(item_sum.tien_mon, 0) + COALESCE(mod_sum.tien_topping, 0) + o.service_charge
          - COALESCE(ref_sum.da_hoan_tien, 0))
    )
  ) AS khach_tra_thua
FROM `order` o
LEFT JOIN `customer` cust ON cust.id = o.`customer`
LEFT JOIN `floor_table` ft ON ft.id = o.`table`
LEFT JOIN `order_type` ot ON ot.id = o.order_type
LEFT JOIN (
  SELECT oi.`order`,
    SUM(
      CASE
        WHEN oi.kitchen_status = 'cancelled' THEN 0
        WHEN fo.`order` IS NOT NULL THEN 0
        ELSE oi.quantity * oi.price
      END
    ) AS tien_mon
  FROM `order_item` oi
  LEFT JOIN (
    SELECT `order`, COUNT(*) AS so_phieu_huy
    FROM `order_void`
    WHERE order_item IS NULL
    GROUP BY `order`
  ) fo ON fo.`order` = oi.`order`
  WHERE oi.deleted_at IS NULL
  GROUP BY oi.`order`
) item_sum ON item_sum.`order` = o.id
LEFT JOIN (
  SELECT oi2.`order`,
    SUM(
      CASE WHEN oi2.quantity > 0 THEN oim.price ELSE 0 END
    ) AS tien_topping
  FROM `order_item_modifier` oim
  JOIN `order_item` oi2 ON oi2.id = oim.order_item
  LEFT JOIN (
    SELECT `order`
    FROM `order_void`
    WHERE order_item IS NULL
    GROUP BY `order`
  ) fo ON fo.`order` = oi2.`order`
  WHERE oi2.deleted_at IS NULL
    AND oi2.kitchen_status <> 'cancelled'
    AND fo.`order` IS NULL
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
LEFT JOIN `v_actor` uprep ON uprep.id = oi.prepared_by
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
LEFT JOIN `v_actor` ucr ON ucr.id = o.created_by
LEFT JOIN `v_actor` uw ON uw.id = o.waiter
LEFT JOIN `order_item` oi ON oi.`order` = o.id AND oi.deleted_at IS NULL
LEFT JOIN `menu` m ON m.id = oi.menu
LEFT JOIN `menu_item` mi ON mi.id = oi.item
LEFT JOIN `v_actor` uoi ON uoi.id = oi.created_by
LEFT JOIN `v_actor` uprep ON uprep.id = oi.prepared_by
LEFT JOIN `v_actor` userv ON userv.id = oi.served_by
LEFT JOIN (
  SELECT
    op.`order`,
    GROUP_CONCAT(DISTINCT pt.name ORDER BY op.paid_at SEPARATOR ', ') AS hinh_thuc_thanh_toan,
    SUM(CASE WHEN op.status = 'paid' THEN op.amount ELSE 0 END) AS tong_da_thu_don,
    MAX(cust_pay.name) AS nguoi_thanh_toan,
    MAX(cust_pay.phone) AS sdt_nguoi_thanh_toan,
    GROUP_CONCAT(DISTINCT CONCAT(upaycr.last_name, ' ', upaycr.first_name) SEPARATOR ', ') AS nguoi_tao_thanh_toan,
    GROUP_CONCAT(DISTINCT CONCAT(urec.last_name, ' ', urec.first_name) SEPARATOR ', ') AS thu_ngan_nhan_tien,
    MAX(op.paid_at) AS thoi_gian_thanh_toan
  FROM `order_payment` op
  LEFT JOIN `customer` cust_pay ON cust_pay.id = op.`customer`
  LEFT JOIN `payment_type` pt ON pt.id = op.payment_type
  LEFT JOIN `v_actor` upaycr ON upaycr.id = op.created_by
  LEFT JOIN `v_actor` urec ON urec.id = op.received_by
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
LEFT JOIN `v_actor` uv ON uv.id = ov.voided_by
LEFT JOIN `v_actor` ua ON ua.id = ov.approved_by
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
LEFT JOIN `v_actor` uc ON uc.id = rf.created_by
LEFT JOIN `v_actor` ua ON ua.id = rf.approved_by
ORDER BY rf.created_at;

-- Q14: Doanh thu và hoàn tiền theo từng hình thức thanh toán (lọc chặt đơn hợp lệ chưa hủy)
SELECT
  pt.name AS hinh_thuc_thanh_toan,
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
  ii.opening_stock AS ton_dau_ky,
  ii.stock_quantity AS ton_hien_tai,
  (COALESCE(ii.opening_stock, 0) + COALESCE(pur.tong_nhap, 0) - COALESCE(iss.tong_xuat, 0)) AS ton_theo_chung_tu,
  ROUND(ii.stock_quantity - (COALESCE(ii.opening_stock, 0) + COALESCE(pur.tong_nhap, 0) - COALESCE(iss.tong_xuat, 0)), 4) AS chenh_lech_kiem_ke,
  IF(ABS(ii.stock_quantity - (COALESCE(ii.opening_stock, 0) + COALESCE(pur.tong_nhap, 0) - COALESCE(iss.tong_xuat, 0))) > 0.001, 'LECH_TON', 'KHOP') AS trang_thai_doi_soat,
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
  COALESCE(SUM(CASE WHEN ip.status = 'posted' THEN ipi.quantity * ipi.unit_price ELSE 0 END), 0) AS tong_gia_tri_nhap,
  GROUP_CONCAT(DISTINCT CONCAT(uc.last_name, ' ', uc.first_name) SEPARATOR ', ') AS nguoi_lap_phieu,
  GROUP_CONCAT(DISTINCT CONCAT(ua.last_name, ' ', ua.first_name) SEPARATOR ', ') AS nguoi_duyet_nhap
FROM `inventory_purchase` ip
JOIN `inventory_supplier` s ON s.id = ip.supplier
JOIN `inventory_purchase_item` ipi ON ipi.purchase = ip.id
LEFT JOIN `v_actor` uc ON uc.id = ip.created_by
LEFT JOIN `v_actor` ua ON ua.id = ip.approved_by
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
LEFT JOIN `v_actor` uc ON uc.id = iss.created_by
LEFT JOIN `v_actor` ua ON ua.id = iss.approved_by
ORDER BY iss.created_at, isi.id;

-- ============================================================================
-- NHÓM 6: KẾT CA, BÀN GIAO CA & BẢNG TÍNH LƯƠNG
-- ============================================================================

-- Q19: Danh sách phiếu kết ca (chỉ ghi nhận ca & người thực hiện, không báo cáo doanh thu/chênh lệch)
SELECT
  dc.id AS ma_ket_ca,
  s.name AS ca_lam,
  dc.date_from AS tu_thoi_diem,
  dc.date_to AS den_thoi_diem,
  CONCAT(uo.last_name, ' ', uo.first_name) AS nguoi_mo_ca,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_ket_ca,
  CONCAT(ua.last_name, ' ', ua.first_name) AS nguoi_duyet_ca,
  dc.status AS trang_thai_ket_ca,
  dc.notes AS ghi_chu,
  dc.closed_at AS thoi_gian_chot
FROM `day_closing` dc
LEFT JOIN `scheduled_shift` ss ON ss.id = dc.scheduled_shift
LEFT JOIN `shift` s ON s.id = ss.shift
LEFT JOIN `v_actor` uo ON uo.id = dc.opened_by
LEFT JOIN `v_actor` uc ON uc.id = dc.closed_by
LEFT JOIN `v_actor` ua ON ua.id = dc.approved_by
ORDER BY dc.date_from;

-- Q20: Bảng tính lương nhân viên theo công thức: ca x số giờ làm việc x lương (không lương thưởng)
-- Công thức: tong_luong = ROUND(SUM(he_so_ca * (phút làm thực tế / 60) * user.salary), 0)
SELECT
  u.employee_number AS ma_nv,
  CONCAT(u.last_name, ' ', u.first_name) AS ho_ten,
  r.name AS vai_tro,
  DATE_FORMAT(ky.tu_ngay, '%Y-%m') AS ky_luong,
  ky.tu_ngay AS ky_tu_ngay,
  ky.den_ngay AS ky_den_ngay,
  u.salary AS luong_gio,
  COUNT(CASE WHEN te.status = 'approved' THEN 1 END) AS so_ca_duyet,
  COUNT(CASE WHEN te.status IN ('open', 'pending_approval') THEN 1 END) AS so_ca_chua_duyet,
  COALESCE(SUM(CASE WHEN te.status = 'approved' THEN IFNULL(TIMESTAMPDIFF(MINUTE, te.clock_in, te.clock_out), 0) ELSE 0 END), 0) AS tong_phut_lam,
  ROUND(COALESCE(SUM(CASE WHEN te.status = 'approved' THEN IFNULL(TIMESTAMPDIFF(MINUTE, te.clock_in, te.clock_out), 0) ELSE 0 END), 0) / 60, 2) AS tong_gio_lam,
  ROUND(
    COALESCE(
      SUM(
        CASE
          WHEN te.status = 'approved'
            THEN COALESCE(s.salary_multiplier, 1) * (IFNULL(TIMESTAMPDIFF(MINUTE, te.clock_in, te.clock_out), 0) / 60) * u.salary
          ELSE 0
        END
      ),
      0
    ),
    0
  ) AS tong_luong
FROM `v_actor` u
JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
CROSS JOIN (
  -- Kỳ lương = tháng của lần chấm công gần nhất; đổi điều kiện này nếu muốn truyền kỳ từ ứng dụng.
  SELECT DATE_FORMAT(MAX(clock_in), '%Y-%m-01') AS tu_ngay,
         LAST_DAY(MAX(clock_in)) AS den_ngay
  FROM `time_entry`
) ky
LEFT JOIN `time_entry` te
  ON te.`user` = u.id
 AND te.clock_in >= ky.tu_ngay
 AND te.clock_in < DATE_ADD(ky.den_ngay, INTERVAL 1 DAY)
LEFT JOIN `scheduled_shift` ss ON ss.id = te.scheduled_shift
LEFT JOIN `shift` s ON s.id = ss.shift
WHERE u.deleted_at IS NULL
GROUP BY u.id, u.employee_number, u.last_name, u.first_name, r.name, u.salary, ky.tu_ngay, ky.den_ngay
ORDER BY u.employee_number;

-- ============================================================================
-- NHÓM 7: BÁO CÁO MỞ RỘNG & KIỂM SOÁT VẬN HÀNH / RỦI RO (Q21 - Q28)
-- ============================================================================

-- Q21: Thống kê đơn và doanh thu ròng theo ngày tạo đơn, loại đơn và nguồn đơn (không phải ngày thực thu)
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
WHERE o.deleted_at IS NULL AND o.status IN ('completed', 'refunded')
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
    SELECT oi.`order`,
    SUM(
      CASE
        WHEN oi.kitchen_status = 'cancelled' THEN 0
        WHEN fo.`order` IS NOT NULL THEN 0
          ELSE oi.quantity * oi.price
      END
    ) AS tien_mon
  FROM `order_item` oi
  LEFT JOIN (
    SELECT `order`, COUNT(*) AS so_phieu_huy
    FROM `order_void`
    WHERE order_item IS NULL
    GROUP BY `order`
  ) fo ON fo.`order` = oi.`order`
  WHERE oi.deleted_at IS NULL
  GROUP BY oi.`order`
) item_sum ON item_sum.`order` = o.id
LEFT JOIN (
  SELECT oi2.`order`,
    SUM(
        CASE WHEN oi2.quantity > 0 THEN oim.price ELSE 0 END
    ) AS tien_topping
  FROM `order_item_modifier` oim
  JOIN `order_item` oi2 ON oi2.id = oim.order_item
  LEFT JOIN (
    SELECT `order`
    FROM `order_void`
    WHERE order_item IS NULL
    GROUP BY `order`
  ) fo ON fo.`order` = oi2.`order`
  WHERE oi2.deleted_at IS NULL
    AND oi2.kitchen_status <> 'cancelled'
    AND fo.`order` IS NULL
  GROUP BY oi2.`order`
) mod_sum ON mod_sum.`order` = o.id
LEFT JOIN (
  SELECT `order`, SUM(amount) AS da_thu
  FROM `order_payment`
  WHERE status = 'paid'
  GROUP BY `order`
) pay_sum ON pay_sum.`order` = o.id
WHERE o.deleted_at IS NULL
  AND o.status <> 'voided'
  AND (
    o.status = 'open'
    OR (ot.id IN ('ot-delivery', 'ot-takeaway') AND o.status NOT IN ('completed', 'refunded'))
  )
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
  COALESCE(rc.gia_von_dinh_luong, 0) AS gia_von_dinh_luong,
  COALESCE(rc.gia_von_dinh_luong, mi.cost) AS gia_von_ap_dung,
  IF(COALESCE(mir_cnt.so_nguyen_lieu, 0) = 0, 'CHUA_CO_CONG_THUC', 'DA_CO_CONG_THUC') AS trang_thai_dinh_luong,
  IF(COALESCE(mmi_cnt.so_thuc_don, 0) = 0, 'CHUA_GAN_THUC_DON', 'DA_GAN_THUC_DON') AS trang_thai_thuc_don,
  IF(mi.price <= COALESCE(rc.gia_von_dinh_luong, mi.cost), 'CANH_BAO_LO', 'CO_LAI') AS kiem_tra_gia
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
LEFT JOIN (
  SELECT mir.menu_item,
    ROUND(SUM(mir.quantity / COALESCE(u.base_factor, 1) * ii.average_price), 0) AS gia_von_dinh_luong
  FROM `menu_item_recipe` mir
  JOIN `inventory_item` ii ON ii.id = mir.item
  LEFT JOIN `inventory_uom` u ON u.id = ii.uom
  GROUP BY mir.menu_item
) rc ON rc.menu_item = mi.id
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
FROM `v_actor` u
JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
LEFT JOIN (
  SELECT created_by, COUNT(*) AS so_don_tao
  FROM `order`
  WHERE created_by IS NOT NULL AND deleted_at IS NULL AND status <> 'voided'
  GROUP BY created_by
) ord_st ON ord_st.created_by = u.id
LEFT JOIN (
  SELECT oi.prepared_by, COUNT(*) AS so_mon_che_bien
  FROM `order_item` oi
  JOIN `order` o ON o.id = oi.`order` AND o.deleted_at IS NULL AND o.status <> 'voided'
  WHERE oi.prepared_by IS NOT NULL AND oi.deleted_at IS NULL AND oi.kitchen_status <> 'cancelled'
  GROUP BY oi.prepared_by
) prep_st ON prep_st.prepared_by = u.id
LEFT JOIN (
  SELECT oi.served_by, COUNT(*) AS so_mon_phuc_vu
  FROM `order_item` oi
  JOIN `order` o ON o.id = oi.`order` AND o.deleted_at IS NULL AND o.status <> 'voided'
  WHERE oi.served_by IS NOT NULL AND oi.deleted_at IS NULL AND oi.kitchen_status <> 'cancelled'
  GROUP BY oi.served_by
) srv_st ON srv_st.served_by = u.id
LEFT JOIN (
  SELECT op.received_by, SUM(op.amount) AS tong_tien_da_thu
  FROM `order_payment` op
  JOIN `order` o ON o.id = op.`order` AND o.deleted_at IS NULL AND o.status <> 'voided'
  WHERE op.status = 'paid' AND op.received_by IS NOT NULL
  GROUP BY op.received_by
) pay_st ON pay_st.received_by = u.id
LEFT JOIN (
  SELECT ov.voided_by, COUNT(*) AS so_lan_huy
  FROM `order_void` ov
  JOIN `order` o ON o.id = ov.`order` AND o.deleted_at IS NULL
  WHERE ov.voided_by IS NOT NULL
  GROUP BY ov.voided_by
) void_st ON void_st.voided_by = u.id
WHERE u.deleted_at IS NULL
ORDER BY u.employee_number;

-- Q27: Báo cáo kiểm soát thất thoát (tổng hợp hủy món/đơn, hoàn tiền khách & xuất hủy kho `waste`)
SELECT
  'Huy mon / Huy don' AS nhom_that_thoat,
  COUNT(ov.id) AS so_phieu,
  COALESCE(SUM(
    CASE
      WHEN ov.order_item IS NULL THEN (
        SELECT COALESCE(SUM(oi2.quantity * oi2.price), 0)
        FROM `order_item` oi2
        WHERE oi2.`order` = ov.`order`
          AND oi2.deleted_at IS NULL
          AND oi2.kitchen_status <> 'cancelled'
      )
      ELSE ov.quantity * COALESCE(oi.price, 0)
    END
  ), 0) AS tong_gia_tri
FROM `order_void` ov
JOIN `order` o ON o.id = ov.`order` AND o.deleted_at IS NULL
LEFT JOIN `order_item` oi ON oi.id = ov.order_item
UNION ALL
SELECT
  'Hoan tien khach hang' AS nhom_that_thoat,
  COUNT(rf.id) AS so_phieu,
  COALESCE(SUM(rf.amount), 0) AS tong_gia_tri
FROM `order_refund` rf
JOIN `order` o ON o.id = rf.`order` AND o.deleted_at IS NULL AND o.status <> 'voided'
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
          COALESCE(ii.opening_stock, 0)
            + COALESCE((SELECT SUM(pi.quantity) FROM `inventory_purchase_item` pi JOIN `inventory_purchase` p ON p.id = pi.purchase WHERE pi.item = ii.id AND p.status = 'posted'), 0)
            - COALESCE((SELECT SUM(isi.quantity) FROM `inventory_issue_item` isi JOIN `inventory_issue` iss ON iss.id = isi.issue WHERE isi.item = ii.id AND iss.status = 'posted'), 0) AS expected_stock
        FROM `inventory_item` ii
        HAVING ABS(ii.stock_quantity - expected_stock) > 0.001
      ) bad_inv
    ) AS so_loi
) chk;


-- ============================================================================
-- NHÓM 8: TRUY VẤN THEO VAI TRÒ (RBAC) & PHỦ ĐẦY ĐỦ FIELD (Q29 - Q39)
-- ============================================================================

-- Q29: Ma trận vai trò - quyền - nhân sự (mô tả role, quyền JSON, số tài khoản, ca mặc định, khoảng lương)
SELECT
  r.id AS ma_role,
  r.name AS vai_tro,
  r.description AS mo_ta,
  COUNT(DISTINCT j.permission) AS so_quyen,
  GROUP_CONCAT(DISTINCT j.permission ORDER BY j.permission SEPARATOR ', ') AS danh_sach_quyen,
  COUNT(DISTINCT u.id) AS so_tai_khoan,
  COUNT(DISTINCT CASE WHEN u.employment_status = 'active' THEN u.id END) AS so_dang_lam,
  GROUP_CONCAT(DISTINCT s.name ORDER BY s.name SEPARATOR ', ') AS ca_mac_dinh,
  MIN(u.salary) AS luong_thap_nhat,
  MAX(u.salary) AS luong_cao_nhat
FROM `user_role` r
LEFT JOIN JSON_TABLE(r.permissions, '$[*]' COLUMNS (permission VARCHAR(100) PATH '$')) j ON TRUE
LEFT JOIN `v_actor` u ON u.user_role = r.id AND u.deleted_at IS NULL
LEFT JOIN `shift` s ON s.id = u.user_shift AND s.deleted_at IS NULL
WHERE r.deleted_at IS NULL
GROUP BY r.id, r.name, r.description
ORDER BY so_quyen DESC, r.name;

-- Q30: Admin — hồ sơ tài khoản & nhân sự đầy đủ (giới tính, ngày sinh, địa chỉ, lương, trạng thái, dấu vết tạo/cập nhật)
SELECT
  u.employee_number AS ma_nv,
  u.login AS ten_dang_nhap,
  CONCAT(u.last_name, ' ', u.first_name) AS ho_ten,
  u.gender AS gioi_tinh,
  u.date_of_birth AS ngay_sinh,
  u.phone AS so_dien_thoai,
  u.email,
  u.address AS dia_chi,
  r.name AS vai_tro,
  r.description AS mo_ta_vai_tro,
  s.name AS ca_mac_dinh,
  s.start_time AS ca_bat_dau,
  s.end_time AS ca_ket_thuc,
  s.ends_next_day AS ca_qua_ngay,
  u.hire_date AS ngay_vao_lam,
  u.salary AS luong_gio,
  u.employment_status AS trang_thai_lam_viec,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_tao_tai_khoan,
  LENGTH(u.password) AS do_dai_mat_khau,
  u.password REGEXP '^[0-9a-f]{64}$' AS mat_khau_sha256,
  u.row_created_at AS tao_luc,
  u.row_updated_at AS cap_nhat_luc
FROM `v_actor` u
LEFT JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
LEFT JOIN `shift` s ON s.id = u.user_shift AND s.deleted_at IS NULL
LEFT JOIN `v_actor` uc ON uc.id = u.created_by
WHERE u.deleted_at IS NULL
ORDER BY r.id, u.employee_number;

-- Q31: Quản lý — theo dõi hồ sơ phê duyệt (chấm công, hủy món, hoàn tiền, nhập kho, xuất kho, kết ca)
SELECT
  'CHAM_CONG' AS loai_ho_so,
  te.id AS ma_ho_so,
  CONCAT(u.last_name, ' ', u.first_name) AS doi_tuong,
  te.clock_in AS thoi_diem,
  NULL AS so_tien,
  te.status AS trang_thai,
  NULL AS nguoi_tao,
  CONCAT(ua.last_name, ' ', ua.first_name) AS nguoi_duyet
FROM `time_entry` te
JOIN `v_actor` u ON u.id = te.`user`
LEFT JOIN `v_actor` ua ON ua.id = te.approved_by
UNION ALL
SELECT
  'HUY_MON',
  ov.id,
  o.order_number,
  ov.created_at,
  COALESCE(ov.quantity * oi.price, 0),
  IF(ov.approved_by IS NULL, 'CHO_DUYET', 'DA_DUYET'),
  CONCAT(uv.last_name, ' ', uv.first_name),
  CONCAT(ua.last_name, ' ', ua.first_name)
FROM `order_void` ov
JOIN `order` o ON o.id = ov.`order` AND o.deleted_at IS NULL
LEFT JOIN `order_item` oi ON oi.id = ov.order_item
LEFT JOIN `v_actor` uv ON uv.id = ov.voided_by
LEFT JOIN `v_actor` ua ON ua.id = ov.approved_by
UNION ALL
SELECT
  'HOAN_TIEN',
  rf.id,
  o.order_number,
  rf.created_at,
  rf.amount,
  IF(rf.approved_by IS NULL, 'CHO_DUYET', 'DA_DUYET'),
  CONCAT(uc.last_name, ' ', uc.first_name),
  CONCAT(ua.last_name, ' ', ua.first_name)
FROM `order_refund` rf
JOIN `order` o ON o.id = rf.`order` AND o.deleted_at IS NULL
LEFT JOIN `v_actor` uc ON uc.id = rf.created_by
LEFT JOIN `v_actor` ua ON ua.id = rf.approved_by
UNION ALL
SELECT
  'NHAP_KHO',
  ip.id,
  ip.invoice_number,
  ip.created_at,
  COALESCE((SELECT SUM(ipt.quantity * ipt.unit_price) FROM `inventory_purchase_item` ipt WHERE ipt.purchase = ip.id), 0),
  ip.status,
  CONCAT(uc.last_name, ' ', uc.first_name),
  CONCAT(ua.last_name, ' ', ua.first_name)
FROM `inventory_purchase` ip
LEFT JOIN `v_actor` uc ON uc.id = ip.created_by
LEFT JOIN `v_actor` ua ON ua.id = ip.approved_by
UNION ALL
SELECT
  'XUAT_KHO',
  iss.id,
  iss.issue_number,
  iss.created_at,
  COALESCE((SELECT SUM(isi.quantity * isi.unit_cost) FROM `inventory_issue_item` isi WHERE isi.issue = iss.id), 0),
  iss.status,
  CONCAT(uc.last_name, ' ', uc.first_name),
  CONCAT(ua.last_name, ' ', ua.first_name)
FROM `inventory_issue` iss
LEFT JOIN `v_actor` uc ON uc.id = iss.created_by
LEFT JOIN `v_actor` ua ON ua.id = iss.approved_by
UNION ALL
SELECT
  'KET_CA',
  dc.id,
  dc.id,
  dc.date_from,
  NULL,
  dc.status,
  CONCAT(uc.last_name, ' ', uc.first_name),
  CONCAT(ua.last_name, ' ', ua.first_name)
FROM `day_closing` dc
LEFT JOIN `v_actor` uc ON uc.id = dc.closed_by
LEFT JOIN `v_actor` ua ON ua.id = dc.approved_by
ORDER BY thoi_diem;

-- Q32: Cấu hình ca & lịch phân ca đầy đủ (giờ ca, qua ngày, hệ số lương, giờ bắt đầu/kết thúc, ghi chú, chấm công)
SELECT
  s.name AS ca_lam,
  s.start_time AS gio_bat_dau,
  s.end_time AS gio_ket_thuc,
  s.ends_next_day AS qua_ngay,
  s.salary_multiplier AS he_so_luong,
  ss.work_date AS ngay_lam,
  ss.start_at AS bat_dau_thuc_te,
  ss.end_at AS ket_thuc_thuc_te,
  ss.status AS trang_thai_lich,
  ss.notes AS ghi_chu_lich,
  u.employee_number AS ma_nv,
  CONCAT(u.last_name, ' ', u.first_name) AS nhan_vien,
  r.name AS vai_tro,
  te.clock_in AS gio_vao,
  te.clock_out AS gio_ra,
  GREATEST(TIMESTAMPDIFF(MINUTE, ss.start_at, te.clock_in), 0) AS phut_di_muon,
  GREATEST(TIMESTAMPDIFF(MINUTE, te.clock_out, ss.end_at), 0) AS phut_ve_som,
  IFNULL(TIMESTAMPDIFF(MINUTE, te.clock_in, te.clock_out), 0) AS phut_lam,
  te.status AS trang_thai_cham_cong,
  te.notes AS ghi_chu_cham_cong,
  CONCAT(ua.last_name, ' ', ua.first_name) AS nguoi_duyet_cong,
  ss.row_created_at AS lich_tao_luc,
  ss.row_updated_at AS lich_cap_nhat_luc,
  te.row_created_at AS cong_tao_luc,
  te.row_updated_at AS cong_cap_nhat_luc
FROM `scheduled_shift` ss
JOIN `shift` s ON s.id = ss.shift
JOIN `v_actor` u ON u.id = ss.`user` AND u.deleted_at IS NULL
LEFT JOIN `user_role` r ON r.id = u.user_role
LEFT JOIN `time_entry` te ON te.scheduled_shift = ss.id
LEFT JOIN `v_actor` ua ON ua.id = te.approved_by
ORDER BY ss.work_date, s.start_time;

-- Q33: Thu ngân — đơn, hình thức thu, người thu, hoàn tiền và ghi chú kết ca
SELECT
  o.order_number AS ma_don,
  o.status AS trang_thai_don,
  o.order_source AS nguon_don,
  ot.name AS loai_don,
  ot.allow_service_charges AS cho_phep_phu_thu,
  o.covers AS so_khach,
  o.customer_type AS loai_khach,
  COALESCE(c.name, o.customer_name) AS khach_hang,
  COALESCE(c.phone, o.customer_phone) AS sdt_khach,
  o.service_charge AS phu_thu,
  o.notes AS ghi_chu_don,
  o.created_at AS tao_luc,
  o.completed_at AS hoan_tat_luc,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_tao_don,
  CONCAT(urec.last_name, ' ', urec.first_name) AS thu_ngan,
  pt.name AS hinh_thuc_thu,
  op.amount AS so_tien_thu,
  op.status AS trang_thai_thu,
  op.comments AS ghi_chu_thu,
  op.paid_at AS thoi_diem_thu,
  rf.amount AS so_tien_hoan,
  rf.reason AS ly_do_hoan,
  dc.notes AS ghi_chu_ket_ca,
  o.row_created_at AS don_tao_luc,
  o.row_updated_at AS don_cap_nhat_luc
FROM `order` o
LEFT JOIN `order_type` ot ON ot.id = o.order_type
LEFT JOIN `customer` c ON c.id = o.`customer`
LEFT JOIN `v_actor` uc ON uc.id = o.created_by
LEFT JOIN `order_payment` op ON op.`order` = o.id
LEFT JOIN `v_actor` urec ON urec.id = op.received_by
LEFT JOIN `payment_type` pt ON pt.id = op.payment_type
LEFT JOIN `order_refund` rf ON rf.`order` = o.id
LEFT JOIN `day_closing` dc ON dc.id = op.day_closing
WHERE o.deleted_at IS NULL
ORDER BY o.created_at, op.paid_at;

-- Q34: Phục vụ — sơ đồ bàn, đơn đang phục vụ, món, tùy chọn và trạng thái ra món
SELECT
  f.name AS khu_vuc,
  f.priority AS uu_tien_khu_vuc,
  ft.name AS ban,
  ft.number AS so_ban,
  ft.capacity AS suc_chua,
  IF(EXISTS (SELECT 1 FROM `order` o2 WHERE o2.`table` = ft.id AND o2.status = 'open' AND o2.deleted_at IS NULL), 'occupied', 'available') AS trang_thai_ban,
  ft.qr_token AS ma_qr,
  ft.priority AS uu_tien_ban,
  CONCAT(uw.last_name, ' ', uw.first_name) AS phuc_vu_phu_trach,
  o.order_number AS ma_don,
  o.order_source AS nguon_don,
  o.covers AS so_khach,
  o.customer_type AS loai_khach,
  COALESCE(c.name, o.customer_name) AS khach_hang,
  o.notes AS ghi_chu_don,
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  oi.quantity AS so_luong,
  oi.price AS don_gia,
  oi.kitchen_status AS trang_thai_bep,
  oi.comments AS ghi_chu_mon,
  oi.completed_at AS ra_mon_luc,
  COALESCE(GROUP_CONCAT(md.name ORDER BY md.id SEPARATOR ', '), '') AS tuy_chon_kem,
  oi.row_created_at AS mon_tao_luc,
  oi.row_updated_at AS mon_cap_nhat_luc
FROM `floor_table` ft
JOIN `floor` f ON f.id = ft.`floor` AND f.deleted_at IS NULL
LEFT JOIN `v_actor` uw ON uw.id = ft.assigned_waiter
LEFT JOIN `order` o ON o.`table` = ft.id AND o.deleted_at IS NULL
LEFT JOIN `customer` c ON c.id = o.`customer`
LEFT JOIN `order_item` oi ON oi.`order` = o.id AND oi.deleted_at IS NULL
LEFT JOIN `menu_item` mi ON mi.id = oi.item
LEFT JOIN `order_item_modifier` oim ON oim.order_item = oi.id
LEFT JOIN `modifier` md ON md.id = oim.modifier
WHERE ft.deleted_at IS NULL
GROUP BY
  f.name, f.priority, ft.id, ft.name, ft.number, ft.capacity, ft.qr_token,
  ft.priority, phuc_vu_phu_trach, o.id, o.order_number, o.order_source, o.covers,
  o.customer_type, c.name, o.customer_name, o.notes, mi.number, mi.name,
  oi.id, oi.quantity, oi.price, oi.kitchen_status, oi.comments, oi.completed_at,
  oi.row_created_at, oi.row_updated_at
ORDER BY f.priority, ft.priority, o.created_at, oi.id;

-- Q35: Đầu bếp — trạm bếp, món, ảnh, định lượng, đơn vị quy đổi và tồn nguyên liệu
SELECT
  k.name AS tram_bep,
  k.priority AS uu_tien_bep,
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  mi.image_url AS anh_mon,
  mi.is_available AS dang_ban,
  mi.price AS gia_ban,
  mi.cost AS gia_von_tinh,
  mir.quantity AS dinh_luong,
  u.code AS dvt,
  u.name AS ten_dvt,
  u.base_factor AS he_so_quy_doi,
  u.is_active AS dvt_dang_dung,
  ii.code AS ma_nl,
  ii.name AS nguyen_lieu,
  ii.stock_quantity AS ton_kho,
  ii.min_stock AS ton_toi_thieu,
  ii.average_price AS gia_binh_quan,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_lap_dinh_luong
FROM `kitchen` k
JOIN `menu_item` mi ON mi.kitchen = k.id AND mi.deleted_at IS NULL
LEFT JOIN `menu_item_recipe` mir ON mir.menu_item = mi.id
LEFT JOIN `inventory_item` ii ON ii.id = mir.item
LEFT JOIN `inventory_uom` u ON u.id = ii.uom
LEFT JOIN `v_actor` uc ON uc.id = mir.created_by
WHERE k.deleted_at IS NULL
ORDER BY k.priority, mi.priority, ii.code;

-- Q36: Cấu hình thực đơn — danh mục hiển thị, khung giờ, ảnh món, giá gốc/giá thực đơn, nhóm tùy chọn
SELECT
  c.name AS danh_muc,
  cp.name AS danh_muc_cha,
  c.show_in_menu AS hien_tren_thuc_don,
  c.priority AS uu_tien_danh_muc,
  m.name AS thuc_don,
  m.start_from AS gio_mo,
  m.end_time AS gio_dong,
  m.active AS thuc_don_active,
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  mi.image_url AS anh_mon,
  mi.price AS gia_goc,
  mi.cost AS gia_von_tinh,
  mi.priority AS uu_tien_mon,
  mi.is_available AS dang_ban,
  mmi.price AS gia_theo_thuc_don,
  mmi.active AS mon_active_trong_thuc_don,
  mg.name AS nhom_tuy_chon,
  mg.min_select AS chon_toi_thieu,
  mg.max_select AS chon_toi_da,
  mg.priority AS uu_tien_nhom,
  md.name AS tuy_chon,
  md.price AS gia_tuy_chon,
  IF(mg.min_select > 0, 1, 0) AS bat_buoc,
  mimg.priority AS uu_tien_gan
FROM `menu_item` mi
LEFT JOIN `category` c ON c.id = mi.category AND c.deleted_at IS NULL
LEFT JOIN `category` cp ON cp.id = c.parent AND cp.deleted_at IS NULL
LEFT JOIN `menu_menu_item` mmi ON mmi.menu_item = mi.id
LEFT JOIN `menu` m ON m.id = mmi.menu AND m.deleted_at IS NULL
LEFT JOIN `menu_item_modifier_group` mimg ON mimg.menu_item = mi.id
LEFT JOIN `modifier_group` mg ON mg.id = mimg.modifier_group AND mg.deleted_at IS NULL
LEFT JOIN `modifier` md ON md.modifier_group = mg.id AND md.deleted_at IS NULL
WHERE mi.deleted_at IS NULL
ORDER BY c.priority, mi.priority, m.name, mg.priority, md.price, mmi.price;

-- Q37: Cấu hình kho — nhóm, đơn vị, nhà cung cấp, tồn đầu kỳ, phiếu nhập (đơn giá/tổng tiền/hạn dùng) và phiếu xuất
SELECT
  ic.name AS nhom_nguyen_lieu,
  ic.priority AS uu_tien_nhom,
  u.code AS dvt,
  u.name AS ten_dvt,
  u.base_factor AS he_so_quy_doi,
  u.is_active AS dvt_dang_dung,
  s.name AS nha_cung_cap,
  s.phone AS sdt_ncc,
  s.email AS email_ncc,
  s.address AS dia_chi_ncc,
  ii.code AS ma_nl,
  ii.name AS nguyen_lieu,
  ii.opening_stock AS ton_dau_ky,
  ii.stock_quantity AS ton_hien_tai,
  ii.min_stock AS ton_toi_thieu,
  ii.average_price AS gia_binh_quan,
  ip.invoice_number AS so_hoa_don,
  ip.status AS trang_thai_nhap,
  COALESCE((SELECT SUM(ipt.quantity * ipt.unit_price) FROM `inventory_purchase_item` ipt WHERE ipt.purchase = ip.id), 0) AS tong_tien_nhap,
  ip.comments AS ghi_chu_nhap,
  ip.created_at AS nhap_luc,
  ipi.quantity AS so_luong_nhap,
  ipi.unit_price AS don_gia_nhap,
  (ipi.quantity * ipi.unit_price) AS thanh_tien_nhap,
  ipi.expiry_date AS han_su_dung,
  iss.issue_number AS so_phieu_xuat,
  iss.issue_type AS loai_xuat,
  iss.status AS trang_thai_xuat,
  iss.comments AS ghi_chu_xuat,
  isi.quantity AS so_luong_xuat,
  isi.unit_cost AS don_gia_xuat,
  isi.comments AS ghi_chu_xuat_mon
FROM `inventory_item` ii
LEFT JOIN `inventory_category` ic ON ic.id = ii.category
LEFT JOIN `inventory_uom` u ON u.id = ii.uom
LEFT JOIN `inventory_purchase_item` ipi ON ipi.item = ii.id
LEFT JOIN `inventory_purchase` ip ON ip.id = ipi.purchase
LEFT JOIN `inventory_supplier` s ON s.id = ip.supplier
LEFT JOIN `inventory_issue_item` isi ON isi.item = ii.id
LEFT JOIN `inventory_issue` iss ON iss.id = isi.issue
ORDER BY ic.priority, ii.code, ip.created_at, iss.created_at;

-- Q38: Kiểm tra dấu vết thời gian của cả 36 bảng (row_created_at / row_updated_at)
SELECT 'user_role' AS bang, COUNT(*) AS so_dong, MIN(row_created_at) AS tao_som_nhat, MAX(row_created_at) AS tao_muon_nhat, MAX(row_updated_at) AS cap_nhat_muon_nhat FROM `user_role`
UNION ALL SELECT 'shift', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `shift`
UNION ALL SELECT 'account', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `account`
UNION ALL SELECT 'employee', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `employee`
UNION ALL SELECT 'admin', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `admin`
UNION ALL SELECT 'scheduled_shift', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `scheduled_shift`
UNION ALL SELECT 'time_entry', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `time_entry`
UNION ALL SELECT 'floor', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `floor`
UNION ALL SELECT 'floor_table', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `floor_table`
UNION ALL SELECT 'order_type', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `order_type`
UNION ALL SELECT 'customer', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `customer`
UNION ALL SELECT 'category', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `category`
UNION ALL SELECT 'kitchen', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `kitchen`
UNION ALL SELECT 'menu_item', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `menu_item`
UNION ALL SELECT 'menu', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `menu`
UNION ALL SELECT 'menu_menu_item', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `menu_menu_item`
UNION ALL SELECT 'modifier_group', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `modifier_group`
UNION ALL SELECT 'modifier', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `modifier`
UNION ALL SELECT 'menu_item_modifier_group', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `menu_item_modifier_group`
UNION ALL SELECT 'menu_item_recipe', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `menu_item_recipe`
UNION ALL SELECT 'order', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `order`
UNION ALL SELECT 'order_item', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `order_item`
UNION ALL SELECT 'order_item_modifier', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `order_item_modifier`
UNION ALL SELECT 'payment_type', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `payment_type`
UNION ALL SELECT 'order_payment', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `order_payment`
UNION ALL SELECT 'order_void', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `order_void`
UNION ALL SELECT 'order_refund', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `order_refund`
UNION ALL SELECT 'inventory_category', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `inventory_category`
UNION ALL SELECT 'inventory_uom', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `inventory_uom`
UNION ALL SELECT 'inventory_supplier', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `inventory_supplier`
UNION ALL SELECT 'inventory_item', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `inventory_item`
UNION ALL SELECT 'inventory_purchase', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `inventory_purchase`
UNION ALL SELECT 'inventory_purchase_item', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `inventory_purchase_item`
UNION ALL SELECT 'inventory_issue', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `inventory_issue`
UNION ALL SELECT 'inventory_issue_item', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `inventory_issue_item`
UNION ALL SELECT 'day_closing', COUNT(*), MIN(row_created_at), MAX(row_created_at), MAX(row_updated_at) FROM `day_closing`
ORDER BY bang;

-- Q39: Từ điển dữ liệu — toàn bộ field của 36 bảng (tên, kiểu, NULL, khóa, mặc định, mô tả)
SELECT
  c.table_name AS bang,
  c.ordinal_position AS vi_tri,
  c.column_name AS field,
  c.column_type AS kieu_du_lieu,
  c.is_nullable AS cho_null,
  c.column_key AS loai_khoa,
  c.column_default AS gia_tri_mac_dinh,
  c.extra AS thuoc_tinh,
  c.column_comment AS mo_ta
FROM information_schema.columns c
JOIN information_schema.tables t ON t.table_schema = c.table_schema AND t.table_name = c.table_name AND t.table_type = 'BASE TABLE'
WHERE c.table_schema = DATABASE()
ORDER BY c.table_name, c.ordinal_position;

-- ============================================================================
-- NHÓM 9: PHÂN TÍCH GIỜ CAO ĐIỂM, HAO HỤT BẾP, KỲ KẾT CA, SLA BẾP & XÓA MỀM (Q40 - Q44)
-- ============================================================================

-- Q40: Thống kê khung giờ cao điểm (số đơn, số khách, giá trị đơn hàng & doanh thu ròng theo ngày và giờ)
SELECT
  DATE(o.created_at) AS ngay,
  HOUR(o.created_at) AS gio,
  CONCAT(LPAD(HOUR(o.created_at), 2, '0'), ':00 - ', LPAD(HOUR(o.created_at), 2, '0'), ':59') AS khung_gio,
  COUNT(*) AS so_don_hop_le,
  COALESCE(SUM(o.covers), 0) AS tong_khach,
  ROUND(COALESCE(SUM(COALESCE(ord_val.gia_tri_don, 0) + COALESCE(o.service_charge, 0)), 0), 0) AS tong_gia_tri_goi_mon,
  ROUND(COALESCE(SUM(pay_sum.da_thu), 0), 0) AS tong_da_thu,
  ROUND(COALESCE(SUM(ref_sum.da_hoan), 0), 0) AS tong_da_hoan,
  ROUND(COALESCE(SUM(pay_sum.da_thu), 0) - COALESCE(SUM(ref_sum.da_hoan), 0), 0) AS doanh_thu_rong
FROM `order` o
LEFT JOIN (
  SELECT
    oi.`order`,
    SUM(CASE WHEN oi.kitchen_status <> 'cancelled' THEN oi.quantity * oi.price ELSE 0 END)
      + COALESCE((
          SELECT SUM(oim.price)
          FROM `order_item_modifier` oim
          JOIN `order_item` oi2 ON oi2.id = oim.order_item
          WHERE oi2.`order` = oi.`order` AND oi2.deleted_at IS NULL AND oi2.kitchen_status <> 'cancelled'
        ), 0) AS gia_tri_don
  FROM `order_item` oi
  WHERE oi.deleted_at IS NULL
  GROUP BY oi.`order`
) ord_val ON ord_val.`order` = o.id
LEFT JOIN (
  SELECT `order`, SUM(amount) AS da_thu
  FROM `order_payment`
  WHERE `status` = 'paid'
  GROUP BY `order`
) pay_sum ON pay_sum.`order` = o.id
LEFT JOIN (
  SELECT `order`, SUM(amount) AS da_hoan
  FROM `order_refund`
  GROUP BY `order`
) ref_sum ON ref_sum.`order` = o.id
WHERE o.deleted_at IS NULL
  AND o.status <> 'voided'
GROUP BY DATE(o.created_at), HOUR(o.created_at), khung_gio
ORDER BY ngay, gio;

-- Q41: Đối soát tiêu hao nguyên liệu lý thuyết (theo món bán × định lượng) vs thực tế xuất kho
SELECT
  ii.code AS ma_nl,
  ii.name AS ten_nguyen_lieu,
  u.code AS dvt,
  ROUND(COALESCE(theo.tieu_hao_ly_thuyet, 0), 4) AS tieu_hao_ly_thuyet,
  ROUND(COALESCE(act.thuc_xuat_bep, 0), 4) AS thuc_xuat_bep,
  ROUND(COALESCE(act.thuc_xuat_huy, 0), 4) AS thuc_xuat_huy,
  ROUND(COALESCE(act.tong_thuc_xuat, 0), 4) AS tong_thuc_xuat,
  ROUND(COALESCE(act.tong_thuc_xuat, 0) - COALESCE(theo.tieu_hao_ly_thuyet, 0), 4) AS chenh_lech_xuat_vs_ly_thuyet,
  ROUND((COALESCE(act.tong_thuc_xuat, 0) - COALESCE(theo.tieu_hao_ly_thuyet, 0)) * ii.average_price, 0) AS gia_tri_chenh_lech
FROM `inventory_item` ii
LEFT JOIN `inventory_uom` u ON u.id = ii.uom
LEFT JOIN (
  SELECT
    mir.item,
    SUM(oi.quantity * mir.quantity / COALESCE(NULLIF(u2.base_factor, 0), 1)) AS tieu_hao_ly_thuyet
  FROM `order_item` oi
  JOIN `order` o ON o.id = oi.`order` AND o.deleted_at IS NULL AND o.status <> 'voided'
  JOIN `menu_item_recipe` mir ON mir.menu_item = oi.item
  JOIN `inventory_item` ii2 ON ii2.id = mir.item
  LEFT JOIN `inventory_uom` u2 ON u2.id = ii2.uom
  WHERE oi.deleted_at IS NULL
    AND oi.kitchen_status <> 'cancelled'
  GROUP BY mir.item
) theo ON theo.item = ii.id
LEFT JOIN (
  SELECT
    isi.item,
    SUM(CASE WHEN iss.issue_type = 'kitchen' THEN isi.quantity ELSE 0 END) AS thuc_xuat_bep,
    SUM(CASE WHEN iss.issue_type = 'waste' THEN isi.quantity ELSE 0 END) AS thuc_xuat_huy,
    SUM(isi.quantity) AS tong_thuc_xuat
  FROM `inventory_issue_item` isi
  JOIN `inventory_issue` iss ON iss.id = isi.issue AND iss.status = 'posted'
  GROUP BY isi.item
) act ON act.item = ii.id
ORDER BY ii.code;

-- Q42: Tổng hợp doanh thu & hoàn tiền chi tiết theo từng kỳ kết ca (day_closing)
SELECT
  dc.id AS ma_ket_ca,
  s.name AS ca_lam,
  dc.date_from AS tu_luc,
  dc.date_to AS den_luc,
  dc.status AS trang_thai,
  CONCAT(uo.last_name, ' ', uo.first_name) AS nguoi_mo_ca,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_chot_ca,
  CONCAT(ua.last_name, ' ', ua.first_name) AS nguoi_duyet_ca,
  COALESCE(pay_agg.so_giao_dich_thu, 0) AS so_giao_dich_thu,
  ROUND(COALESCE(pay_agg.thu_chuyen_khoan, 0), 0) AS thu_chuyen_khoan,
  ROUND(COALESCE(pay_agg.thu_the, 0), 0) AS thu_the,
  ROUND(COALESCE(pay_agg.thu_khac, 0), 0) AS thu_khac,
  ROUND(COALESCE(pay_agg.tong_da_thu, 0), 0) AS tong_da_thu,
  COALESCE(ref_agg.so_phieu_hoan, 0) AS so_phieu_hoan,
  ROUND(COALESCE(ref_agg.tong_da_hoan, 0), 0) AS tong_da_hoan,
  ROUND(COALESCE(pay_agg.tong_da_thu, 0) - COALESCE(ref_agg.tong_da_hoan, 0), 0) AS doanh_thu_rong_trong_ky
FROM `day_closing` dc
LEFT JOIN `scheduled_shift` ss ON ss.id = dc.scheduled_shift
LEFT JOIN `shift` s ON s.id = ss.shift
LEFT JOIN `v_actor` uo ON uo.id = dc.opened_by
LEFT JOIN `v_actor` uc ON uc.id = dc.closed_by
LEFT JOIN `v_actor` ua ON ua.id = dc.approved_by
LEFT JOIN (
  SELECT
    op.day_closing,
    COUNT(*) AS so_giao_dich_thu,
    SUM(CASE WHEN pt.name LIKE '%Chuyển khoản%' THEN op.amount ELSE 0 END) AS thu_chuyen_khoan,
    SUM(CASE WHEN pt.name LIKE '%Thẻ%' THEN op.amount ELSE 0 END) AS thu_the,
    SUM(CASE WHEN pt.name NOT LIKE '%Chuyển khoản%' AND pt.name NOT LIKE '%Thẻ%' THEN op.amount ELSE 0 END) AS thu_khac,
    SUM(op.amount) AS tong_da_thu
  FROM `order_payment` op
  JOIN `payment_type` pt ON pt.id = op.payment_type
  WHERE op.status = 'paid' AND op.day_closing IS NOT NULL
  GROUP BY op.day_closing
) pay_agg ON pay_agg.day_closing = dc.id
LEFT JOIN (
  SELECT
    orf.day_closing,
    COUNT(*) AS so_phieu_hoan,
    SUM(orf.amount) AS tong_da_hoan
  FROM `order_refund` orf
  WHERE orf.day_closing IS NOT NULL
  GROUP BY orf.day_closing
) ref_agg ON ref_agg.day_closing = dc.id
ORDER BY dc.date_from DESC;

-- Q43: Đo thời gian chế biến bếp (KDS SLA) theo từng trạm bếp
SELECT
  k.name AS tram_bep,
  COUNT(oi.id) AS tong_luot_mon,
  SUM(CASE WHEN oi.kitchen_status = 'pending' THEN 1 ELSE 0 END) AS dang_cho,
  SUM(CASE WHEN oi.kitchen_status = 'preparing' THEN 1 ELSE 0 END) AS dang_nau,
  SUM(CASE WHEN oi.kitchen_status = 'ready' THEN 1 ELSE 0 END) AS san_sang,
  SUM(CASE WHEN oi.kitchen_status = 'served' THEN 1 ELSE 0 END) AS da_phuc_vu,
  SUM(CASE WHEN oi.kitchen_status = 'cancelled' THEN 1 ELSE 0 END) AS da_huy,
  ROUND(AVG(
    CASE
      WHEN oi.completed_at IS NOT NULL AND oi.kitchen_status <> 'cancelled'
        THEN GREATEST(TIMESTAMPDIFF(SECOND, LEAST(o.created_at, oi.row_created_at), oi.completed_at), 0) / 60.0
    END
  ), 2) AS tg_che_bien_tb_phut,
  ROUND(MAX(
    CASE
      WHEN oi.completed_at IS NOT NULL AND oi.kitchen_status <> 'cancelled'
        THEN GREATEST(TIMESTAMPDIFF(SECOND, LEAST(o.created_at, oi.row_created_at), oi.completed_at), 0) / 60.0
    END
  ), 2) AS tg_che_bien_lau_nhat_phut
FROM `kitchen` k
LEFT JOIN `order_item` oi ON oi.kitchen = k.id AND oi.deleted_at IS NULL
LEFT JOIN `order` o ON o.id = oi.`order` AND o.deleted_at IS NULL
WHERE k.deleted_at IS NULL
GROUP BY k.id, k.name, k.priority
ORDER BY k.priority;

-- Q44: Kiểm kê trạng thái hoạt động vs đã xóa mềm (deleted_at) trên 16 bảng hỗ trợ soft-delete
SELECT 'user_role' AS bang, COUNT(*) AS tong_ban_ghi, SUM(deleted_at IS NULL) AS dang_hoat_dong, SUM(deleted_at IS NOT NULL) AS da_xoa_mem, MAX(deleted_at) AS xoa_mem_gan_nhat FROM `user_role`
UNION ALL SELECT 'shift', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `shift`
UNION ALL SELECT 'account', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `account`
UNION ALL SELECT 'floor', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `floor`
UNION ALL SELECT 'floor_table', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `floor_table`
UNION ALL SELECT 'order_type', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `order_type`
UNION ALL SELECT 'customer', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `customer`
UNION ALL SELECT 'category', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `category`
UNION ALL SELECT 'kitchen', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `kitchen`
UNION ALL SELECT 'menu_item', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `menu_item`
UNION ALL SELECT 'menu', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `menu`
UNION ALL SELECT 'modifier_group', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `modifier_group`
UNION ALL SELECT 'modifier', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `modifier`
UNION ALL SELECT 'order', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `order`
UNION ALL SELECT 'order_item', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `order_item`
UNION ALL SELECT 'payment_type', COUNT(*), SUM(deleted_at IS NULL), SUM(deleted_at IS NOT NULL), MAX(deleted_at) FROM `payment_type`
ORDER BY bang;

-- ============================================================================
-- NHÓM 10: DOANH THU THEO THỜI ĐIỂM THU TIỀN & LƯƠNG THÁNG CHỌN ĐƯỢC (Q45 - Q47)
-- ============================================================================

-- Q45: Báo cáo ngày — đơn/lượt khách theo ngày tạo đơn; tiền thu/hoàn theo ngày giao dịch thực tế
WITH `order_day` AS (
  SELECT
    DATE(o.created_at) AS ngay,
    COUNT(*) AS so_don_tao,
    SUM(o.covers) AS tong_luot_khach_dat,
    SUM(o.status = 'completed') AS so_don_hoan_tat,
    SUM(o.status = 'refunded') AS so_don_da_hoan,
    SUM(o.status = 'open') AS so_don_dang_mo,
    SUM(o.status = 'voided') AS so_don_huy
  FROM `order` o
  WHERE o.deleted_at IS NULL
  GROUP BY DATE(o.created_at)
),
`money_event` AS (
  SELECT DATE(op.paid_at) AS ngay_phat_sinh, 'thu' AS loai, op.amount
  FROM `order_payment` op
  WHERE op.status = 'paid'
  UNION ALL
  SELECT DATE(rf.created_at) AS ngay_phat_sinh, 'hoan' AS loai, rf.amount
  FROM `order_refund` rf
),
`money_day` AS (
  SELECT
    ngay_phat_sinh AS ngay,
    SUM(loai = 'thu') AS so_giao_dich_thu,
    SUM(CASE WHEN loai = 'thu' THEN amount ELSE 0 END) AS tong_thuc_thu,
    SUM(loai = 'hoan') AS so_giao_dich_hoan,
    SUM(CASE WHEN loai = 'hoan' THEN amount ELSE 0 END) AS tong_hoan,
    SUM(CASE WHEN loai = 'thu' THEN amount ELSE -amount END) AS doanh_thu_rong
  FROM `money_event`
  GROUP BY ngay_phat_sinh
),
`report_day` AS (
  SELECT ngay FROM `order_day`
  UNION
  SELECT ngay FROM `money_day`
)
SELECT
  d.ngay,
  COALESCE(o.so_don_tao, 0) AS so_don_tao,
  COALESCE(o.tong_luot_khach_dat, 0) AS tong_luot_khach_dat,
  COALESCE(o.so_don_hoan_tat, 0) AS so_don_hoan_tat,
  COALESCE(o.so_don_da_hoan, 0) AS so_don_da_hoan,
  COALESCE(o.so_don_dang_mo, 0) AS so_don_dang_mo,
  COALESCE(o.so_don_huy, 0) AS so_don_huy,
  COALESCE(m.so_giao_dich_thu, 0) AS so_giao_dich_thu,
  ROUND(COALESCE(m.tong_thuc_thu, 0), 0) AS tong_thuc_thu,
  COALESCE(m.so_giao_dich_hoan, 0) AS so_giao_dich_hoan,
  ROUND(COALESCE(m.tong_hoan, 0), 0) AS tong_hoan,
  ROUND(COALESCE(m.doanh_thu_rong, 0), 0) AS doanh_thu_rong
FROM `report_day` d
LEFT JOIN `order_day` o ON o.ngay = d.ngay
LEFT JOIN `money_day` m ON m.ngay = d.ngay
ORDER BY ngay DESC;

-- Q46: Báo cáo tháng — số đơn/lượt khách theo tháng tạo đơn; tiền thu/hoàn theo tháng phát sinh giao dịch
WITH `order_month` AS (
  SELECT
    DATE_FORMAT(o.created_at, '%Y-%m') AS thang,
    COUNT(*) AS so_don_tao,
    SUM(o.covers) AS tong_luot_khach_dat,
    SUM(o.status = 'completed') AS so_don_hoan_tat,
    SUM(o.status = 'refunded') AS so_don_da_hoan,
    SUM(o.status = 'open') AS so_don_dang_mo,
    SUM(o.status = 'voided') AS so_don_huy
  FROM `order` o
  WHERE o.deleted_at IS NULL
  GROUP BY DATE_FORMAT(o.created_at, '%Y-%m')
),
`money_event` AS (
  SELECT DATE(op.paid_at) AS ngay_phat_sinh, 'thu' AS loai, op.amount
  FROM `order_payment` op
  WHERE op.status = 'paid'
  UNION ALL
  SELECT DATE(rf.created_at) AS ngay_phat_sinh, 'hoan' AS loai, rf.amount
  FROM `order_refund` rf
),
`money_month` AS (
  SELECT
    DATE_FORMAT(ngay_phat_sinh, '%Y-%m') AS thang,
    SUM(loai = 'thu') AS so_giao_dich_thu,
    SUM(CASE WHEN loai = 'thu' THEN amount ELSE 0 END) AS tong_thuc_thu,
    SUM(loai = 'hoan') AS so_giao_dich_hoan,
    SUM(CASE WHEN loai = 'hoan' THEN amount ELSE 0 END) AS tong_hoan,
    SUM(CASE WHEN loai = 'thu' THEN amount ELSE -amount END) AS doanh_thu_rong
  FROM `money_event`
  GROUP BY DATE_FORMAT(ngay_phat_sinh, '%Y-%m')
),
`report_month` AS (
  SELECT thang FROM `order_month`
  UNION
  SELECT thang FROM `money_month`
)
SELECT
  d.thang,
  COALESCE(o.so_don_tao, 0) AS so_don_tao,
  COALESCE(o.tong_luot_khach_dat, 0) AS tong_luot_khach_dat,
  COALESCE(o.so_don_hoan_tat, 0) AS so_don_hoan_tat,
  COALESCE(o.so_don_da_hoan, 0) AS so_don_da_hoan,
  COALESCE(o.so_don_dang_mo, 0) AS so_don_dang_mo,
  COALESCE(o.so_don_huy, 0) AS so_don_huy,
  COALESCE(m.so_giao_dich_thu, 0) AS so_giao_dich_thu,
  ROUND(COALESCE(m.tong_thuc_thu, 0), 0) AS tong_thuc_thu,
  COALESCE(m.so_giao_dich_hoan, 0) AS so_giao_dich_hoan,
  ROUND(COALESCE(m.tong_hoan, 0), 0) AS tong_hoan,
  ROUND(COALESCE(m.doanh_thu_rong, 0), 0) AS doanh_thu_rong
FROM `report_month` d
LEFT JOIN `order_month` o ON o.thang = d.thang
LEFT JOIN `money_month` m ON m.thang = d.thang
ORDER BY thang DESC;

-- Q47: Bảng lương dự kiến cho tháng được chọn; thay 2026-12-01 bằng ngày đầu tháng cần tính
-- Chỉ lấy chấm công đã duyệt, lương giờ hiện tại × phút thực tế / 60 × hệ số ca; ca được tính theo tháng clock_in.
WITH `pay_period` AS (
  SELECT CAST('2026-12-01' AS DATE) AS month_start,
         DATE_ADD(CAST('2026-12-01' AS DATE), INTERVAL 1 MONTH) AS next_month
),
`approved_work` AS (
  SELECT
    te.`user`,
    COUNT(*) AS so_ca_duyet,
    SUM(TIMESTAMPDIFF(MINUTE, te.clock_in, te.clock_out)) AS tong_phut_lam,
    SUM(COALESCE(s.salary_multiplier, 1)
      * (TIMESTAMPDIFF(MINUTE, te.clock_in, te.clock_out) / 60)
      * e.salary) AS tong_luong
  FROM `time_entry` te
  JOIN `employee` e ON e.id = te.`user`
  LEFT JOIN `scheduled_shift` ss ON ss.id = te.scheduled_shift
  LEFT JOIN `shift` s ON s.id = ss.shift
  CROSS JOIN `pay_period` p
  WHERE te.status = 'approved'
    AND te.clock_out IS NOT NULL
    AND te.clock_in >= p.month_start
    AND te.clock_in < p.next_month
  GROUP BY te.`user`
),
`unapproved_work` AS (
  SELECT te.`user`, COUNT(*) AS so_ca_chua_duyet
  FROM `time_entry` te
  CROSS JOIN `pay_period` p
  WHERE te.status IN ('open', 'pending_approval')
    AND te.clock_in >= p.month_start
    AND te.clock_in < p.next_month
  GROUP BY te.`user`
)
SELECT
  e.employee_number AS ma_nv,
  CONCAT(ac.last_name, ' ', ac.first_name) AS ho_ten,
  r.name AS vai_tro,
  DATE_FORMAT(p.month_start, '%Y-%m') AS ky_luong,
  p.month_start AS tu_ngay,
  DATE_SUB(p.next_month, INTERVAL 1 DAY) AS den_ngay,
  e.salary AS luong_gio_hien_tai,
  COALESCE(aw.so_ca_duyet, 0) AS so_ca_duyet,
  COALESCE(uw.so_ca_chua_duyet, 0) AS so_ca_chua_duyet,
  COALESCE(aw.tong_phut_lam, 0) AS tong_phut_lam,
  ROUND(COALESCE(aw.tong_phut_lam, 0) / 60, 2) AS tong_gio_lam,
  ROUND(COALESCE(aw.tong_luong, 0), 0) AS tong_luong_du_kien
FROM `employee` e
JOIN `account` ac ON ac.id = e.id AND ac.deleted_at IS NULL
LEFT JOIN `user_role` r ON r.id = e.user_role AND r.deleted_at IS NULL
LEFT JOIN `approved_work` aw ON aw.`user` = e.id
LEFT JOIN `unapproved_work` uw ON uw.`user` = e.id
CROSS JOIN `pay_period` p
ORDER BY e.employee_number;

-- Q48: Danh sách nhân viên được phân vào ca, lịch giờ và tình trạng chấm vào/ra
-- Lọc ss.work_date theo ngày cần xem; 'dang_cham_cong' là có clock_in nhưng chưa clock_out.
SELECT
  ss.work_date AS ngay_lam,
  s.name AS ca_lam,
  ss.start_at AS gio_bat_dau,
  ss.end_at AS gio_ket_thuc,
  IF(ss.start_at <= NOW(3) AND NOW(3) < ss.end_at, 1, 0) AS nam_trong_gio_ca_hien_tai,
  e.employee_number AS ma_nv,
  CONCAT(a.last_name, ' ', a.first_name) AS nhan_vien,
  r.name AS vai_tro,
  CONCAT(ac.last_name, ' ', ac.first_name) AS nguoi_phan_ca,
  ss.status AS trang_thai_lich,
  te.clock_in AS gio_cham_vao,
  te.clock_out AS gio_cham_ra,
  CASE
    WHEN te.clock_in IS NOT NULL AND te.clock_out IS NULL THEN 'dang_cham_cong'
    WHEN te.clock_in IS NOT NULL AND te.clock_out IS NOT NULL THEN 'da_cham_ra'
    ELSE 'chua_cham_cong'
  END AS trang_thai_cham_cong,
  te.status AS trang_thai_duyet_cong,
  CONCAT(ap.last_name, ' ', ap.first_name) AS nguoi_duyet_cong
FROM `scheduled_shift` ss
JOIN `employee` e ON e.id = ss.`user`
JOIN `account` a ON a.id = e.id AND a.deleted_at IS NULL
JOIN `shift` s ON s.id = ss.shift
LEFT JOIN `user_role` r ON r.id = e.user_role AND r.deleted_at IS NULL
LEFT JOIN `v_actor` ac ON ac.id = ss.created_by
LEFT JOIN `time_entry` te ON te.scheduled_shift = ss.id
LEFT JOIN `v_actor` ap ON ap.id = te.approved_by
WHERE ss.status <> 'cancelled'
ORDER BY ss.work_date, ss.start_at, e.employee_number;

-- Q49: Chi tiết phiếu thanh toán theo đơn; mỗi dòng món là một dòng, thông tin tổng tiền được lặp lại
-- Dữ liệu này dùng để dựng/in phiếu tại ứng dụng; schema chưa có hồ sơ cửa hàng hay số hóa đơn điện tử.
WITH `voided_orders` AS (
  SELECT id AS order_id
  FROM `order`
  WHERE status = 'voided'
  UNION
  SELECT DISTINCT `order` AS order_id
  FROM `order_void`
  WHERE order_item IS NULL
),
`line_receipt` AS (
  SELECT
    oi.id AS order_item_id,
    oi.`order` AS order_id,
    mi.number AS ma_mon,
    mi.name AS ten_mon,
    oi.quantity AS so_luong,
    oi.price AS don_gia,
    GROUP_CONCAT(
      CONCAT(m.name, ' (+', FORMAT(oim.price, 0), ')')
      ORDER BY m.name SEPARATOR ', '
    ) AS tuy_chon,
    CASE
      WHEN oi.kitchen_status = 'cancelled' OR oi.quantity <= 0 OR vo.order_id IS NOT NULL THEN 0
      ELSE oi.quantity * oi.price + COALESCE(SUM(oim.price), 0)
    END AS thanh_tien_dong
  FROM `order_item` oi
  JOIN `menu_item` mi ON mi.id = oi.item
  LEFT JOIN `voided_orders` vo ON vo.order_id = oi.`order`
  LEFT JOIN `order_item_modifier` oim ON oim.order_item = oi.id
  LEFT JOIN `modifier` m ON m.id = oim.modifier
  WHERE oi.deleted_at IS NULL
  GROUP BY oi.id, oi.`order`, mi.number, mi.name, oi.quantity, oi.price, oi.kitchen_status, vo.order_id
),
`order_total` AS (
  SELECT
    o.id AS order_id,
    CASE
      WHEN vo.order_id IS NOT NULL THEN 0
      ELSE COALESCE(SUM(lr.thanh_tien_dong), 0) + o.service_charge
    END AS tong_thanh_toan
  FROM `order` o
  LEFT JOIN `line_receipt` lr ON lr.order_id = o.id
  LEFT JOIN `voided_orders` vo ON vo.order_id = o.id
  GROUP BY o.id, vo.order_id, o.service_charge
),
`payment_summary` AS (
  SELECT
    op.`order` AS order_id,
    SUM(CASE WHEN op.status = 'paid' THEN op.amount ELSE 0 END) AS da_thu,
    SUM(CASE WHEN op.status = 'pending' THEN op.amount ELSE 0 END) AS cho_thu,
    GROUP_CONCAT(
      CONCAT(pt.name, ' ', FORMAT(op.amount, 0), ' [', op.status, ']')
      ORDER BY op.paid_at SEPARATOR '; '
    ) AS cac_giao_dich
  FROM `order_payment` op
  JOIN `payment_type` pt ON pt.id = op.payment_type
  GROUP BY op.`order`
),
`refund_summary` AS (
  SELECT `order` AS order_id, SUM(amount) AS da_hoan
  FROM `order_refund`
  GROUP BY `order`
)
SELECT
  o.order_number AS so_phieu,
  o.created_at AS tao_luc,
  o.completed_at AS thanh_toan_luc,
  o.status AS trang_thai_don,
  ot.name AS loai_don,
  o.order_source AS kenh_dat,
  ft.name AS ban,
  COALESCE(c.name, o.customer_name, 'Khách vãng lai') AS khach_hang,
  COALESCE(c.phone, o.customer_phone) AS so_dien_thoai,
  o.delivery_address AS dia_chi_giao,
  o.covers AS so_khach,
  lr.ma_mon,
  lr.ten_mon,
  lr.so_luong,
  lr.don_gia,
  lr.tuy_chon AS topping_tuy_chon,
  lr.thanh_tien_dong,
  IF(o.status = 'voided', 0, o.service_charge) AS phi_phuc_vu,
  COALESCE(otot.tong_thanh_toan, 0) AS tong_thanh_toan,
  COALESCE(ps.da_thu, 0) AS da_thu,
  COALESCE(ps.cho_thu, 0) AS cho_thu,
  COALESCE(rs.da_hoan, 0) AS da_hoan,
  COALESCE(ps.da_thu, 0) - COALESCE(rs.da_hoan, 0) AS doanh_thu_rong,
  GREATEST(
    0,
    (COALESCE(otot.tong_thanh_toan, 0) - COALESCE(rs.da_hoan, 0))
      - GREATEST(COALESCE(ps.da_thu, 0) - COALESCE(rs.da_hoan, 0), 0)
  ) AS con_phai_thu,
  ps.cac_giao_dich
FROM `order` o
LEFT JOIN `order_type` ot ON ot.id = o.order_type
LEFT JOIN `floor_table` ft ON ft.id = o.`table`
LEFT JOIN `customer` c ON c.id = o.`customer`
LEFT JOIN `line_receipt` lr ON lr.order_id = o.id
LEFT JOIN `order_total` otot ON otot.order_id = o.id
LEFT JOIN `payment_summary` ps ON ps.order_id = o.id
LEFT JOIN `refund_summary` rs ON rs.order_id = o.id
WHERE o.deleted_at IS NULL
ORDER BY o.created_at, o.order_number, lr.ma_mon;
