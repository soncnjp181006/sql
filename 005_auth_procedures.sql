-- Stored Procedures xử lý 100% trên MySQL cho:
--   1.  Đăng nhập & phân quyền (sp_login)
--   2.  Khởi tạo tài khoản Admin đầu tiên (sp_bootstrap_admin)
--   3.  Admin tạo tài khoản nhân viên (sp_admin_create_employee)
--   4.  Admin phân quyền / đổi ca làm nhân viên (sp_admin_set_employee_role)
--   5.  Admin khóa / mở khóa tài khoản nhân viên (sp_admin_set_employee_status)
--   6.  Đổi mật khẩu (sp_change_password)
--   7.  Admin/Quản lý tạo hoặc cập nhật thực đơn (sp_admin_upsert_menu)
--   8.  Admin/Quản lý tạo hoặc cập nhật món ăn & gắn vào thực đơn (sp_admin_save_menu_item)
--   9.  Chấm công vào ca (sp_clock_in)
--   10. Chấm công ra ca (sp_clock_out)
--   11. Duyệt chấm công (sp_approve_time_entry)
--   12. Tạo giao dịch thanh toán cho khách (sp_create_order_payment)
--   13. Kết ca / chốt quỹ cuối ngày (sp_close_day)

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
DROP PROCEDURE IF EXISTS `sp_create_order_payment`;
DROP PROCEDURE IF EXISTS `sp_close_day`;

DELIMITER $$

CREATE PROCEDURE `sp_login`(
  IN p_login VARCHAR(128),
  IN p_password VARCHAR(255)
)
BEGIN
  DECLARE v_user_id VARCHAR(512);

  SELECT u.id INTO v_user_id
  FROM `user` u
  LEFT JOIN `user_role` r ON r.id = u.user_role
  WHERE u.login = p_login
    AND u.password = SHA2(p_password, 256)
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (r.id IS NULL OR r.deleted_at IS NULL)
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
  LEFT JOIN `user_role` r ON r.id = u.user_role
  WHERE u.id = v_user_id;
END$$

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
  FROM `user`
  WHERE id = p_admin_id
    AND user_role = 'role-admin'
    AND employment_status = 'active'
    AND deleted_at IS NULL;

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
  FROM `user`
  WHERE id = p_admin_id
    AND user_role = 'role-admin'
    AND employment_status = 'active'
    AND deleted_at IS NULL;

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

CREATE PROCEDURE `sp_admin_set_employee_status`(
  IN p_admin_id VARCHAR(512),
  IN p_target_user_id VARCHAR(512),
  IN p_status VARCHAR(64)
)
BEGIN
  DECLARE v_is_admin INT DEFAULT 0;

  SELECT COUNT(*) INTO v_is_admin
  FROM `user`
  WHERE id = p_admin_id
    AND user_role = 'role-admin'
    AND employment_status = 'active'
    AND deleted_at IS NULL;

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

  UPDATE `user`
  SET `employment_status` = p_status
  WHERE id = p_target_user_id AND deleted_at IS NULL;
END$$

CREATE PROCEDURE `sp_change_password`(
  IN p_user_id VARCHAR(512),
  IN p_old_password VARCHAR(255),
  IN p_new_password VARCHAR(255)
)
BEGIN
  DECLARE v_matched INT DEFAULT 0;

  SELECT COUNT(*) INTO v_matched
  FROM `user`
  WHERE id = p_user_id
    AND password = SHA2(p_old_password, 256)
    AND employment_status = 'active'
    AND deleted_at IS NULL;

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
  LEFT JOIN `user_role` r ON r.id = u.user_role
  WHERE u.id = p_actor_id
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (r.id IS NULL OR r.deleted_at IS NULL)
    AND (
      u.user_role IN ('role-admin', 'role-mgr')
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('menu.manage')), 0) = 1
    );

  IF v_has_perm = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Chỉ Admin hoặc người có quyền quản lý thực đơn mới được tạo/sửa thực đơn';
  END IF;

  SELECT COUNT(*) INTO v_exists FROM `menu` WHERE id = p_menu_id;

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
    WHERE id = p_menu_id;
  END IF;
END$$

CREATE PROCEDURE `sp_admin_save_menu_item`(
  IN p_actor_id VARCHAR(512),
  IN p_menu_id VARCHAR(512),
  IN p_item_id VARCHAR(512),
  IN p_number VARCHAR(64),
  IN p_name VARCHAR(255),
  IN p_category_id VARCHAR(512),
  IN p_kitchen_id VARCHAR(512),
  IN p_price DOUBLE,
  IN p_cost DOUBLE,
  IN p_menu_item_link_id VARCHAR(512)
)
BEGIN
  DECLARE v_has_perm INT DEFAULT 0;
  DECLARE v_item_exists INT DEFAULT 0;
  DECLARE v_link_exists INT DEFAULT 0;

  SELECT COUNT(*) INTO v_has_perm
  FROM `user` u
  LEFT JOIN `user_role` r ON r.id = u.user_role
  WHERE u.id = p_actor_id
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (r.id IS NULL OR r.deleted_at IS NULL)
    AND (
      u.user_role IN ('role-admin', 'role-mgr')
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('menu.manage')), 0) = 1
    );

  IF v_has_perm = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Chỉ Admin hoặc người có quyền quản lý thực đơn mới được tạo/sửa món ăn';
  END IF;

  SELECT COUNT(*) INTO v_item_exists FROM `menu_item` WHERE id = p_item_id;

  IF v_item_exists = 0 THEN
    INSERT INTO `menu_item` (
      `id`, `number`, `name`, `category`, `kitchen`,
      `created_by`, `updated_by`, `price`, `cost`
    ) VALUES (
      p_item_id, p_number, p_name, p_category_id, p_kitchen_id,
      p_actor_id, p_actor_id, COALESCE(p_price, 0), COALESCE(p_cost, 0)
    );
  ELSE
    UPDATE `menu_item`
    SET `number` = p_number,
        `name` = p_name,
        `category` = p_category_id,
        `kitchen` = p_kitchen_id,
        `updated_by` = p_actor_id,
        `price` = COALESCE(p_price, `price`),
        `cost` = COALESCE(p_cost, `cost`)
    WHERE id = p_item_id;
  END IF;

  IF p_menu_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_link_exists
    FROM `menu_menu_item`
    WHERE `menu` = p_menu_id AND `menu_item` = p_item_id;

    IF v_link_exists = 0 THEN
      INSERT INTO `menu_menu_item` (`id`, `menu`, `menu_item`, `price`, `active`, `created_by`, `updated_by`)
      VALUES (p_menu_item_link_id, p_menu_id, p_item_id, COALESCE(p_price, 0), 1, p_actor_id, p_actor_id);
    ELSE
      UPDATE `menu_menu_item`
      SET `price` = COALESCE(p_price, `price`),
          `active` = 1,
          `updated_by` = p_actor_id
      WHERE `menu` = p_menu_id AND `menu_item` = p_item_id;
    END IF;
  END IF;
END$$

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
  DECLARE v_clock_in DATETIME(3);
  DECLARE v_late INT DEFAULT 0;

  SET v_clock_in = COALESCE(p_clock_in_at, NOW(3));

  SELECT COUNT(*) INTO v_user_active
  FROM `user`
  WHERE id = p_user_id AND employment_status = 'active' AND deleted_at IS NULL;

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
    SELECT `user`, `start_at` INTO v_shift_user, v_shift_start
    FROM `scheduled_shift`
    WHERE id = p_scheduled_shift_id
    LIMIT 1;

    IF v_shift_user IS NULL OR v_shift_user <> p_user_id THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lịch phân ca không khớp với nhân viên chấm công';
    END IF;

    SET v_late = GREATEST(0, TIMESTAMPDIFF(MINUTE, v_shift_start, v_clock_in));
  END IF;

  INSERT INTO `time_entry` (
    `id`, `user`, `scheduled_shift`, `clock_in`, `late_minutes`, `status`, `notes`
  ) VALUES (
    p_entry_id, p_user_id, p_scheduled_shift_id, v_clock_in, v_late, 'open', p_notes
  );
END$$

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

CREATE PROCEDURE `sp_approve_time_entry`(
  IN p_approver_id VARCHAR(512),
  IN p_time_entry_id VARCHAR(512),
  IN p_status VARCHAR(32)
)
BEGIN
  DECLARE v_can_approve INT DEFAULT 0;

  SELECT COUNT(*) INTO v_can_approve
  FROM `user` u
  LEFT JOIN `user_role` r ON r.id = u.user_role
  WHERE u.id = p_approver_id
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (
      u.user_role IN ('role-admin', 'role-mgr')
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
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

  UPDATE `time_entry`
  SET `status` = p_status,
      `approved_by` = p_approver_id
  WHERE id = p_time_entry_id;
END$$

CREATE PROCEDURE `sp_create_order_payment`(
  IN p_payment_id VARCHAR(512),
  IN p_order_id VARCHAR(512),
  IN p_payment_type_id VARCHAR(512),
  IN p_created_by VARCHAR(512),
  IN p_received_by VARCHAR(512),
  IN p_payer_name VARCHAR(255),
  IN p_amount DOUBLE,
  IN p_status VARCHAR(32),
  IN p_paid_at DATETIME(3),
  IN p_comments TEXT
)
BEGIN
  DECLARE v_order_status VARCHAR(32);
  DECLARE v_creator_ok INT DEFAULT 0;
  DECLARE v_receiver_ok INT DEFAULT 0;
  DECLARE v_final_status VARCHAR(32);

  SET v_final_status = COALESCE(p_status, 'paid');

  IF v_final_status NOT IN ('pending', 'paid', 'cancelled') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Trạng thái thanh toán không hợp lệ';
  END IF;

  SELECT `status` INTO v_order_status
  FROM `order`
  WHERE id = p_order_id AND deleted_at IS NULL
  LIMIT 1;

  IF v_order_status IS NULL OR v_order_status = 'voided' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Đơn hàng không tồn tại hoặc đã bị hủy';
  END IF;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Số tiền thanh toán phải lớn hơn 0';
  END IF;

  SELECT COUNT(*) INTO v_creator_ok
  FROM `user` u
  LEFT JOIN `user_role` r ON r.id = u.user_role
  WHERE u.id = p_created_by
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (
      u.user_role IN ('role-admin', 'role-mgr', 'role-cashier', 'role-waiter')
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('payment.create')), 0) = 1
    );

  IF v_creator_ok = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Nhân viên không có quyền tạo thanh toán cho khách';
  END IF;

  IF v_final_status = 'paid' THEN
    SELECT COUNT(*) INTO v_receiver_ok
    FROM `user` u
    LEFT JOIN `user_role` r ON r.id = u.user_role
    WHERE u.id = p_received_by
      AND u.employment_status = 'active'
      AND u.deleted_at IS NULL
      AND (
        u.user_role IN ('role-admin', 'role-mgr', 'role-cashier')
        OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
        OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('payment.receive')), 0) = 1
      );

    IF v_receiver_ok = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chỉ Thu ngân, Quản lý hoặc Admin mới có quyền xác nhận thu tiền';
    END IF;
  END IF;

  INSERT INTO `order_payment` (
    `id`, `order`, `payment_type`, `created_by`, `received_by`,
    `payer_name`, `amount`, `status`, `paid_at`, `comments`
  ) VALUES (
    p_payment_id, p_order_id, p_payment_type_id, p_created_by, p_received_by,
    p_payer_name, p_amount, v_final_status, COALESCE(p_paid_at, NOW(3)), p_comments
  );
END$$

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
  IN p_notes TEXT
)
BEGIN
  DECLARE v_can_close INT DEFAULT 0;
  DECLARE v_can_approve INT DEFAULT 0;
  DECLARE v_total_cash DOUBLE DEFAULT 0;
  DECLARE v_total_other DOUBLE DEFAULT 0;
  DECLARE v_expenses DOUBLE DEFAULT 0;
  DECLARE v_closing_balance DOUBLE DEFAULT 0;
  DECLARE v_expected_cash DOUBLE DEFAULT 0;
  DECLARE v_variance DOUBLE DEFAULT 0;

  SELECT COUNT(*) INTO v_can_close
  FROM `user` u
  LEFT JOIN `user_role` r ON r.id = u.user_role
  WHERE u.id = p_closed_by
    AND u.employment_status = 'active'
    AND u.deleted_at IS NULL
    AND (
      u.user_role IN ('role-admin', 'role-mgr', 'role-cashier')
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
      OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('day_closing.close')), 0) = 1
    );

  IF v_can_close = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Chỉ Thu ngân, Quản lý hoặc Admin mới có quyền kết ca';
  END IF;

  IF p_approved_by IS NOT NULL THEN
    SELECT COUNT(*) INTO v_can_approve
    FROM `user` u
    LEFT JOIN `user_role` r ON r.id = u.user_role
    WHERE u.id = p_approved_by
      AND u.employment_status = 'active'
      AND u.deleted_at IS NULL
      AND (
        u.user_role IN ('role-admin', 'role-mgr')
        OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('*')), 0) = 1
        OR COALESCE(JSON_CONTAINS(r.permissions, JSON_QUOTE('day_closing.approve')), 0) = 1
      );

    IF v_can_approve = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chỉ Quản lý hoặc Admin mới có quyền duyệt kết ca';
    END IF;
  END IF;

  SELECT
    COALESCE(SUM(CASE WHEN pt.type = 'cash' THEN op.amount ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN pt.type <> 'cash' THEN op.amount ELSE 0 END), 0)
  INTO v_total_cash, v_total_other
  FROM `order_payment` op
  JOIN `payment_type` pt ON pt.id = op.payment_type
  WHERE op.status = 'paid'
    AND op.day_closing IS NULL
    AND op.paid_at BETWEEN p_date_from AND p_date_to;

  SELECT COALESCE(SUM(rf.amount), 0) INTO v_expenses
  FROM `order_refund` rf
  LEFT JOIN `payment_type` pt ON pt.id = rf.payment_type
  WHERE rf.day_closing IS NULL
    AND rf.created_at BETWEEN p_date_from AND p_date_to
    AND (pt.type = 'cash' OR rf.payment_type IS NULL);

  SET v_closing_balance = COALESCE(p_opening_balance, 0) + v_total_cash + v_total_other - v_expenses;
  SET v_expected_cash = COALESCE(p_opening_balance, 0) + v_total_cash - v_expenses;
  SET v_variance = COALESCE(p_actual_cash, v_expected_cash) - v_expected_cash;

  INSERT INTO `day_closing` (
    `id`, `shift`, `scheduled_shift`, `opened_by`, `closed_by`, `approved_by`,
    `date_from`, `date_to`, `opening_balance`, `total_cash`, `total_other_payments`,
    `expenses`, `closing_balance`, `actual_cash`, `cash_variance`,
    `status`, `notes`, `closed_at`
  ) VALUES (
    p_closing_id, p_shift_id, p_scheduled_shift_id, p_opened_by, p_closed_by, p_approved_by,
    p_date_from, p_date_to, COALESCE(p_opening_balance, 0), v_total_cash, v_total_other,
    v_expenses, v_closing_balance, COALESCE(p_actual_cash, v_expected_cash), v_variance,
    'closed', p_notes, NOW(3)
  );

  UPDATE `order_payment`
  SET `day_closing` = p_closing_id
  WHERE `status` = 'paid'
    AND `day_closing` IS NULL
    AND `paid_at` BETWEEN p_date_from AND p_date_to;

  UPDATE `order_refund`
  SET `day_closing` = p_closing_id
  WHERE `day_closing` IS NULL
    AND `created_at` BETWEEN p_date_from AND p_date_to;
END$$

DELIMITER ;
