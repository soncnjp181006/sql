-- Cơ sở dữ liệu cho bài tập lớn: Quản lý nhà hàng
SET NAMES utf8mb4;

CREATE TABLE `_schema_migration` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `applied_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `name` varchar(255) COLLATE utf8mb4_bin NULL,
  `note` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `_schema_migration__schema_migration_name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `account` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `account_type` text COLLATE utf8mb4_bin NULL,
  `code` varchar(255) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL,
  `group` varchar(512) COLLATE utf8mb4_bin NULL,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `name` text COLLATE utf8mb4_bin NULL,
  `normal_balance` text COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `parent` varchar(512) COLLATE utf8mb4_bin NULL,
  `updated_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `account_account_code_store_unique` (`code`),
  KEY `account_group_idx` (`group`),
  KEY `account_parent_idx` (`parent`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `account_group` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `code` varchar(255) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL,
  `head_type` text COLLATE utf8mb4_bin NULL,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `name` text COLLATE utf8mb4_bin NULL,
  `normal_balance` text COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `updated_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `account_group_account_group_code_store_unique` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `account_journal_entry` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `created_at` datetime(3) NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `date` datetime(3) NULL,
  `entry_number` bigint NULL,
  `generated_at` datetime(3) NULL,
  `generated_by` text COLLATE utf8mb4_bin NULL,
  `idempotency_key` varchar(255) COLLATE utf8mb4_bin NULL,
  `journal_template_id` text COLLATE utf8mb4_bin NULL,
  `memo` text COLLATE utf8mb4_bin NULL,
  `origin_event` text COLLATE utf8mb4_bin NULL,
  `origin_module` text COLLATE utf8mb4_bin NULL,
  `origin_record_id` text COLLATE utf8mb4_bin NULL,
  `posting_rule_id` text COLLATE utf8mb4_bin NULL,
  `source_id` text COLLATE utf8mb4_bin NULL,
  `source_module` text COLLATE utf8mb4_bin NULL,
  `status` varchar(255) COLLATE utf8mb4_bin NULL DEFAULT 'draft',
  `updated_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `account_journal_entry_account_journal_entry_idempotency_key` (`idempotency_key`),
  UNIQUE KEY `account_journal_entry_account_journal_entry_number_store_unique` (`entry_number`),
  KEY `account_journal_entry_aje_date` (`date`),
  KEY `account_journal_entry_aje_status_date` (`status`, `date`),
  KEY `account_journal_entry_created_by_idx` (`created_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `account_journal_entry__documents` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `account_journal_entry__documents_ref_idx` (`ref_id`),
  CONSTRAINT `account_journal_entry__documents_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `account_journal_entry` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `account_journal_entry__lines` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `account_journal_entry__lines_ref_idx` (`ref_id`),
  CONSTRAINT `account_journal_entry__lines_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `account_journal_entry` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `account_journal_line` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `account` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL,
  `credit` double NULL DEFAULT 0,
  `debit` double NULL DEFAULT 0,
  `description` text COLLATE utf8mb4_bin NULL,
  `entry` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `account_journal_line_ajl_account` (`account`),
  KEY `account_journal_line_ajl_entry` (`entry`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `auth_permission` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `buffet_guest_count` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `count_type` text COLLATE utf8mb4_bin NULL,
  `guest_count` bigint NULL,
  `recorded_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `recorded_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `session` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `buffet_guest_count_bgc_session` (`session`),
  KEY `buffet_guest_count_recorded_by_idx` (`recorded_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `buffet_menu` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `code` text COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `name` text COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `session_type` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `buffet_menu_bm_active` (`is_active`),
  KEY `buffet_menu_created_by_idx` (`created_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `buffet_menu_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `menu` varchar(512) COLLATE utf8mb4_bin NULL,
  `per_guest_qty` double NULL DEFAULT 1,
  `recipe` varchar(512) COLLATE utf8mb4_bin NULL,
  `sort_order` bigint NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `buffet_menu_item_bmi_menu` (`menu`),
  KEY `buffet_menu_item_recipe_idx` (`recipe`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `buffet_production_batch` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `menu_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `planned_qty` double NULL DEFAULT 0,
  `production_batch` varchar(512) COLLATE utf8mb4_bin NULL,
  `session` varchar(512) COLLATE utf8mb4_bin NULL,
  `status` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `buffet_production_batch_bpb_session` (`session`),
  KEY `buffet_production_batch_menu_item_idx` (`menu_item`),
  KEY `buffet_production_batch_production_batch_idx` (`production_batch`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `buffet_session` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `actual_guests` bigint NULL DEFAULT 0,
  `buffet_price` double NULL DEFAULT 0,
  `business_date` varchar(255) COLLATE utf8mb4_bin NULL,
  `closed_at` datetime(3) NULL,
  `closed_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `expected_guests` bigint NULL DEFAULT 0,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `menu` varchar(512) COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `posted_to_ledger` tinyint(1) NULL DEFAULT 0,
  `scheduled_end` datetime(3) NULL,
  `scheduled_start` datetime(3) NULL,
  `session_number` text COLLATE utf8mb4_bin NULL,
  `session_type` varchar(255) COLLATE utf8mb4_bin NULL DEFAULT 'lunch',
  `started_at` datetime(3) NULL,
  `status` text COLLATE utf8mb4_bin NULL,
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `buffet_session_bs_store_date_type` (`store`(256), `business_date`, `session_type`),
  KEY `buffet_session_closed_by_idx` (`closed_by`),
  KEY `buffet_session_created_by_idx` (`created_by`),
  KEY `buffet_session_location_idx` (`location`),
  KEY `buffet_session_menu_idx` (`menu`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `buffet_stock_snapshot` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `captured_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `captured_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `production_batch` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `session` varchar(512) COLLATE utf8mb4_bin NULL,
  `snapshot_type` varchar(255) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `buffet_stock_snapshot_bss_session_item_type` (`session`(256), `item`(256), `snapshot_type`),
  KEY `buffet_stock_snapshot_captured_by_idx` (`captured_by`),
  KEY `buffet_stock_snapshot_item_idx` (`item`),
  KEY `buffet_stock_snapshot_production_batch_idx` (`production_batch`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `category` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `background` text COLLATE utf8mb4_bin NULL,
  `branch_id` text COLLATE utf8mb4_bin NULL,
  `color` text COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `parent` varchar(512) COLLATE utf8mb4_bin NULL,
  `priority` bigint NULL,
  `show_in_menu` tinyint(1) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `category_parent_idx` (`parent`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `cost_center` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `code` varchar(255) COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `description` text COLLATE utf8mb4_bin NULL,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `name` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `cost_center_cc_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `day_closing` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `cash_added` double NULL,
  `cash_withdrawn` double NULL,
  `closed_at` datetime(3) NULL,
  `closed_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `closing_balance` double NULL,
  `created_at` datetime(3) NULL,
  `date_from` datetime(3) NULL,
  `date_to` datetime(3) NULL,
  `drawer_float` double NULL,
  `expenses` double NULL,
  `net_amount` double NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `opened_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `opening_balance` double NULL,
  `previous_day_balance` double NULL,
  `status` text COLLATE utf8mb4_bin NULL,
  `total_cash` double NULL,
  `total_other_payments` double NULL,
  `variance_reason` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `day_closing_dc_created_at` (`created_at`),
  KEY `day_closing_dc_date_from` (`date_from`),
  KEY `day_closing_closed_by_idx` (`closed_by`),
  KEY `day_closing_opened_by_idx` (`opened_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `day_closing__batch_totals` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `day_closing__batch_totals_parent_idx` (`parent_id`),
  CONSTRAINT `day_closing__batch_totals_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `day_closing` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `day_closing__expenses_data` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `day_closing__expenses_data_parent_idx` (`parent_id`),
  CONSTRAINT `day_closing__expenses_data_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `day_closing` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `day_closing__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `day_closing__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `day_closing` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `department` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `code` varchar(255) COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `description` text COLLATE utf8mb4_bin NULL,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `name` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `department_dept_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `document` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `content` longblob NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `path` text COLLATE utf8mb4_bin NULL,
  `size` bigint NULL,
  `type` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `employee` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `cost_center` varchar(512) COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `department` varchar(512) COLLATE utf8mb4_bin NULL,
  `employee_number` varchar(64) COLLATE utf8mb4_bin NULL,
  `employment_status` varchar(64) COLLATE utf8mb4_bin NULL DEFAULT 'active',
  `employment_type` text COLLATE utf8mb4_bin NULL,
  `first_name` text COLLATE utf8mb4_bin NULL,
  `hire_date` datetime(3) NULL,
  `is_rehire` tinyint(1) NULL DEFAULT 0,
  `last_name` text COLLATE utf8mb4_bin NULL,
  `manager` varchar(512) COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `position` varchar(512) COLLATE utf8mb4_bin NULL,
  `rehire_date` datetime(3) NULL,
  `termination_date` datetime(3) NULL,
  `user` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `employee_emp_number` (`employee_number`),
  KEY `employee_emp_status` (`employment_status`),
  KEY `employee_emp_user` (`user`),
  KEY `employee_cost_center_idx` (`cost_center`),
  KEY `employee_department_idx` (`department`),
  KEY `employee_manager_idx` (`manager`),
  KEY `employee_position_idx` (`position`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `employee__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `employee__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `employee` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `employee_assignment_history` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `changed_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `cost_center` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `department` varchar(512) COLLATE utf8mb4_bin NULL,
  `effective_from` datetime(3) NULL,
  `effective_to` datetime(3) NULL,
  `employee` varchar(512) COLLATE utf8mb4_bin NULL,
  `manager` varchar(512) COLLATE utf8mb4_bin NULL,
  `position` varchar(512) COLLATE utf8mb4_bin NULL,
  `reason` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `employee_assignment_history_eah_employee` (`employee`),
  KEY `employee_assignment_history_changed_by_idx` (`changed_by`),
  KEY `employee_assignment_history_cost_center_idx` (`cost_center`),
  KEY `employee_assignment_history_department_idx` (`department`),
  KEY `employee_assignment_history_manager_idx` (`manager`),
  KEY `employee_assignment_history_position_idx` (`position`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `employee_document` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `category` text COLLATE utf8mb4_bin NULL,
  `document` varchar(512) COLLATE utf8mb4_bin NULL,
  `employee` varchar(512) COLLATE utf8mb4_bin NULL,
  `expires_at` datetime(3) NULL,
  `title` text COLLATE utf8mb4_bin NULL,
  `uploaded_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `uploaded_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `employee_document_ed_employee` (`employee`),
  KEY `employee_document_document_idx` (`document`),
  KEY `employee_document_uploaded_by_idx` (`uploaded_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `employee_pay_profile` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `base_rate` double NULL DEFAULT 0,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `currency` text COLLATE utf8mb4_bin NULL,
  `effective_from` datetime(3) NULL,
  `effective_to` datetime(3) NULL,
  `employee` varchar(512) COLLATE utf8mb4_bin NULL,
  `expected_work_days` double NULL,
  `holiday_policy` varchar(512) COLLATE utf8mb4_bin NULL,
  `maximum_hours_per_day` double NULL,
  `maximum_hours_per_week` double NULL,
  `night_policy` varchar(512) COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `overtime_policy` varchar(512) COLLATE utf8mb4_bin NULL,
  `pay_type` text COLLATE utf8mb4_bin NULL,
  `weekend_policy` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `employee_pay_profile_epp_employee_dates` (`employee`(384), `effective_from`),
  KEY `employee_pay_profile_created_by_idx` (`created_by`),
  KEY `employee_pay_profile_holiday_policy_idx` (`holiday_policy`),
  KEY `employee_pay_profile_night_policy_idx` (`night_policy`),
  KEY `employee_pay_profile_overtime_policy_idx` (`overtime_policy`),
  KEY `employee_pay_profile_weekend_policy_idx` (`weekend_policy`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `employee_pay_profile__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `employee_pay_profile__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `employee_pay_profile` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `employee_performance_note` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `content` text COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `employee` varchar(512) COLLATE utf8mb4_bin NULL,
  `severity` text COLLATE utf8mb4_bin NULL,
  `title` text COLLATE utf8mb4_bin NULL,
  `type` text COLLATE utf8mb4_bin NULL,
  `visible_to_employee` tinyint(1) NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `employee_performance_note_epn_employee` (`employee`),
  KEY `employee_performance_note_created_by_idx` (`created_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `extra` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `branch_id` text COLLATE utf8mb4_bin NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `value` bigint NULL,
  `apply_to_all` tinyint(1) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `extra__tables` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `extra__tables_parent_idx` (`parent_id`),
  CONSTRAINT `extra__tables_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `extra` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `extra__order_types` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `extra__order_types_parent_idx` (`parent_id`),
  CONSTRAINT `extra__order_types_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `extra` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `extra__payment_types` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `extra__payment_types_parent_idx` (`parent_id`),
  CONSTRAINT `extra__payment_types_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `extra` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `extras` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `apply_to_all` tinyint(1) NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `extras__order_types` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `extras__order_types_ref_idx` (`ref_id`),
  CONSTRAINT `extras__order_types_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `extras` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `extras__payment_types` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `extras__payment_types_ref_idx` (`ref_id`),
  CONSTRAINT `extras__payment_types_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `extras` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `extras__tables` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `extras__tables_ref_idx` (`ref_id`),
  CONSTRAINT `extras__tables_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `extras` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `extras__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `extras__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `extras` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `floor` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `background` text COLLATE utf8mb4_bin NULL,
  `color` text COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `priority` bigint NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `floor_table` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `allow_multiple_orders` tinyint(1) NULL,
  `ask_for_covers` tinyint(1) NULL,
  `background` text COLLATE utf8mb4_bin NULL,
  `block_source` text COLLATE utf8mb4_bin NULL,
  `capacity` bigint NULL,
  `color` text COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `floor` varchar(512) COLLATE utf8mb4_bin NULL,
  `height` double NULL,
  `is_block` tinyint(1) NULL,
  `is_locked` tinyint(1) NULL,
  `locked_at` datetime(3) NULL,
  `locked_by` text COLLATE utf8mb4_bin NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `number` text COLLATE utf8mb4_bin NULL,
  `priority` bigint NULL,
  `rounded` text COLLATE utf8mb4_bin NULL,
  `width` double NULL,
  `x` double NULL,
  `y` double NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `floor_table_floor_idx` (`floor`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `floor_table__categories` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `floor_table__categories_ref_idx` (`ref_id`),
  CONSTRAINT `floor_table__categories_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `floor_table` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `floor_table__order_types` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `floor_table__order_types_ref_idx` (`ref_id`),
  CONSTRAINT `floor_table__order_types_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `floor_table` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `floor_table__payment_types` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `floor_table__payment_types_ref_idx` (`ref_id`),
  CONSTRAINT `floor_table__payment_types_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `floor_table` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_adjustment` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approved_at` datetime(3) NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `cancelled_at` datetime(3) NULL,
  `cancelled_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `invoice_number` bigint NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `posted_at` datetime(3) NULL,
  `posted_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `reason` text COLLATE utf8mb4_bin NULL,
  `status` varchar(255) COLLATE utf8mb4_bin NULL DEFAULT 'draft',
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `voided_at` datetime(3) NULL,
  `voided_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_adjustment_ia_created_at` (`created_at`),
  KEY `inventory_adjustment_ia_location_created_at` (`location`(384), `created_at`),
  KEY `inventory_adjustment_ia_status_created_at` (`status`, `created_at`),
  UNIQUE KEY `inventory_adjustment_inventory_adjustment_invoice` (`invoice_number`),
  KEY `inventory_adjustment_approved_by_idx` (`approved_by`),
  KEY `inventory_adjustment_cancelled_by_idx` (`cancelled_by`),
  KEY `inventory_adjustment_created_by_idx` (`created_by`),
  KEY `inventory_adjustment_posted_by_idx` (`posted_by`),
  KEY `inventory_adjustment_store_idx` (`store`),
  KEY `inventory_adjustment_voided_by_idx` (`voided_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_adjustment__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_adjustment__items_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_adjustment__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_adjustment` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_adjustment_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `adjustment` varchar(512) COLLATE utf8mb4_bin NULL,
  `comments` text COLLATE utf8mb4_bin NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity_change` double NULL,
  `entered_price` double NULL,
  `entered_quantity` double NULL,
  `entered_uom` text COLLATE utf8mb4_bin NULL,
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `unit_cost` double NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_adjustment_item_iai_adjustment` (`adjustment`),
  KEY `inventory_adjustment_item_iai_item` (`item`),
  KEY `inventory_adjustment_item_iai_item_location` (`item`(384), `location`(384)),
  KEY `inventory_adjustment_item_location_idx` (`location`),
  KEY `inventory_adjustment_item_store_idx` (`store`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_category` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `priority` bigint NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_issue` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approved_at` datetime(3) NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `cancelled_at` datetime(3) NULL,
  `cancelled_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `invoice_number` bigint NULL,
  `issued_to` varchar(512) COLLATE utf8mb4_bin NULL,
  `kitchen` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `parent` varchar(512) COLLATE utf8mb4_bin NULL,
  `posted_at` datetime(3) NULL,
  `posted_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `revision` bigint NULL DEFAULT 1,
  `status` varchar(255) COLLATE utf8mb4_bin NULL DEFAULT 'posted',
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `superseded_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `voided_at` datetime(3) NULL,
  `voided_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_issue_ii_created_at` (`created_at`),
  UNIQUE KEY `inventory_issue_ii_invoice_number` (`invoice_number`),
  KEY `inventory_issue_ii_location_created_at` (`location`(384), `created_at`),
  KEY `inventory_issue_ii_status_created_at` (`status`, `created_at`),
  UNIQUE KEY `inventory_issue_invoice_number` (`invoice_number`),
  KEY `inventory_issue_approved_by_idx` (`approved_by`),
  KEY `inventory_issue_cancelled_by_idx` (`cancelled_by`),
  KEY `inventory_issue_created_by_idx` (`created_by`),
  KEY `inventory_issue_issued_to_idx` (`issued_to`),
  KEY `inventory_issue_kitchen_idx` (`kitchen`),
  KEY `inventory_issue_parent_idx` (`parent`),
  KEY `inventory_issue_posted_by_idx` (`posted_by`),
  KEY `inventory_issue_store_idx` (`store`),
  KEY `inventory_issue_superseded_by_idx` (`superseded_by`),
  KEY `inventory_issue_voided_by_idx` (`voided_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_issue__documents` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_issue__documents_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_issue__documents_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_issue` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_issue__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_issue__items_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_issue__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_issue` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_issue_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `code` text COLLATE utf8mb4_bin NULL,
  `comments` text COLLATE utf8mb4_bin NULL,
  `issue` varchar(512) COLLATE utf8mb4_bin NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `price` double NULL,
  `quantity` double NULL,
  `entered_price` double NULL,
  `entered_quantity` double NULL,
  `entered_uom` text COLLATE utf8mb4_bin NULL,
  `requested` double NULL,
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_issue_item_iii_issue` (`issue`),
  KEY `inventory_issue_item_iii_item_location` (`item`(384), `location`(384)),
  KEY `inventory_issue_item_location_idx` (`location`),
  KEY `inventory_issue_item_store_idx` (`store`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_issue_return` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approved_at` datetime(3) NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `cancelled_at` datetime(3) NULL,
  `cancelled_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `invoice_number` bigint NULL,
  `issuance` varchar(512) COLLATE utf8mb4_bin NULL,
  `issued_to` varchar(512) COLLATE utf8mb4_bin NULL,
  `kitchen` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `posted_at` datetime(3) NULL,
  `posted_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `status` varchar(255) COLLATE utf8mb4_bin NULL DEFAULT 'posted',
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `voided_at` datetime(3) NULL,
  `voided_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_issue_return_iir_created_at` (`created_at`),
  UNIQUE KEY `inventory_issue_return_iir_invoice_number` (`invoice_number`),
  KEY `inventory_issue_return_iir_location_created_at` (`location`(384), `created_at`),
  KEY `inventory_issue_return_iir_status_created_at` (`status`, `created_at`),
  UNIQUE KEY `inventory_issue_return_invoice_number` (`invoice_number`),
  KEY `inventory_issue_return_approved_by_idx` (`approved_by`),
  KEY `inventory_issue_return_cancelled_by_idx` (`cancelled_by`),
  KEY `inventory_issue_return_created_by_idx` (`created_by`),
  KEY `inventory_issue_return_issuance_idx` (`issuance`),
  KEY `inventory_issue_return_issued_to_idx` (`issued_to`),
  KEY `inventory_issue_return_kitchen_idx` (`kitchen`),
  KEY `inventory_issue_return_posted_by_idx` (`posted_by`),
  KEY `inventory_issue_return_store_idx` (`store`),
  KEY `inventory_issue_return_voided_by_idx` (`voided_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_issue_return__documents` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_issue_return__documents_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_issue_return__documents_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_issue_return` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_issue_return__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_issue_return__items_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_issue_return__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_issue_return` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_issue_return_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `comments` text COLLATE utf8mb4_bin NULL,
  `inventory_issue_return` varchar(512) COLLATE utf8mb4_bin NULL,
  `issue_return` varchar(512) COLLATE utf8mb4_bin NULL,
  `issued` double NULL,
  `issued_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `price` double NULL,
  `quantity` double NULL,
  `entered_price` double NULL,
  `entered_quantity` double NULL,
  `entered_uom` text COLLATE utf8mb4_bin NULL,
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_issue_return_item_iiri_issue_return` (`issue_return`),
  KEY `inventory_issue_return_item_iiri_item` (`item`),
  KEY `inventory_issue_return_item_inventory_issue_return_idx` (`inventory_issue_return`),
  KEY `inventory_issue_return_item_issued_item_idx` (`issued_item`),
  KEY `inventory_issue_return_item_location_idx` (`location`),
  KEY `inventory_issue_return_item_store_idx` (`store`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `average_price` double NULL,
  `base_quantity` double NULL,
  `category` varchar(512) COLLATE utf8mb4_bin NULL,
  `code` text COLLATE utf8mb4_bin NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `price` double NULL,
  `uom` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_item_category_idx` (`category`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item__item_types` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_item__item_types_parent_idx` (`parent_id`),
  CONSTRAINT `inventory_item__item_types_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item__locations` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_item__locations_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_item__locations_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item__stores` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_item__stores_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_item__stores_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item__suppliers` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_item__suppliers_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_item__suppliers_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `inventory_item__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item_group` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `base_quantity` double NULL,
  `main_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_item_group_main_item_idx` (`main_item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item_group__sub_items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_item_group__sub_items_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_item_group__sub_items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_item_group` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item_group_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_item_group_item_item_idx` (`item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item_waste` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approved_at` datetime(3) NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `cancelled_at` datetime(3) NULL,
  `cancelled_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `invoice_number` bigint NULL,
  `issue` varchar(512) COLLATE utf8mb4_bin NULL,
  `posted_at` datetime(3) NULL,
  `posted_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `purchase` varchar(512) COLLATE utf8mb4_bin NULL,
  `status` varchar(255) COLLATE utf8mb4_bin NULL DEFAULT 'posted',
  `voided_at` datetime(3) NULL,
  `voided_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_item_waste_iiw_created_at` (`created_at`),
  UNIQUE KEY `inventory_item_waste_iiw_invoice_number` (`invoice_number`),
  KEY `inventory_item_waste_iiw_status_created_at` (`status`, `created_at`),
  UNIQUE KEY `inventory_item_waste_invoice_number` (`invoice_number`),
  KEY `inventory_item_waste_approved_by_idx` (`approved_by`),
  KEY `inventory_item_waste_cancelled_by_idx` (`cancelled_by`),
  KEY `inventory_item_waste_created_by_idx` (`created_by`),
  KEY `inventory_item_waste_issue_idx` (`issue`),
  KEY `inventory_item_waste_posted_by_idx` (`posted_by`),
  KEY `inventory_item_waste_purchase_idx` (`purchase`),
  KEY `inventory_item_waste_voided_by_idx` (`voided_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item_waste__documents` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_item_waste__documents_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_item_waste__documents_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_item_waste` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item_waste__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_item_waste__items_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_item_waste__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_item_waste` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item_waste_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `comments` text COLLATE utf8mb4_bin NULL,
  `issue_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `price` double NULL,
  `purchase_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `entered_price` double NULL,
  `entered_quantity` double NULL,
  `entered_uom` text COLLATE utf8mb4_bin NULL,
  `source` text COLLATE utf8mb4_bin NULL,
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `waste` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_item_waste_item_iiwi_item` (`item`),
  KEY `inventory_item_waste_item_iiwi_waste` (`waste`),
  KEY `inventory_item_waste_item_issue_item_idx` (`issue_item`),
  KEY `inventory_item_waste_item_location_idx` (`location`),
  KEY `inventory_item_waste_item_purchase_item_idx` (`purchase_item`),
  KEY `inventory_item_waste_item_store_idx` (`store`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_item_waste_item__documents` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_item_waste_item__documents_parent_idx` (`parent_id`),
  CONSTRAINT `inventory_item_waste_item__documents_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_item_waste_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_ledger` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `batch_code` text COLLATE utf8mb4_bin NULL,
  `business_date` varchar(255) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `expiry_date` text COLLATE utf8mb4_bin NULL,
  `inventory_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `inventory_location` varchar(512) COLLATE utf8mb4_bin NULL,
  `ledger_key` varchar(255) COLLATE utf8mb4_bin NULL,
  `manufacturing_date` text COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `quantity_change` double NULL,
  `reference_id` varchar(255) COLLATE utf8mb4_bin NULL,
  `reference_item` text COLLATE utf8mb4_bin NULL,
  `reference_type` varchar(255) COLLATE utf8mb4_bin NULL,
  `reversal_of` varchar(512) COLLATE utf8mb4_bin NULL,
  `total_cost` double NULL,
  `unit_cost` double NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_ledger_inventory_ledger_business_date` (`business_date`),
  KEY `inventory_ledger_inventory_ledger_item_location` (`inventory_item`(384), `inventory_location`(384)),
  UNIQUE KEY `inventory_ledger_inventory_ledger_key` (`ledger_key`),
  KEY `inventory_ledger_inventory_ledger_reference` (`reference_type`, `reference_id`),
  KEY `inventory_ledger_created_by_idx` (`created_by`),
  KEY `inventory_ledger_inventory_location_idx` (`inventory_location`),
  KEY `inventory_ledger_reversal_of_idx` (`reversal_of`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_location` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `is_active` tinyint(1) NULL DEFAULT 1,
  `linked_kitchen` varchar(512) COLLATE utf8mb4_bin NULL,
  `linked_store` varchar(512) COLLATE utf8mb4_bin NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `type` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_location_inventory_location_kitchen` (`linked_kitchen`),
  KEY `inventory_location_inventory_location_store` (`linked_store`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approved_at` datetime(3) NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `cancelled_at` datetime(3) NULL,
  `cancelled_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `comments` text COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `invoice_number` bigint NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `method` text COLLATE utf8mb4_bin NULL,
  `parent` varchar(512) COLLATE utf8mb4_bin NULL,
  `payment_method` varchar(512) COLLATE utf8mb4_bin NULL,
  `posted_at` datetime(3) NULL,
  `posted_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `purchase_order` varchar(512) COLLATE utf8mb4_bin NULL,
  `revision` bigint NULL DEFAULT 1,
  `status` varchar(255) COLLATE utf8mb4_bin NULL DEFAULT 'posted',
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `superseded_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `supplier` varchar(512) COLLATE utf8mb4_bin NULL,
  `voided_at` datetime(3) NULL,
  `voided_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `inventory_purchase_invoice_number` (`invoice_number`),
  KEY `inventory_purchase_ip_created_at` (`created_at`),
  UNIQUE KEY `inventory_purchase_ip_invoice_number` (`invoice_number`),
  KEY `inventory_purchase_ip_location_created_at` (`location`(384), `created_at`),
  KEY `inventory_purchase_ip_status_created_at` (`status`, `created_at`),
  KEY `inventory_purchase_ip_supplier` (`supplier`),
  KEY `inventory_purchase_approved_by_idx` (`approved_by`),
  KEY `inventory_purchase_cancelled_by_idx` (`cancelled_by`),
  KEY `inventory_purchase_created_by_idx` (`created_by`),
  KEY `inventory_purchase_parent_idx` (`parent`),
  KEY `inventory_purchase_payment_method_idx` (`payment_method`),
  KEY `inventory_purchase_posted_by_idx` (`posted_by`),
  KEY `inventory_purchase_purchase_order_idx` (`purchase_order`),
  KEY `inventory_purchase_store_idx` (`store`),
  KEY `inventory_purchase_superseded_by_idx` (`superseded_by`),
  KEY `inventory_purchase_voided_by_idx` (`voided_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase__documents` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_purchase__documents_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_purchase__documents_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_purchase` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_purchase__items_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_purchase__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_purchase` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `inventory_purchase__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_purchase` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `allocated_extra_cost` double NULL,
  `base_quantity` double NULL,
  `code` text COLLATE utf8mb4_bin NULL,
  `comments` text COLLATE utf8mb4_bin NULL,
  `expiry_date` datetime(3) NULL,
  `final_unit_cost` double NULL,
  `is_done` tinyint(1) NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `manufacturing_date` datetime(3) NULL,
  `price` double NULL,
  `purchase` varchar(512) COLLATE utf8mb4_bin NULL,
  `purchase_price` double NULL,
  `quantity` double NULL,
  `entered_price` double NULL,
  `entered_quantity` double NULL,
  `entered_uom` text COLLATE utf8mb4_bin NULL,
  `requested` double NULL,
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `supplier` varchar(512) COLLATE utf8mb4_bin NULL,
  `total_inventory_cost` double NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_purchase_item_ipi_item_location` (`item`(384), `location`(384)),
  KEY `inventory_purchase_item_ipi_purchase` (`purchase`),
  KEY `inventory_purchase_item_location_idx` (`location`),
  KEY `inventory_purchase_item_store_idx` (`store`),
  KEY `inventory_purchase_item_supplier_idx` (`supplier`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase_order` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approved_at` datetime(3) NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `po_number` bigint NULL,
  `rejected_at` datetime(3) NULL,
  `rejected_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `status` varchar(255) COLLATE utf8mb4_bin NULL,
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `submitted_at` datetime(3) NULL,
  `submitted_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `supplier` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_purchase_order_ipo_created_at` (`created_at`),
  KEY `inventory_purchase_order_ipo_location_created_at` (`location`(384), `created_at`),
  UNIQUE KEY `inventory_purchase_order_ipo_po_number` (`po_number`),
  KEY `inventory_purchase_order_ipo_status_created_at` (`status`, `created_at`),
  KEY `inventory_purchase_order_ipo_supplier` (`supplier`),
  UNIQUE KEY `inventory_purchase_order_po_number` (`po_number`),
  KEY `inventory_purchase_order_approved_by_idx` (`approved_by`),
  KEY `inventory_purchase_order_created_by_idx` (`created_by`),
  KEY `inventory_purchase_order_rejected_by_idx` (`rejected_by`),
  KEY `inventory_purchase_order_store_idx` (`store`),
  KEY `inventory_purchase_order_submitted_by_idx` (`submitted_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase_order__documents` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_purchase_order__documents_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_purchase_order__documents_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_purchase_order` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase_order__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_purchase_order__items_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_purchase_order__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_purchase_order` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase_order_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `price` double NULL,
  `purchase_order` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `entered_price` double NULL,
  `entered_quantity` double NULL,
  `entered_uom` text COLLATE utf8mb4_bin NULL,
  `supplier` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_purchase_order_item_item_idx` (`item`),
  KEY `inventory_purchase_order_item_purchase_order_idx` (`purchase_order`),
  KEY `inventory_purchase_order_item_supplier_idx` (`supplier`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase_payment` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `amount` double NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `payment_type` varchar(512) COLLATE utf8mb4_bin NULL,
  `purchase` varchar(512) COLLATE utf8mb4_bin NULL,
  `supplier` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_purchase_payment_payment_type_idx` (`payment_type`),
  KEY `inventory_purchase_payment_purchase_idx` (`purchase`),
  KEY `inventory_purchase_payment_supplier_idx` (`supplier`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase_return` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approved_at` datetime(3) NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `cancelled_at` datetime(3) NULL,
  `cancelled_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `invoice_number` bigint NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `posted_at` datetime(3) NULL,
  `posted_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `purchase` varchar(512) COLLATE utf8mb4_bin NULL,
  `status` varchar(255) COLLATE utf8mb4_bin NULL DEFAULT 'posted',
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `voided_at` datetime(3) NULL,
  `voided_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `inventory_purchase_return_invoice_number` (`invoice_number`),
  KEY `inventory_purchase_return_ipr_created_at` (`created_at`),
  UNIQUE KEY `inventory_purchase_return_ipr_invoice_number` (`invoice_number`),
  KEY `inventory_purchase_return_ipr_location_created_at` (`location`(384), `created_at`),
  KEY `inventory_purchase_return_ipr_status_created_at` (`status`, `created_at`),
  KEY `inventory_purchase_return_approved_by_idx` (`approved_by`),
  KEY `inventory_purchase_return_cancelled_by_idx` (`cancelled_by`),
  KEY `inventory_purchase_return_created_by_idx` (`created_by`),
  KEY `inventory_purchase_return_posted_by_idx` (`posted_by`),
  KEY `inventory_purchase_return_purchase_idx` (`purchase`),
  KEY `inventory_purchase_return_store_idx` (`store`),
  KEY `inventory_purchase_return_voided_by_idx` (`voided_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase_return__documents` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_purchase_return__documents_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_purchase_return__documents_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_purchase_return` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase_return__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_purchase_return__items_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_purchase_return__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_purchase_return` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_purchase_return_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `comments` text COLLATE utf8mb4_bin NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `price` double NULL,
  `purchase_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `purchase_return` varchar(512) COLLATE utf8mb4_bin NULL,
  `purchased` double NULL,
  `quantity` double NULL,
  `entered_price` double NULL,
  `entered_quantity` double NULL,
  `entered_uom` text COLLATE utf8mb4_bin NULL,
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `supplier` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `inventory_purchase_return_item_ipri_item` (`item`),
  KEY `inventory_purchase_return_item_ipri_purchase_return` (`purchase_return`),
  KEY `inventory_purchase_return_item_location_idx` (`location`),
  KEY `inventory_purchase_return_item_purchase_item_idx` (`purchase_item`),
  KEY `inventory_purchase_return_item_store_idx` (`store`),
  KEY `inventory_purchase_return_item_supplier_idx` (`supplier`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_store` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_supplier` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `address` text COLLATE utf8mb4_bin NULL,
  `email` text COLLATE utf8mb4_bin NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `phone` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_supplier__payments` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_supplier__payments_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_supplier__payments_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_supplier` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_supplier__purchases` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `inventory_supplier__purchases_ref_idx` (`ref_id`),
  CONSTRAINT `inventory_supplier__purchases_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `inventory_supplier` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `inventory_uom` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `code` varchar(64) COLLATE utf8mb4_bin NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `family` varchar(64) COLLATE utf8mb4_bin NULL,
  `base_factor` double NULL,
  `is_system` tinyint(1) NULL DEFAULT 0,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `sort` bigint NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `inventory_uom_inventory_uom_code` (`code`),
  KEY `inventory_uom_inventory_uom_family` (`family`),
  KEY `inventory_uom_inventory_uom_sort` (`sort`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `kitchen` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `deleted_at` datetime(3) NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `priority` bigint NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `kitchen__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `kitchen__items_ref_idx` (`ref_id`),
  CONSTRAINT `kitchen__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `kitchen` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `kitchen__printers` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `kitchen__printers_ref_idx` (`ref_id`),
  CONSTRAINT `kitchen__printers_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `kitchen` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `kitchen_reconciliation` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `business_date` varchar(255) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `date_from` datetime(3) NULL,
  `date_to` datetime(3) NULL,
  `kitchen` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `parent` varchar(512) COLLATE utf8mb4_bin NULL,
  `revision` bigint NULL DEFAULT 1,
  `status` text COLLATE utf8mb4_bin NULL,
  `superseded_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `verified_at` datetime(3) NULL,
  `verified_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `kitchen_reconciliation_kr_location_date_rev` (`location`(256), `business_date`, `revision`),
  KEY `kitchen_reconciliation_created_by_idx` (`created_by`),
  KEY `kitchen_reconciliation_kitchen_idx` (`kitchen`),
  KEY `kitchen_reconciliation_parent_idx` (`parent`),
  KEY `kitchen_reconciliation_superseded_by_idx` (`superseded_by`),
  KEY `kitchen_reconciliation_verified_by_idx` (`verified_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `kitchen_reconciliation_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `actual_consumption` double NULL DEFAULT 0,
  `complimentary_qty` double NULL DEFAULT 0,
  `expected_stock` double NULL DEFAULT 0,
  `issued_qty` double NULL DEFAULT 0,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `opening_stock` double NULL DEFAULT 0,
  `physical_count` double NULL,
  `entered_uom` text COLLATE utf8mb4_bin NULL,
  `entered_physical_count` double NULL,
  `entered_waste_qty` double NULL,
  `entered_staff_meal_qty` double NULL,
  `entered_complimentary_qty` double NULL,
  `posted_to_ledger` tinyint(1) NULL DEFAULT 0,
  `reconciliation` varchar(512) COLLATE utf8mb4_bin NULL,
  `staff_meal_qty` double NULL DEFAULT 0,
  `theoretical_consumption` double NULL DEFAULT 0,
  `transfers_in` double NULL DEFAULT 0,
  `transfers_out` double NULL DEFAULT 0,
  `variance` double NULL DEFAULT 0,
  `waste_qty` double NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `kitchen_reconciliation_item_kr_item_unique` (`reconciliation`(384), `item`(384)),
  KEY `kitchen_reconciliation_item_item_idx` (`item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `kitchen_reconciliation_revision` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `change_type` text COLLATE utf8mb4_bin NULL,
  `changed_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `changed_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `reconciliation` varchar(512) COLLATE utf8mb4_bin NULL,
  `revision_number` bigint NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `kitchen_reconciliation_revision_changed_by_idx` (`changed_by`),
  KEY `kitchen_reconciliation_revision_reconciliation_idx` (`reconciliation`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `kitchen_reconciliation_revision__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `kitchen_reconciliation_revision__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `kitchen_reconciliation_revision` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `kitchen_staff_meal` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `dish` varchar(512) COLLATE utf8mb4_bin NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `ledger_waste_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `reconciliation` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `kitchen_staff_meal_created_by_idx` (`created_by`),
  KEY `kitchen_staff_meal_dish_idx` (`dish`),
  KEY `kitchen_staff_meal_item_idx` (`item`),
  KEY `kitchen_staff_meal_ledger_waste_item_idx` (`ledger_waste_item`),
  KEY `kitchen_staff_meal_reconciliation_idx` (`reconciliation`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `kitchen_stock_count` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `counted_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `counted_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `reconciliation` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `kitchen_stock_count_ksc_recon_item` (`reconciliation`(384), `item`(384)),
  KEY `kitchen_stock_count_counted_by_idx` (`counted_by`),
  KEY `kitchen_stock_count_item_idx` (`item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `kitchen_waste` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `ledger_waste_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `reason` text COLLATE utf8mb4_bin NULL,
  `reconciliation` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `kitchen_waste_created_by_idx` (`created_by`),
  KEY `kitchen_waste_item_idx` (`item`),
  KEY `kitchen_waste_ledger_waste_item_idx` (`ledger_waste_item`),
  KEY `kitchen_waste_reconciliation_idx` (`reconciliation`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `labor_adjustment` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `amount` double NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `currency` text COLLATE utf8mb4_bin NULL,
  `description` text COLLATE utf8mb4_bin NULL,
  `effective_date` datetime(3) NULL,
  `employee` varchar(512) COLLATE utf8mb4_bin NULL,
  `payroll_period` varchar(512) COLLATE utf8mb4_bin NULL,
  `status` text COLLATE utf8mb4_bin NULL,
  `type` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `labor_adjustment_la_employee` (`employee`),
  KEY `labor_adjustment_approved_by_idx` (`approved_by`),
  KEY `labor_adjustment_created_by_idx` (`created_by`),
  KEY `labor_adjustment_payroll_period_idx` (`payroll_period`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `labor_cost_event` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `consumed_at` datetime(3) NULL,
  `emitted_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `event_type` varchar(255) COLLATE utf8mb4_bin NULL,
  `payroll_run` varchar(512) COLLATE utf8mb4_bin NULL,
  `period_end` datetime(3) NULL,
  `period_start` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `labor_cost_event_lce_type` (`event_type`),
  KEY `labor_cost_event_payroll_run_idx` (`payroll_run`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `labor_cost_event__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `labor_cost_event__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `labor_cost_event` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `labor_pay_rule` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `code` varchar(255) COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `exclusive` tinyint(1) NULL DEFAULT 0,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `name` text COLLATE utf8mb4_bin NULL,
  `priority` bigint NULL DEFAULT 100,
  `stacking_mode` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `labor_pay_rule_lpr_active_priority` (`is_active`, `priority`),
  UNIQUE KEY `labor_pay_rule_lpr_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `labor_pay_rule__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `labor_pay_rule__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `labor_pay_rule` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `labor_policy` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `code` varchar(255) COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `name` text COLLATE utf8mb4_bin NULL,
  `policy_type` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `labor_policy_lp_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `labor_policy__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `labor_policy__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `labor_policy` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `leave_balance` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `accrued` double NULL DEFAULT 0,
  `carried_over` double NULL DEFAULT 0,
  `employee` varchar(512) COLLATE utf8mb4_bin NULL,
  `leave_type` varchar(512) COLLATE utf8mb4_bin NULL,
  `pending` double NULL DEFAULT 0,
  `used` double NULL DEFAULT 0,
  `year` bigint NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `leave_balance_lb_employee_type_year` (`employee`(256), `leave_type`(256), `year`),
  KEY `leave_balance_leave_type_idx` (`leave_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `leave_request` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approved_at` datetime(3) NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `auth_permission` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `days` double NULL,
  `employee` varchar(512) COLLATE utf8mb4_bin NULL,
  `end_date` datetime(3) NULL,
  `leave_type` varchar(512) COLLATE utf8mb4_bin NULL,
  `reason` text COLLATE utf8mb4_bin NULL,
  `start_date` datetime(3) NULL,
  `status` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `leave_request_lr_employee` (`employee`),
  KEY `leave_request_approved_by_idx` (`approved_by`),
  KEY `leave_request_auth_permission_idx` (`auth_permission`),
  KEY `leave_request_created_by_idx` (`created_by`),
  KEY `leave_request_leave_type_idx` (`leave_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `leave_type` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `accrual_rate` double NULL,
  `code` varchar(255) COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `max_days_per_year` double NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `paid` tinyint(1) NULL DEFAULT 1,
  `requires_approval` tinyint(1) NULL DEFAULT 1,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `leave_type_lt_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `active` tinyint(1) NULL,
  `branch_id` text COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `end_time` datetime(3) NULL,
  `ends_on_next_day` tinyint(1) NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `start_from` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `menu__items_ref_idx` (`ref_id`),
  CONSTRAINT `menu__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `menu` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `allow_half` tinyint(1) NULL,
  `allow_service_charges` double NULL,
  `branch_id` text COLLATE utf8mb4_bin NULL,
  `cost` double NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `deleted_at` datetime(3) NULL,
  `dish_photo` varchar(512) COLLATE utf8mb4_bin NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `number` varchar(64) COLLATE utf8mb4_bin NULL,
  `photo` longblob NULL,
  `position` bigint NULL,
  `price` double NULL,
  `priority` bigint NULL,
  `workflow` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `menu_item_mi_number` (`number`),
  KEY `menu_item_dish_photo_idx` (`dish_photo`),
  KEY `menu_item_workflow_idx` (`workflow`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu_item__categories` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `menu_item__categories_ref_idx` (`ref_id`),
  CONSTRAINT `menu_item__categories_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `menu_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu_item__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `menu_item__items_ref_idx` (`ref_id`),
  CONSTRAINT `menu_item__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `menu_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu_item__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `menu_item__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `menu_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu_item_modifier_group` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `has_required_modifiers` tinyint(1) NULL,
  `in` varchar(512) COLLATE utf8mb4_bin NULL,
  `out` varchar(512) COLLATE utf8mb4_bin NULL,
  `priority` bigint NULL DEFAULT 0,
  `required_modifiers` bigint NULL,
  `should_auto_open` tinyint(1) NULL,
  `should_auto_select` tinyint(1) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `menu_item_modifier_group_in_idx` (`in`),
  KEY `menu_item_modifier_group_out_idx` (`out`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu_item_recipe` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `cost` double NULL,
  `is_price_locked` tinyint(1) NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `menu_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `entered_price` double NULL,
  `entered_quantity` double NULL,
  `entered_uom` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `menu_item_recipe_item_idx` (`item`),
  KEY `menu_item_recipe_menu_item_idx` (`menu_item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu_menu_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `active` tinyint(1) NULL,
  `base_price` double NULL,
  `menu_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `price` double NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `menu_menu_item_menu_item_idx` (`menu_item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `menu_menu_item__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `menu_menu_item__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `menu_menu_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `modifier` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `modifier` varchar(512) COLLATE utf8mb4_bin NULL,
  `price` double NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `modifier_modifier_idx` (`modifier`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `modifier__allowed_next_groups` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `modifier__allowed_next_groups_parent_idx` (`parent_id`),
  CONSTRAINT `modifier__allowed_next_groups_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `modifier` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `modifier__next_group_overrides` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `modifier__next_group_overrides_parent_idx` (`parent_id`),
  CONSTRAINT `modifier__next_group_overrides_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `modifier` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `modifier_group` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `background` text COLLATE utf8mb4_bin NULL,
  `branch_id` text COLLATE utf8mb4_bin NULL,
  `color` text COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `priority` bigint NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `modifier_group__modifiers` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `modifier_group__modifiers_ref_idx` (`ref_id`),
  CONSTRAINT `modifier_group__modifiers_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `modifier_group` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `auto_id` bigint NULL DEFAULT 1,
  `cashier` varchar(512) COLLATE utf8mb4_bin NULL,
  `completed_at` datetime(3) NULL,
  `covers` bigint NULL,
  `created_at` datetime(3) NULL,
  `deleted_at` datetime(3) NULL,
  `floor` varchar(512) COLLATE utf8mb4_bin NULL,
  `invoice_display` text COLLATE utf8mb4_bin NULL,
  `invoice_number` bigint NULL,
  `invoice_prefix` text COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `order_type` varchar(512) COLLATE utf8mb4_bin NULL,
  `service_charge` double NULL,
  `service_charge_amount` double NULL,
  `service_charge_type` text COLLATE utf8mb4_bin NULL,
  `split` bigint NULL,
  `status` varchar(64) COLLATE utf8mb4_bin NULL,
  `table` varchar(512) COLLATE utf8mb4_bin NULL,
  `updated_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `user` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_order_created_at` (`created_at`),
  KEY `order_order_floor` (`floor`),
  KEY `order_order_status` (`status`),
  KEY `order_order_status_created_at` (`status`, `created_at`),
  KEY `order_order_table` (`table`),
  KEY `order_order_type` (`order_type`),
  KEY `order_order_user` (`user`),
  KEY `order_cashier_idx` (`cashier`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order__extras` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `order__extras_ref_idx` (`ref_id`),
  CONSTRAINT `order__extras_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `order__items_ref_idx` (`ref_id`),
  CONSTRAINT `order__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order__payments` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `order__payments_ref_idx` (`ref_id`),
  CONSTRAINT `order__payments_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order__tags` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `order__tags_parent_idx` (`parent_id`),
  CONSTRAINT `order__tags_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_extras` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `name` text COLLATE utf8mb4_bin NULL,
  `value` double NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `category` text COLLATE utf8mb4_bin NULL,
  `category_id` varchar(512) COLLATE utf8mb4_bin NULL,
  `comments` text COLLATE utf8mb4_bin NULL,
  `cost` double NULL,
  `created_at` datetime(3) NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `current_sequence` bigint NULL DEFAULT 0,
  `deleted_at` datetime(3) NULL,
  `is_addition` tinyint(1) NULL,
  `is_refunded` tinyint(1) NULL,
  `is_suspended` tinyint(1) NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `level` bigint NULL,
  `menu` text COLLATE utf8mb4_bin NULL,
  `order` varchar(512) COLLATE utf8mb4_bin NULL,
  `original_price` double NULL,
  `position` bigint NULL,
  `price` double NULL,
  `quantity` double NULL,
  `seat` text COLLATE utf8mb4_bin NULL,
  `service_charges` double NULL,
  `updated_at` datetime(3) NULL,
  `workflow` varchar(512) COLLATE utf8mb4_bin NULL,
  `workflow_status` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_item_oi_order` (`order`),
  KEY `order_item_category_id_idx` (`category_id`),
  KEY `order_item_created_by_idx` (`created_by`),
  KEY `order_item_item_idx` (`item`),
  KEY `order_item_workflow_idx` (`workflow`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_item__modifiers` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `order_item__modifiers_parent_idx` (`parent_id`),
  CONSTRAINT `order_item__modifiers_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_item_kitchen` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `activated_at` datetime(3) NULL,
  `completed_at` datetime(3) NULL,
  `created_at` datetime(3) NULL,
  `is_terminal` tinyint(1) NULL DEFAULT 0,
  `kitchen` varchar(512) COLLATE utf8mb4_bin NULL,
  `order_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `sequence` bigint NULL DEFAULT 0,
  `stage` varchar(512) COLLATE utf8mb4_bin NULL,
  `stage_name` text COLLATE utf8mb4_bin NULL,
  `started_at` datetime(3) NULL,
  `status` varchar(64) COLLATE utf8mb4_bin NULL DEFAULT 'pending',
  `user` varchar(512) COLLATE utf8mb4_bin NULL,
  `workflow` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_item_kitchen_oik_kitchen_status` (`kitchen`(384), `status`),
  KEY `order_item_kitchen_oik_order_item` (`order_item`),
  KEY `order_item_kitchen_stage_idx` (`stage`),
  KEY `order_item_kitchen_user_idx` (`user`),
  KEY `order_item_kitchen_workflow_idx` (`workflow`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_item_kitchen__completed_by` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `order_item_kitchen__completed_by_ref_idx` (`ref_id`),
  CONSTRAINT `order_item_kitchen__completed_by_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order_item_kitchen` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_merge` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `created_at` datetime(3) NULL,
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `new_order` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_merge_om_new_order` (`new_order`),
  KEY `order_merge_created_by_idx` (`created_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_merge__old_orders` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `order_merge__old_orders_ref_idx` (`ref_id`),
  CONSTRAINT `order_merge__old_orders_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order_merge` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_merge__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `order_merge__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order_merge` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_meta` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_meta__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `order_meta__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order_meta` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_number_seq` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `value` bigint NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_payment` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `amount` double NULL,
  `comments` text COLLATE utf8mb4_bin NULL,
  `payable` double NULL,
  `payment_type` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_payment_payment_type_idx` (`payment_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_print` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `is_duplicate` tinyint(1) NULL DEFAULT 0,
  `is_override` tinyint(1) NULL DEFAULT 0,
  `order` varchar(512) COLLATE utf8mb4_bin NULL,
  `print_type` varchar(255) COLLATE utf8mb4_bin NULL,
  `printed_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `printed_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_print_order_print_order_type` (`order`(384), `print_type`),
  KEY `order_print_printed_by_idx` (`printed_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_refund` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `created_at` datetime(3) NULL,
  `logged_in_user` varchar(512) COLLATE utf8mb4_bin NULL,
  `manager` varchar(512) COLLATE utf8mb4_bin NULL,
  `order` varchar(512) COLLATE utf8mb4_bin NULL,
  `reason` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_refund_or_order` (`order`),
  KEY `order_refund_logged_in_user_idx` (`logged_in_user`),
  KEY `order_refund_manager_idx` (`manager`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_refund__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `order_refund__items_ref_idx` (`ref_id`),
  CONSTRAINT `order_refund__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order_refund` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_split` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `old_order` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_split_os_old_order` (`old_order`),
  KEY `order_split_created_by_idx` (`created_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_split__new_orders` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `order_split__new_orders_ref_idx` (`ref_id`),
  CONSTRAINT `order_split__new_orders_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order_split` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_split__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `order_split__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order_split` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_type` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `allow_service_charges` tinyint(1) NULL,
  `branch_id` text COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `priority` bigint NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_void` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `comments` text COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL,
  `deleted_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `logged_in_user` varchar(512) COLLATE utf8mb4_bin NULL,
  `order` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `reason` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `order_void_ov_created_at` (`created_at`),
  KEY `order_void_ov_order` (`order`),
  KEY `order_void_deleted_by_idx` (`deleted_by`),
  KEY `order_void_logged_in_user_idx` (`logged_in_user`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `order_void__items` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `ref_id` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `order_void__items_ref_idx` (`ref_id`),
  CONSTRAINT `order_void__items_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `order_void` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `payment_type` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `branch_id` text COLLATE utf8mb4_bin NULL,
  `credentials_updated_at` datetime(3) NULL,
  `deleted_at` datetime(3) NULL,
  `gateway` text COLLATE utf8mb4_bin NULL,
  `gateway_config` varchar(512) COLLATE utf8mb4_bin NULL,
  `gateway_config_encrypted` text COLLATE utf8mb4_bin NULL,
  `gateway_mode` text COLLATE utf8mb4_bin NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `priority` bigint NULL,
  `type` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `payment_type_gateway_config_idx` (`gateway_config`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `payment_type_gateway_config` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `client_id` text COLLATE utf8mb4_bin NULL,
  `client_secret` text COLLATE utf8mb4_bin NULL,
  `integrity_salt` text COLLATE utf8mb4_bin NULL,
  `merchant_id` text COLLATE utf8mb4_bin NULL,
  `public_key` text COLLATE utf8mb4_bin NULL,
  `secret_key` text COLLATE utf8mb4_bin NULL,
  `webhook_secret` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `payment_webhook` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `gateway` varchar(255) COLLATE utf8mb4_bin NULL,
  `key` varchar(255) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `payment_webhook_payment_webhook_key_gateway` (`key`, `gateway`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `payment_webhook__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `payment_webhook__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `payment_webhook` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `payroll_period` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `closed_at` datetime(3) NULL,
  `end_date` datetime(3) NULL,
  `locked_at` datetime(3) NULL,
  `locked_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `paid_at` datetime(3) NULL,
  `period_type` text COLLATE utf8mb4_bin NULL,
  `start_date` datetime(3) NULL,
  `status` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `payroll_period_pp_dates` (`start_date`, `end_date`),
  KEY `payroll_period_locked_by_idx` (`locked_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `payroll_run` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approved_at` datetime(3) NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `generated_at` datetime(3) NULL,
  `generated_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `payroll_period` varchar(512) COLLATE utf8mb4_bin NULL,
  `run_number` bigint NULL DEFAULT 1,
  `status` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `payroll_run_pr_period` (`payroll_period`),
  KEY `payroll_run_approved_by_idx` (`approved_by`),
  KEY `payroll_run_generated_by_idx` (`generated_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `payroll_snapshot` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `adjustments` double NULL DEFAULT 0,
  `bonuses` double NULL DEFAULT 0,
  `calculated_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `calculation_version` text COLLATE utf8mb4_bin NULL,
  `deductions` double NULL DEFAULT 0,
  `double_time_hours` double NULL DEFAULT 0,
  `employee` varchar(512) COLLATE utf8mb4_bin NULL,
  `expected_work_days` double NULL,
  `gross_pay` double NULL DEFAULT 0,
  `holiday_premium_hours` double NULL DEFAULT 0,
  `is_overridden` tinyint(1) NULL DEFAULT 0,
  `net_pay` double NULL DEFAULT 0,
  `night_premium_hours` double NULL DEFAULT 0,
  `overridden_at` datetime(3) NULL,
  `overridden_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `override_note` text COLLATE utf8mb4_bin NULL,
  `overtime_hours` double NULL DEFAULT 0,
  `overtime_pay` double NULL DEFAULT 0,
  `paid_days` double NULL,
  `pay_profile_id` varchar(512) COLLATE utf8mb4_bin NULL,
  `pay_type` text COLLATE utf8mb4_bin NULL,
  `payroll_run` varchar(512) COLLATE utf8mb4_bin NULL,
  `premium_pay` double NULL DEFAULT 0,
  `regular_hours` double NULL DEFAULT 0,
  `regular_pay` double NULL DEFAULT 0,
  `unpaid_leave_days` double NULL,
  `weekend_premium_hours` double NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `payroll_snapshot_ps_employee` (`employee`),
  KEY `payroll_snapshot_ps_run` (`payroll_run`),
  KEY `payroll_snapshot_overridden_by_idx` (`overridden_by`),
  KEY `payroll_snapshot_pay_profile_id_idx` (`pay_profile_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `payroll_snapshot__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `payroll_snapshot__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `payroll_snapshot` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `position` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `code` varchar(255) COLLATE utf8mb4_bin NULL,
  `default_cost_center` varchar(512) COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `department` varchar(512) COLLATE utf8mb4_bin NULL,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `name` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `position_pos_code` (`code`),
  KEY `position_default_cost_center_idx` (`default_cost_center`),
  KEY `position_department_idx` (`department`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `printer` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `command_set` text COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `ip_address` text COLLATE utf8mb4_bin NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `paper_width_mm` bigint NULL,
  `pid` text COLLATE utf8mb4_bin NULL,
  `port` bigint NULL,
  `print_mode` text COLLATE utf8mb4_bin NULL,
  `prints` bigint NULL,
  `priority` bigint NULL,
  `type` text COLLATE utf8mb4_bin NULL,
  `vid` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `production_batch` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `batch_number` text COLLATE utf8mb4_bin NULL,
  `completed_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `cost_allocation` text COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `produced_qty` double NULL,
  `recipe` varchar(512) COLLATE utf8mb4_bin NULL,
  `scale_factor` double NULL,
  `status` text COLLATE utf8mb4_bin NULL,
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `total_input_cost` double NULL DEFAULT 0,
  `total_output_cost` double NULL DEFAULT 0,
  `yield_loss_percent` double NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `production_batch_pb_store_date` (`store`(384), `created_at`),
  KEY `production_batch_created_by_idx` (`created_by`),
  KEY `production_batch_location_idx` (`location`),
  KEY `production_batch_recipe_idx` (`recipe`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `production_batch_input` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `batch` varchar(512) COLLATE utf8mb4_bin NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `total_cost` double NULL DEFAULT 0,
  `unit_cost` double NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `production_batch_input_pbi_item_store` (`item`(384), `store`(384)),
  KEY `production_batch_input_batch_idx` (`batch`),
  KEY `production_batch_input_location_idx` (`location`),
  KEY `production_batch_input_store_idx` (`store`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `production_batch_output` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `allocated_cost` double NULL DEFAULT 0,
  `batch` varchar(512) COLLATE utf8mb4_bin NULL,
  `disposition` text COLLATE utf8mb4_bin NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `ledger_waste_item` varchar(512) COLLATE utf8mb4_bin NULL,
  `location` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `store` varchar(512) COLLATE utf8mb4_bin NULL,
  `unit_cost` double NULL DEFAULT 0,
  `yield_percent` double NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `production_batch_output_pbo_item_store` (`item`(384), `store`(384)),
  KEY `production_batch_output_batch_idx` (`batch`),
  KEY `production_batch_output_ledger_waste_item_idx` (`ledger_waste_item`),
  KEY `production_batch_output_location_idx` (`location`),
  KEY `production_batch_output_store_idx` (`store`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `public_holiday` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `country_code` text COLLATE utf8mb4_bin NULL,
  `date` datetime(3) NULL,
  `deleted_at` datetime(3) NULL,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `is_recurring` tinyint(1) NULL DEFAULT 0,
  `labor_policy` varchar(512) COLLATE utf8mb4_bin NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `public_holiday_ph_date` (`date`),
  KEY `public_holiday_labor_policy_idx` (`labor_policy`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `public_holiday__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `public_holiday__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `public_holiday` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `recipe` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `base_batch_qty` double NULL DEFAULT 1,
  `code` text COLLATE utf8mb4_bin NULL,
  `cost_allocation` text COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `name` text COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `primary_output` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `recipe_created_by_idx` (`created_by`),
  KEY `recipe_primary_output_idx` (`primary_output`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `recipe_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `entered_price` double NULL,
  `entered_quantity` double NULL,
  `entered_uom` text COLLATE utf8mb4_bin NULL,
  `recipe` varchar(512) COLLATE utf8mb4_bin NULL,
  `sort_order` bigint NULL DEFAULT 0,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `recipe_item_item_idx` (`item`),
  KEY `recipe_item_recipe_idx` (`recipe`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `recipe_output` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `disposition` text COLLATE utf8mb4_bin NULL,
  `is_primary` tinyint(1) NULL DEFAULT 0,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `recipe` varchar(512) COLLATE utf8mb4_bin NULL,
  `sort_order` bigint NULL DEFAULT 0,
  `value_weight` double NULL DEFAULT 1,
  `yield_percent` double NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `recipe_output_item_idx` (`item`),
  KEY `recipe_output_recipe_idx` (`recipe`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `revoked_session` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `expires_at` datetime(3) NULL,
  `jti` varchar(255) COLLATE utf8mb4_bin NULL,
  `revoked_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `revoked_session_revoked_session_expires_at` (`expires_at`),
  UNIQUE KEY `revoked_session_revoked_session_jti` (`jti`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `schedule_template` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `break_minutes` double NULL,
  `cost_center` varchar(512) COLLATE utf8mb4_bin NULL,
  `deleted_at` datetime(3) NULL,
  `department` varchar(512) COLLATE utf8mb4_bin NULL,
  `end_time` text COLLATE utf8mb4_bin NULL,
  `is_active` tinyint(1) NULL DEFAULT 1,
  `name` text COLLATE utf8mb4_bin NULL,
  `position` varchar(512) COLLATE utf8mb4_bin NULL,
  `shift_template` varchar(512) COLLATE utf8mb4_bin NULL,
  `start_time` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `schedule_template_cost_center_idx` (`cost_center`),
  KEY `schedule_template_department_idx` (`department`),
  KEY `schedule_template_position_idx` (`position`),
  KEY `schedule_template_shift_template_idx` (`shift_template`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `schedule_template__days_of_week` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_number` double NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `schedule_template__days_of_week_parent_idx` (`parent_id`),
  CONSTRAINT `schedule_template__days_of_week_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `schedule_template` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `scheduled_shift` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `cost_center` varchar(512) COLLATE utf8mb4_bin NULL,
  `department` varchar(512) COLLATE utf8mb4_bin NULL,
  `employee` varchar(512) COLLATE utf8mb4_bin NULL,
  `end_at` datetime(3) NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `position` varchar(512) COLLATE utf8mb4_bin NULL,
  `shift_template` varchar(512) COLLATE utf8mb4_bin NULL,
  `start_at` datetime(3) NULL,
  `status` text COLLATE utf8mb4_bin NULL,
  `work_schedule` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `scheduled_shift_ss_employee_start` (`employee`(384), `start_at`),
  KEY `scheduled_shift_ss_schedule` (`work_schedule`),
  KEY `scheduled_shift_cost_center_idx` (`cost_center`),
  KEY `scheduled_shift_department_idx` (`department`),
  KEY `scheduled_shift_position_idx` (`position`),
  KEY `scheduled_shift_shift_template_idx` (`shift_template`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `self_order_checkout` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `self_order_table` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `table` text COLLATE utf8mb4_bin NULL,
  `token` varchar(64) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `self_order_table_self_order_table_token` (`token`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `setting` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `is_global` tinyint(1) NULL,
  `key` varchar(64) COLLATE utf8mb4_bin NULL,
  `user` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `setting_setting_key_global` (`key`, `is_global`),
  KEY `setting_user_idx` (`user`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `setting__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `setting__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `setting` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `shift` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `deleted_at` datetime(3) NULL,
  `end_time` text COLLATE utf8mb4_bin NULL,
  `ends_next_day` tinyint(1) NULL DEFAULT 0,
  `name` text COLLATE utf8mb4_bin NULL,
  `start_time` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `shift_swap_request` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approved_at` datetime(3) NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `auth_permission` varchar(512) COLLATE utf8mb4_bin NULL,
  `proposed_shift` varchar(512) COLLATE utf8mb4_bin NULL,
  `requesting_employee` varchar(512) COLLATE utf8mb4_bin NULL,
  `scheduled_shift` varchar(512) COLLATE utf8mb4_bin NULL,
  `status` text COLLATE utf8mb4_bin NULL,
  `target_employee` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `shift_swap_request_approved_by_idx` (`approved_by`),
  KEY `shift_swap_request_auth_permission_idx` (`auth_permission`),
  KEY `shift_swap_request_proposed_shift_idx` (`proposed_shift`),
  KEY `shift_swap_request_requesting_employee_idx` (`requesting_employee`),
  KEY `shift_swap_request_scheduled_shift_idx` (`scheduled_shift`),
  KEY `shift_swap_request_target_employee_idx` (`target_employee`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `stock_transfer` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approved_at` datetime(3) NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `cancelled_at` datetime(3) NULL,
  `cancelled_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `from_kitchen` varchar(512) COLLATE utf8mb4_bin NULL,
  `from_location` varchar(512) COLLATE utf8mb4_bin NULL,
  `from_store` varchar(512) COLLATE utf8mb4_bin NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `posted_at` datetime(3) NULL,
  `posted_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `status` varchar(255) COLLATE utf8mb4_bin NULL DEFAULT 'posted',
  `to_kitchen` varchar(512) COLLATE utf8mb4_bin NULL,
  `to_location` varchar(512) COLLATE utf8mb4_bin NULL,
  `to_store` varchar(512) COLLATE utf8mb4_bin NULL,
  `voided_at` datetime(3) NULL,
  `voided_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `stock_transfer_st_created_at` (`created_at`),
  KEY `stock_transfer_st_from_location` (`from_location`),
  KEY `stock_transfer_st_status_created_at` (`status`, `created_at`),
  KEY `stock_transfer_st_to_location` (`to_location`),
  KEY `stock_transfer_approved_by_idx` (`approved_by`),
  KEY `stock_transfer_cancelled_by_idx` (`cancelled_by`),
  KEY `stock_transfer_created_by_idx` (`created_by`),
  KEY `stock_transfer_from_kitchen_idx` (`from_kitchen`),
  KEY `stock_transfer_from_store_idx` (`from_store`),
  KEY `stock_transfer_posted_by_idx` (`posted_by`),
  KEY `stock_transfer_to_kitchen_idx` (`to_kitchen`),
  KEY `stock_transfer_to_store_idx` (`to_store`),
  KEY `stock_transfer_voided_by_idx` (`voided_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `stock_transfer_item` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `item` varchar(512) COLLATE utf8mb4_bin NULL,
  `quantity` double NULL,
  `entered_price` double NULL,
  `entered_quantity` double NULL,
  `entered_uom` text COLLATE utf8mb4_bin NULL,
  `transfer` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `stock_transfer_item_sti_item` (`item`),
  KEY `stock_transfer_item_sti_transfer` (`transfer`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `time_entry` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approval_status` text COLLATE utf8mb4_bin NULL,
  `approved_at` datetime(3) NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `attendance_status` text COLLATE utf8mb4_bin NULL,
  `clock_in` datetime(3) NULL,
  `clock_out` datetime(3) NULL,
  `early_leave_minutes` double NULL,
  `employee` varchar(512) COLLATE utf8mb4_bin NULL,
  `late_minutes` double NULL,
  `notes` text COLLATE utf8mb4_bin NULL,
  `original_time_entry` varchar(512) COLLATE utf8mb4_bin NULL,
  `platform` text COLLATE utf8mb4_bin NULL,
  `scheduled_shift` varchar(512) COLLATE utf8mb4_bin NULL,
  `shift_template` varchar(512) COLLATE utf8mb4_bin NULL,
  `source` text COLLATE utf8mb4_bin NULL,
  `user` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `time_entry_te_clock_in` (`clock_in`),
  KEY `time_entry_te_employee_clock_in` (`employee`(384), `clock_in`),
  KEY `time_entry_te_user_clock_out` (`user`(384), `clock_out`),
  KEY `time_entry_approved_by_idx` (`approved_by`),
  KEY `time_entry_original_time_entry_idx` (`original_time_entry`),
  KEY `time_entry_scheduled_shift_idx` (`scheduled_shift`),
  KEY `time_entry_shift_template_idx` (`shift_template`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `time_entry__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `time_entry__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `time_entry` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `time_entry_break` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `approved_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `break_type` text COLLATE utf8mb4_bin NULL,
  `end_at` datetime(3) NULL,
  `missed` tinyint(1) NULL DEFAULT 0,
  `start_at` datetime(3) NULL,
  `time_entry` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `time_entry_break_teb_time_entry` (`time_entry`),
  KEY `time_entry_break_approved_by_idx` (`approved_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `time_entry_break__attrs` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `path` varchar(255) COLLATE utf8mb4_bin NOT NULL,
  `kind` varchar(16) COLLATE utf8mb4_bin NOT NULL,
  `value_text` longtext COLLATE utf8mb4_bin NULL,
  `value_number` double NULL,
  `value_bool` tinyint(1) NULL,
  PRIMARY KEY (`parent_id`, `path`),
  CONSTRAINT `time_entry_break__attrs_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `time_entry_break` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `user` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `deleted_at` datetime(3) NULL,
  `first_name` text COLLATE utf8mb4_bin NULL,
  `last_name` text COLLATE utf8mb4_bin NULL,
  `login` text COLLATE utf8mb4_bin NULL,
  `login_method` text COLLATE utf8mb4_bin NULL,
  `password` text COLLATE utf8mb4_bin NULL,
  `user_role` varchar(512) COLLATE utf8mb4_bin NULL,
  `user_shift` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `user_user_role_idx` (`user_role`),
  KEY `user_user_shift_idx` (`user_shift`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `user__branch_ids` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `user__branch_ids_parent_idx` (`parent_id`),
  CONSTRAINT `user__branch_ids_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `user` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `user__roles` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `user__roles_parent_idx` (`parent_id`),
  CONSTRAINT `user__roles_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `user` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `user_role` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `deleted_at` datetime(3) NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `user_role__roles` (
  `parent_id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `ord` int NOT NULL,
  `value_text` varchar(512) COLLATE utf8mb4_bin NULL,
  PRIMARY KEY (`parent_id`, `ord`),
  KEY `user_role__roles_parent_idx` (`parent_id`),
  CONSTRAINT `user_role__roles_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `user_role` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `work_schedule` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `period_end` datetime(3) NULL,
  `period_start` datetime(3) NULL,
  `published_at` datetime(3) NULL,
  `published_by` varchar(512) COLLATE utf8mb4_bin NULL,
  `status` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `work_schedule_ws_period` (`period_start`, `period_end`),
  KEY `work_schedule_published_by_idx` (`published_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `workflow` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `deleted_at` datetime(3) NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE `workflow_stage` (
  `id` varchar(512) COLLATE utf8mb4_bin NOT NULL,
  `created_at` datetime(3) NULL DEFAULT CURRENT_TIMESTAMP(3),
  `is_terminal` tinyint(1) NULL DEFAULT 0,
  `kitchen` varchar(512) COLLATE utf8mb4_bin NULL,
  `name` text COLLATE utf8mb4_bin NULL,
  `sequence` bigint NULL DEFAULT 1,
  `workflow` varchar(512) COLLATE utf8mb4_bin NULL,
  `row_created_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `row_updated_at` timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  KEY `workflow_stage_workflow_stage_seq` (`workflow`(384), `sequence`),
  KEY `workflow_stage_kitchen_idx` (`kitchen`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;
