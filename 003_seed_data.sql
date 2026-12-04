-- Dữ liệu mẫu kiểm thử toàn diện cho 36 bảng Hệ thống quản lý nhà hàng
SET NAMES utf8mb4;

-- 1. NHÂN SỰ, PHÂN QUYỀN & CA LÀM (5 bảng — khách hàng không login nên không nằm trong user)
INSERT INTO `user_role` (`id`, `name`, `description`, `permissions`) VALUES
  ('role-mgr', 'Quản lý', 'Quản lý vận hành, thực đơn, định lượng, phân ca, duyệt chấm công/hủy/hoàn/kho và duyệt kết ca', JSON_ARRAY('menu.manage', 'recipe.manage', 'shift.schedule', 'attendance.approve', 'order.create', 'order.serve', 'order.void', 'order.void_approve', 'order.refund', 'order.refund_approve', 'payment.create', 'payment.receive', 'day_closing.open', 'day_closing.close', 'day_closing.approve', 'inventory.purchase', 'inventory.issue', 'inventory.approve')),
  ('role-cashier', 'Thu ngân', 'Lên đơn tại quầy, giao hàng, phục vụ mang đi, thu tiền, hoàn tiền và kết ca', JSON_ARRAY('order.create', 'order.serve', 'order.void', 'payment.create', 'payment.receive', 'order.refund', 'day_closing.open', 'day_closing.close')),
  ('role-waiter', 'Phục vụ', 'Nhận bàn, ghi order, phục vụ món, lập yêu cầu hủy/thanh toán', JSON_ARRAY('order.create', 'order.serve', 'order.void', 'payment.create')),
  ('role-chef', 'Đầu bếp', 'Nhận phiếu bếp, chế biến món, thiết lập định lượng và xuất kho nguyên liệu', JSON_ARRAY('kitchen.prepare', 'recipe.manage', 'inventory.issue')),
  ('role-bar', 'Pha chế', 'Nhân viên pha chế, nhận món tại quầy bar và xuất nguyên liệu pha chế', JSON_ARRAY('kitchen.prepare', 'inventory.issue'));

INSERT INTO `shift` (`id`, `name`, `start_time`, `end_time`, `ends_next_day`, `salary_multiplier`) VALUES
  ('shift-morning', 'Ca sáng', '07:00:00', '15:00:00', 0, 1),
  ('shift-afternoon', 'Ca chiều', '15:00:00', '23:00:00', 0, 1),
  ('shift-night', 'Ca đêm', '22:00:00', '06:00:00', 1, 1.3);

INSERT INTO `account` (`id`, `login`, `password`, `first_name`, `last_name`, `phone`, `email`, `created_by`) VALUES
  ('u-admin', 'admin', SHA2('Admin@123', 256), 'Hệ thống', 'Quản trị', '0901000000', 'admin@nhahang.vn', NULL),
  ('u-mgr', 'quanly', SHA2('Quanly@123', 256), 'Quân', 'Nguyễn Minh', '0901000001', 'quan.nm@nhahang.vn', 'u-admin'),
  ('u-cashier', 'thungan1', SHA2('Thungan@123', 256), 'Hà', 'Trần Thu', '0901000002', 'ha.tt@nhahang.vn', 'u-admin'),
  ('u-waiter1', 'phucvu1', SHA2('Phucvu@123', 256), 'Nam', 'Lê Hoàng', '0901000003', 'nam.lh@nhahang.vn', 'u-admin'),
  ('u-chef1', 'bep1', SHA2('Bep@123', 256), 'Bảo', 'Phạm Quốc', '0901000004', 'bao.pq@nhahang.vn', 'u-admin'),
  ('u-bar1', 'phache1', SHA2('Phache@123', 256), 'Anh', 'Võ Lan', '0901000005', 'anh.vl@nhahang.vn', 'u-admin');

INSERT INTO `admin` (`id`) VALUES
  ('u-admin');

INSERT INTO `employee` (`id`, `employee_number`, `gender`, `date_of_birth`, `address`, `user_role`, `user_shift`, `hire_date`, `salary`, `employment_status`) VALUES
  ('u-mgr', 'NV001', 'male', '1992-04-15', '12 Láng Hạ, Đống Đa, Hà Nội', 'role-mgr', 'shift-morning', '2024-01-10', 75000, 'active'),
  ('u-cashier', 'NV002', 'female', '1998-09-20', '45 Kim Mã, Ba Đình, Hà Nội', 'role-cashier', 'shift-morning', '2024-03-15', 40000, 'active'),
  ('u-waiter1', 'NV003', 'male', '2001-02-11', '78 Giải Phóng, Hoàng Mai, Hà Nội', 'role-waiter', 'shift-morning', '2025-02-01', 30000, 'active'),
  ('u-chef1', 'NV004', 'male', '1994-07-08', '23 Xã Đàn, Đống Đa, Hà Nội', 'role-chef', 'shift-morning', '2024-06-20', 60000, 'active'),
  ('u-bar1', 'NV005', 'female', '2000-11-30', '56 Cầu Giấy, Hà Nội', 'role-bar', 'shift-morning', '2025-05-12', 35000, 'active');

INSERT INTO `scheduled_shift` (`id`, `user`, `shift`, `created_by`, `work_date`, `start_at`, `end_at`, `status`, `notes`) VALUES
  ('ss-01', 'u-cashier', 'shift-morning', 'u-mgr', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'completed', 'Ca mở hàng sáng'),
  ('ss-02', 'u-waiter1', 'shift-morning', 'u-mgr', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'completed', 'Phụ trách tầng 1'),
  ('ss-03', 'u-chef1', 'shift-morning', 'u-mgr', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'in_progress', 'Trực bếp nóng & bếp lạnh'),
  ('ss-04', 'u-bar1', 'shift-morning', 'u-mgr', '2026-12-03', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'in_progress', 'Quầy pha chế ca sáng'),
  ('ss-05', 'u-bar1', 'shift-afternoon', 'u-mgr', '2026-12-03', '2026-12-03 15:00:00', '2026-12-03 23:00:00', 'scheduled', 'Tăng ca chiều quầy bar'),
  ('ss-06', 'u-bar1', 'shift-night', 'u-mgr', '2026-12-04', '2026-12-04 22:00:00', '2026-12-05 06:00:00', 'completed', 'Ca đêm, áp dụng hệ số lương 1.3');

INSERT INTO `time_entry` (`id`, `user`, `scheduled_shift`, `clock_in`, `clock_out`, `status`, `approved_by`, `notes`) VALUES
  ('te-01', 'u-cashier', 'ss-01', '2026-12-03 06:58:00', '2026-12-03 15:05:00', 'approved', 'u-mgr', 'Đúng giờ'),
  ('te-02', 'u-waiter1', 'ss-02', '2026-12-03 07:10:00', '2026-12-03 15:00:00', 'approved', 'u-mgr', 'Đi muộn 10 phút do kẹt xe'),
  ('te-03', 'u-chef1', 'ss-03', '2026-12-03 06:55:00', NULL, 'open', NULL, 'Đang trong ca bếp'),
  ('te-04', 'u-bar1', 'ss-04', '2026-12-03 06:57:00', NULL, 'open', NULL, 'Đang trực quầy pha chế'),
  ('te-05', 'u-bar1', 'ss-06', '2026-12-04 22:00:00', '2026-12-05 06:00:00', 'approved', 'u-mgr', 'Ca đêm đã duyệt, tính lương theo hệ số 1.3');

-- 2. KHU VỰC, BÀN ĂN & KHÁCH HÀNG KHÔNG LOGIN (4 bảng)
INSERT INTO `floor` (`id`, `name`, `priority`) VALUES
  ('floor-1', 'Tầng 1 - Sảnh chính', 1),
  ('floor-2', 'Tầng 2 - Phòng VIP', 2);

INSERT INTO `floor_table` (`id`, `floor`, `assigned_waiter`, `name`, `number`, `capacity`, `qr_token`, `priority`) VALUES
  ('tbl-101', 'floor-1', 'u-waiter1', 'Bàn 101', '101', 4, 'QR-101', 1),
  ('tbl-102', 'floor-1', 'u-waiter1', 'Bàn 102', '102', 4, 'QR-102', 2),
  ('tbl-103', 'floor-1', 'u-waiter1', 'Bàn 103', '103', 6, 'QR-103', 3),
  ('tbl-201', 'floor-2', 'u-waiter1', 'VIP 201', '201', 8, 'QR-201', 1),
  ('tbl-202', 'floor-2', 'u-waiter1', 'VIP 202', '202', 10, 'QR-202', 2);

INSERT INTO `order_type` (`id`, `name`, `allow_service_charges`, `priority`) VALUES
  ('ot-dinein', 'Tại bàn', 1, 1),
  ('ot-takeaway', 'Mang đi', 0, 2),
  ('ot-delivery', 'Giao hàng', 0, 3);

INSERT INTO `customer` (`id`, `name`, `phone`, `email`, `address`, `notes`) VALUES
  ('cust-01', 'Nguyễn Văn An', '0912345001', 'an.nv@gmail.com', '10 Bà Triệu, Hoàn Kiếm, Hà Nội', 'Khách quen ăn sáng'),
  ('cust-02', 'Trần Thị Bình', '0912345002', NULL, '88 Trần Duy Hưng, Cầu Giấy, Hà Nội', 'Hay đặt mang về'),
  ('cust-03', 'Anh Tuấn', '0912345003', NULL, NULL, 'Khách tại bàn 102'),
  ('cust-04', 'Chị Lan', '0912345004', 'lan.pt@gmail.com', '25 Nguyễn Chí Thanh, Đống Đa, Hà Nội', 'Đặt bàn nhóm bạn'),
  ('cust-05', 'Hoàng Quốc Việt', '0912345005', NULL, '120 Hoàng Quốc Việt, Cầu Giấy, Hà Nội', 'Khách đặt giao hàng');

-- 3. THỰC ĐƠN, MÓN ĂN, TÙY CHỌN & ĐỊNH LƯỢNG (Admin/Quản lý quản lý thực đơn & món; Đầu bếp lập định lượng)
INSERT INTO `category` (`id`, `name`, `parent`, `created_by`, `updated_by`, `priority`, `show_in_menu`) VALUES
  ('cat-food', 'Món ăn', NULL, 'u-admin', 'u-admin', 1, 1),
  ('cat-appetizer', 'Khai vị', 'cat-food', 'u-admin', 'u-admin', 2, 1),
  ('cat-main', 'Món chính', 'cat-food', 'u-admin', 'u-mgr', 3, 1),
  ('cat-drink', 'Đồ uống', NULL, 'u-admin', 'u-admin', 4, 1),
  ('cat-dessert', 'Tráng miệng', NULL, 'u-admin', 'u-admin', 5, 1);

INSERT INTO `kitchen` (`id`, `name`, `priority`) VALUES
  ('kit-hot', 'Bếp nóng', 1),
  ('kit-cold', 'Bếp lạnh', 2),
  ('kit-bar', 'Quầy pha chế', 3);

INSERT INTO `menu_item` (`id`, `number`, `name`, `category`, `kitchen`, `created_by`, `updated_by`, `price`, `cost`, `image_url`, `is_available`, `priority`) VALUES
  ('mi-goi', 'M01', 'Gỏi cuốn tôm thịt', 'cat-appetizer', 'kit-cold', 'u-admin', 'u-admin', 55000, 22000, '/images/goi-cuon.jpg', 1, 1),
  ('mi-pho', 'M02', 'Phở bò đặc biệt', 'cat-main', 'kit-hot', 'u-admin', 'u-mgr', 75000, 32000, '/images/pho-bo.jpg', 1, 2),
  ('mi-buncha', 'M03', 'Bún chả Hà Nội', 'cat-main', 'kit-hot', 'u-admin', 'u-mgr', 65000, 28000, '/images/bun-cha.jpg', 1, 3),
  ('mi-comtam', 'M04', 'Cơm tấm sườn bì chả', 'cat-main', 'kit-hot', 'u-admin', 'u-mgr', 60000, 25000, '/images/com-tam.jpg', 1, 4),
  ('mi-tradao', 'M05', 'Trà đào cam sả', 'cat-drink', 'kit-bar', 'u-admin', 'u-mgr', 35000, 10000, '/images/tra-dao.jpg', 1, 5),
  ('mi-caphe', 'M06', 'Cà phê sữa đá', 'cat-drink', 'kit-bar', 'u-admin', 'u-mgr', 30000, 8000, '/images/ca-phe.jpg', 1, 6),
  ('mi-che', 'M07', 'Chè khúc bạch', 'cat-dessert', 'kit-cold', 'u-admin', 'u-admin', 35000, 12000, '/images/che-khuc-bach.jpg', 1, 7);

INSERT INTO `menu` (`id`, `name`, `created_by`, `updated_by`, `start_from`, `end_time`, `active`) VALUES
  ('menu-lunch', 'Thực đơn Trưa ưu đãi', 'u-admin', 'u-mgr', '10:00:00', '14:00:00', 1),
  ('menu-all', 'Thực đơn Cả ngày', 'u-admin', 'u-admin', '07:00:00', '22:00:00', 1);

INSERT INTO `menu_menu_item` (`id`, `menu`, `menu_item`, `price`, `active`, `created_by`, `updated_by`) VALUES
  ('mmi-01', 'menu-lunch', 'mi-pho', 70000, 1, 'u-admin', 'u-admin'),
  ('mmi-02', 'menu-lunch', 'mi-buncha', 60000, 1, 'u-admin', 'u-admin'),
  ('mmi-03', 'menu-lunch', 'mi-comtam', 55000, 1, 'u-admin', 'u-admin'),
  ('mmi-04', 'menu-lunch', 'mi-tradao', 35000, 1, 'u-admin', 'u-admin'),
  ('mmi-05', 'menu-all', 'mi-goi', 55000, 1, 'u-admin', 'u-admin'),
  ('mmi-06', 'menu-all', 'mi-pho', 75000, 1, 'u-admin', 'u-admin'),
  ('mmi-07', 'menu-all', 'mi-buncha', 65000, 1, 'u-admin', 'u-admin'),
  ('mmi-08', 'menu-all', 'mi-comtam', 60000, 1, 'u-admin', 'u-admin'),
  ('mmi-09', 'menu-all', 'mi-tradao', 35000, 1, 'u-admin', 'u-admin'),
  ('mmi-10', 'menu-all', 'mi-caphe', 30000, 1, 'u-admin', 'u-admin'),
  ('mmi-11', 'menu-all', 'mi-che', 35000, 1, 'u-admin', 'u-admin');

INSERT INTO `modifier_group` (`id`, `name`, `min_select`, `max_select`, `priority`, `created_by`, `updated_by`) VALUES
  ('mg-topping', 'Topping thêm', 0, 3, 1, 'u-admin', 'u-admin'),
  ('mg-ice', 'Mức đá', 1, 1, 2, 'u-admin', 'u-admin'),
  ('mg-sugar', 'Mức đường', 1, 1, 3, 'u-admin', 'u-admin');

INSERT INTO `modifier` (`id`, `modifier_group`, `name`, `price`, `created_by`, `updated_by`) VALUES
  ('mod-egg', 'mg-topping', 'Trứng chần', 10000, 'u-admin', 'u-admin'),
  ('mod-beef', 'mg-topping', 'Thêm thịt bò', 25000, 'u-admin', 'u-admin'),
  ('mod-pearl', 'mg-topping', 'Trân châu trắng', 8000, 'u-admin', 'u-admin'),
  ('mod-ice-less', 'mg-ice', 'Ít đá', 0, 'u-admin', 'u-admin'),
  ('mod-ice-normal', 'mg-ice', 'Đá bình thường', 0, 'u-admin', 'u-admin'),
  ('mod-sugar-50', 'mg-sugar', '50% đường', 0, 'u-admin', 'u-admin');

INSERT INTO `menu_item_modifier_group` (`id`, `menu_item`, `modifier_group`, `priority`, `created_by`) VALUES
  ('mimg-01', 'mi-pho', 'mg-topping', 1, 'u-admin'),
  ('mimg-02', 'mi-tradao', 'mg-topping', 1, 'u-admin'),
  ('mimg-03', 'mi-tradao', 'mg-ice', 2, 'u-admin'),
  ('mimg-04', 'mi-tradao', 'mg-sugar', 3, 'u-admin'),
  ('mimg-05', 'mi-caphe', 'mg-ice', 1, 'u-admin'),
  ('mimg-06', 'mi-caphe', 'mg-sugar', 2, 'u-admin');

-- 5. KHO NGUYÊN LIỆU & NHÀ CUNG CẤP (nhập - xuất khớp tồn kho thực tế)
INSERT INTO `inventory_category` (`id`, `name`, `priority`) VALUES
  ('ic-meat', 'Thịt & Hải sản', 1),
  ('ic-veg', 'Rau củ & Gia vị', 2),
  ('ic-dry', 'Gạo, Bún & Bánh phở', 3),
  ('ic-bev', 'Trà, Cà phê & Sữa', 4);

INSERT INTO `inventory_uom` (`id`, `code`, `name`, `base_factor`, `is_active`) VALUES
  ('uom-kg', 'kg', 'Kilôgam', 1, 1),
  ('uom-g', 'g', 'Gam', 0.001, 1),
  ('uom-l', 'l', 'Lít', 1, 1),
  ('uom-hop', 'hop', 'Hộp', 1, 1);

INSERT INTO `inventory_supplier` (`id`, `name`, `phone`, `email`, `address`) VALUES
  ('sup-meat', 'Công ty Thực phẩm Sạch Việt', '0909111222', 'sales@tpviet.vn', '123 Nguyễn Trãi, Thanh Xuân, Hà Nội'),
  ('sup-bev', 'Công ty Nguyên liệu Pha chế Á Châu', '0909333444', 'order@achau.vn', '45 Lê Văn Lương, Cầu Giấy, Hà Nội');

INSERT INTO `inventory_item` (`id`, `code`, `name`, `category`, `uom`, `stock_quantity`, `min_stock`, `average_price`) VALUES
  ('ing-beef', 'NL-01', 'Thịt bò thăn', 'ic-meat', 'uom-kg', 18.5, 5.0, 240000),
  ('ing-pork', 'NL-02', 'Thịt ba chỉ', 'ic-meat', 'uom-kg', 11.0, 5.0, 145000),
  ('ing-noodle', 'NL-03', 'Bánh phở tươi', 'ic-dry', 'uom-kg', 2.0, 5.0, 22000),
  ('ing-tea', 'NL-04', 'Trà đen túi lọc', 'ic-bev', 'uom-hop', 10.0, 5.0, 65000),
  ('ing-peach', 'NL-05', 'Đào ngâm hộp', 'ic-bev', 'uom-hop', 3.0, 4.0, 52000),
  ('ing-milk', 'NL-06', 'Sữa đặc', 'ic-bev', 'uom-hop', 20.0, 5.0, 24000);

INSERT INTO `menu_item_recipe` (`id`, `menu_item`, `item`, `quantity`, `created_by`, `updated_by`) VALUES
  ('mir-01', 'mi-pho', 'ing-beef', 0.18, 'u-chef1', 'u-mgr'),
  ('mir-02', 'mi-pho', 'ing-noodle', 0.22, 'u-chef1', 'u-mgr'),
  ('mir-03', 'mi-buncha', 'ing-pork', 0.16, 'u-chef1', 'u-mgr'),
  ('mir-04', 'mi-comtam', 'ing-pork', 0.15, 'u-chef1', 'u-mgr'),
  ('mir-05', 'mi-tradao', 'ing-tea', 0.05, 'u-bar1', 'u-mgr'),
  ('mir-06', 'mi-tradao', 'ing-peach', 0.10, 'u-bar1', 'u-mgr'),
  ('mir-07', 'mi-caphe', 'ing-milk', 0.08, 'u-bar1', 'u-mgr');

INSERT INTO `inventory_purchase` (`id`, `invoice_number`, `supplier`, `created_by`, `approved_by`, `status`, `comments`, `created_at`) VALUES
  ('pur-01', 'PN-202612-01', 'sup-meat', 'u-mgr', 'u-admin', 'posted', 'Nhập thịt tươi & bánh phở đầu ngày', '2026-12-03 06:30:00'),
  ('pur-02', 'PN-202612-02', 'sup-bev', 'u-mgr', 'u-admin', 'posted', 'Nhập nguyên liệu quầy bar', '2026-12-03 06:45:00'),
  ('pur-03', 'PN-202612-03', 'sup-bev', 'u-mgr', NULL, 'draft', 'Phiếu nháp chờ quản lý duyệt; chưa cộng tồn kho', '2026-12-03 11:00:00');

INSERT INTO `inventory_purchase_item` (`id`, `purchase`, `item`, `quantity`, `unit_price`, `expiry_date`) VALUES
  ('pi-01', 'pur-01', 'ing-beef', 20, 240000, '2026-12-06'),
  ('pi-02', 'pur-01', 'ing-pork', 12, 145000, '2026-12-05'),
  ('pi-03', 'pur-01', 'ing-noodle', 6, 22000, '2026-12-04'),
  ('pi-04', 'pur-02', 'ing-tea', 10, 65000, '2027-06-01'),
  ('pi-05', 'pur-02', 'ing-peach', 5, 52000, '2027-03-01'),
  ('pi-06', 'pur-02', 'ing-milk', 22, 24000, '2027-05-01'),
  ('pi-07', 'pur-03', 'ing-tea', 2, 65000, '2027-06-01');

-- 4. ĐƠN HÀNG, MÓN TRONG ĐƠN, TÙY CHỌN, THANH TOÁN, HỦY/HOÀN & KẾT CA
INSERT INTO `payment_type` (`id`, `name`) VALUES
  ('pt-transfer', 'Chuyển khoản QR'),
  ('pt-card', 'Thẻ ATM / Visa');

-- Đơn hàng gắn khách hàng không login (`customer` + snapshot thông tin) & đầy đủ tác nhân nhân viên
INSERT INTO `order` (`id`, `order_number`, `table`, `order_type`, `scheduled_shift`, `customer`, `waiter`, `created_by`, `order_source`, `customer_name`, `customer_phone`, `delivery_address`, `customer_arrived_at`, `customer_type`, `covers`, `status`, `service_charge`, `notes`, `created_at`, `completed_at`) VALUES
  ('ord-01', 'ORD-20261203-01', 'tbl-101', 'ot-dinein', 'ss-02', 'cust-01', 'u-waiter1', 'u-waiter1', 'pos', 'Nguyễn Văn An', '0912345001', NULL, '2026-12-03 08:05:00', 'walk_in', 3, 'completed', 10000, 'Khách bàn 101 ăn sáng', '2026-12-03 08:10:00', '2026-12-03 09:05:00'),
  ('ord-02', 'ORD-20261203-02', 'tbl-102', 'ot-dinein', 'ss-02', 'cust-03', 'u-waiter1', 'u-waiter1', 'pos', 'Anh Tuấn', '0912345003', NULL, '2026-12-03 11:15:00', 'walk_in', 2, 'open', 0, 'Đang phục vụ bàn 102', '2026-12-03 11:20:00', NULL),
  ('ord-03', 'ORD-20261203-03', NULL, 'ot-takeaway', 'ss-01', 'cust-02', NULL, 'u-cashier', 'counter', 'Trần Thị Bình', '0912345002', NULL, '2026-12-03 11:42:00', 'takeaway', 1, 'completed', 0, 'Khách đặt mang về', '2026-12-03 11:45:00', '2026-12-03 12:00:00'),
  ('ord-04', 'ORD-20261203-04', 'tbl-103', 'ot-dinein', 'ss-02', 'cust-04', 'u-waiter1', 'u-waiter1', 'pos', 'Chị Lan', '0912345004', NULL, '2026-12-03 12:10:00', 'walk_in', 2, 'refunded', 0, 'Hoàn tiền 1 món gỏi cuốn', '2026-12-03 12:15:00', '2026-12-03 12:50:00'),
  ('ord-05', 'ORD-20261203-05', NULL, 'ot-delivery', 'ss-05', 'cust-05', NULL, 'u-cashier', 'phone', 'Hoàng Quốc Việt', '0912345005', '120 Hoàng Quốc Việt, Cầu Giấy, Hà Nội', '2026-12-03 15:10:00', 'delivery', 1, 'completed', 0, 'Giao hàng ca chiều', '2026-12-03 15:12:00', '2026-12-03 15:35:00'),
  ('ord-06', 'ORD-20261203-06', 'tbl-202', 'ot-dinein', 'ss-05', NULL, 'u-waiter1', NULL, 'qr', 'Khách QR VIP 202', NULL, NULL, '2026-12-03 15:20:00', 'qr_guest', 4, 'open', 0, 'Khách quét QR bàn tự gọi món không login', '2026-12-03 15:20:00', NULL),
  ('ord-07', 'ORD-20261203-07', NULL, 'ot-takeaway', 'ss-01', NULL, NULL, 'u-cashier', 'counter', NULL, NULL, NULL, '2026-12-03 13:00:00', 'walk_in', 1, 'voided', 0, 'Khách hủy toàn bộ đơn trước khi pha chế', '2026-12-03 13:00:00', NULL);

INSERT INTO `order_item` (`id`, `order`, `item`, `menu`, `kitchen`, `quantity`, `price`, `kitchen_status`, `comments`, `created_by`, `prepared_by`, `served_by`, `completed_at`) VALUES
  ('oi-01', 'ord-01', 'mi-pho', 'menu-all', 'kit-hot', 2, 75000, 'served', 'Không hành', 'u-waiter1', 'u-chef1', 'u-waiter1', '2026-12-03 08:22:00'),
  ('oi-02', 'ord-01', 'mi-tradao', 'menu-all', 'kit-bar', 2, 35000, 'served', NULL, 'u-waiter1', 'u-bar1', 'u-waiter1', '2026-12-03 08:16:00'),
  ('oi-03', 'ord-01', 'mi-che', 'menu-all', 'kit-cold', 1, 35000, 'cancelled', 'Khách hủy trước khi làm', 'u-waiter1', NULL, NULL, NULL),
  ('oi-04', 'ord-02', 'mi-buncha', 'menu-all', 'kit-hot', 2, 65000, 'preparing', NULL, 'u-waiter1', 'u-chef1', NULL, NULL),
  ('oi-05', 'ord-02', 'mi-caphe', 'menu-all', 'kit-bar', 1, 30000, 'ready', NULL, 'u-waiter1', 'u-bar1', NULL, '2026-12-03 11:25:00'),
  ('oi-06', 'ord-03', 'mi-comtam', 'menu-all', 'kit-hot', 2, 60000, 'served', 'Đóng hộp riêng', 'u-cashier', 'u-chef1', 'u-cashier', '2026-12-03 11:55:00'),
  ('oi-07', 'ord-04', 'mi-goi', 'menu-all', 'kit-cold', 1, 55000, 'served', 'Ra món chậm', 'u-waiter1', 'u-chef1', 'u-waiter1', '2026-12-03 12:40:00'),
  ('oi-08', 'ord-04', 'mi-tradao', 'menu-all', 'kit-bar', 1, 35000, 'served', NULL, 'u-waiter1', 'u-bar1', 'u-waiter1', '2026-12-03 12:22:00'),
  ('oi-09', 'ord-05', 'mi-pho', 'menu-all', 'kit-hot', 1, 75000, 'served', 'Đóng gói riêng nước dùng', 'u-cashier', 'u-chef1', 'u-cashier', '2026-12-03 15:25:00'),
  ('oi-10', 'ord-06', 'mi-tradao', 'menu-all', 'kit-bar', 2, 35000, 'pending', 'Khách tự gọi qua QR', NULL, NULL, NULL, NULL),
  ('oi-11', 'ord-07', 'mi-caphe', 'menu-all', 'kit-bar', 1, 30000, 'cancelled', 'Hủy toàn đơn trước khi pha chế', 'u-cashier', NULL, NULL, NULL);

INSERT INTO `order_item_modifier` (`id`, `order_item`, `modifier`, `price`) VALUES
  ('oim-01', 'oi-01', 'mod-egg', 10000),
  ('oim-02', 'oi-01', 'mod-beef', 25000),
  ('oim-03', 'oi-02', 'mod-ice-less', 0),
  ('oim-04', 'oi-02', 'mod-pearl', 8000),
  ('oim-05', 'oi-05', 'mod-ice-normal', 0),
  ('oim-06', 'oi-05', 'mod-sugar-50', 0);

-- Xuất kho gắn bếp & đơn hàng (khớp tồn kho cuối kỳ)
INSERT INTO `inventory_issue` (`id`, `issue_number`, `issue_type`, `kitchen`, `order`, `created_by`, `approved_by`, `status`, `comments`, `created_at`) VALUES
  ('iss-01', 'PX-202612-01', 'kitchen', 'kit-hot', 'ord-01', 'u-chef1', 'u-mgr', 'posted', 'Xuất thịt bò, thịt lợn và bánh phở cho ca sáng', '2026-12-03 07:15:00'),
  ('iss-02', 'PX-202612-02', 'waste', 'kit-bar', NULL, 'u-bar1', 'u-mgr', 'posted', 'Hủy 2 hộp đào bị móp và xuất sữa đặc pha chế', '2026-12-03 09:00:00');

INSERT INTO `inventory_issue_item` (`id`, `issue`, `item`, `quantity`, `unit_cost`, `comments`) VALUES
  ('ii-01', 'iss-01', 'ing-beef', 1.5, 240000, 'Nấu phở sáng'),
  ('ii-02', 'iss-01', 'ing-pork', 1.0, 145000, 'Chế biến bún chả & cơm tấm'),
  ('ii-03', 'iss-01', 'ing-noodle', 4.0, 22000, 'Bánh phở trong ngày'),
  ('ii-04', 'iss-02', 'ing-peach', 2.0, 52000, 'Hỏng bao bì'),
  ('ii-05', 'iss-02', 'ing-milk', 2.0, 24000, 'Xuất quầy pha chế');

-- 6. KẾT CA CA SÁNG (chèn trước order_payment & order_refund để liên kết khóa ngoại day_closing)
INSERT INTO `day_closing` (`id`, `scheduled_shift`, `opened_by`, `closed_by`, `approved_by`, `date_from`, `date_to`, `status`, `notes`, `closed_at`) VALUES
  ('dc-20261203', 'ss-01', 'u-cashier', 'u-cashier', 'u-mgr', '2026-12-03 07:00:00', '2026-12-03 15:00:00', 'closed', 'Kết ca sáng 03/12/2026', '2026-12-03 15:10:00');

INSERT INTO `order_payment` (`id`, `order`, `payment_type`, `day_closing`, `customer`, `created_by`, `received_by`, `amount`, `status`, `paid_at`, `comments`) VALUES
  ('pay-01', 'ord-01', 'pt-transfer', 'dc-20261203', 'cust-01', 'u-waiter1', 'u-cashier', 150000, 'paid', '2026-12-03 09:05:00', 'Chuyển khoản'),
  ('pay-02', 'ord-01', 'pt-transfer', 'dc-20261203', 'cust-01', 'u-waiter1', 'u-cashier', 123000, 'paid', '2026-12-03 09:05:00', 'Chuyển khoản phần còn lại'),
  ('pay-03', 'ord-03', 'pt-transfer', 'dc-20261203', 'cust-02', 'u-cashier', 'u-cashier', 120000, 'paid', '2026-12-03 12:00:00', 'Thanh toán mang đi'),
  ('pay-04', 'ord-04', 'pt-card', 'dc-20261203', 'cust-04', 'u-waiter1', 'u-cashier', 90000, 'paid', '2026-12-03 12:45:00', 'Quẹt thẻ trước khi hoàn món'),
  ('pay-05', 'ord-05', 'pt-transfer', NULL, 'cust-05', 'u-cashier', 'u-cashier', 75000, 'paid', '2026-12-03 15:35:00', 'Chuyển khoản đơn giao hàng ca chiều'),
  ('pay-06', 'ord-02', 'pt-transfer', NULL, 'cust-03', 'u-waiter1', NULL, 50000, 'pending', '2026-12-03 11:55:00', 'Khách đang mở ứng dụng ngân hàng để chuyển khoản'),
  ('pay-07', 'ord-02', 'pt-transfer', 'dc-20261203', 'cust-03', 'u-waiter1', 'u-cashier', 10000, 'paid', '2026-12-03 11:56:00', 'Thu trước một phần qua chuyển khoản QR');

INSERT INTO `order_void` (`id`, `order`, `order_item`, `quantity`, `reason`, `voided_by`, `approved_by`, `created_at`) VALUES
  ('void-01', 'ord-01', 'oi-03', 1, 'Khách đổi ý trước khi bếp chế biến', 'u-waiter1', 'u-mgr', '2026-12-03 08:25:00'),
  ('void-02', 'ord-07', NULL, 1, 'Khách hủy toàn bộ đơn trước khi pha chế', 'u-cashier', 'u-mgr', '2026-12-03 13:02:00');

INSERT INTO `order_refund` (`id`, `order`, `order_item`, `order_payment`, `payment_type`, `day_closing`, `amount`, `reason`, `created_by`, `approved_by`, `created_at`) VALUES
  ('ref-01', 'ord-04', 'oi-07', 'pay-04', 'pt-transfer', 'dc-20261203', 55000, 'Món ra chậm khách yêu cầu hoàn qua chuyển khoản', 'u-cashier', 'u-mgr', '2026-12-03 12:50:00');
