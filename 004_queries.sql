-- Bộ câu truy vấn kiểm thử & báo cáo điển hình cho Hệ thống quản lý nhà hàng

-- Q1: Danh sách món ăn theo danh mục, trạm bếp, người tạo/cập nhật món và lợi nhuận gộp dự kiến (giá bán - giá vốn)
SELECT
  mi.number AS ma_mon,
  mi.name AS ten_mon,
  c.name AS danh_muc,
  k.name AS tram_bep,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_tao_mon,
  CONCAT(uu.last_name, ' ', uu.first_name) AS nguoi_cap_nhat_mon,
  mi.price AS gia_ban,
  mi.cost AS gia_von,
  (mi.price - mi.cost) AS loi_nhuan_du_kien
FROM menu_item mi
LEFT JOIN category c ON c.id = mi.category
LEFT JOIN kitchen k ON k.id = mi.kitchen
LEFT JOIN `user` uc ON uc.id = mi.created_by
LEFT JOIN `user` uu ON uu.id = mi.updated_by
WHERE mi.deleted_at IS NULL
ORDER BY c.priority, mi.priority;

-- Q2: Giá bán áp dụng theo từng thực đơn (so sánh giá gốc và giá theo khung giờ)
SELECT
  m.name AS thuc_don,
  mi.name AS ten_mon,
  mi.price AS gia_goc,
  mmi.price AS gia_thuc_don
FROM menu_menu_item mmi
JOIN menu m ON m.id = mmi.menu
JOIN menu_item mi ON mi.id = mmi.menu_item
WHERE m.active = 1 AND mmi.active = 1
ORDER BY m.name, mi.name;

-- Q3: Sơ đồ bàn theo từng tầng và trạng thái hiện tại
SELECT
  f.name AS khu_vuc,
  ft.name AS ban,
  ft.capacity AS suc_chua,
  ft.status AS trang_thai,
  ft.qr_token
FROM floor_table ft
JOIN `floor` f ON f.id = ft.`floor`
WHERE ft.deleted_at IS NULL
ORDER BY f.priority, ft.priority;

-- Q4: Chi tiết hóa đơn (gồm thông tin khách hàng không login, tiền món hợp lệ + tiền topping/tùy chọn + phí phục vụ)
SELECT
  o.order_number,
  COALESCE(cust.name, o.customer_name) AS khach_hang,
  COALESCE(cust.phone, o.customer_phone) AS sdt_khach,
  o.customer_arrived_at AS thoi_gian_khach,
  o.order_source AS nguon_don,
  COALESCE(ft.name, ot.name) AS vi_tri_hoac_loai,
  o.status,
  COALESCE(SUM(CASE WHEN oi.kitchen_status <> 'cancelled' THEN oi.quantity * oi.price ELSE 0 END), 0) AS tien_mon,
  COALESCE(mod_sum.tien_topping, 0) AS tien_topping,
  o.service_charge AS phi_phuc_vu,
  COALESCE(SUM(CASE WHEN oi.kitchen_status <> 'cancelled' THEN oi.quantity * oi.price ELSE 0 END), 0)
    + COALESCE(mod_sum.tien_topping, 0) + o.service_charge AS tong_thanh_toan
FROM `order` o
LEFT JOIN customer cust ON cust.id = o.customer
LEFT JOIN floor_table ft ON ft.id = o.`table`
LEFT JOIN order_type ot ON ot.id = o.order_type
LEFT JOIN order_item oi ON oi.`order` = o.id
LEFT JOIN (
  SELECT oi2.`order`, SUM(oim.price) AS tien_topping
  FROM order_item_modifier oim
  JOIN order_item oi2 ON oi2.id = oim.order_item
  WHERE oi2.kitchen_status <> 'cancelled'
  GROUP BY oi2.`order`
) mod_sum ON mod_sum.`order` = o.id
GROUP BY o.id, o.order_number, khach_hang, sdt_khach, thoi_gian_khach, nguon_don, vi_tri_hoac_loai, o.status, mod_sum.tien_topping, o.service_charge
ORDER BY o.created_at;

-- Q5: Danh sách món đang chờ / đang nấu tại từng trạm bếp (màn hình KDS bếp)
SELECT
  k.name AS tram_bep,
  o.order_number,
  ft.name AS ban,
  mi.name AS ten_mon,
  oi.quantity AS so_luong,
  oi.kitchen_status AS trang_thai_bep,
  oi.comments AS ghi_chu
FROM order_item oi
JOIN `order` o ON o.id = oi.`order`
JOIN menu_item mi ON mi.id = oi.item
LEFT JOIN kitchen k ON k.id = oi.kitchen
LEFT JOIN floor_table ft ON ft.id = o.`table`
WHERE oi.kitchen_status IN ('pending', 'preparing', 'ready')
ORDER BY o.created_at, k.priority;

-- Q6: Doanh thu theo từng hình thức thanh toán (chỉ tính giao dịch đã thu tiền)
SELECT
  pt.name AS hinh_thuc_thanh_toan,
  COUNT(op.id) AS so_giao_dich,
  SUM(op.amount) AS tong_tien
FROM order_payment op
JOIN payment_type pt ON pt.id = op.payment_type
WHERE op.status = 'paid'
GROUP BY pt.id, pt.name
ORDER BY tong_tien DESC;

-- Q7: Top món bán chạy (không tính món bị hủy)
SELECT
  mi.name AS ten_mon,
  SUM(oi.quantity) AS tong_so_luong,
  SUM(oi.quantity * oi.price) AS doanh_thu_mon
FROM order_item oi
JOIN menu_item mi ON mi.id = oi.item
JOIN `order` o ON o.id = oi.`order`
WHERE oi.kitchen_status <> 'cancelled' AND o.status <> 'voided'
GROUP BY mi.id, mi.name
ORDER BY tong_so_luong DESC, doanh_thu_mon DESC;

-- Q8: Đối chiếu tiền thu thực tế theo hình thức thanh toán so với phiếu kết ca (kèm người mở ca, kết ca, duyệt ca)
SELECT
  dc.id AS ma_ket_ca,
  s.name AS ca_lam,
  CONCAT(uo.last_name, ' ', uo.first_name) AS nguoi_mo_ca,
  CONCAT(uc.last_name, ' ', uc.first_name) AS nguoi_ket_ca,
  CONCAT(ua.last_name, ' ', ua.first_name) AS nguoi_duyet_ca,
  dc.opening_balance AS quy_dau_ca,
  dc.total_cash AS tien_mat_ghi_nhan,
  dc.total_other_payments AS thanh_toan_khac,
  dc.expenses AS chi_phi_hoan_tien,
  (dc.opening_balance + dc.total_cash + dc.total_other_payments - dc.expenses) AS quy_tinh_toan,
  dc.closing_balance AS quy_chot_ca,
  dc.actual_cash AS tien_mat_thuc_kiem,
  dc.cash_variance AS chenh_lech_ket
FROM day_closing dc
LEFT JOIN shift s ON s.id = dc.shift
LEFT JOIN `user` uo ON uo.id = dc.opened_by
LEFT JOIN `user` uc ON uc.id = dc.closed_by
LEFT JOIN `user` ua ON ua.id = dc.approved_by;

-- Q9: Cảnh báo nguyên liệu tồn kho dưới ngưỡng tối thiểu (min_stock)
SELECT
  ii.code AS ma_nl,
  ii.name AS ten_nguyen_lieu,
  ic.name AS nhom,
  u.code AS dvt,
  ii.stock_quantity AS ton_hien_tai,
  ii.min_stock AS nguong_toi_thieu,
  (ii.min_stock - ii.stock_quantity) AS can_nhap_them
FROM inventory_item ii
LEFT JOIN inventory_category ic ON ic.id = ii.category
LEFT JOIN inventory_uom u ON u.id = ii.uom
WHERE ii.stock_quantity < ii.min_stock
ORDER BY can_nhap_them DESC;

-- Q10: Định lượng nguyên liệu cần dùng và chi phí nguyên liệu ước tính cho từng món ăn
SELECT
  mi.name AS ten_mon,
  ii.name AS nguyen_lieu,
  mir.quantity AS dinh_luong,
  u.code AS dvt,
  ROUND(mir.quantity * ii.average_price, 0) AS chi_phi_uoc_tinh
FROM menu_item_recipe mir
JOIN menu_item mi ON mi.id = mir.menu_item
JOIN inventory_item ii ON ii.id = mir.item
LEFT JOIN inventory_uom u ON u.id = ii.uom
ORDER BY mi.name, ii.name;

-- Q11: Tổng hợp nhập kho theo nhà cung cấp
SELECT
  s.name AS nha_cung_cap,
  COUNT(DISTINCT ip.id) AS so_phieu_nhap,
  SUM(ipi.total_cost) AS tong_gia_tri_nhap
FROM inventory_purchase ip
JOIN inventory_supplier s ON s.id = ip.supplier
JOIN inventory_purchase_item ipi ON ipi.purchase = ip.id
WHERE ip.status = 'posted'
GROUP BY s.id, s.name;

-- Q12: Thống kê chấm công, đi muộn và thời lượng làm việc của nhân viên
SELECT
  u.employee_number AS ma_nv,
  CONCAT(u.last_name, ' ', u.first_name) AS ho_ten,
  r.name AS vai_tro,
  s.name AS ca_lam,
  te.clock_in,
  te.clock_out,
  te.late_minutes AS phut_di_muon,
  te.work_minutes AS phut_lam_viec,
  te.status AS trang_thai_cham_cong
FROM time_entry te
JOIN `user` u ON u.id = te.user
LEFT JOIN user_role r ON r.id = u.user_role
LEFT JOIN scheduled_shift ss ON ss.id = te.scheduled_shift
LEFT JOIN shift s ON s.id = ss.shift
ORDER BY te.clock_in;

-- Q13: Truy vết đầy đủ các tác nhân trên đơn hàng & thanh toán (khách hàng không login, người lên đơn, phục vụ, order món, bếp, thanh toán, thu ngân)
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
LEFT JOIN customer cust ON cust.id = o.customer
LEFT JOIN floor_table ft ON ft.id = o.`table`
LEFT JOIN order_type ot ON ot.id = o.order_type
LEFT JOIN `user` ucr ON ucr.id = o.created_by
LEFT JOIN `user` uw ON uw.id = o.waiter
LEFT JOIN order_item oi ON oi.`order` = o.id
LEFT JOIN menu m ON m.id = oi.menu
LEFT JOIN menu_item mi ON mi.id = oi.item
LEFT JOIN `user` uoi ON uoi.id = oi.created_by
LEFT JOIN `user` uprep ON uprep.id = oi.prepared_by
LEFT JOIN `user` userv ON userv.id = oi.served_by
LEFT JOIN order_payment op ON op.`order` = o.id
LEFT JOIN customer cust_pay ON cust_pay.id = op.customer
LEFT JOIN payment_type pt ON pt.id = op.payment_type
LEFT JOIN `user` upaycr ON upaycr.id = op.created_by
LEFT JOIN `user` urec ON urec.id = op.received_by
ORDER BY o.created_at, oi.id, op.paid_at;

-- Q14: Truy vết nhân sự bắt đầu làm việc, phân ca và kết ca
SELECT
  ss.work_date AS ngay_lam,
  s.name AS ca_lam,
  CONCAT(u.last_name, ' ', u.first_name) AS nhan_vien,
  r.name AS vai_tro,
  CONCAT(uas.last_name, ' ', uas.first_name) AS nguoi_phan_ca,
  te.clock_in AS bat_dau_lam,
  te.clock_out AS tan_ca,
  te.work_minutes AS phut_lam_viec,
  CONCAT(uap.last_name, ' ', uap.first_name) AS quan_ly_duyet_cong
FROM scheduled_shift ss
JOIN `user` u ON u.id = ss.user
LEFT JOIN user_role r ON r.id = u.user_role
LEFT JOIN shift s ON s.id = ss.shift
LEFT JOIN `user` uas ON uas.id = ss.created_by
LEFT JOIN time_entry te ON te.scheduled_shift = ss.id
LEFT JOIN `user` uap ON uap.id = te.approved_by
ORDER BY ss.work_date, s.start_time, u.employee_number;
