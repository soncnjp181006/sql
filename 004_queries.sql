-- Bộ 20 câu truy vấn nghiệp vụ đầy đủ cho toàn bộ 34 bảng Hệ thống quản lý nhà hàng (MySQL 8.0)

-- ============================================================================
-- NHÓM 1: NHÂN SỰ, PHÂN QUYỀN, PHÂN CA & CHẤM CÔNG
-- ============================================================================

-- Q1: Danh sách tài khoản đăng nhập hệ thống (chỉ Admin & Nhân viên; khách hàng không login), vai trò, quyền, lương và người tạo
SELECT
  u.employee_number AS ma_nv,
  u.login AS ten_dang_nhap,
  CONCAT(u.last_name, ' ', u.first_name) AS ho_ten,
  r.name AS vai_tro,
  r.permissions AS danh_sach_quyen,
  s.name AS ca_mac_dinh,
  u.salary AS luong_gio,
  u.employment_status AS trang_thai_lam_viec,
  CONCAT(uc.last_name, ' ', uc.first_name) AS admin_tao_tai_khoan,
  u.hire_date AS ngay_vao_lam
FROM `user` u
JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
LEFT JOIN `shift` s ON s.id = u.user_shift AND s.deleted_at IS NULL
LEFT JOIN `user` uc ON uc.id = u.created_by
WHERE u.deleted_at IS NULL
ORDER BY r.id, u.employee_number;

-- Q2: Truy vết phân ca, chấm công vào/ra, đi muộn/về sớm, tổng phút làm và quản lý duyệt công
SELECT
  ss.work_date AS ngay_lam,
  s.name AS ca_lam,
  u.employee_number AS ma_nv,
  CONCAT(u.last_name, ' ', u.first_name) AS nhan_vien,
  r.name AS vai_tro,
  CONCAT(uas.last_name, ' ', uas.first_name) AS nguoi_phan_ca,
  ss.status AS trang_thai_lich_ca,
  te.clock_in AS gio_vao_ca,
  te.clock_out AS gio_ra_ca,
  te.late_minutes AS phut_di_muon,
  te.early_leave_minutes AS phut_ve_som,
  te.work_minutes AS tong_phut_lam,
  te.status AS trang_thai_cham_cong,
  CONCAT(uap.last_name, ' ', uap.first_name) AS nguoi_duyet_cong
FROM `scheduled_shift` ss
JOIN `user` u ON u.id = ss.`user`
LEFT JOIN `user_role` r ON r.id = u.user_role
LEFT JOIN `shift` s ON s.id = ss.shift
LEFT JOIN `user` uas ON uas.id = ss.created_by
LEFT JOIN `time_entry` te ON te.scheduled_shift = ss.id
LEFT JOIN `user` uap ON uap.id = te.approved_by
ORDER BY ss.work_date, s.start_time, u.employee_number;

-- ============================================================================
-- NHÓM 2: KHU VỰC, BÀN ĂN & KHÁCH HÀNG KHÔNG LOGIN
-- ============================================================================

-- Q3: Sơ đồ bàn theo từng khu vực, phục vụ phụ trách, mã QR và đơn hàng đang mở tại bàn
SELECT
  f.name AS khu_vuc,
  ft.name AS ban,
  ft.number AS so_ban,
  ft.capacity AS suc_chua,
  ft.status AS trang_thai_ban,
  ft.qr_token AS ma_qr_ban,
  CONCAT(uw.last_name, ' ', uw.first_name) AS phuc_vu_phu_trach_ban,
  o.order_number AS don_dang_mo,
  o.order_source AS nguon_don_dang_mo
FROM `floor_table` ft
JOIN `floor` f ON f.id = ft.`floor` AND f.deleted_at IS NULL
LEFT JOIN `user` uw ON uw.id = ft.assigned_waiter
LEFT JOIN `order` o ON o.`table` = ft.id AND o.status = 'open' AND o.deleted_at IS NULL
WHERE ft.deleted_at IS NULL
ORDER BY f.priority, ft.priority;

-- Q4: Hồ sơ khách hàng không login (`customer`), thống kê số đơn, tổng tiền đã thanh toán và lần ghé gần nhất
SELECT
  c.id AS ma_khach,
  c.name AS ten_khach_hang,
  c.phone AS so_dien_thoai,
  c.email,
  c.address AS dia_chi,
  COALESCE(ord_stat.so_don, 0) AS tong_so_don,
  ord_stat.lan_ghe_gan_nhat,
  COALESCE(pay_stat.tong_da_tra, 0) AS tong_tien_da_thanh_toan,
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
    `customer`,
    SUM(amount) AS tong_da_tra
  FROM `order_payment`
  WHERE `customer` IS NOT NULL AND status = 'paid'
  GROUP BY `customer`
) pay_stat ON pay_stat.`customer` = c.id
WHERE c.deleted_at IS NULL
ORDER BY tong_tien_da_thanh_toan DESC, c.id;

-- ============================================================================
-- NHÓM 3: THỰC ĐƠN, MÓN ĂN, TÙY CHỌN & ĐỊNH LƯỢNG
-- ============================================================================

-- Q5: Danh sách món ăn theo danh mục, trạm bếp, người tạo/cập nhật món và lợi nhuận gộp dự kiến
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
  (mi.price - mi.cost) AS loi_nhuan_du_kien,
  mi.is_available AS dang_ban
FROM `menu_item` mi
LEFT JOIN `category` c ON c.id = mi.category AND c.deleted_at IS NULL
LEFT JOIN `category` cp ON cp.id = c.parent AND cp.deleted_at IS NULL
LEFT JOIN `kitchen` k ON k.id = mi.kitchen AND k.deleted_at IS NULL
LEFT JOIN `user` uc ON uc.id = mi.created_by
LEFT JOIN `user` uu ON uu.id = mi.updated_by
WHERE mi.deleted_at IS NULL
ORDER BY COALESCE(c.priority, 999), mi.priority;

-- Q6: Giá bán áp dụng theo từng thực đơn khung giờ (so sánh giá gốc và giá theo thực đơn)
SELECT
  m.name AS thuc_don,
  m.start_from AS gio_bat_dau,
  m.end_time AS gio_ket_thuc,
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  mi.price AS gia_goc,
  mmi.price AS gia_thuc_don,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_tao_thuc_don,
  CONCAT(uu.last_name, ' ', uu.first_name) AS nguoi_cap_nhat_gia
FROM `menu_menu_item` mmi
JOIN `menu` m ON m.id = mmi.menu AND m.deleted_at IS NULL
JOIN `menu_item` mi ON mi.id = mmi.menu_item AND mi.deleted_at IS NULL
LEFT JOIN `user` uc ON uc.id = m.created_by
LEFT JOIN `user` uu ON uu.id = mmi.updated_by
WHERE m.active = 1 AND mmi.active = 1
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

-- Q9: Chi tiết tổng hợp hóa đơn (thông tin khách hàng, tiền món, tiền tùy chọn, phí phục vụ, đã thanh toán, đã hoàn và còn phải thu)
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
  o.service_charge AS phi_phuc_vu,
  COALESCE(item_sum.tien_mon, 0) + COALESCE(mod_sum.tien_topping, 0) + o.service_charge AS tong_thanh_toan,
  COALESCE(pay_sum.da_thanh_toan, 0) AS da_thanh_toan,
  COALESCE(ref_sum.da_hoan_tien, 0) AS da_hoan_tien,
  GREATEST(
    0,
    (COALESCE(item_sum.tien_mon, 0) + COALESCE(mod_sum.tien_topping, 0) + o.service_charge)
      - COALESCE(pay_sum.da_thanh_toan, 0)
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
  SELECT `order`, SUM(amount) AS da_thanh_toan
  FROM `order_payment`
  WHERE status = 'paid'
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

-- Q11: Truy vết đầy đủ mọi tác nhân trên đơn hàng, món gọi & thanh toán (nhân sự vs khách hàng không login)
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
  pt.name AS hinh_thuc_thanh_toan,
  op.amount AS so_tien_tra,
  COALESCE(cust_pay.name, op.payer_name) AS nguoi_thanh_toan,
  COALESCE(cust_pay.phone, op.payer_phone) AS sdt_nguoi_thanh_toan,
  CONCAT(upaycr.last_name, ' ', upaycr.first_name) AS nguoi_tao_thanh_toan,
  CONCAT(urec.last_name, ' ', urec.first_name) AS thu_ngan_nhan_tien,
  op.paid_at AS thoi_gian_thanh_toan
FROM `order` o
LEFT JOIN `customer` cust ON cust.id = o.`customer`
LEFT JOIN `floor_table` ft ON ft.id = o.`table`
LEFT JOIN `order_type` ot ON ot.id = o.order_type
LEFT JOIN `user` ucr ON ucr.id = o.created_by
LEFT JOIN `user` uw ON uw.id = o.waiter
LEFT JOIN `order_item` oi ON oi.`order` = o.id
LEFT JOIN `menu` m ON m.id = oi.menu
LEFT JOIN `menu_item` mi ON mi.id = oi.item
LEFT JOIN `user` uoi ON uoi.id = oi.created_by
LEFT JOIN `user` uprep ON uprep.id = oi.prepared_by
LEFT JOIN `user` userv ON userv.id = oi.served_by
LEFT JOIN `order_payment` op ON op.`order` = o.id
LEFT JOIN `customer` cust_pay ON cust_pay.id = op.`customer`
LEFT JOIN `payment_type` pt ON pt.id = op.payment_type
LEFT JOIN `user` upaycr ON upaycr.id = op.created_by
LEFT JOIN `user` urec ON urec.id = op.received_by
ORDER BY o.created_at, oi.id, op.paid_at;

-- Q12: Theo dõi phiếu hủy món / hủy đơn (`order_void`) kèm người lập hủy và quản lý duyệt
SELECT
  ov.id AS ma_phieu_huy,
  o.order_number AS ma_don,
  COALESCE(mi.name, 'Hủy toàn bộ đơn') AS mon_bi_huy,
  ov.quantity AS so_luong_huy,
  ov.reason AS ly_do_huy,
  CONCAT(uv.last_name, ' ', uv.first_name) AS nguoi_huy,
  CONCAT(ua.last_name, ' ', ua.first_name) AS quan_ly_duyet_huy,
  ov.created_at AS thoi_gian_huy
FROM `order_void` ov
JOIN `order` o ON o.id = ov.`order`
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
  pt.name AS hinh_thuc_hoan,
  rf.amount AS so_tien_hoan,
  rf.reason AS ly_do_hoan,
  rf.day_closing AS ky_ket_ca,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_lap_hoan,
  CONCAT(ua.last_name, ' ', ua.first_name) AS quan_ly_duyet_hoan,
  rf.created_at AS thoi_gian_hoan
FROM `order_refund` rf
JOIN `order` o ON o.id = rf.`order`
LEFT JOIN `customer` cust ON cust.id = o.`customer`
LEFT JOIN `order_item` oi ON oi.id = rf.order_item
LEFT JOIN `menu_item` mi ON mi.id = oi.item
LEFT JOIN `payment_type` pt ON pt.id = rf.payment_type
LEFT JOIN `user` uc ON uc.id = rf.created_by
LEFT JOIN `user` ua ON ua.id = rf.approved_by
ORDER BY rf.created_at;

-- Q14: Doanh thu và hoàn tiền theo từng hình thức thanh toán
SELECT
  pt.name AS hinh_thuc_thanh_toan,
  pt.type AS nhom_phuong_thuc,
  COALESCE(pay.so_giao_dich, 0) AS so_giao_dich_thu,
  COALESCE(pay.tong_thu, 0) AS tong_tien_thu,
  COALESCE(ref.tong_hoan, 0) AS tong_tien_hoan,
  COALESCE(pay.tong_thu, 0) - COALESCE(ref.tong_hoan, 0) AS doanh_thu_rong
FROM `payment_type` pt
LEFT JOIN (
  SELECT payment_type, COUNT(*) AS so_giao_dich, SUM(amount) AS tong_thu
  FROM `order_payment`
  WHERE status = 'paid'
  GROUP BY payment_type
) pay ON pay.payment_type = pt.id
LEFT JOIN (
  SELECT payment_type, SUM(amount) AS tong_hoan
  FROM `order_refund`
  WHERE payment_type IS NOT NULL
  GROUP BY payment_type
) ref ON ref.payment_type = pt.id
WHERE pt.deleted_at IS NULL
ORDER BY tong_tien_thu DESC;

-- Q15: Top món bán chạy (không tính món bị hủy và đơn bị hủy)
SELECT
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  SUM(oi.quantity) AS tong_so_luong,
  SUM(oi.quantity * oi.price) AS doanh_thu_mon
FROM `order_item` oi
JOIN `menu_item` mi ON mi.id = oi.item
JOIN `order` o ON o.id = oi.`order`
WHERE oi.deleted_at IS NULL
  AND oi.kitchen_status <> 'cancelled'
  AND o.deleted_at IS NULL
  AND o.status <> 'voided'
GROUP BY mi.id, mi.number, mi.name
ORDER BY tong_so_luong DESC, doanh_thu_mon DESC;

-- ============================================================================
-- NHÓM 5: KHO NGUYÊN LIỆU, NHẬP KHO & XUẤT KHO
-- ============================================================================

-- Q16: Giám sát tồn kho nguyên liệu, đối soát nhập - xuất và cảnh báo dưới ngưỡng tối thiểu (min_stock)
SELECT
  ii.code AS ma_nl,
  ii.name AS ten_nguyen_lieu,
  ic.name AS nhom,
  u.code AS dvt,
  COALESCE(pur.tong_nhap, 0) AS tong_da_nhap,
  COALESCE(iss.tong_xuat, 0) AS tong_da_xuat,
  ii.stock_quantity AS ton_hien_tai,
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

-- Q17: Tổng hợp nhập kho theo nhà cung cấp kèm người lập và người duyệt phiếu nhập
SELECT
  s.name AS nha_cung_cap,
  COUNT(DISTINCT ip.id) AS so_phieu_nhap,
  SUM(ipi.total_cost) AS tong_gia_tri_nhap,
  GROUP_CONCAT(DISTINCT CONCAT(uc.last_name, ' ', uc.first_name) SEPARATOR ', ') AS nguoi_lap_phieu,
  GROUP_CONCAT(DISTINCT CONCAT(ua.last_name, ' ', ua.first_name) SEPARATOR ', ') AS nguoi_duyet_nhap
FROM `inventory_purchase` ip
JOIN `inventory_supplier` s ON s.id = ip.supplier
JOIN `inventory_purchase_item` ipi ON ipi.purchase = ip.id
LEFT JOIN `user` uc ON uc.id = ip.created_by
LEFT JOIN `user` ua ON ua.id = ip.approved_by
WHERE ip.status = 'posted'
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
-- NHÓM 6: KẾT CA & ĐỐI SOÁT QUỸ CUỐI NGÀY
-- ============================================================================

-- Q19: Đối chiếu kết ca & bàn giao ca cuối ngày (ca làm, nhân sự mở/chốt/duyệt/nhận bàn giao, doanh thu, hoàn tiền, nộp quỹ & bàn giao ca)
SELECT
  dc.id AS ma_ket_ca,
  s.name AS ca_lam,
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
  COALESCE(pay_cnt.so_giao_dich, 0) AS so_giao_dich_da_chot,
  COALESCE(ref_cnt.so_phieu_hoan, 0) AS so_phieu_hoan_da_chot,
  dc.status AS trang_thai_ket_ca
FROM `day_closing` dc
LEFT JOIN `shift` s ON s.id = dc.shift
LEFT JOIN `user` uo ON uo.id = dc.opened_by
LEFT JOIN `user` uc ON uc.id = dc.closed_by
LEFT JOIN `user` ua ON ua.id = dc.approved_by
LEFT JOIN `user` uh ON uh.id = dc.handover_to
LEFT JOIN (
  SELECT day_closing, COUNT(*) AS so_giao_dich
  FROM `order_payment`
  WHERE day_closing IS NOT NULL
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
-- Công thức:
--   tong_luong = ROUND(SUM(he_so_ca * (work_minutes / 60) * user.salary), 0)
SELECT
  u.employee_number AS ma_nv,
  CONCAT(u.last_name, ' ', u.first_name) AS ho_ten,
  r.name AS vai_tro,
  u.salary AS luong_gio,
  COUNT(CASE WHEN te.status = 'approved' THEN 1 END) AS so_ca_duyet,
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
LEFT JOIN `shift` s ON s.id = ss.shift AND s.deleted_at IS NULL
WHERE u.deleted_at IS NULL
GROUP BY u.id, u.employee_number, u.last_name, u.first_name, r.name, u.salary
ORDER BY u.employee_number;
