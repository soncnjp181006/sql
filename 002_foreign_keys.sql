-- Khóa ngoại cho schema chuẩn hóa Hệ thống quản lý nhà hàng (88 khóa ngoại)
SET FOREIGN_KEY_CHECKS = 0;

-- 1. Nhân sự, phân quyền & ca làm
ALTER TABLE `employee` ADD CONSTRAINT `employee_user_role_fk` FOREIGN KEY (`user_role`) REFERENCES `user_role` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `employee` ADD CONSTRAINT `employee_user_shift_fk` FOREIGN KEY (`user_shift`) REFERENCES `shift` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `account` ADD CONSTRAINT `account_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `scheduled_shift` ADD CONSTRAINT `scheduled_shift_user_fk` FOREIGN KEY (`user`) REFERENCES `employee` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `scheduled_shift` ADD CONSTRAINT `scheduled_shift_shift_fk` FOREIGN KEY (`shift`) REFERENCES `shift` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `scheduled_shift` ADD CONSTRAINT `scheduled_shift_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `time_entry` ADD CONSTRAINT `time_entry_user_fk` FOREIGN KEY (`user`) REFERENCES `employee` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `time_entry` ADD CONSTRAINT `time_entry_scheduled_shift_fk` FOREIGN KEY (`scheduled_shift`) REFERENCES `scheduled_shift` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `time_entry` ADD CONSTRAINT `time_entry_approved_by_fk` FOREIGN KEY (`approved_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- 2. Khu vực & bàn ăn
ALTER TABLE `floor_table` ADD CONSTRAINT `floor_table_floor_fk` FOREIGN KEY (`floor`) REFERENCES `floor` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `floor_table` ADD CONSTRAINT `floor_table_assigned_waiter_fk` FOREIGN KEY (`assigned_waiter`) REFERENCES `employee` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- 3. Thực đơn, món ăn, tùy chọn & định lượng
ALTER TABLE `category` ADD CONSTRAINT `category_parent_fk` FOREIGN KEY (`parent`) REFERENCES `category` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `category` ADD CONSTRAINT `category_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `category` ADD CONSTRAINT `category_updated_by_fk` FOREIGN KEY (`updated_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `menu_item` ADD CONSTRAINT `menu_item_category_fk` FOREIGN KEY (`category`) REFERENCES `category` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `menu_item` ADD CONSTRAINT `menu_item_kitchen_fk` FOREIGN KEY (`kitchen`) REFERENCES `kitchen` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `menu_item` ADD CONSTRAINT `menu_item_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `menu_item` ADD CONSTRAINT `menu_item_updated_by_fk` FOREIGN KEY (`updated_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `menu` ADD CONSTRAINT `menu_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `menu` ADD CONSTRAINT `menu_updated_by_fk` FOREIGN KEY (`updated_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `menu_menu_item` ADD CONSTRAINT `menu_menu_item_menu_fk` FOREIGN KEY (`menu`) REFERENCES `menu` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `menu_menu_item` ADD CONSTRAINT `menu_menu_item_menu_item_fk` FOREIGN KEY (`menu_item`) REFERENCES `menu_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `menu_menu_item` ADD CONSTRAINT `menu_menu_item_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `menu_menu_item` ADD CONSTRAINT `menu_menu_item_updated_by_fk` FOREIGN KEY (`updated_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `modifier_group` ADD CONSTRAINT `modifier_group_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `modifier_group` ADD CONSTRAINT `modifier_group_updated_by_fk` FOREIGN KEY (`updated_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `modifier` ADD CONSTRAINT `modifier_group_fk` FOREIGN KEY (`modifier_group`) REFERENCES `modifier_group` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `modifier` ADD CONSTRAINT `modifier_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `modifier` ADD CONSTRAINT `modifier_updated_by_fk` FOREIGN KEY (`updated_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `menu_item_modifier_group` ADD CONSTRAINT `menu_item_modifier_group_menu_item_fk` FOREIGN KEY (`menu_item`) REFERENCES `menu_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `menu_item_modifier_group` ADD CONSTRAINT `menu_item_modifier_group_modifier_group_fk` FOREIGN KEY (`modifier_group`) REFERENCES `modifier_group` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `menu_item_modifier_group` ADD CONSTRAINT `menu_item_modifier_group_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `menu_item_recipe` ADD CONSTRAINT `menu_item_recipe_menu_item_fk` FOREIGN KEY (`menu_item`) REFERENCES `menu_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `menu_item_recipe` ADD CONSTRAINT `menu_item_recipe_item_fk` FOREIGN KEY (`item`) REFERENCES `inventory_item` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `menu_item_recipe` ADD CONSTRAINT `menu_item_recipe_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `menu_item_recipe` ADD CONSTRAINT `menu_item_recipe_updated_by_fk` FOREIGN KEY (`updated_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- 4. Đơn hàng, bếp, thanh toán & hủy/hoàn
ALTER TABLE `order` ADD CONSTRAINT `order_table_fk` FOREIGN KEY (`table`) REFERENCES `floor_table` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order` ADD CONSTRAINT `order_order_type_fk` FOREIGN KEY (`order_type`) REFERENCES `order_type` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order` ADD CONSTRAINT `order_scheduled_shift_fk` FOREIGN KEY (`scheduled_shift`) REFERENCES `scheduled_shift` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order` ADD CONSTRAINT `order_customer_fk` FOREIGN KEY (`customer`) REFERENCES `customer` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order` ADD CONSTRAINT `order_waiter_fk` FOREIGN KEY (`waiter`) REFERENCES `employee` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order` ADD CONSTRAINT `order_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order` ADD CONSTRAINT `order_cashier_fk` FOREIGN KEY (`cashier`) REFERENCES `employee` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_item` ADD CONSTRAINT `order_item_order_fk` FOREIGN KEY (`order`) REFERENCES `order` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `order_item` ADD CONSTRAINT `order_item_item_fk` FOREIGN KEY (`item`) REFERENCES `menu_item` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `order_item` ADD CONSTRAINT `order_item_menu_fk` FOREIGN KEY (`menu`) REFERENCES `menu` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_item` ADD CONSTRAINT `order_item_kitchen_fk` FOREIGN KEY (`kitchen`) REFERENCES `kitchen` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_item` ADD CONSTRAINT `order_item_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_item` ADD CONSTRAINT `order_item_prepared_by_fk` FOREIGN KEY (`prepared_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_item` ADD CONSTRAINT `order_item_served_by_fk` FOREIGN KEY (`served_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_item_modifier` ADD CONSTRAINT `order_item_modifier_order_item_fk` FOREIGN KEY (`order_item`) REFERENCES `order_item` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `order_item_modifier` ADD CONSTRAINT `order_item_modifier_modifier_fk` FOREIGN KEY (`modifier`) REFERENCES `modifier` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `order_payment` ADD CONSTRAINT `order_payment_order_fk` FOREIGN KEY (`order`) REFERENCES `order` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `order_payment` ADD CONSTRAINT `order_payment_payment_type_fk` FOREIGN KEY (`payment_type`) REFERENCES `payment_type` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `order_payment` ADD CONSTRAINT `order_payment_day_closing_fk` FOREIGN KEY (`day_closing`) REFERENCES `day_closing` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_payment` ADD CONSTRAINT `order_payment_customer_fk` FOREIGN KEY (`customer`) REFERENCES `customer` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_payment` ADD CONSTRAINT `order_payment_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_payment` ADD CONSTRAINT `order_payment_received_by_fk` FOREIGN KEY (`received_by`) REFERENCES `employee` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_void` ADD CONSTRAINT `order_void_order_fk` FOREIGN KEY (`order`) REFERENCES `order` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `order_void` ADD CONSTRAINT `order_void_order_item_fk` FOREIGN KEY (`order_item`) REFERENCES `order_item` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_void` ADD CONSTRAINT `order_void_voided_by_fk` FOREIGN KEY (`voided_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_void` ADD CONSTRAINT `order_void_approved_by_fk` FOREIGN KEY (`approved_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_refund` ADD CONSTRAINT `order_refund_order_fk` FOREIGN KEY (`order`) REFERENCES `order` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `order_refund` ADD CONSTRAINT `order_refund_order_item_fk` FOREIGN KEY (`order_item`) REFERENCES `order_item` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_refund` ADD CONSTRAINT `order_refund_order_payment_fk` FOREIGN KEY (`order_payment`) REFERENCES `order_payment` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_refund` ADD CONSTRAINT `order_refund_payment_type_fk` FOREIGN KEY (`payment_type`) REFERENCES `payment_type` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_refund` ADD CONSTRAINT `order_refund_day_closing_fk` FOREIGN KEY (`day_closing`) REFERENCES `day_closing` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_refund` ADD CONSTRAINT `order_refund_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `order_refund` ADD CONSTRAINT `order_refund_approved_by_fk` FOREIGN KEY (`approved_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- 5. Kho nguyên liệu & nhà cung cấp
ALTER TABLE `inventory_item` ADD CONSTRAINT `inventory_item_category_fk` FOREIGN KEY (`category`) REFERENCES `inventory_category` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `inventory_item` ADD CONSTRAINT `inventory_item_uom_fk` FOREIGN KEY (`uom`) REFERENCES `inventory_uom` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `inventory_purchase` ADD CONSTRAINT `inventory_purchase_supplier_fk` FOREIGN KEY (`supplier`) REFERENCES `inventory_supplier` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `inventory_purchase` ADD CONSTRAINT `inventory_purchase_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `inventory_purchase` ADD CONSTRAINT `inventory_purchase_approved_by_fk` FOREIGN KEY (`approved_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `inventory_purchase_item` ADD CONSTRAINT `inventory_purchase_item_purchase_fk` FOREIGN KEY (`purchase`) REFERENCES `inventory_purchase` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `inventory_purchase_item` ADD CONSTRAINT `inventory_purchase_item_item_fk` FOREIGN KEY (`item`) REFERENCES `inventory_item` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `inventory_issue` ADD CONSTRAINT `inventory_issue_kitchen_fk` FOREIGN KEY (`kitchen`) REFERENCES `kitchen` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `inventory_issue` ADD CONSTRAINT `inventory_issue_order_fk` FOREIGN KEY (`order`) REFERENCES `order` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `inventory_issue` ADD CONSTRAINT `inventory_issue_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `inventory_issue` ADD CONSTRAINT `inventory_issue_approved_by_fk` FOREIGN KEY (`approved_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `inventory_issue_item` ADD CONSTRAINT `inventory_issue_item_issue_fk` FOREIGN KEY (`issue`) REFERENCES `inventory_issue` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `inventory_issue_item` ADD CONSTRAINT `inventory_issue_item_item_fk` FOREIGN KEY (`item`) REFERENCES `inventory_item` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- 6. Kết ca cuối ngày
ALTER TABLE `day_closing` ADD CONSTRAINT `day_closing_shift_fk` FOREIGN KEY (`shift`) REFERENCES `shift` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `day_closing` ADD CONSTRAINT `day_closing_scheduled_shift_fk` FOREIGN KEY (`scheduled_shift`) REFERENCES `scheduled_shift` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `day_closing` ADD CONSTRAINT `day_closing_opened_by_fk` FOREIGN KEY (`opened_by`) REFERENCES `employee` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `day_closing` ADD CONSTRAINT `day_closing_closed_by_fk` FOREIGN KEY (`closed_by`) REFERENCES `employee` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `day_closing` ADD CONSTRAINT `day_closing_approved_by_fk` FOREIGN KEY (`approved_by`) REFERENCES `account` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

SET FOREIGN_KEY_CHECKS = 1;

ALTER TABLE `employee` ADD CONSTRAINT `employee_account_fk` FOREIGN KEY (`id`) REFERENCES `account` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `admin` ADD CONSTRAINT `admin_account_fk` FOREIGN KEY (`id`) REFERENCES `account` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;
