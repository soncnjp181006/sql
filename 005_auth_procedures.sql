-- Stored Procedures xử lý 100% trên MySQL cho toàn bộ nghiệp vụ & phân quyền:
--   1.  sp_login                      : Đăng nhập (chỉ Admin & Nhân viên; khách hàng không login)
--   2.  sp_bootstrap_admin            : Khởi tạo tài khoản Admin đầu tiên
--   3.  sp_admin_create_employee      : Admin tạo tài khoản nhân viên
--   4.  sp_admin_set_employee_role    : Admin phân quyền / đổi ca làm nhân viên
--   5.  sp_admin_set_employee_status  : Admin khóa / mở khóa tài khoản nhân viên
--   6.  sp_change_password            : Đổi mật khẩu nhân sự
--   7.  sp_admin_upsert_menu          : Admin / Quản lý tạo hoặc cập nhật thực đơn
--   8.  sp_admin_save_menu_item       : Admin / Quản lý tạo hoặc cập nhật món ăn & giá theo thực đơn
--   9.  sp_clock_in                   : Nhân viên chấm công vào ca
--   10. sp_clock_out                  : Nhân viên chấm công ra ca
--   11. sp_approve_time_entry         : Admin / Quản lý duyệt chấm công (không tự duyệt)
--   12. sp_create_order               : Nhân viên lên đơn hoặc khách quét QR tự đặt tại bàn
--   13. sp_add_order_item             : Thêm món vào đơn hàng (đối soát thực đơn & trạm bếp)
--   14. sp_update_order_item_status   : Đầu bếp chế biến / Phục vụ bưng món
--   15. sp_void_order_item            : Hủy món / hủy đơn có duyệt
--   16. sp_create_order_payment       : Tạo giao dịch thanh toán & thu tiền cho khách
--   17. sp_create_order_refund        : Lập & duyệt hoàn tiền cho khách
--   18. sp_post_inventory_purchase    : Duyệt & ghi sổ phiếu nhập kho
--   19. sp_post_inventory_issue       : Duyệt & ghi sổ phiếu xuất kho (kiểm tra đủ tồn)
--   20. sp_close_day                  : Kết ca / chốt quỹ & đối soát cuối ngày
--   21. sp_admin_set_employee_salary  : Admin thiết lập hình thức & mức lương nhân viên
--   22. sp_calculate_payroll          : Tính lương nhân viên theo công đã duyệt
--   23. sp_settle_order_payment       : Thu ngân xác nhận thu tiền cho giao dịch pending
--   24. sp_open_day                   : Mở ca / nhận bàn giao quỹ đầu ca
--   25. sp_approve_day_closing        : Quản lý duyệt phiếu kết ca pending_approval

DROP PROCEDURE IF EXISTS `sp_login`;
DROP PROCEDURE IF EXISTS `sp_bootstrap_admin`;
DROP PROCEDURE IF EXISTS `sp_admin_create_employee`;
DROP PROCEDURE IF EXISTS `sp_admin_set_employee_role`;
DROP PROCEDURE IF EXISTS `sp_admin_set_employee_status`;
DROP PROCEDURE IF EXISTS `sp_change_password`;
DROP PROCEDURE IF EXISTS `sp_admin_upsert_menu`;
DROP PROCEDURE IF EXISTS `sp_admin_save_menu_item`;
DROP PROCEDURE IF EXISTS `sp_clock_in`;
DROP PROCEDURE IF EXISTS `sp_clock_out`;
DROP PROCEDURE IF EXISTS `sp_approve_time_entry`;
DROP PROCEDURE IF EXISTS `sp_create_order`;
DROP PROCEDURE IF EXISTS `sp_add_order_item`;
DROP PROCEDURE IF EXISTS `sp_update_order_item_status`;
DROP PROCEDURE IF EXISTS `sp_void_order_item`;
DROP PROCEDURE IF EXISTS `sp_create_order_payment`;
DROP PROCEDURE IF EXISTS `sp_create_order_refund`;
DROP PROCEDURE IF EXISTS `sp_post_inventory_purchase`;
DROP PROCEDURE IF EXISTS `sp_post_inventory_issue`;
DROP PROCEDURE IF EXISTS `sp_close_day`;
DROP PROCEDURE IF EXISTS `sp_admin_set_employee_salary`;
DROP PROCEDURE IF EXISTS `sp_calculate_payroll`;
DROP PROCEDURE IF EXISTS `sp_settle_order_payment`;
DROP PROCEDURE IF EXISTS `sp_open_day`;
DROP PROCEDURE IF EXISTS `sp_approve_day_closing`;

DELIMITER $$

-- 1. Đăng nhập (chỉ Admin & Nhân viên có vai trò hoạt động)
CREATE PROCEDURE `sp_login`(
  IN p_login VARCHAR(128),
  IN p_password VARCHAR(255)
)
BEGIN
  DECLARE v_user_id VARCHAR(512);

  SELECT u.id INTO v_user_id
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.login = p_login
    AND u.password = SHA2(p_password, 256)
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
  LIMIT 1;

  IF v_user_id IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Sai tên đăng nhập, mật khẩu hoặc tài khoản đã bị khóa';
  END IF;

  SELECT
    u.id,
    u.employee_number,
    u.login,
    u.first_name,
    u.last_name,
    u.user_shift,
    r.id AS role_id,
    r.name AS role_name,
    r.permissions AS role_permissions
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role
  WHERE u.id = v_user_id;
END$$

-- 2. Khởi tạo tài khoản Admin đầu tiên
CREATE PROCEDURE `sp_bootstrap_admin`(
  IN p_user_id VARCHAR(512),
  IN p_login VARCHAR(128),
  IN p_password VARCHAR(255),
  IN p_first_name VARCHAR(128),
  IN p_last_name VARCHAR(128)
)
BEGIN
  DECLARE v_admin_count INT DEFAULT 0;

  SELECT COUNT(*) INTO v_admin_count
  FROM `user`
  WHERE user_role = 'role-admin'
    AND employment_status = 'active'
    AND deleted_at IS NULL;

  IF v_admin_count > 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Đã tồn tại tài khoản Admin trong hệ thống';
  END IF;

  IF p_password IS NULL OR CHAR_LENGTH(p_password) = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Mật khẩu Admin không được để trống';
  END IF;

  INSERT IGNORE INTO `user_role` (`id`, `name`, `description`, `permissions`)
  VALUES (
    'role-admin',
    'Admin',
    'Quản trị hệ thống, tạo và phân quyền tài khoản nhân viên, quản lý thực đơn',
    JSON_ARRAY('*')
  );

  INSERT INTO `user` (
    `id`, `employee_number`, `login`, `password`,
    `first_name`, `last_name`, `user_role`, `employment_status`
  ) VALUES (
    p_user_id, 'ADMIN01', p_login, SHA2(p_password, 256),
    p_first_name, p_last_name, 'role-admin', 'active'
  );
END$$

-- 3. Admin tạo tài khoản nhân viên
CREATE PROCEDURE `sp_admin_create_employee`(
  IN p_admin_id VARCHAR(512),
  IN p_id VARCHAR(512),
  IN p_employee_number VARCHAR(64),
  IN p_login VARCHAR(128),
  IN p_password VARCHAR(255),
  IN p_first_name VARCHAR(128),
  IN p_last_name VARCHAR(128),
  IN p_phone VARCHAR(32),
  IN p_email VARCHAR(255),
  IN p_role_id VARCHAR(512),
  IN p_shift_id VARCHAR(512)
)
BEGIN
  DECLARE v_is_admin INT DEFAULT 0;
  DECLARE v_role_exists INT DEFAULT 0;
  DECLARE v_shift_exists INT DEFAULT 0;

  SELECT COUNT(*) INTO v_is_admin
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_admin_id
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (u.user_role = 'role-admin' OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1);

  IF v_is_admin = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Chỉ Admin đang hoạt động mới có quyền tạo tài khoản nhân viên';
  END IF;

  SELECT COUNT(*) INTO v_role_exists
  FROM `user_role`
  WHERE id = p_role_id AND deleted_at IS NULL;

  IF v_role_exists = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Vai trò được gán không tồn tại';
  END IF;

  IF p_shift_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_shift_exists
    FROM `shift`
    WHERE id = p_shift_id AND deleted_at IS NULL;

    IF v_shift_exists = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ca làm mặc định không tồn tại';
    END IF;
  END IF;

  IF p_password IS NULL OR CHAR_LENGTH(p_password) = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Mật khẩu nhân viên không được để trống';
  END IF;

  INSERT INTO `user` (
    `id`, `employee_number`, `login`, `password`,
    `first_name`, `last_name`, `phone`, `email`,
    `user_role`, `user_shift`, `created_by`, `hire_date`, `employment_status`
  ) VALUES (
    p_id, p_employee_number, p_login, SHA2(p_password, 256),
    p_first_name, p_last_name, p_phone, p_email,
    p_role_id, p_shift_id, p_admin_id, CURRENT_DATE(), 'active'
  );
END$$

-- 4. Admin đổi vai trò & ca làm mặc định nhân viên
CREATE PROCEDURE `sp_admin_set_employee_role`(
  IN p_admin_id VARCHAR(512),
  IN p_target_user_id VARCHAR(512),
  IN p_new_role_id VARCHAR(512),
  IN p_new_shift_id VARCHAR(512)
)
BEGIN
  DECLARE v_is_admin INT DEFAULT 0;
  DECLARE v_role_exists INT DEFAULT 0;
  DECLARE v_target_exists INT DEFAULT 0;
  DECLARE v_shift_exists INT DEFAULT 0;

  SELECT COUNT(*) INTO v_is_admin
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_admin_id
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (u.user_role = 'role-admin' OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1);

  IF v_is_admin = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Chỉ Admin mới có quyền phân quyền nhân viên';
  END IF;

  SELECT COUNT(*) INTO v_target_exists
  FROM `user`
  WHERE id = p_target_user_id AND deleted_at IS NULL;

  IF v_target_exists = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Không tìm thấy tài khoản nhân viên';
  END IF;

  SELECT COUNT(*) INTO v_role_exists
  FROM `user_role`
  WHERE id = p_new_role_id AND deleted_at IS NULL;

  IF v_role_exists = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Vai trò mới không tồn tại';
  END IF;

  IF p_new_shift_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_shift_exists
    FROM `shift`
    WHERE id = p_new_shift_id AND deleted_at IS NULL;

    IF v_shift_exists = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ca làm mới không tồn tại';
    END IF;
  END IF;

  UPDATE `user`
  SET `user_role` = p_new_role_id,
      `user_shift` = p_new_shift_id
  WHERE id = p_target_user_id;
END$$

-- 5. Admin khóa / mở khóa tài khoản nhân viên
CREATE PROCEDURE `sp_admin_set_employee_status`(
  IN p_admin_id VARCHAR(512),
  IN p_target_user_id VARCHAR(512),
  IN p_status VARCHAR(64)
)
BEGIN
  DECLARE v_is_admin INT DEFAULT 0;
  DECLARE v_target_exists INT DEFAULT 0;

  SELECT COUNT(*) INTO v_is_admin
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_admin_id
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (u.user_role = 'role-admin' OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1);

  IF v_is_admin = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Chỉ Admin mới có quyền khóa/mở khóa tài khoản';
  END IF;

  IF p_admin_id = p_target_user_id AND p_status <> 'active' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Admin không thể tự khóa tài khoản của chính mình';
  END IF;

  IF p_status NOT IN ('active', 'inactive') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Trạng thái không hợp lệ (chỉ nhận active hoặc inactive)';
  END IF;

  SELECT COUNT(*) INTO v_target_exists
  FROM `user`
  WHERE id = p_target_user_id AND deleted_at IS NULL;

  IF v_target_exists = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Không tìm thấy tài khoản nhân viên';
  END IF;

  UPDATE `user`
  SET `employment_status` = p_status
  WHERE id = p_target_user_id AND deleted_at IS NULL;
END$$

-- 6. Đổi mật khẩu
CREATE PROCEDURE `sp_change_password`(
  IN p_user_id VARCHAR(512),
  IN p_old_password VARCHAR(255),
  IN p_new_password VARCHAR(255)
)
BEGIN
  DECLARE v_matched INT DEFAULT 0;

  SELECT COUNT(*) INTO v_matched
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_user_id
    AND u.password = SHA2(p_old_password, 256)
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL;

  IF v_matched = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Mật khẩu cũ không đúng hoặc tài khoản đã bị khóa';
  END IF;

  IF p_new_password IS NULL OR CHAR_LENGTH(p_new_password) = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Mật khẩu mới không được để trống';
  END IF;

  UPDATE `user`
  SET `password` = SHA2(p_new_password, 256)
  WHERE id = p_user_id;
END$$

-- 7. Admin / Quản lý tạo hoặc cập nhật thực đơn
CREATE PROCEDURE `sp_admin_upsert_menu`(
  IN p_actor_id VARCHAR(512),
  IN p_menu_id VARCHAR(512),
  IN p_name VARCHAR(255),
  IN p_start_from TIME,
  IN p_end_time TIME,
  IN p_active TINYINT(1)
)
BEGIN
  DECLARE v_has_perm INT DEFAULT 0;
  DECLARE v_exists INT DEFAULT 0;

  SELECT COUNT(*) INTO v_has_perm
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_actor_id
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (
      COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('menu.manage')), 0) = 1
    );

  IF v_has_perm = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Chỉ Admin hoặc người có quyền quản lý thực đơn mới được tạo/sửa thực đơn';
  END IF;

  SELECT COUNT(*) INTO v_exists FROM `menu` WHERE id = p_menu_id AND deleted_at IS NULL;

  IF v_exists = 0 THEN
    INSERT INTO `menu` (`id`, `name`, `created_by`, `updated_by`, `start_from`, `end_time`, `active`)
    VALUES (p_menu_id, p_name, p_actor_id, p_actor_id, p_start_from, p_end_time, COALESCE(p_active, 1));
  ELSE
    UPDATE `menu`
    SET `name` = p_name,
        `updated_by` = p_actor_id,
        `start_from` = p_start_from,
        `end_time` = p_end_time,
        `active` = COALESCE(p_active, `active`)
    WHERE id = p_menu_id AND deleted_at IS NULL;
  END IF;
END$$

-- 8. Admin / Quản lý tạo hoặc cập nhật món ăn & gắn vào thực đơn (tách biệt giá gốc và giá theo thực đơn)
CREATE PROCEDURE `sp_admin_save_menu_item`(
  IN p_actor_id VARCHAR(512),
  IN p_menu_id VARCHAR(512),
  IN p_item_id VARCHAR(512),
  IN p_number VARCHAR(64),
  IN p_name VARCHAR(255),
  IN p_category_id VARCHAR(512),
  IN p_kitchen_id VARCHAR(512),
  IN p_base_price DOUBLE,
  IN p_cost DOUBLE,
  IN p_menu_item_link_id VARCHAR(512),
  IN p_menu_price DOUBLE
)
BEGIN
  DECLARE v_has_perm INT DEFAULT 0;
  DECLARE v_item_exists INT DEFAULT 0;
  DECLARE v_link_exists INT DEFAULT 0;
  DECLARE v_cat_ok INT DEFAULT 0;
  DECLARE v_kit_ok INT DEFAULT 0;
  DECLARE v_menu_ok INT DEFAULT 0;
  DECLARE v_effective_base DOUBLE DEFAULT 0;

  SELECT COUNT(*) INTO v_has_perm
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_actor_id
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (
      COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('menu.manage')), 0) = 1
    );

  IF v_has_perm = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Chỉ Admin hoặc người có quyền quản lý thực đơn mới được tạo/sửa món ăn';
  END IF;

  IF p_base_price IS NOT NULL AND p_base_price < 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Giá bán gốc không thể âm';
  END IF;

  IF p_cost IS NOT NULL AND p_cost < 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Giá vốn không thể âm';
  END IF;

  IF p_menu_price IS NOT NULL AND p_menu_price < 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Giá theo thực đơn không thể âm';
  END IF;

  IF p_category_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_cat_ok FROM `category` WHERE id = p_category_id AND deleted_at IS NULL;
    IF v_cat_ok = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Danh mục món ăn không tồn tại hoặc đã bị xóa';
    END IF;
  END IF;

  IF p_kitchen_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_kit_ok FROM `kitchen` WHERE id = p_kitchen_id AND deleted_at IS NULL;
    IF v_kit_ok = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Trạm bếp không tồn tại hoặc đã bị xóa';
    END IF;
  END IF;

  IF p_menu_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_menu_ok FROM `menu` WHERE id = p_menu_id AND deleted_at IS NULL;
    IF v_menu_ok = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Thực đơn không tồn tại hoặc đã bị xóa';
    END IF;
  END IF;

  SELECT COUNT(*) INTO v_item_exists FROM `menu_item` WHERE id = p_item_id AND deleted_at IS NULL;

  IF v_item_exists = 0 THEN
    INSERT INTO `menu_item` (
      `id`, `number`, `name`, `category`, `kitchen`,
      `created_by`, `updated_by`, `price`, `cost`
    ) VALUES (
      p_item_id, p_number, p_name, p_category_id, p_kitchen_id,
      p_actor_id, p_actor_id, COALESCE(p_base_price, 0), COALESCE(p_cost, 0)
    );
    SET v_effective_base = COALESCE(p_base_price, 0);
  ELSE
    UPDATE `menu_item`
    SET `number` = COALESCE(p_number, `number`),
        `name` = COALESCE(p_name, `name`),
        `category` = COALESCE(p_category_id, `category`),
        `kitchen` = COALESCE(p_kitchen_id, `kitchen`),
        `updated_by` = p_actor_id,
        `price` = COALESCE(p_base_price, `price`),
        `cost` = COALESCE(p_cost, `cost`)
    WHERE id = p_item_id AND deleted_at IS NULL;

    SELECT `price` INTO v_effective_base FROM `menu_item` WHERE id = p_item_id LIMIT 1;
  END IF;

  IF p_menu_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_link_exists
    FROM `menu_menu_item`
    WHERE `menu` = p_menu_id AND `menu_item` = p_item_id;

    IF v_link_exists = 0 THEN
      INSERT INTO `menu_menu_item` (`id`, `menu`, `menu_item`, `price`, `active`, `created_by`, `updated_by`)
      VALUES (p_menu_item_link_id, p_menu_id, p_item_id, COALESCE(p_menu_price, v_effective_base, 0), 1, p_actor_id, p_actor_id);
    ELSE
      UPDATE `menu_menu_item`
      SET `price` = COALESCE(p_menu_price, `price`),
          `active` = 1,
          `updated_by` = p_actor_id
      WHERE `menu` = p_menu_id AND `menu_item` = p_item_id;
    END IF;
  END IF;
END$$

-- 9. Chấm công vào ca
CREATE PROCEDURE `sp_clock_in`(
  IN p_entry_id VARCHAR(512),
  IN p_user_id VARCHAR(512),
  IN p_scheduled_shift_id VARCHAR(512),
  IN p_clock_in_at DATETIME(3),
  IN p_notes TEXT
)
BEGIN
  DECLARE v_user_active INT DEFAULT 0;
  DECLARE v_open_count INT DEFAULT 0;
  DECLARE v_shift_start DATETIME(3);
  DECLARE v_shift_user VARCHAR(512);
  DECLARE v_shift_status VARCHAR(32);
  DECLARE v_dup_shift INT DEFAULT 0;
  DECLARE v_clock_in DATETIME(3);
  DECLARE v_late INT DEFAULT 0;

  SET v_clock_in = COALESCE(p_clock_in_at, NOW(3));

  SELECT COUNT(*) INTO v_user_active
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_user_id AND u.employment_status = 'active' AND u.deleted_at IS NULL;

  IF v_user_active = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Nhân viên không tồn tại hoặc đã ngừng hoạt động';
  END IF;

  SELECT COUNT(*) INTO v_open_count
  FROM `time_entry`
  WHERE `user` = p_user_id AND `clock_out` IS NULL;

  IF v_open_count > 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Nhân viên đang có ca chấm công chưa kết thúc';
  END IF;

  IF p_scheduled_shift_id IS NOT NULL THEN
    SELECT `user`, `start_at`, `status` INTO v_shift_user, v_shift_start, v_shift_status
    FROM `scheduled_shift`
    WHERE id = p_scheduled_shift_id
    LIMIT 1;

    IF v_shift_user IS NULL OR v_shift_user <> p_user_id THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lịch phân ca không khớp với nhân viên chấm công';
    END IF;

    IF v_shift_status <> 'scheduled' THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chỉ có thể vào ca cho lịch phân ca ở trạng thái scheduled';
    END IF;

    SELECT COUNT(*) INTO v_dup_shift FROM `time_entry` WHERE `scheduled_shift` = p_scheduled_shift_id;
    IF v_dup_shift > 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lịch phân ca này đã được chấm công trước đó';
    END IF;

    SET v_late = GREATEST(0, TIMESTAMPDIFF(MINUTE, v_shift_start, v_clock_in));

    UPDATE `scheduled_shift`
    SET `status` = 'in_progress'
    WHERE id = p_scheduled_shift_id;
  END IF;

  INSERT INTO `time_entry` (
    `id`, `user`, `scheduled_shift`, `clock_in`, `late_minutes`, `status`, `notes`
  ) VALUES (
    p_entry_id, p_user_id, p_scheduled_shift_id, v_clock_in, v_late, 'open', p_notes
  );
END$$

-- 10. Chấm công ra ca
CREATE PROCEDURE `sp_clock_out`(
  IN p_user_id VARCHAR(512),
  IN p_time_entry_id VARCHAR(512),
  IN p_clock_out_at DATETIME(3),
  IN p_notes TEXT
)
BEGIN
  DECLARE v_clock_in DATETIME(3);
  DECLARE v_sched_id VARCHAR(512);
  DECLARE v_shift_end DATETIME(3);
  DECLARE v_clock_out DATETIME(3);
  DECLARE v_early INT DEFAULT 0;
  DECLARE v_work INT DEFAULT 0;

  SET v_clock_out = COALESCE(p_clock_out_at, NOW(3));

  SELECT `clock_in`, `scheduled_shift` INTO v_clock_in, v_sched_id
  FROM `time_entry`
  WHERE id = p_time_entry_id AND `user` = p_user_id AND `clock_out` IS NULL
  LIMIT 1;

  IF v_clock_in IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Không tìm thấy bản ghi chấm công đang mở của nhân viên';
  END IF;

  IF v_clock_out < v_clock_in THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Thời gian ra ca không thể nhỏ hơn thời gian vào ca';
  END IF;

  SET v_work = TIMESTAMPDIFF(MINUTE, v_clock_in, v_clock_out);

  IF v_sched_id IS NOT NULL THEN
    SELECT `end_at` INTO v_shift_end
    FROM `scheduled_shift`
    WHERE id = v_sched_id
    LIMIT 1;

    IF v_shift_end IS NOT NULL THEN
      SET v_early = GREATEST(0, TIMESTAMPDIFF(MINUTE, v_clock_out, v_shift_end));
    END IF;

    UPDATE `scheduled_shift`
    SET `status` = 'completed'
    WHERE id = v_sched_id;
  END IF;

  UPDATE `time_entry`
  SET `clock_out` = v_clock_out,
      `early_leave_minutes` = v_early,
      `work_minutes` = v_work,
      `status` = 'pending_approval',
      `notes` = COALESCE(p_notes, `notes`)
  WHERE id = p_time_entry_id;
END$$

-- 11. Duyệt chấm công (chỉ Admin/Quản lý, không duyệt ca chưa clock-out, không tự duyệt)
CREATE PROCEDURE `sp_approve_time_entry`(
  IN p_approver_id VARCHAR(512),
  IN p_time_entry_id VARCHAR(512),
  IN p_status VARCHAR(32)
)
BEGIN
  DECLARE v_can_approve INT DEFAULT 0;
  DECLARE v_te_user VARCHAR(512);
  DECLARE v_te_clock_out DATETIME(3);

  SELECT COUNT(*) INTO v_can_approve
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_approver_id
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (
      COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('attendance.approve')), 0) = 1
    );

  IF v_can_approve = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Chỉ Admin hoặc Quản lý mới có quyền duyệt chấm công';
  END IF;

  IF p_status NOT IN ('approved', 'rejected') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Trạng thái duyệt chấm công không hợp lệ';
  END IF;

  SELECT `user`, `clock_out` INTO v_te_user, v_te_clock_out
  FROM `time_entry`
  WHERE id = p_time_entry_id
  LIMIT 1;

  IF v_te_user IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Không tìm thấy bản ghi chấm công cần duyệt';
  END IF;

  IF v_te_clock_out IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Không thể duyệt bản ghi chấm công khi nhân viên chưa chấm công ra ca';
  END IF;

  IF v_te_user = p_approver_id THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Không thể tự duyệt bản ghi chấm công của chính mình';
  END IF;

  UPDATE `time_entry`
  SET `status` = p_status,
      `approved_by` = p_approver_id
  WHERE id = p_time_entry_id;
END$$

-- 12. Lên đơn cho khách (Nhân viên POS/Counter hoặc Khách quét QR tự gọi món không login)
CREATE PROCEDURE `sp_create_order`(
  IN p_order_id VARCHAR(512),
  IN p_order_number VARCHAR(64),
  IN p_table_id VARCHAR(512),
  IN p_order_type_id VARCHAR(512),
  IN p_scheduled_shift_id VARCHAR(512),
  IN p_customer_id VARCHAR(512),
  IN p_waiter_id VARCHAR(512),
  IN p_created_by VARCHAR(512),
  IN p_order_source VARCHAR(32),
  IN p_customer_name VARCHAR(255),
  IN p_customer_phone VARCHAR(32),
  IN p_delivery_address TEXT,
  IN p_customer_arrived_at DATETIME(3),
  IN p_customer_type VARCHAR(32),
  IN p_covers INT,
  IN p_service_charge DOUBLE,
  IN p_notes TEXT
)
BEGIN
  DECLARE v_source VARCHAR(32);
  DECLARE v_creator_ok INT DEFAULT 0;
  DECLARE v_waiter_ok INT DEFAULT 0;
  DECLARE v_allow_service TINYINT(1);
  DECLARE v_ot_exists INT DEFAULT 0;
  DECLARE v_table_waiter VARCHAR(512);
  DECLARE v_table_qr VARCHAR(64);
  DECLARE v_table_exists INT DEFAULT 0;
  DECLARE v_shift_exists INT DEFAULT 0;
  DECLARE v_cust_exists INT DEFAULT 0;
  DECLARE v_cust_name VARCHAR(255);
  DECLARE v_cust_phone VARCHAR(32);
  DECLARE v_cust_addr TEXT;
  DECLARE v_final_waiter VARCHAR(512);
  DECLARE v_arrived DATETIME(3);

  SET v_source = COALESCE(NULLIF(p_order_source, ''), 'pos');
  SET v_arrived = COALESCE(p_customer_arrived_at, NOW(3));

  IF v_source NOT IN ('pos', 'counter', 'qr', 'phone') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Nguồn đơn hàng không hợp lệ (pos, counter, qr, phone)';
  END IF;

  SELECT COUNT(*), COALESCE(MAX(allow_service_charges), 0)
  INTO v_ot_exists, v_allow_service
  FROM `order_type`
  WHERE id = p_order_type_id AND deleted_at IS NULL;

  IF v_ot_exists = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Loại đơn hàng không tồn tại';
  END IF;

  IF v_allow_service = 0 AND COALESCE(p_service_charge, 0) > 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Loại đơn hàng này không được phép tính phí phục vụ';
  END IF;

  IF p_order_type_id = 'ot-dinein' AND p_table_id IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Đơn ăn tại bàn bắt buộc phải gắn bàn ăn';
  END IF;

  IF p_order_type_id IN ('ot-takeaway', 'ot-delivery') AND p_table_id IS NOT NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Đơn mang đi hoặc giao hàng không được gắn bàn ăn';
  END IF;

  IF p_table_id IS NOT NULL THEN
    SELECT COUNT(*), MAX(assigned_waiter), MAX(qr_token)
    INTO v_table_exists, v_table_waiter, v_table_qr
    FROM `floor_table`
    WHERE id = p_table_id AND deleted_at IS NULL;

    IF v_table_exists = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Bàn ăn không tồn tại hoặc đã ngừng sử dụng';
    END IF;
  END IF;

  IF v_source = 'qr' THEN
    IF p_table_id IS NULL OR v_table_qr IS NULL OR p_order_type_id <> 'ot-dinein' THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Đơn khách tự quét QR bắt buộc phải gắn với bàn ăn có mã QR và loại đơn tại bàn';
    END IF;

    IF p_created_by IS NOT NULL THEN
      SELECT COUNT(*) INTO v_creator_ok
      FROM `user` u
      JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
      WHERE u.id = p_created_by AND u.employment_status = 'active' AND u.deleted_at IS NULL
        AND (COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
          OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('order.create')), 0) = 1);
      IF v_creator_ok = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nhân viên không có quyền tạo đơn';
      END IF;
    END IF;
  ELSE
    SELECT COUNT(*) INTO v_creator_ok
    FROM `user` u
    JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
    WHERE u.id = p_created_by
      AND u.employment_status = 'active'
      AND u.deleted_at IS NULL
      AND (
        COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
        OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('order.create')), 0) = 1
      );

    IF v_creator_ok = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chỉ Phục vụ, Thu ngân, Quản lý hoặc Admin mới có quyền lên đơn cho khách';
    END IF;
  END IF;

  SET v_final_waiter = COALESCE(p_waiter_id, v_table_waiter, IF(p_order_type_id = 'ot-dinein', p_created_by, NULL));

  IF v_final_waiter IS NOT NULL THEN
    SELECT COUNT(*) INTO v_waiter_ok
    FROM `user`
    WHERE id = v_final_waiter AND employment_status = 'active' AND deleted_at IS NULL;
    IF v_waiter_ok = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nhân viên phụ trách đơn không hợp lệ';
    END IF;
  END IF;

  IF p_scheduled_shift_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_shift_exists FROM `scheduled_shift` WHERE id = p_scheduled_shift_id;
    IF v_shift_exists = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lịch phân ca không tồn tại';
    END IF;
  END IF;

  SET v_cust_name = p_customer_name;
  SET v_cust_phone = p_customer_phone;
  SET v_cust_addr = p_delivery_address;

  IF p_customer_id IS NOT NULL THEN
    SELECT COUNT(*), MAX(`name`), MAX(`phone`), MAX(`address`)
    INTO v_cust_exists, v_cust_name, v_cust_phone, v_cust_addr
    FROM `customer`
    WHERE id = p_customer_id AND deleted_at IS NULL;

    IF v_cust_exists = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hồ sơ khách hàng không tồn tại';
    END IF;

    SET v_cust_name = COALESCE(p_customer_name, v_cust_name);
    SET v_cust_phone = COALESCE(p_customer_phone, v_cust_phone);
    SET v_cust_addr = COALESCE(p_delivery_address, v_cust_addr);
  END IF;

  IF p_order_type_id = 'ot-delivery' AND (
    v_cust_phone IS NULL OR CHAR_LENGTH(TRIM(v_cust_phone)) = 0
    OR v_cust_addr IS NULL OR CHAR_LENGTH(TRIM(v_cust_addr)) = 0
  ) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Đơn giao hàng bắt buộc phải có số điện thoại và địa chỉ khách hàng';
  END IF;

  INSERT INTO `order` (
    `id`, `order_number`, `table`, `order_type`, `scheduled_shift`,
    `customer`, `waiter`, `created_by`, `order_source`,
    `customer_name`, `customer_phone`, `delivery_address`, `customer_arrived_at`,
    `customer_type`, `covers`, `status`, `service_charge`, `notes`, `created_at`
  ) VALUES (
    p_order_id, p_order_number, p_table_id, p_order_type_id, p_scheduled_shift_id,
    p_customer_id, v_final_waiter, p_created_by, v_source,
    v_cust_name, v_cust_phone, v_cust_addr, v_arrived,
    COALESCE(NULLIF(p_customer_type, ''), IF(v_source = 'qr', 'qr_guest', 'walk_in')),
    COALESCE(p_covers, 1), 'open', COALESCE(p_service_charge, 0), p_notes, NOW(3)
  );

  IF p_table_id IS NOT NULL THEN
    UPDATE `floor_table` SET `status` = 'occupied' WHERE id = p_table_id;
  END IF;
END$$

-- 13. Thêm món vào đơn (kiểm tra trạng thái đơn, thực đơn áp dụng và trạm bếp)
CREATE PROCEDURE `sp_add_order_item`(
  IN p_order_item_id VARCHAR(512),
  IN p_order_id VARCHAR(512),
  IN p_item_id VARCHAR(512),
  IN p_menu_id VARCHAR(512),
  IN p_quantity DOUBLE,
  IN p_comments TEXT,
  IN p_actor_id VARCHAR(512)
)
BEGIN
  DECLARE v_order_status VARCHAR(32);
  DECLARE v_order_source VARCHAR(32);
  DECLARE v_actor_ok INT DEFAULT 0;
  DECLARE v_item_ok INT DEFAULT 0;
  DECLARE v_base_price DOUBLE DEFAULT 0;
  DECLARE v_kitchen_id VARCHAR(512);
  DECLARE v_menu_ok INT DEFAULT 0;
  DECLARE v_mmi_ok INT DEFAULT 0;
  DECLARE v_menu_price DOUBLE DEFAULT NULL;

  SELECT `status`, `order_source` INTO v_order_status, v_order_source
  FROM `order`
  WHERE id = p_order_id AND deleted_at IS NULL
  LIMIT 1;

  IF v_order_status IS NULL OR v_order_status <> 'open' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Đơn hàng không tồn tại hoặc không ở trạng thái đang mở';
  END IF;

  IF NOT (v_order_source = 'qr' AND p_actor_id IS NULL) THEN
    SELECT COUNT(*) INTO v_actor_ok
    FROM `user` u
    JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
    WHERE u.id = p_actor_id
      AND u.employment_status = 'active'
      AND u.deleted_at IS NULL
      AND (
        COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
        OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('order.create')), 0) = 1
      );

    IF v_actor_ok = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Nhân viên không có quyền gọi món vào đơn hàng';
    END IF;
  END IF;

  IF p_quantity IS NULL OR p_quantity <= 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Số lượng món gọi phải lớn hơn 0';
  END IF;

  SELECT COUNT(*), COALESCE(MAX(`price`), 0), MAX(`kitchen`)
  INTO v_item_ok, v_base_price, v_kitchen_id
  FROM `menu_item`
  WHERE id = p_item_id AND deleted_at IS NULL AND is_available = 1;

  IF v_item_ok = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Món ăn không tồn tại hoặc hiện đang tạm hết';
  END IF;

  IF p_menu_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_menu_ok FROM `menu` WHERE id = p_menu_id AND active = 1 AND deleted_at IS NULL;
    IF v_menu_ok = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Thực đơn áp dụng không tồn tại hoặc đang tắt';
    END IF;

    SELECT COUNT(*), MAX(`price`)
    INTO v_mmi_ok, v_menu_price
    FROM `menu_menu_item`
    WHERE `menu` = p_menu_id AND `menu_item` = p_item_id AND `active` = 1;

    IF v_mmi_ok = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Món ăn không nằm trong thực đơn đã chọn';
    END IF;
  END IF;

  INSERT INTO `order_item` (
    `id`, `order`, `item`, `menu`, `kitchen`,
    `quantity`, `price`, `kitchen_status`, `comments`, `created_by`
  ) VALUES (
    p_order_item_id, p_order_id, p_item_id, p_menu_id, v_kitchen_id,
    p_quantity, COALESCE(v_menu_price, v_base_price), 'pending', p_comments, p_actor_id
  );
END$$

-- 14. Cập nhật trạng thái bếp / phục vụ món (Đầu bếp chế biến, Phục vụ bưng món)
CREATE PROCEDURE `sp_update_order_item_status`(
  IN p_actor_id VARCHAR(512),
  IN p_order_item_id VARCHAR(512),
  IN p_new_status VARCHAR(32)
)
BEGIN
  DECLARE v_curr_status VARCHAR(32);
  DECLARE v_order_status VARCHAR(32);
  DECLARE v_has_perm INT DEFAULT 0;

  SELECT oi.kitchen_status, o.status INTO v_curr_status, v_order_status
  FROM `order_item` oi
  JOIN `order` o ON o.id = oi.`order` AND o.deleted_at IS NULL
  WHERE oi.id = p_order_item_id AND oi.deleted_at IS NULL
  LIMIT 1;

  IF v_curr_status IS NULL OR v_order_status <> 'open' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Không tìm thấy dòng món đang mở để cập nhật';
  END IF;

  IF v_curr_status = 'cancelled' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Món ăn đã bị hủy, không thể cập nhật chế biến hoặc phục vụ';
  END IF;

  IF p_new_status IN ('preparing', 'ready') THEN
    SELECT COUNT(*) INTO v_has_perm
    FROM `user` u
    JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
    WHERE u.id = p_actor_id AND u.employment_status = 'active' AND u.deleted_at IS NULL
      AND (
        COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
        OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('kitchen.prepare')), 0) = 1
      );
    IF v_has_perm = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chỉ Đầu bếp/Pha chế hoặc Admin mới có quyền cập nhật chế biến món';
    END IF;

    UPDATE `order_item`
    SET `kitchen_status` = p_new_status,
        `prepared_by` = p_actor_id,
        `completed_at` = IF(p_new_status = 'ready', NOW(3), `completed_at`)
    WHERE id = p_order_item_id;
  ELSEIF p_new_status = 'served' THEN
    SELECT COUNT(*) INTO v_has_perm
    FROM `user` u
    JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
    WHERE u.id = p_actor_id AND u.employment_status = 'active' AND u.deleted_at IS NULL
      AND (
        COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
        OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('order.serve')), 0) = 1
      );
    IF v_has_perm = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Nhân viên không có quyền xác nhận phục vụ món cho khách';
    END IF;

    UPDATE `order_item`
    SET `kitchen_status` = 'served',
        `served_by` = p_actor_id,
        `completed_at` = COALESCE(`completed_at`, NOW(3))
    WHERE id = p_order_item_id;
  ELSE
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Trạng thái món không hợp lệ (chỉ nhận preparing, ready, served)';
  END IF;
END$$

-- 15. Hủy món hoặc hủy toàn bộ đơn (có duyệt, hỗ trợ hủy một phần số lượng)
CREATE PROCEDURE `sp_void_order_item`(
  IN p_void_id VARCHAR(512),
  IN p_order_id VARCHAR(512),
  IN p_order_item_id VARCHAR(512),
  IN p_quantity DOUBLE,
  IN p_reason TEXT,
  IN p_voided_by VARCHAR(512),
  IN p_approved_by VARCHAR(512)
)
BEGIN
  DECLARE v_voider_ok INT DEFAULT 0;
  DECLARE v_approver_ok INT DEFAULT 0;
  DECLARE v_order_status VARCHAR(32);
  DECLARE v_table_id VARCHAR(512);
  DECLARE v_item_status VARCHAR(32);
  DECLARE v_item_qty DOUBLE DEFAULT 0;
  DECLARE v_void_qty DOUBLE DEFAULT 1;
  DECLARE v_paid_cnt INT DEFAULT 0;
  DECLARE v_active_items INT DEFAULT 0;
  DECLARE v_other_open INT DEFAULT 0;

  SET v_void_qty = COALESCE(p_quantity, 1);

  IF v_void_qty <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số lượng hủy phải lớn hơn 0';
  END IF;

  IF p_reason IS NULL OR CHAR_LENGTH(TRIM(p_reason)) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lý do hủy không được để trống';
  END IF;

  SELECT COUNT(*) INTO v_voider_ok
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_voided_by AND u.employment_status = 'active' AND u.deleted_at IS NULL
    AND (COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('order.void')), 0) = 1);

  IF v_voider_ok = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nhân viên không có quyền lập phiếu hủy';
  END IF;

  SELECT COUNT(*) INTO v_approver_ok
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_approved_by AND u.employment_status = 'active' AND u.deleted_at IS NULL
    AND (COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('order.void_approve')), 0) = 1);

  IF v_approver_ok = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ Quản lý hoặc Admin mới có quyền duyệt hủy món/đơn';
  END IF;

  SELECT `status`, `table` INTO v_order_status, v_table_id
  FROM `order`
  WHERE id = p_order_id AND deleted_at IS NULL
  LIMIT 1;

  IF v_order_status IS NULL OR v_order_status <> 'open' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn hàng không tồn tại hoặc không còn ở trạng thái mở để hủy';
  END IF;

  SELECT COUNT(*) INTO v_paid_cnt FROM `order_payment` WHERE `order` = p_order_id AND `status` = 'paid';
  IF v_paid_cnt > 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn hàng đã có thanh toán, hãy lập hoàn tiền thay vì hủy';
  END IF;

  IF p_order_item_id IS NOT NULL THEN
    SELECT `kitchen_status`, `quantity` INTO v_item_status, v_item_qty
    FROM `order_item`
    WHERE id = p_order_item_id AND `order` = p_order_id AND deleted_at IS NULL
    LIMIT 1;

    IF v_item_status IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Món cần hủy không thuộc đơn hàng này';
    END IF;
    IF v_item_status = 'cancelled' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Món này đã được hủy trước đó';
    END IF;
    IF v_void_qty > v_item_qty THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số lượng hủy vượt quá số lượng món hiện có';
    END IF;

    IF v_void_qty < v_item_qty THEN
      UPDATE `order_item` SET `quantity` = `quantity` - v_void_qty WHERE id = p_order_item_id;
    ELSE
      UPDATE `order_item` SET `kitchen_status` = 'cancelled' WHERE id = p_order_item_id;

      SELECT COUNT(*) INTO v_active_items
      FROM `order_item`
      WHERE `order` = p_order_id AND deleted_at IS NULL AND `kitchen_status` <> 'cancelled';

      IF v_active_items = 0 THEN
        UPDATE `order` SET `status` = 'voided' WHERE id = p_order_id;
        IF v_table_id IS NOT NULL THEN
          SELECT COUNT(*) INTO v_other_open FROM `order` WHERE `table` = v_table_id AND id <> p_order_id AND `status` = 'open' AND deleted_at IS NULL;
          IF v_other_open = 0 THEN
            UPDATE `floor_table` SET `status` = 'available' WHERE id = v_table_id;
          END IF;
        END IF;
      END IF;
    END IF;
  ELSE
    UPDATE `order` SET `status` = 'voided' WHERE id = p_order_id;
    UPDATE `order_item` SET `kitchen_status` = 'cancelled' WHERE `order` = p_order_id AND `kitchen_status` <> 'cancelled';

    IF v_table_id IS NOT NULL THEN
      SELECT COUNT(*) INTO v_other_open FROM `order` WHERE `table` = v_table_id AND id <> p_order_id AND `status` = 'open' AND deleted_at IS NULL;
      IF v_other_open = 0 THEN
        UPDATE `floor_table` SET `status` = 'available' WHERE id = v_table_id;
      END IF;
    END IF;
  END IF;

  INSERT INTO `order_void` (
    `id`, `order`, `order_item`, `quantity`, `reason`, `voided_by`, `approved_by`, `created_at`
  ) VALUES (
    p_void_id, p_order_id, p_order_item_id, v_void_qty, p_reason, p_voided_by, p_approved_by, NOW(3)
  );
END$$

-- 16. Tạo giao dịch thanh toán & thu tiền cho khách (tự chốt đơn & giải phóng bàn khi thu đủ)
CREATE PROCEDURE `sp_create_order_payment`(
  IN p_payment_id VARCHAR(512),
  IN p_order_id VARCHAR(512),
  IN p_payment_type_id VARCHAR(512),
  IN p_customer_id VARCHAR(512),
  IN p_created_by VARCHAR(512),
  IN p_received_by VARCHAR(512),
  IN p_payer_name VARCHAR(255),
  IN p_payer_phone VARCHAR(32),
  IN p_amount DOUBLE,
  IN p_status VARCHAR(32),
  IN p_paid_at DATETIME(3),
  IN p_comments TEXT
)
BEGIN
  DECLARE v_order_status VARCHAR(32);
  DECLARE v_order_customer VARCHAR(512);
  DECLARE v_order_cname VARCHAR(255);
  DECLARE v_order_cphone VARCHAR(32);
  DECLARE v_order_table VARCHAR(512);
  DECLARE v_order_svc DOUBLE DEFAULT 0;
  DECLARE v_pt_ok INT DEFAULT 0;
  DECLARE v_cust_ok INT DEFAULT 0;
  DECLARE v_creator_ok INT DEFAULT 0;
  DECLARE v_receiver_ok INT DEFAULT 0;
  DECLARE v_closed_conflict INT DEFAULT 0;
  DECLARE v_final_status VARCHAR(32);
  DECLARE v_final_paid_at DATETIME(3);
  DECLARE v_final_cust VARCHAR(512);
  DECLARE v_final_pname VARCHAR(255);
  DECLARE v_final_pphone VARCHAR(32);
  DECLARE v_items_total DOUBLE DEFAULT 0;
  DECLARE v_mods_total DOUBLE DEFAULT 0;
  DECLARE v_order_total DOUBLE DEFAULT 0;
  DECLARE v_paid_total DOUBLE DEFAULT 0;
  DECLARE v_other_open INT DEFAULT 0;

  SET v_final_status = COALESCE(p_status, 'paid');
  SET v_final_paid_at = COALESCE(p_paid_at, NOW(3));

  IF v_final_status NOT IN ('pending', 'paid', 'cancelled') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Trạng thái thanh toán không hợp lệ';
  END IF;

  SELECT `status`, `customer`, `customer_name`, `customer_phone`, `table`, `service_charge`
  INTO v_order_status, v_order_customer, v_order_cname, v_order_cphone, v_order_table, v_order_svc
  FROM `order`
  WHERE id = p_order_id AND deleted_at IS NULL
  LIMIT 1;

  IF v_order_status IS NULL OR v_order_status <> 'open' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Đơn hàng không tồn tại hoặc không ở trạng thái mở để thanh toán';
  END IF;

  SELECT COUNT(*) INTO v_pt_ok FROM `payment_type` WHERE id = p_payment_type_id AND deleted_at IS NULL;
  IF v_pt_ok = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Hình thức thanh toán không tồn tại hoặc đã bị xóa';
  END IF;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Số tiền thanh toán phải lớn hơn 0';
  END IF;

  SELECT COALESCE(SUM(oi.quantity * oi.price), 0) INTO v_items_total
  FROM `order_item` oi
  WHERE oi.`order` = p_order_id AND oi.deleted_at IS NULL AND oi.kitchen_status <> 'cancelled';

  SELECT COALESCE(SUM(oim.price), 0) INTO v_mods_total
  FROM `order_item_modifier` oim
  JOIN `order_item` oi ON oi.id = oim.order_item
  WHERE oi.`order` = p_order_id AND oi.deleted_at IS NULL AND oi.kitchen_status <> 'cancelled';

  SET v_order_total = v_items_total + v_mods_total + COALESCE(v_order_svc, 0);

  IF v_order_total <= 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Đơn hàng chưa có món hợp lệ để thanh toán';
  END IF;

  SELECT COALESCE(SUM(amount), 0) INTO v_paid_total
  FROM `order_payment`
  WHERE `order` = p_order_id AND `status` = 'paid';

  IF v_final_status = 'paid' AND (v_paid_total + p_amount) > (v_order_total + 0.01) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Số tiền thanh toán vượt quá số tiền còn phải thu của đơn hàng';
  END IF;

  SELECT COUNT(*) INTO v_creator_ok
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_created_by
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (
      COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('payment.create')), 0) = 1
    );

  IF v_creator_ok = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Nhân viên không có quyền tạo thanh toán cho khách';
  END IF;

  IF v_final_status = 'paid' OR p_received_by IS NOT NULL THEN
    SELECT COUNT(*) INTO v_receiver_ok
    FROM `user` u
    JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
    WHERE u.id = p_received_by
      AND u.employment_status = 'active'
      AND u.deleted_at IS NULL
      AND (
        COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
        OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('payment.receive')), 0) = 1
      );

    IF v_receiver_ok = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chỉ Thu ngân, Quản lý hoặc Admin mới có quyền xác nhận thu tiền';
    END IF;
  END IF;

  IF v_final_status = 'paid' THEN
    SELECT COUNT(*) INTO v_closed_conflict
    FROM `day_closing`
    WHERE `status` = 'closed'
      AND v_final_paid_at >= `date_from`
      AND v_final_paid_at < `date_to`;

    IF v_closed_conflict > 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thời điểm thanh toán nằm trong ca đã chốt quỹ kết ca';
    END IF;
  END IF;

  SET v_final_cust = COALESCE(p_customer_id, v_order_customer);
  SET v_final_pname = p_payer_name;
  SET v_final_pphone = p_payer_phone;

  IF v_final_cust IS NOT NULL THEN
    SELECT COUNT(*), MAX(`name`), MAX(`phone`)
    INTO v_cust_ok, v_order_cname, v_order_cphone
    FROM `customer`
    WHERE id = v_final_cust AND deleted_at IS NULL;

    IF v_cust_ok = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hồ sơ khách hàng thanh toán không tồn tại';
    END IF;
  END IF;

  SET v_final_pname = COALESCE(p_payer_name, v_order_cname);
  SET v_final_pphone = COALESCE(p_payer_phone, v_order_cphone);

  INSERT INTO `order_payment` (
    `id`, `order`, `payment_type`, `customer`, `created_by`, `received_by`,
    `payer_name`, `payer_phone`, `amount`, `status`, `paid_at`, `comments`
  ) VALUES (
    p_payment_id, p_order_id, p_payment_type_id, v_final_cust, p_created_by, p_received_by,
    v_final_pname, v_final_pphone, p_amount, v_final_status, v_final_paid_at, p_comments
  );

  IF v_final_status = 'paid' THEN
    UPDATE `order`
    SET `cashier` = COALESCE(`cashier`, p_received_by)
    WHERE id = p_order_id;

    SET v_paid_total = v_paid_total + p_amount;

    IF v_paid_total >= (v_order_total - 0.01) THEN
      UPDATE `order`
      SET `status` = 'completed',
          `completed_at` = COALESCE(`completed_at`, v_final_paid_at)
      WHERE id = p_order_id;

      IF v_order_table IS NOT NULL THEN
        SELECT COUNT(*) INTO v_other_open
        FROM `order`
        WHERE `table` = v_order_table AND id <> p_order_id AND `status` = 'open' AND deleted_at IS NULL;
        IF v_other_open = 0 THEN
          UPDATE `floor_table` SET `status` = 'available' WHERE id = v_order_table;
        END IF;
      END IF;
    END IF;
  END IF;
END$$

-- 23. Thu ngân xác nhận thu tiền cho giao dịch thanh toán đang chờ (pending -> paid)
CREATE PROCEDURE `sp_settle_order_payment`(
  IN p_payment_id VARCHAR(512),
  IN p_received_by VARCHAR(512),
  IN p_paid_at DATETIME(3)
)
BEGIN
  DECLARE v_order_id VARCHAR(512);
  DECLARE v_amount DOUBLE DEFAULT 0;
  DECLARE v_pay_status VARCHAR(32);
  DECLARE v_order_status VARCHAR(32);
  DECLARE v_order_table VARCHAR(512);
  DECLARE v_order_svc DOUBLE DEFAULT 0;
  DECLARE v_receiver_ok INT DEFAULT 0;
  DECLARE v_closed_conflict INT DEFAULT 0;
  DECLARE v_items_total DOUBLE DEFAULT 0;
  DECLARE v_mods_total DOUBLE DEFAULT 0;
  DECLARE v_order_total DOUBLE DEFAULT 0;
  DECLARE v_paid_total DOUBLE DEFAULT 0;
  DECLARE v_other_open INT DEFAULT 0;
  DECLARE v_final_paid_at DATETIME(3);

  SET v_final_paid_at = COALESCE(p_paid_at, NOW(3));

  SELECT op.`order`, op.amount, op.status, o.status, o.`table`, o.service_charge
  INTO v_order_id, v_amount, v_pay_status, v_order_status, v_order_table, v_order_svc
  FROM `order_payment` op
  JOIN `order` o ON o.id = op.`order` AND o.deleted_at IS NULL
  WHERE op.id = p_payment_id
  LIMIT 1;

  IF v_order_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Không tìm thấy giao dịch thanh toán';
  END IF;

  IF v_pay_status <> 'pending' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ có thể xác nhận thu tiền cho giao dịch ở trạng thái pending';
  END IF;

  IF v_order_status <> 'open' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn hàng không còn ở trạng thái mở để thu tiền';
  END IF;

  SELECT COUNT(*) INTO v_receiver_ok
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_received_by AND u.employment_status = 'active' AND u.deleted_at IS NULL
    AND (COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('payment.receive')), 0) = 1);

  IF v_receiver_ok = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ Thu ngân, Quản lý hoặc Admin mới có quyền xác nhận thu tiền';
  END IF;

  SELECT COUNT(*) INTO v_closed_conflict
  FROM `day_closing`
  WHERE `status` = 'closed' AND v_final_paid_at >= `date_from` AND v_final_paid_at < `date_to`;

  IF v_closed_conflict > 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Thời điểm thanh toán nằm trong ca đã chốt quỹ kết ca';
  END IF;

  SELECT COALESCE(SUM(oi.quantity * oi.price), 0) INTO v_items_total
  FROM `order_item` oi
  WHERE oi.`order` = v_order_id AND oi.deleted_at IS NULL AND oi.kitchen_status <> 'cancelled';

  SELECT COALESCE(SUM(oim.price), 0) INTO v_mods_total
  FROM `order_item_modifier` oim
  JOIN `order_item` oi ON oi.id = oim.order_item
  WHERE oi.`order` = v_order_id AND oi.deleted_at IS NULL AND oi.kitchen_status <> 'cancelled';

  SET v_order_total = v_items_total + v_mods_total + COALESCE(v_order_svc, 0);

  SELECT COALESCE(SUM(amount), 0) INTO v_paid_total
  FROM `order_payment`
  WHERE `order` = v_order_id AND `status` = 'paid';

  IF (v_paid_total + v_amount) > (v_order_total + 0.01) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số tiền thanh toán vượt quá số tiền còn phải thu của đơn hàng';
  END IF;

  UPDATE `order_payment`
  SET `status` = 'paid',
      `received_by` = p_received_by,
      `paid_at` = v_final_paid_at
  WHERE id = p_payment_id;

  UPDATE `order` SET `cashier` = COALESCE(`cashier`, p_received_by) WHERE id = v_order_id;

  IF (v_paid_total + v_amount) >= (v_order_total - 0.01) THEN
    UPDATE `order`
    SET `status` = 'completed',
        `completed_at` = COALESCE(`completed_at`, v_final_paid_at)
    WHERE id = v_order_id;

    IF v_order_table IS NOT NULL THEN
      SELECT COUNT(*) INTO v_other_open
      FROM `order`
      WHERE `table` = v_order_table AND id <> v_order_id AND `status` = 'open' AND deleted_at IS NULL;
      IF v_other_open = 0 THEN
        UPDATE `floor_table` SET `status` = 'available' WHERE id = v_order_table;
      END IF;
    END IF;
  END IF;
END$$

-- 17. Lập & duyệt hoàn tiền cho khách (đối soát không vượt số đã thu)
CREATE PROCEDURE `sp_create_order_refund`(
  IN p_refund_id VARCHAR(512),
  IN p_order_id VARCHAR(512),
  IN p_order_item_id VARCHAR(512),
  IN p_order_payment_id VARCHAR(512),
  IN p_payment_type_id VARCHAR(512),
  IN p_amount DOUBLE,
  IN p_reason TEXT,
  IN p_created_by VARCHAR(512),
  IN p_approved_by VARCHAR(512),
  IN p_created_at DATETIME(3)
)
BEGIN
  DECLARE v_creator_ok INT DEFAULT 0;
  DECLARE v_approver_ok INT DEFAULT 0;
  DECLARE v_order_status VARCHAR(32);
  DECLARE v_item_ok INT DEFAULT 0;
  DECLARE v_pay_ok INT DEFAULT 0;
  DECLARE v_pt_ok INT DEFAULT 0;
  DECLARE v_paid_total DOUBLE DEFAULT 0;
  DECLARE v_refunded_total DOUBLE DEFAULT 0;
  DECLARE v_closed_conflict INT DEFAULT 0;
  DECLARE v_created DATETIME(3);

  SET v_created = COALESCE(p_created_at, NOW(3));

  IF p_amount IS NULL OR p_amount <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số tiền hoàn phải lớn hơn 0';
  END IF;

  IF p_reason IS NULL OR CHAR_LENGTH(TRIM(p_reason)) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lý do hoàn tiền không được để trống';
  END IF;

  SELECT COUNT(*) INTO v_creator_ok
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_created_by AND u.employment_status = 'active' AND u.deleted_at IS NULL
    AND (COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('order.refund')), 0) = 1);

  IF v_creator_ok = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nhân viên không có quyền lập phiếu hoàn tiền';
  END IF;

  SELECT COUNT(*) INTO v_approver_ok
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_approved_by AND u.employment_status = 'active' AND u.deleted_at IS NULL
    AND (COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('order.refund_approve')), 0) = 1);

  IF v_approver_ok = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ Quản lý hoặc Admin mới có quyền duyệt hoàn tiền';
  END IF;

  SELECT `status` INTO v_order_status FROM `order` WHERE id = p_order_id AND deleted_at IS NULL LIMIT 1;
  IF v_order_status IS NULL OR v_order_status = 'voided' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn hàng không tồn tại hoặc đã bị hủy';
  END IF;

  IF p_order_item_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_item_ok FROM `order_item` WHERE id = p_order_item_id AND `order` = p_order_id;
    IF v_item_ok = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Món hoàn tiền không thuộc đơn hàng này';
    END IF;
  END IF;

  IF p_order_payment_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_pay_ok FROM `order_payment` WHERE id = p_order_payment_id AND `order` = p_order_id AND `status` = 'paid';
    IF v_pay_ok = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Giao dịch thanh toán gốc không hợp lệ cho đơn hàng này';
    END IF;
  END IF;

  IF p_payment_type_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hình thức hoàn tiền không được để trống';
  END IF;

  SELECT COUNT(*) INTO v_pt_ok FROM `payment_type` WHERE id = p_payment_type_id AND deleted_at IS NULL;
  IF v_pt_ok = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hình thức hoàn tiền không tồn tại';
  END IF;

  SELECT COUNT(*) INTO v_closed_conflict
  FROM `day_closing`
  WHERE `status` = 'closed' AND v_created >= `date_from` AND v_created < `date_to`;
  IF v_closed_conflict > 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Thời điểm hoàn tiền nằm trong ca đã chốt quỹ kết ca';
  END IF;

  SELECT COALESCE(SUM(amount), 0) INTO v_paid_total FROM `order_payment` WHERE `order` = p_order_id AND `status` = 'paid';
  SELECT COALESCE(SUM(amount), 0) INTO v_refunded_total FROM `order_refund` WHERE `order` = p_order_id;

  IF (v_refunded_total + p_amount) > (v_paid_total + 0.01) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tổng tiền hoàn vượt quá số tiền khách đã thanh toán';
  END IF;

  INSERT INTO `order_refund` (
    `id`, `order`, `order_item`, `order_payment`, `payment_type`,
    `amount`, `reason`, `created_by`, `approved_by`, `created_at`
  ) VALUES (
    p_refund_id, p_order_id, p_order_item_id, p_order_payment_id, p_payment_type_id,
    p_amount, p_reason, p_created_by, p_approved_by, v_created
  );

  UPDATE `order` SET `status` = 'refunded' WHERE id = p_order_id;
END$$

-- 18. Duyệt & ghi sổ phiếu nhập kho (cộng tồn & tính lại giá bình quân)
CREATE PROCEDURE `sp_post_inventory_purchase`(
  IN p_purchase_id VARCHAR(512),
  IN p_actor_id VARCHAR(512),
  IN p_approver_id VARCHAR(512)
)
BEGIN
  DECLARE v_actor_ok INT DEFAULT 0;
  DECLARE v_approver_ok INT DEFAULT 0;
  DECLARE v_status VARCHAR(32);
  DECLARE v_item_cnt INT DEFAULT 0;
  DECLARE v_total DOUBLE DEFAULT 0;

  SELECT COUNT(*) INTO v_actor_ok
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_actor_id AND u.employment_status = 'active' AND u.deleted_at IS NULL
    AND (COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('inventory.purchase')), 0) = 1);

  IF v_actor_ok = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nhân viên không có quyền lập/ghi sổ phiếu nhập kho';
  END IF;

  SELECT COUNT(*) INTO v_approver_ok
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_approver_id AND u.employment_status = 'active' AND u.deleted_at IS NULL
    AND (COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('inventory.approve')), 0) = 1);

  IF v_approver_ok = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ Quản lý hoặc Admin mới có quyền duyệt phiếu nhập kho';
  END IF;

  SELECT `status` INTO v_status FROM `inventory_purchase` WHERE id = p_purchase_id LIMIT 1;
  IF v_status IS NULL OR v_status <> 'draft' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phiếu nhập kho không tồn tại hoặc không ở trạng thái draft';
  END IF;

  SELECT COUNT(*)
  INTO v_item_cnt
  FROM `inventory_purchase_item`
  WHERE `purchase` = p_purchase_id AND `quantity` > 0;

  IF v_item_cnt = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phiếu nhập kho chưa có dòng nguyên liệu hợp lệ';
  END IF;

  UPDATE `inventory_purchase_item`
  SET `total_cost` = `quantity` * `unit_price`
  WHERE `purchase` = p_purchase_id AND `quantity` > 0 AND `unit_price` >= 0;

  SELECT COALESCE(SUM(total_cost), 0)
  INTO v_total
  FROM `inventory_purchase_item`
  WHERE `purchase` = p_purchase_id AND `quantity` > 0;

  UPDATE `inventory_item` ii
  JOIN (
    SELECT `item`, SUM(`quantity`) AS add_qty, SUM(`total_cost`) AS add_cost
    FROM `inventory_purchase_item`
    WHERE `purchase` = p_purchase_id AND `quantity` > 0
    GROUP BY `item`
  ) p ON p.`item` = ii.id
  SET ii.`average_price` = CASE
        WHEN (ii.`stock_quantity` + p.add_qty) > 0
          THEN ((ii.`stock_quantity` * ii.`average_price`) + p.add_cost) / (ii.`stock_quantity` + p.add_qty)
        ELSE ii.`average_price`
      END,
      ii.`stock_quantity` = ii.`stock_quantity` + p.add_qty;

  UPDATE `inventory_purchase`
  SET `total_amount` = v_total,
      `approved_by` = p_approver_id,
      `status` = 'posted'
  WHERE id = p_purchase_id;
END$$

-- 19. Duyệt & ghi sổ phiếu xuất kho (kiểm tra đủ tồn trước khi trừ)
CREATE PROCEDURE `sp_post_inventory_issue`(
  IN p_issue_id VARCHAR(512),
  IN p_actor_id VARCHAR(512),
  IN p_approver_id VARCHAR(512)
)
BEGIN
  DECLARE v_actor_ok INT DEFAULT 0;
  DECLARE v_approver_ok INT DEFAULT 0;
  DECLARE v_status VARCHAR(32);
  DECLARE v_item_cnt INT DEFAULT 0;
  DECLARE v_shortage_cnt INT DEFAULT 0;

  SELECT COUNT(*) INTO v_actor_ok
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_actor_id AND u.employment_status = 'active' AND u.deleted_at IS NULL
    AND (COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('inventory.issue')), 0) = 1);

  IF v_actor_ok = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nhân viên không có quyền xuất kho nguyên liệu';
  END IF;

  SELECT COUNT(*) INTO v_approver_ok
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_approver_id AND u.employment_status = 'active' AND u.deleted_at IS NULL
    AND (COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('inventory.approve')), 0) = 1);

  IF v_approver_ok = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ Quản lý hoặc Admin mới có quyền duyệt phiếu xuất kho';
  END IF;

  SELECT `status` INTO v_status FROM `inventory_issue` WHERE id = p_issue_id LIMIT 1;
  IF v_status IS NULL OR v_status <> 'draft' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phiếu xuất kho không tồn tại hoặc không ở trạng thái draft';
  END IF;

  SELECT COUNT(*) INTO v_item_cnt
  FROM `inventory_issue_item`
  WHERE `issue` = p_issue_id AND `quantity` > 0;

  IF v_item_cnt = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phiếu xuất kho chưa có dòng nguyên liệu hợp lệ';
  END IF;

  SELECT COUNT(*) INTO v_shortage_cnt
  FROM (
    SELECT `item`, SUM(`quantity`) AS req_qty
    FROM `inventory_issue_item`
    WHERE `issue` = p_issue_id AND `quantity` > 0
    GROUP BY `item`
  ) g
  JOIN `inventory_item` ii ON ii.id = g.`item`
  WHERE ii.stock_quantity < g.req_qty;

  IF v_shortage_cnt > 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nguyên liệu trong kho không đủ số lượng để xuất';
  END IF;

  UPDATE `inventory_issue_item` isi
  JOIN `inventory_item` ii ON ii.id = isi.`item`
  SET isi.`unit_cost` = ii.`average_price`
  WHERE isi.`issue` = p_issue_id AND isi.`unit_cost` <= 0;

  UPDATE `inventory_item` ii
  JOIN (
    SELECT `item`, SUM(`quantity`) AS req_qty
    FROM `inventory_issue_item`
    WHERE `issue` = p_issue_id AND `quantity` > 0
    GROUP BY `item`
  ) g ON g.`item` = ii.id
  SET ii.`stock_quantity` = ii.`stock_quantity` - g.req_qty;

  UPDATE `inventory_issue`
  SET `approved_by` = p_approver_id,
      `status` = 'posted'
  WHERE id = p_issue_id;
END$$

-- 24. Mở ca & nhận tiền bàn giao từ ca trước
CREATE PROCEDURE `sp_open_day`(
  IN p_closing_id VARCHAR(512),
  IN p_shift_id VARCHAR(512),
  IN p_scheduled_shift_id VARCHAR(512),
  IN p_opened_by VARCHAR(512),
  IN p_date_from DATETIME(3),
  IN p_opening_balance DOUBLE,
  IN p_notes TEXT
)
BEGIN
  DECLARE v_can_open INT DEFAULT 0;
  DECLARE v_shift_ok INT DEFAULT 0;
  DECLARE v_sched_shift VARCHAR(512);
  DECLARE v_open_cnt INT DEFAULT 0;
  DECLARE v_prev_id VARCHAR(512);
  DECLARE v_prev_handover DOUBLE DEFAULT 0;
  DECLARE v_prev_handover_to VARCHAR(512);
  DECLARE v_start_at DATETIME(3);

  SET v_start_at = COALESCE(p_date_from, NOW(3));

  SELECT COUNT(*) INTO v_can_open
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_opened_by AND u.employment_status = 'active' AND u.deleted_at IS NULL
    AND (COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('day_closing.open')), 0) = 1);

  IF v_can_open = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ Thu ngân, Quản lý hoặc Admin mới có quyền mở ca';
  END IF;

  IF COALESCE(p_opening_balance, 0) < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số dư đầu ca không được âm';
  END IF;

  SELECT COUNT(*) INTO v_open_cnt FROM `day_closing` WHERE `status` = 'open';
  IF v_open_cnt > 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đang có ca mở chưa kết ca';
  END IF;

  IF p_shift_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_shift_ok FROM `shift` WHERE id = p_shift_id AND deleted_at IS NULL;
    IF v_shift_ok = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ca làm không tồn tại';
    END IF;
  END IF;

  IF p_scheduled_shift_id IS NOT NULL THEN
    SELECT `shift` INTO v_sched_shift FROM `scheduled_shift` WHERE id = p_scheduled_shift_id LIMIT 1;
    IF v_sched_shift IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lịch phân ca không tồn tại';
    END IF;
    IF p_shift_id IS NOT NULL AND v_sched_shift <> p_shift_id THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lịch phân ca không khớp với ca làm';
    END IF;
  END IF;

  SELECT `id`, `handover_cash`, `handover_to`
  INTO v_prev_id, v_prev_handover, v_prev_handover_to
  FROM `day_closing`
  WHERE `status` = 'closed' AND `date_to` <= v_start_at
  ORDER BY `date_to` DESC
  LIMIT 1;

  IF v_prev_id IS NOT NULL THEN
    IF ABS(COALESCE(p_opening_balance, 0) - v_prev_handover) > 0.01 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số dư đầu ca phải khớp với tiền bàn giao của ca trước';
    END IF;
    IF v_prev_handover_to IS NOT NULL AND v_prev_handover_to <> p_opened_by THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Người mở ca không khớp với nhân viên nhận bàn giao ca trước';
    END IF;
  END IF;

  INSERT INTO `day_closing` (
    `id`, `shift`, `scheduled_shift`, `opened_by`, `date_from`, `opening_balance`, `status`, `notes`
  ) VALUES (
    p_closing_id, p_shift_id, p_scheduled_shift_id, p_opened_by, v_start_at, COALESCE(p_opening_balance, 0), 'open', p_notes
  );
END$$

-- 20. Kết ca / chốt quỹ cuối ngày (tách hoàn tiền mặt vs phi tiền mặt, kiểm tra chồng lấn & tiền bàn giao ca)
CREATE PROCEDURE `sp_close_day`(
  IN p_closing_id VARCHAR(512),
  IN p_shift_id VARCHAR(512),
  IN p_scheduled_shift_id VARCHAR(512),
  IN p_opened_by VARCHAR(512),
  IN p_closed_by VARCHAR(512),
  IN p_approved_by VARCHAR(512),
  IN p_date_from DATETIME(3),
  IN p_date_to DATETIME(3),
  IN p_opening_balance DOUBLE,
  IN p_actual_cash DOUBLE,
  IN p_cash_withdrawn DOUBLE,
  IN p_handover_to VARCHAR(512),
  IN p_notes TEXT
)
BEGIN
  DECLARE v_can_close INT DEFAULT 0;
  DECLARE v_can_approve INT DEFAULT 0;
  DECLARE v_opener_ok INT DEFAULT 0;
  DECLARE v_handover_ok INT DEFAULT 0;
  DECLARE v_approver_is_admin INT DEFAULT 0;
  DECLARE v_shift_ok INT DEFAULT 0;
  DECLARE v_sched_shift VARCHAR(512);
  DECLARE v_existing_status VARCHAR(32);
  DECLARE v_existing_open_bal DOUBLE DEFAULT 0;
  DECLARE v_existing_opened_by VARCHAR(512);
  DECLARE v_existing_date_from DATETIME(3);
  DECLARE v_prev_id VARCHAR(512);
  DECLARE v_prev_handover DOUBLE DEFAULT 0;
  DECLARE v_prev_handover_to VARCHAR(512);
  DECLARE v_overlap_cnt INT DEFAULT 0;
  DECLARE v_total_cash DOUBLE DEFAULT 0;
  DECLARE v_total_other DOUBLE DEFAULT 0;
  DECLARE v_cash_refunds DOUBLE DEFAULT 0;
  DECLARE v_other_refunds DOUBLE DEFAULT 0;
  DECLARE v_expenses DOUBLE DEFAULT 0;
  DECLARE v_opening_bal DOUBLE DEFAULT 0;
  DECLARE v_closing_balance DOUBLE DEFAULT 0;
  DECLARE v_expected_cash DOUBLE DEFAULT 0;
  DECLARE v_actual_cash DOUBLE DEFAULT 0;
  DECLARE v_withdrawn DOUBLE DEFAULT 0;
  DECLARE v_handover_cash DOUBLE DEFAULT 0;
  DECLARE v_variance DOUBLE DEFAULT 0;
  DECLARE v_final_status VARCHAR(32);

  IF p_date_from IS NULL OR p_date_to IS NULL OR p_date_to <= p_date_from THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Khoảng thời gian kết ca không hợp lệ';
  END IF;

  SELECT COUNT(*) INTO v_can_close
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_closed_by
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (
      COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('day_closing.close')), 0) = 1
    );

  IF v_can_close = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Chỉ Thu ngân, Quản lý hoặc Admin mới có quyền kết ca';
  END IF;

  IF p_opened_by IS NOT NULL THEN
    SELECT COUNT(*) INTO v_opener_ok
    FROM `user` u
    JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
    WHERE u.id = p_opened_by AND u.employment_status = 'active' AND u.deleted_at IS NULL;
    IF v_opener_ok = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nhân viên mở ca không hợp lệ hoặc đã ngừng hoạt động';
    END IF;
  END IF;

  IF p_handover_to IS NOT NULL THEN
    SELECT COUNT(*) INTO v_handover_ok
    FROM `user` u
    JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
    WHERE u.id = p_handover_to AND u.employment_status = 'active' AND u.deleted_at IS NULL;
    IF v_handover_ok = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nhân viên nhận bàn giao ca không hợp lệ hoặc đã ngừng hoạt động';
    END IF;
  END IF;

  IF p_shift_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_shift_ok FROM `shift` WHERE id = p_shift_id AND deleted_at IS NULL;
    IF v_shift_ok = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ca làm không tồn tại';
    END IF;
  END IF;

  IF p_scheduled_shift_id IS NOT NULL THEN
    SELECT `shift` INTO v_sched_shift FROM `scheduled_shift` WHERE id = p_scheduled_shift_id LIMIT 1;
    IF v_sched_shift IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lịch phân ca không tồn tại';
    END IF;
    IF p_shift_id IS NOT NULL AND v_sched_shift <> p_shift_id THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lịch phân ca không khớp với ca làm kết ca';
    END IF;
  END IF;

  IF p_approved_by IS NOT NULL THEN
    SELECT COUNT(*), MAX(IF(u.user_role = 'role-admin', 1, 0))
    INTO v_can_approve, v_approver_is_admin
    FROM `user` u
    JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
    WHERE u.id = p_approved_by
      AND u.employment_status = 'active'
      AND u.deleted_at IS NULL
      AND (
        COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
        OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('day_closing.approve')), 0) = 1
      );

    IF v_can_approve = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chỉ Quản lý hoặc Admin mới có quyền duyệt kết ca';
    END IF;

    IF p_approved_by = p_closed_by AND v_approver_is_admin = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Nhân viên không được tự duyệt phiếu kết ca của chính mình';
    END IF;
  END IF;

  SELECT `status`, `opening_balance`, `opened_by`, `date_from`
  INTO v_existing_status, v_existing_open_bal, v_existing_opened_by, v_existing_date_from
  FROM `day_closing`
  WHERE `id` = p_closing_id
  LIMIT 1;

  IF v_existing_status IS NOT NULL AND v_existing_status <> 'open' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phiếu kết ca đã tồn tại và không ở trạng thái mở';
  END IF;

  IF v_existing_status = 'open' THEN
    SET v_opening_bal = v_existing_open_bal;
    IF p_opening_balance IS NOT NULL AND ABS(p_opening_balance - v_opening_bal) > 0.01 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số dư đầu ca không khớp với phiếu đã mở ca';
    END IF;
  ELSE
    SET v_opening_bal = COALESCE(p_opening_balance, 0);
    IF v_opening_bal < 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số dư đầu ca không được âm';
    END IF;

    SELECT `id`, `handover_cash`, `handover_to`
    INTO v_prev_id, v_prev_handover, v_prev_handover_to
    FROM `day_closing`
    WHERE `status` = 'closed' AND `date_to` <= p_date_from
    ORDER BY `date_to` DESC
    LIMIT 1;

    IF v_prev_id IS NOT NULL THEN
      IF ABS(v_opening_bal - v_prev_handover) > 0.01 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số dư đầu ca phải khớp với tiền bàn giao của ca trước';
      END IF;
      IF v_prev_handover_to IS NOT NULL AND COALESCE(p_opened_by, p_closed_by) <> v_prev_handover_to THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Người mở ca không khớp với nhân viên nhận bàn giao ca trước';
      END IF;
    END IF;
  END IF;

  SELECT COUNT(*) INTO v_overlap_cnt
  FROM `day_closing`
  WHERE `id` <> p_closing_id
    AND `status` IN ('open', 'pending_approval', 'closed')
    AND p_date_from < COALESCE(`date_to`, p_date_to)
    AND p_date_to > `date_from`;

  IF v_overlap_cnt > 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Khoảng thời gian này bị chồng lấn với ca đang mở hoặc phiếu kết ca khác';
  END IF;

  SET v_withdrawn = COALESCE(p_cash_withdrawn, 0);
  IF v_withdrawn < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tiền rút/nộp quỹ không được âm';
  END IF;

  SELECT
    COALESCE(SUM(CASE WHEN pt.type = 'cash' THEN op.amount ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN pt.type <> 'cash' THEN op.amount ELSE 0 END), 0)
  INTO v_total_cash, v_total_other
  FROM `order_payment` op
  JOIN `payment_type` pt ON pt.id = op.payment_type
  WHERE op.status = 'paid'
    AND op.day_closing IS NULL
    AND op.paid_at >= p_date_from
    AND op.paid_at < p_date_to;

  SELECT
    COALESCE(SUM(CASE WHEN pt.type = 'cash' OR rf.payment_type IS NULL THEN rf.amount ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN pt.type <> 'cash' AND rf.payment_type IS NOT NULL THEN rf.amount ELSE 0 END), 0)
  INTO v_cash_refunds, v_other_refunds
  FROM `order_refund` rf
  LEFT JOIN `payment_type` pt ON pt.id = rf.payment_type
  WHERE rf.day_closing IS NULL
    AND rf.created_at >= p_date_from
    AND rf.created_at < p_date_to;

  SET v_expenses = v_cash_refunds + v_other_refunds;
  SET v_closing_balance = v_opening_bal + v_total_cash + v_total_other - v_expenses;
  SET v_expected_cash = v_opening_bal + v_total_cash - v_cash_refunds;
  SET v_actual_cash = COALESCE(p_actual_cash, v_expected_cash);
  SET v_variance = v_actual_cash - v_expected_cash;

  IF v_withdrawn > (v_actual_cash + 0.01) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tiền rút/nộp quỹ không được vượt quá tiền mặt thực kiểm';
  END IF;

  SET v_handover_cash = v_actual_cash - v_withdrawn;
  SET v_final_status = IF(p_approved_by IS NULL, 'pending_approval', 'closed');

  IF v_existing_status = 'open' THEN
    UPDATE `day_closing`
    SET `shift` = COALESCE(p_shift_id, `shift`),
        `scheduled_shift` = COALESCE(p_scheduled_shift_id, `scheduled_shift`),
        `opened_by` = COALESCE(p_opened_by, `opened_by`),
        `closed_by` = p_closed_by,
        `approved_by` = p_approved_by,
        `handover_to` = p_handover_to,
        `date_from` = COALESCE(p_date_from, `date_from`),
        `date_to` = p_date_to,
        `total_cash` = v_total_cash,
        `total_other_payments` = v_total_other,
        `expenses` = v_expenses,
        `closing_balance` = v_closing_balance,
        `actual_cash` = v_actual_cash,
        `cash_variance` = v_variance,
        `cash_withdrawn` = v_withdrawn,
        `handover_cash` = v_handover_cash,
        `status` = v_final_status,
        `notes` = COALESCE(p_notes, `notes`),
        `closed_at` = NOW(3)
    WHERE `id` = p_closing_id;
  ELSE
    INSERT INTO `day_closing` (
      `id`, `shift`, `scheduled_shift`, `opened_by`, `closed_by`, `approved_by`, `handover_to`,
      `date_from`, `date_to`, `opening_balance`, `total_cash`, `total_other_payments`,
      `expenses`, `closing_balance`, `actual_cash`, `cash_variance`,
      `cash_withdrawn`, `handover_cash`, `status`, `notes`, `closed_at`
    ) VALUES (
      p_closing_id, p_shift_id, p_scheduled_shift_id, COALESCE(p_opened_by, p_closed_by), p_closed_by, p_approved_by, p_handover_to,
      p_date_from, p_date_to, v_opening_bal, v_total_cash, v_total_other,
      v_expenses, v_closing_balance, v_actual_cash, v_variance,
      v_withdrawn, v_handover_cash, v_final_status, p_notes, NOW(3)
    );
  END IF;

  IF v_final_status = 'closed' THEN
    UPDATE `order_payment`
    SET `day_closing` = p_closing_id
    WHERE `status` = 'paid'
      AND `day_closing` IS NULL
      AND `paid_at` >= p_date_from
      AND `paid_at` < p_date_to;

    UPDATE `order_refund`
    SET `day_closing` = p_closing_id
    WHERE `day_closing` IS NULL
      AND `created_at` >= p_date_from
      AND `created_at` < p_date_to;
  END IF;
END$$

-- 25. Quản lý / Admin duyệt phiếu kết ca đang chờ duyệt (pending_approval -> closed)
CREATE PROCEDURE `sp_approve_day_closing`(
  IN p_closing_id VARCHAR(512),
  IN p_approved_by VARCHAR(512)
)
BEGIN
  DECLARE v_can_approve INT DEFAULT 0;
  DECLARE v_approver_is_admin INT DEFAULT 0;
  DECLARE v_status VARCHAR(32);
  DECLARE v_closed_by VARCHAR(512);
  DECLARE v_date_from DATETIME(3);
  DECLARE v_date_to DATETIME(3);
  DECLARE v_opening_bal DOUBLE DEFAULT 0;
  DECLARE v_actual_cash DOUBLE DEFAULT 0;
  DECLARE v_withdrawn DOUBLE DEFAULT 0;
  DECLARE v_total_cash DOUBLE DEFAULT 0;
  DECLARE v_total_other DOUBLE DEFAULT 0;
  DECLARE v_cash_refunds DOUBLE DEFAULT 0;
  DECLARE v_other_refunds DOUBLE DEFAULT 0;
  DECLARE v_expenses DOUBLE DEFAULT 0;
  DECLARE v_closing_balance DOUBLE DEFAULT 0;
  DECLARE v_expected_cash DOUBLE DEFAULT 0;
  DECLARE v_variance DOUBLE DEFAULT 0;

  SELECT COUNT(*), MAX(IF(u.user_role = 'role-admin', 1, 0))
  INTO v_can_approve, v_approver_is_admin
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_approved_by AND u.employment_status = 'active' AND u.deleted_at IS NULL
    AND (COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('day_closing.approve')), 0) = 1);

  IF v_can_approve = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ Quản lý hoặc Admin mới có quyền duyệt kết ca';
  END IF;

  SELECT `status`, `closed_by`, `date_from`, `date_to`, `opening_balance`, `actual_cash`, `cash_withdrawn`
  INTO v_status, v_closed_by, v_date_from, v_date_to, v_opening_bal, v_actual_cash, v_withdrawn
  FROM `day_closing`
  WHERE id = p_closing_id
  LIMIT 1;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Không tìm thấy phiếu kết ca';
  END IF;

  IF v_status <> 'pending_approval' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ có thể duyệt phiếu kết ca ở trạng thái pending_approval';
  END IF;

  IF p_approved_by = v_closed_by AND v_approver_is_admin = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nhân viên không được tự duyệt phiếu kết ca của chính mình';
  END IF;

  SELECT
    COALESCE(SUM(CASE WHEN pt.type = 'cash' THEN op.amount ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN pt.type <> 'cash' THEN op.amount ELSE 0 END), 0)
  INTO v_total_cash, v_total_other
  FROM `order_payment` op
  JOIN `payment_type` pt ON pt.id = op.payment_type
  WHERE op.status = 'paid' AND op.day_closing IS NULL
    AND op.paid_at >= v_date_from AND op.paid_at < v_date_to;

  SELECT
    COALESCE(SUM(CASE WHEN pt.type = 'cash' OR rf.payment_type IS NULL THEN rf.amount ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN pt.type <> 'cash' AND rf.payment_type IS NOT NULL THEN rf.amount ELSE 0 END), 0)
  INTO v_cash_refunds, v_other_refunds
  FROM `order_refund` rf
  LEFT JOIN `payment_type` pt ON pt.id = rf.payment_type
  WHERE rf.day_closing IS NULL
    AND rf.created_at >= v_date_from AND rf.created_at < v_date_to;

  SET v_expenses = v_cash_refunds + v_other_refunds;
  SET v_closing_balance = v_opening_bal + v_total_cash + v_total_other - v_expenses;
  SET v_expected_cash = v_opening_bal + v_total_cash - v_cash_refunds;
  SET v_variance = v_actual_cash - v_expected_cash;

  UPDATE `day_closing`
  SET `approved_by` = p_approved_by,
      `total_cash` = v_total_cash,
      `total_other_payments` = v_total_other,
      `expenses` = v_expenses,
      `closing_balance` = v_closing_balance,
      `cash_variance` = v_variance,
      `handover_cash` = v_actual_cash - v_withdrawn,
      `status` = 'closed'
  WHERE id = p_closing_id;

  UPDATE `order_payment`
  SET `day_closing` = p_closing_id
  WHERE `status` = 'paid' AND `day_closing` IS NULL
    AND `paid_at` >= v_date_from AND `paid_at` < v_date_to;

  UPDATE `order_refund`
  SET `day_closing` = p_closing_id
  WHERE `day_closing` IS NULL
    AND `created_at` >= v_date_from AND `created_at` < v_date_to;
END$$

-- 21. Admin thiết lập mức lương theo giờ cho nhân viên
CREATE PROCEDURE `sp_admin_set_employee_salary`(
  IN p_admin_id VARCHAR(512),
  IN p_target_user_id VARCHAR(512),
  IN p_salary DOUBLE
)
BEGIN
  DECLARE v_is_admin INT DEFAULT 0;
  DECLARE v_target_exists INT DEFAULT 0;

  SELECT COUNT(*) INTO v_is_admin
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_admin_id
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (u.user_role = 'role-admin' OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1);

  IF v_is_admin = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Chỉ Admin mới có quyền thiết lập lương nhân viên';
  END IF;

  SELECT COUNT(*) INTO v_target_exists
  FROM `user`
  WHERE id = p_target_user_id AND deleted_at IS NULL;

  IF v_target_exists = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Không tìm thấy tài khoản nhân viên';
  END IF;

  IF p_salary IS NULL OR p_salary < 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Lương phải lớn hơn hoặc bằng 0';
  END IF;

  UPDATE `user`
  SET `salary` = p_salary
  WHERE id = p_target_user_id;
END$$

-- 22. Tính lương nhân viên theo công thức: ca x số giờ làm việc x lương (không lương thưởng)
-- Công thức:
--   tong_luong = ROUND(SUM(he_so_ca * (work_minutes / 60) * user.salary), 0)
--   (chỉ tính các bản ghi chấm công đã duyệt time_entry.status = 'approved')
CREATE PROCEDURE `sp_calculate_payroll`(
  IN p_actor_id VARCHAR(512),
  IN p_date_from DATETIME(3),
  IN p_date_to DATETIME(3)
)
BEGIN
  DECLARE v_has_perm INT DEFAULT 0;

  SELECT COUNT(*) INTO v_has_perm
  FROM `user` u
  JOIN `user_role` r ON r.id = u.user_role AND r.deleted_at IS NULL
  WHERE u.id = p_actor_id
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (
      COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('attendance.approve')), 0) = 1
    );

  IF v_has_perm = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Chỉ Admin hoặc Quản lý mới có quyền tính lương nhân viên';
  END IF;

  IF p_date_from IS NULL OR p_date_to IS NULL OR p_date_to < p_date_from THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Khoảng thời gian tính lương không hợp lệ';
  END IF;

  SELECT
    u.id AS user_id,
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
  LEFT JOIN `time_entry` te
    ON te.`user` = u.id
    AND te.clock_in BETWEEN p_date_from AND p_date_to
  LEFT JOIN `scheduled_shift` ss ON ss.id = te.scheduled_shift
  LEFT JOIN `shift` s ON s.id = ss.shift AND s.deleted_at IS NULL
  WHERE u.deleted_at IS NULL
  GROUP BY u.id, u.employee_number, u.last_name, u.first_name, r.name, u.salary
  ORDER BY u.employee_number;
END$$

DELIMITER ;
