SET NAMES utf8mb4;

-- ============================================================================
-- 1. NHÂN SỰ, PHÂN QUYỀN & CA LÀM (5 bảng)
-- ============================================================================

CREATE TABLE `user_role` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `description` text COLLATE utf8mb4_bin NULL,
  `permissions` json NULL,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `shift` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_bin NOT NULL,
  `start_time` time NOT NULL,
  `end_time` time NOT NULL,
  `ends_next_day` tinyint(1) NOT NULL DEFAULT 0,
  `salary_multiplier` double NOT NULL DEFAULT 1,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `account` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `login` varchar(128) COLLATE utf8mb4_bin NOT NULL,
  `password` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `first_name` varchar(128) COLLATE utf8mb4_bin NULL,
  `last_name` varchar(128) COLLATE utf8mb4_bin NULL,
  `phone` varchar(32) COLLATE utf8mb4_bin NULL,
  `email` varchar(255) COLLATE utf8mb4_bin NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `account_login_unique` (`login`),
  KEY `account_created_by_idx` (`created_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `employee` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `employee_number` varchar(64) COLLATE utf8mb4_bin NULL,
  `gender` varchar(16) COLLATE utf8mb4_bin NULL,
  `date_of_birth` date NULL,
  `address` text COLLATE utf8mb4_bin NULL,
  `user_role` varchar(512) COLLATE utf8mb4_bin NULL,
  `user_shift` varchar(512) COLLATE utf8mb4_bin NULL,
  `hire_date` date NULL,
  `salary` double NOT NULL DEFAULT 0,
  `employment_status` varchar(64) COLLATE utf8mb4_bin NOT NULL DEFAULT 'active',
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `employee_number_unique` (`employee_number`),
  KEY `employee_user_role_idx` (`user_role`),
  KEY `employee_user_shift_idx` (`user_shift`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `admin` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

-- View tương thích: gộp account + employee + admin cho các kiểm tra quyền, audit và truy vấn hiển thị.
-- Admin không có hồ sơ nhân sự nên employment_status luôn là 'active'; is_admin = 1 thay cho quyền '*'.
CREATE OR REPLACE VIEW `v_actor` AS
SELECT
  a.id,
  a.login,
  a.password,
  a.first_name,
  a.last_name,
  a.phone,
  a.email,
  a.created_by,
  a.deleted_at,
  e.employee_number,
  e.gender,
  e.date_of_birth,
  e.address,
  e.user_role,
  e.user_shift,
  e.hire_date,
  e.salary,
  COALESCE(e.employment_status, 'active') AS employment_status,
  IF(d.id IS NULL, 0, 1) AS is_admin,
  a.row_created_at,
  a.row_updated_at
FROM `account` a
LEFT JOIN `employee` e ON e.id = a.id
LEFT JOIN `admin` d ON d.id = a.id;

CREATE TABLE `scheduled_shift` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `user` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `shift` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `work_date` date NOT NULL,
  `start_at` datetime(3) NOT NULL,
  `end_at` datetime(3) NOT NULL,
  `status` varchar(32) COLLATE utf8mb4_bin NOT NULL DEFAULT 'scheduled',
  `notes` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `scheduled_shift_user_date_idx` (`user`, `work_date`),
  KEY `scheduled_shift_shift_idx` (`shift`),
  KEY `scheduled_shift_created_by_idx` (`created_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `time_entry` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `user` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `scheduled_shift` varchar(512) COLLATE utf8mb4_bin NULL,
  `clock_in` datetime(3) NOT NULL,
  `clock_out` datetime(3) NULL,
  `late_minutes` int NOT NULL DEFAULT 0,
  `early_leave_minutes` int NOT NULL DEFAULT 0,
  `work_minutes` int NOT NULL DEFAULT 0,
  `status` varchar(32) COLLATE utf8mb4_bin NOT NULL DEFAULT 'open',
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `time_entry_scheduled_shift_unique` (`scheduled_shift`),
  KEY `time_entry_user_clock_in_idx` (`user`, `clock_in`),
  KEY `time_entry_approved_by_idx` (`approved_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

-- ============================================================================
-- 2. KHU VỰC, BÀN ĂN & KHÁCH HÀNG KHÔNG LOGIN (4 bảng)
-- ============================================================================

CREATE TABLE `floor` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_bin NOT NULL,
  `priority` int NOT NULL DEFAULT 0,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `floor_table` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `floor` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `assigned_waiter` varchar(512) COLLATE utf8mb4_bin NULL,
  `name` varchar(128) COLLATE utf8mb4_bin NOT NULL,
  `number` varchar(64) COLLATE utf8mb4_bin NULL,
  `capacity` int NOT NULL DEFAULT 4,
  `status` varchar(32) COLLATE utf8mb4_bin NOT NULL DEFAULT 'available',
  `qr_token` varchar(64) COLLATE utf8mb4_bin NULL,
  `priority` int NOT NULL DEFAULT 0,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `floor_table_qr_token_unique` (`qr_token`),
  KEY `floor_table_floor_idx` (`floor`),
  KEY `floor_table_assigned_waiter_idx` (`assigned_waiter`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_type` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_bin NOT NULL,
  `allow_service_charges` tinyint(1) NOT NULL DEFAULT 1,
  `priority` int NOT NULL DEFAULT 0,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `customer` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `phone` varchar(32) COLLATE utf8mb4_bin NULL,
  `email` varchar(255) COLLATE utf8mb4_bin NULL,
  `address` text COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `customer_phone_idx` (`phone`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

-- ============================================================================
-- 3. THỰC ĐƠN, MÓN ĂN, TÙY CHỌN & ĐỊNH LƯỢNG (9 bảng)
-- ============================================================================

CREATE TABLE `category` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `parent` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `updated_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `priority` int NOT NULL DEFAULT 0,
  `show_in_menu` tinyint(1) NOT NULL DEFAULT 1,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `category_parent_idx` (`parent`),
  KEY `category_created_by_idx` (`created_by`),
  KEY `category_updated_by_idx` (`updated_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `kitchen` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_bin NOT NULL,
  `priority` int NOT NULL DEFAULT 0,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `number` varchar(64) COLLATE utf8mb4_bin NULL,
  `name` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `category` varchar(512) COLLATE utf8mb4_bin NULL,
  `kitchen` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `updated_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `price` double NOT NULL DEFAULT 0,
  `cost` double NOT NULL DEFAULT 0,
  `image_url` varchar(512) COLLATE utf8mb4_bin NULL,
  `is_available` tinyint(1) NOT NULL DEFAULT 1,
  `priority` int NOT NULL DEFAULT 0,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `menu_item_number_unique` (`number`),
  KEY `menu_item_category_idx` (`category`),
  KEY `menu_item_kitchen_idx` (`kitchen`),
  KEY `menu_item_created_by_idx` (`created_by`),
  KEY `menu_item_updated_by_idx` (`updated_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `updated_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `start_from` time NULL,
  `end_time` time NULL,
  `active` tinyint(1) NOT NULL DEFAULT 1,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `menu_created_by_idx` (`created_by`),
  KEY `menu_updated_by_idx` (`updated_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu_menu_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `menu` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `menu_item` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `price` double NOT NULL DEFAULT 0,
  `active` tinyint(1) NOT NULL DEFAULT 1,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `updated_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `menu_menu_item_unique` (`menu`(250), `menu_item`(250)),
  KEY `menu_menu_item_menu_item_idx` (`menu_item`),
  KEY `menu_menu_item_created_by_idx` (`created_by`),
  KEY `menu_menu_item_updated_by_idx` (`updated_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `modifier_group` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `min_select` int NOT NULL DEFAULT 0,
  `max_select` int NOT NULL DEFAULT 1,
  `priority` int NOT NULL DEFAULT 0,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `updated_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `modifier_group_created_by_idx` (`created_by`),
  KEY `modifier_group_updated_by_idx` (`updated_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `modifier` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `modifier_group` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `price` double NOT NULL DEFAULT 0,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `updated_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `modifier_group_idx` (`modifier_group`),
  KEY `modifier_created_by_idx` (`created_by`),
  KEY `modifier_updated_by_idx` (`updated_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu_item_modifier_group` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `menu_item` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `modifier_group` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `is_required` tinyint(1) NOT NULL DEFAULT 0,
  `priority` int NOT NULL DEFAULT 0,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `menu_item_modifier_group_unique` (`menu_item`(250), `modifier_group`(250)),
  KEY `menu_item_modifier_group_group_idx` (`modifier_group`),
  KEY `menu_item_modifier_group_created_by_idx` (`created_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu_item_recipe` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `menu_item` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `quantity` double NOT NULL DEFAULT 0,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `updated_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `menu_item_recipe_unique` (`menu_item`(250), `item`(250)),
  KEY `menu_item_recipe_item_idx` (`item`),
  KEY `menu_item_recipe_created_by_idx` (`created_by`),
  KEY `menu_item_recipe_updated_by_idx` (`updated_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

-- ============================================================================
-- 4. ĐƠN HÀNG, BẾP, THANH TOÁN & HỦY/HOÀN (7 bảng)
-- ============================================================================

CREATE TABLE `order` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `order_number` varchar(64) COLLATE utf8mb4_bin NULL,
  `table` varchar(512) COLLATE utf8mb4_bin NULL,
  `order_type` varchar(512) COLLATE utf8mb4_bin NULL,
  `scheduled_shift` varchar(512) COLLATE utf8mb4_bin NULL,
  `customer` varchar(512) COLLATE utf8mb4_bin NULL,
  `waiter` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `cashier` varchar(512) COLLATE utf8mb4_bin NULL,
  `order_source` varchar(32) COLLATE utf8mb4_bin NOT NULL DEFAULT 'pos',
  `customer_name` varchar(255) COLLATE utf8mb4_bin NULL,
  `customer_phone` varchar(32) COLLATE utf8mb4_bin NULL,
  `delivery_address` text COLLATE utf8mb4_bin NULL,
  `customer_arrived_at` datetime(3) NULL,
  `customer_type` varchar(32) COLLATE utf8mb4_bin NOT NULL DEFAULT 'walk_in',
  `covers` int NOT NULL DEFAULT 1,
  `status` varchar(32) COLLATE utf8mb4_bin NOT NULL DEFAULT 'open',
  `service_charge` double NOT NULL DEFAULT 0,
  `notes` text COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `completed_at` datetime(3) NULL,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `order_number_unique` (`order_number`),
  KEY `order_status_created_idx` (`status`, `created_at`),
  KEY `order_table_idx` (`table`),
  KEY `order_type_idx` (`order_type`),
  KEY `order_scheduled_shift_idx` (`scheduled_shift`),
  KEY `order_customer_idx` (`customer`),
  KEY `order_waiter_idx` (`waiter`),
  KEY `order_created_by_idx` (`created_by`),
  KEY `order_cashier_idx` (`cashier`),
  KEY `order_customer_arrived_idx` (`customer_arrived_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `order` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `menu` varchar(512) COLLATE utf8mb4_bin NULL,
  `kitchen` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NOT NULL DEFAULT 1,
  `price` double NOT NULL DEFAULT 0,
  `kitchen_status` varchar(32) COLLATE utf8mb4_bin NOT NULL DEFAULT 'pending',
  `comments` text COLLATE utf8mb4_bin NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `prepared_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `served_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `completed_at` datetime(3) NULL,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_item_order_idx` (`order`),
  KEY `order_item_item_idx` (`item`),
  KEY `order_item_menu_idx` (`menu`),
  KEY `order_item_kitchen_idx` (`kitchen`, `kitchen_status`),
  KEY `order_item_created_by_idx` (`created_by`),
  KEY `order_item_prepared_by_idx` (`prepared_by`),
  KEY `order_item_served_by_idx` (`served_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_item_modifier` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `order_item` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `modifier` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `price` double NOT NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_item_modifier_order_item_idx` (`order_item`),
  KEY `order_item_modifier_modifier_idx` (`modifier`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `payment_type` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_bin NOT NULL,
  `type` varchar(64) COLLATE utf8mb4_bin NOT NULL,
  `deleted_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_payment` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `order` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `payment_type` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `day_closing` varchar(512) COLLATE utf8mb4_bin NULL,
  `customer` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `received_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `payer_name` varchar(255) COLLATE utf8mb4_bin NULL,
  `payer_phone` varchar(32) COLLATE utf8mb4_bin NULL,
  `amount` double NOT NULL DEFAULT 0,
  `status` varchar(32) COLLATE utf8mb4_bin NOT NULL DEFAULT 'paid',
  `paid_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `comments` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_payment_order_idx` (`order`),
  KEY `order_payment_payment_type_idx` (`payment_type`),
  KEY `order_payment_day_closing_idx` (`day_closing`),
  KEY `order_payment_customer_idx` (`customer`),
  KEY `order_payment_created_by_idx` (`created_by`),
  KEY `order_payment_received_by_idx` (`received_by`),
  KEY `order_payment_status_paid_at_idx` (`status`, `paid_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_void` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `order` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `order_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NOT NULL DEFAULT 1,
  `reason` text COLLATE utf8mb4_bin NOT NULL,
  `voided_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_void_order_idx` (`order`),
  KEY `order_void_order_item_idx` (`order_item`),
  KEY `order_void_voided_by_idx` (`voided_by`),
  KEY `order_void_approved_by_idx` (`approved_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_refund` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `order` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `order_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `order_payment` varchar(512) COLLATE utf8mb4_bin NULL,
  `payment_type` varchar(512) COLLATE utf8mb4_bin NULL,
  `day_closing` varchar(512) COLLATE utf8mb4_bin NULL,
  `amount` double NOT NULL DEFAULT 0,
  `reason` text COLLATE utf8mb4_bin NOT NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_refund_order_idx` (`order`),
  KEY `order_refund_order_item_idx` (`order_item`),
  KEY `order_refund_order_payment_idx` (`order_payment`),
  KEY `order_refund_payment_type_idx` (`payment_type`),
  KEY `order_refund_day_closing_idx` (`day_closing`),
  KEY `order_refund_created_by_idx` (`created_by`),
  KEY `order_refund_approved_by_idx` (`approved_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

-- ============================================================================
-- 5. KHO NGUYÊN LIỆU & NHÀ CUNG CẤP (8 bảng)
-- ============================================================================

CREATE TABLE `inventory_category` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `priority` int NOT NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_uom` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `code` varchar(64) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_bin NOT NULL,
  `base_factor` double NOT NULL DEFAULT 1,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `inventory_uom_code_unique` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_supplier` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `phone` varchar(32) COLLATE utf8mb4_bin NULL,
  `email` varchar(255) COLLATE utf8mb4_bin NULL,
  `address` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `code` varchar(64) COLLATE utf8mb4_bin NULL,
  `name` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `category` varchar(512) COLLATE utf8mb4_bin NULL,
  `uom` varchar(512) COLLATE utf8mb4_bin NULL,
  `opening_stock` double NOT NULL DEFAULT 0,
  `stock_quantity` double NOT NULL DEFAULT 0,
  `min_stock` double NOT NULL DEFAULT 0,
  `average_price` double NOT NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `inventory_item_code_unique` (`code`),
  KEY `inventory_item_category_idx` (`category`),
  KEY `inventory_item_uom_idx` (`uom`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `invoice_number` varchar(64) COLLATE utf8mb4_bin NULL,
  `supplier` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `status` varchar(32) COLLATE utf8mb4_bin NOT NULL DEFAULT 'draft',
  `total_amount` double NOT NULL DEFAULT 0,
  `comments` text COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `inventory_purchase_invoice_unique` (`invoice_number`),
  KEY `inventory_purchase_supplier_idx` (`supplier`),
  KEY `inventory_purchase_created_by_idx` (`created_by`),
  KEY `inventory_purchase_approved_by_idx` (`approved_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `purchase` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `quantity` double NOT NULL DEFAULT 0,
  `unit_price` double NOT NULL DEFAULT 0,
  `total_cost` double NOT NULL DEFAULT 0,
  `expiry_date` date NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_purchase_item_purchase_idx` (`purchase`),
  KEY `inventory_purchase_item_item_idx` (`item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_issue` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `issue_number` varchar(64) COLLATE utf8mb4_bin NULL,
  `issue_type` varchar(32) COLLATE utf8mb4_bin NOT NULL DEFAULT 'kitchen',
  `kitchen` varchar(512) COLLATE utf8mb4_bin NULL,
  `order` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `status` varchar(32) COLLATE utf8mb4_bin NOT NULL DEFAULT 'draft',
  `comments` text COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `inventory_issue_number_unique` (`issue_number`),
  KEY `inventory_issue_kitchen_idx` (`kitchen`),
  KEY `inventory_issue_order_idx` (`order`),
  KEY `inventory_issue_created_by_idx` (`created_by`),
  KEY `inventory_issue_approved_by_idx` (`approved_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_issue_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `issue` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `quantity` double NOT NULL DEFAULT 0,
  `unit_cost` double NOT NULL DEFAULT 0,
  `comments` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_issue_item_issue_idx` (`issue`),
  KEY `inventory_issue_item_item_idx` (`item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

-- ============================================================================
-- 6. KẾT CA CUỐI NGÀY (1 bảng)
-- ============================================================================

CREATE TABLE `day_closing` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `shift` varchar(512) COLLATE utf8mb4_bin NULL,
  `scheduled_shift` varchar(512) COLLATE utf8mb4_bin NULL,
  `opened_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `closed_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `date_from` datetime(3) NULL,
  `date_to` datetime(3) NULL,
  `status` varchar(32) COLLATE utf8mb4_bin NOT NULL DEFAULT 'open',
  `notes` text COLLATE utf8mb4_bin NULL,
  `closed_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `day_closing_shift_idx` (`shift`),
  KEY `day_closing_scheduled_shift_idx` (`scheduled_shift`),
  KEY `day_closing_opened_by_idx` (`opened_by`),
  KEY `day_closing_closed_by_idx` (`closed_by`),
  KEY `day_closing_approved_by_idx` (`approved_by`),
  KEY `day_closing_date_from_idx` (`date_from`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;
