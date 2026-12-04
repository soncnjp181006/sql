-- Stored Procedures xử lý 100% trên MySQL cho:
--   1. Đăng nhập (sp_login)
--   2. Khởi tạo tài khoản Admin đầu tiên (sp_bootstrap_admin)
--   3. Admin tạo tài khoản nhân viên (sp_admin_create_employee)
--   4. Admin phân quyền / đổi ca làm nhân viên (sp_admin_set_employee_role)
--   5. Admin khóa / mở khóa tài khoản nhân viên (sp_admin_set_employee_status)
--   6. Đổi mật khẩu (sp_change_password)

DROP PROCEDURE IF EXISTS `sp_login`;
DROP PROCEDURE IF EXISTS `sp_bootstrap_admin`;
DROP PROCEDURE IF EXISTS `sp_admin_create_employee`;
DROP PROCEDURE IF EXISTS `sp_admin_set_employee_role`;
DROP PROCEDURE IF EXISTS `sp_admin_set_employee_status`;
DROP PROCEDURE IF EXISTS `sp_change_password`;

DELIMITER $$

CREATE PROCEDURE `sp_login`(
  IN p_login VARCHAR(128),
  IN p_password VARCHAR(255)
)
BEGIN
  DECLARE v_user_id VARCHAR(512);

  SELECT u.id INTO v_user_id
  FROM `user` u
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
    r.name AS role_name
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

  INSERT IGNORE INTO `user_role` (`id`, `name`, `description`)
  VALUES ('role-admin', 'Admin', 'Quản trị hệ thống, tạo và phân quyền tài khoản nhân viên');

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

  UPDATE `user`
  SET `user_role` = p_new_role_id,
      `user_shift` = COALESCE(p_new_shift_id, `user_shift`)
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

  IF p_status = 'inactive' THEN
    UPDATE `user`
    SET `employment_status` = 'inactive',
        `deleted_at` = NOW(3)
    WHERE id = p_target_user_id;
  ELSE
    UPDATE `user`
    SET `employment_status` = 'active',
        `deleted_at` = NULL
    WHERE id = p_target_user_id;
  END IF;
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

DELIMITER ;
