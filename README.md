# CƠ SỞ DỮ LIỆU QUẢN LÝ NHÀ HÀNG

Schema quan hệ cho hệ thống quản lý nhà hàng trên MySQL 8.0: **187 bảng vật lý**, **400 khóa ngoại**, toàn bộ dùng `InnoDB` và `utf8mb4_bin`.

- `001_tables.sql`: định nghĩa 187 bảng (cột, khóa chính, chỉ mục, khóa ngoại nội bảng).
- `002_foreign_keys.sql`: 323 khóa ngoại bổ sung, áp dụng sau khi tạo bảng.

Quy ước: khóa chính `id` kiểu `varchar(512)`; bảng nối/bảng con của trường mảng đặt tên `cha__con` (`order__items`); bảng `__attrs` lưu thuộc tính mở rộng dạng khóa–giá trị; mọi bảng có `row_created_at`/`row_updated_at`; nghiệp vụ dùng `status` kèm dấu thời gian thay cho xóa cứng, xóa mềm dùng `deleted_at`.

| Domain | Nội dung | Bảng logic | Bảng vật lý |
| --- | --- | --- | --- |
| 1 | Hệ thống, Người dùng & Phân quyền | 7 | 11 |
| 2 | Thực đơn, Món ăn, Tùy chọn & Công thức | 9 | 19 |
| 3 | Bàn ăn, Khu vực, Phụ thu & Tự gọi món | 6 | 17 |
| 4 | Đơn hàng, Thanh toán, Hủy/Gộp/Tách & In ấn | 14 | 28 |
| 5 | Bếp, Chế biến & Kiểm kê | 8 | 17 |
| 6 | Kho, Mua hàng, Nhà cung cấp & Luân chuyển | 17 | 49 |
| 7 | Nhân sự, Ca làm, Chấm công & Tiền lương | 25 | 35 |
| 8 | Kế toán & Kết ca | 6 | 11 |

---

## Domain 1: Hệ thống, Người dùng & Phân quyền (7 Bảng Logic)

Quản lý tài khoản đăng nhập, vai trò, cấu hình hệ thống và tệp đính kèm dùng chung.

**user**
- Bảng vật lý MySQL: `user`, `user__roles`, `user__branch_ids`
- Mô tả nghiệp vụ: Tài khoản nhân viên đăng nhập hệ thống, gắn vai trò chính, ca làm mặc định và danh sách chi nhánh được phép truy cập.
- Truy vấn tiêu biểu: `SELECT u.login, r.name AS role FROM user u LEFT JOIN user_role r ON r.id = u.user_role WHERE u.deleted_at IS NULL;`

**user_role**
- Bảng vật lý MySQL: `user_role`, `user_role__roles`
- Mô tả nghiệp vụ: Định nghĩa vai trò (quản lý, thu ngân, phục vụ, bếp) và các vai trò kế thừa quyền.
- Truy vấn tiêu biểu: `SELECT id, name FROM user_role WHERE deleted_at IS NULL ORDER BY name;`

**revoked_session**
- Bảng vật lý MySQL: `revoked_session`
- Mô tả nghiệp vụ: Danh sách phiên đăng nhập đã bị thu hồi, dùng để chặn token còn hạn.
- Truy vấn tiêu biểu: `SELECT jti, expires_at FROM revoked_session WHERE expires_at > NOW();`

**setting**
- Bảng vật lý MySQL: `setting`, `setting__attrs`
- Mô tả nghiệp vụ: Cấu hình hoạt động của nhà hàng theo khóa, phạm vi toàn cục hoặc riêng từng người dùng.
- Truy vấn tiêu biểu: ``SELECT `key`, is_global FROM setting WHERE user IS NULL;``

**auth_permission**
- Bảng vật lý MySQL: `auth_permission`
- Mô tả nghiệp vụ: Mã quyền dùng cho các bước phê duyệt như duyệt nghỉ phép, duyệt đổi ca.
- Truy vấn tiêu biểu: `SELECT id FROM auth_permission;`

**document**
- Bảng vật lý MySQL: `document`
- Mô tả nghiệp vụ: Tệp đính kèm dùng chung: ảnh món ăn, chứng từ nhập xuất, hồ sơ nhân viên.
- Truy vấn tiêu biểu: `SELECT name, path, size FROM document WHERE type = 'image';`

**_schema_migration**
- Bảng vật lý MySQL: `_schema_migration`
- Mô tả nghiệp vụ: Lịch sử các bản schema đã nạp vào CSDL.
- Truy vấn tiêu biểu: `SELECT name, applied_at FROM _schema_migration ORDER BY applied_at DESC LIMIT 5;`

---

## Domain 2: Quản lý Menu, Danh mục, Tùy chọn & Công thức (9 Bảng Logic)

Cấu trúc thực đơn nhiều tầng: danh mục → món → tùy chọn → định lượng nguyên liệu.

**menu_item**
- Bảng vật lý MySQL: `menu_item`, `menu_item__categories`, `menu_item__items`, `menu_item__attrs`
- Mô tả nghiệp vụ: Món ăn/đồ uống: mã món, giá bán, giá vốn, ảnh, quy trình chế biến và các danh mục trực thuộc.
- Truy vấn tiêu biểu: `SELECT mi.name, mi.price FROM menu_item mi WHERE mi.deleted_at IS NULL ORDER BY mi.price DESC;`

**category**
- Bảng vật lý MySQL: `category`
- Mô tả nghiệp vụ: Danh mục món (khai vị, món chính, đồ uống), hỗ trợ phân cấp cha–con.
- Truy vấn tiêu biểu: `SELECT name FROM category WHERE parent IS NULL ORDER BY priority;`

**menu**
- Bảng vật lý MySQL: `menu`, `menu__items`
- Mô tả nghiệp vụ: Thực đơn áp dụng theo khung giờ hoặc theo chi nhánh, kèm danh sách món thuộc thực đơn.
- Truy vấn tiêu biểu: `SELECT id, name, start_from, end_time FROM menu WHERE active = 1;`

**menu_menu_item**
- Bảng vật lý MySQL: `menu_menu_item`, `menu_menu_item__attrs`
- Mô tả nghiệp vụ: Giá bán của từng món trong một thực đơn cụ thể, có thể khác giá gốc.
- Truy vấn tiêu biểu: `SELECT mi.name, mmi.price FROM menu_menu_item mmi JOIN menu_item mi ON mi.id = mmi.menu_item WHERE mmi.active = 1;`

**menu_item_modifier_group**
- Bảng vật lý MySQL: `menu_item_modifier_group`
- Mô tả nghiệp vụ: Gắn nhóm tùy chọn vào món, quy định nhóm bắt buộc và thứ tự mở khi gọi món.
- Truy vấn tiêu biểu: ``SELECT `in` AS menu_item, `out` AS modifier_group FROM menu_item_modifier_group WHERE has_required_modifiers = 1;``

**modifier_group**
- Bảng vật lý MySQL: `modifier_group`, `modifier_group__modifiers`
- Mô tả nghiệp vụ: Nhóm tùy chọn (mức đường, mức đá, topping) và danh sách tùy chọn thuộc nhóm.
- Truy vấn tiêu biểu: `SELECT id, name, priority FROM modifier_group WHERE deleted_at IS NULL;`

**modifier**
- Bảng vật lý MySQL: `modifier`, `modifier__allowed_next_groups`, `modifier__next_group_overrides`
- Mô tả nghiệp vụ: Tùy chọn bán kèm với giá cộng thêm, kèm quy tắc nhóm tùy chọn được phép chọn tiếp.
- Truy vấn tiêu biểu: `SELECT id, price FROM modifier WHERE price > 0;`

**menu_item_recipe**
- Bảng vật lý MySQL: `menu_item_recipe`
- Mô tả nghiệp vụ: Định lượng nguyên liệu để làm ra một món, phục vụ trừ kho và tính giá vốn.
- Truy vấn tiêu biểu: `SELECT menu_item, item, quantity FROM menu_item_recipe;`

**recipe**
- Bảng vật lý MySQL: `recipe`, `recipe_item`, `recipe_output`
- Mô tả nghiệp vụ: Công thức sản xuất bán thành phẩm: nguyên liệu đầu vào và thành phẩm/phụ phẩm đầu ra.
- Truy vấn tiêu biểu: `SELECT r.name, ri.item, ri.quantity FROM recipe r JOIN recipe_item ri ON ri.recipe = r.id WHERE r.is_active = 1;`

---

## Domain 3: Bàn ăn, Khu vực, Phụ thu & Tự gọi món (6 Bảng Logic)

Sơ đồ mặt bằng, loại đơn, phụ thu theo phạm vi và kênh khách tự phục vụ.

**floor**
- Bảng vật lý MySQL: `floor`
- Mô tả nghiệp vụ: Khu vực/tầng của nhà hàng, dùng để nhóm bàn trên sơ đồ.
- Truy vấn tiêu biểu: `SELECT id, name FROM floor WHERE deleted_at IS NULL ORDER BY priority;`

**floor_table**
- Bảng vật lý MySQL: `floor_table`, `floor_table__categories`, `floor_table__order_types`, `floor_table__payment_types`
- Mô tả nghiệp vụ: Bàn ăn: số bàn, sức chứa, tọa độ trên sơ đồ, trạng thái khóa và phạm vi danh mục/loại đơn/hình thức thanh toán áp dụng.
- Truy vấn tiêu biểu: `SELECT ft.name, ft.capacity, f.name AS floor_name FROM floor_table ft JOIN floor f ON f.id = ft.floor WHERE ft.deleted_at IS NULL;`

**order_type**
- Bảng vật lý MySQL: `order_type`
- Mô tả nghiệp vụ: Loại đơn phục vụ: tại chỗ, mang đi, giao hàng.
- Truy vấn tiêu biểu: `SELECT id, name FROM order_type WHERE deleted_at IS NULL;`

**extra**
- Bảng vật lý MySQL: `extra`, `extra__tables`, `extra__order_types`, `extra__payment_types`
- Mô tả nghiệp vụ: Phụ thu theo giá trị cố định, kèm phạm vi áp dụng theo bàn, loại đơn hoặc hình thức thanh toán.
- Truy vấn tiêu biểu: `SELECT id, name, value FROM extra WHERE apply_to_all = 1;`

**extras**
- Bảng vật lý MySQL: `extras`, `extras__tables`, `extras__order_types`, `extras__payment_types`, `extras__attrs`
- Mô tả nghiệp vụ: Cấu hình phụ thu chi tiết hơn (tên, giá trị, thuộc tính mở rộng) và phạm vi áp dụng tương ứng.
- Truy vấn tiêu biểu: `SELECT id, name FROM extras WHERE apply_to_all = 1;`

**self_order_table / self_order_checkout**
- Bảng vật lý MySQL: `self_order_table`, `self_order_checkout`
- Mô tả nghiệp vụ: Token/QR gắn với bàn để khách tự gọi món và phiên tự thanh toán tại bàn.
- Truy vấn tiêu biểu: `SELECT t.token, ft.name AS table_name FROM self_order_table t JOIN floor_table ft ON ft.id = t.table;`

---

## Domain 4: Đơn hàng, Thanh toán, Hủy/Gộp/Tách & In ấn (14 Bảng Logic)

Vòng đời đơn hàng từ mở bàn đến thanh toán, kèm các thao tác sửa đơn và cấu hình cổng thanh toán.

**order**
- Bảng vật lý MySQL: `order`, `order__items`, `order__payments`, `order__extras`, `order__tags`
- Mô tả nghiệp vụ: Đơn hàng: trạng thái, số khách, bàn, thu ngân, phí phục vụ, danh sách món/thanh toán/phụ thu/nhãn của đơn.
- Truy vấn tiêu biểu: ``SELECT o.id, o.status, o.covers FROM `order` o WHERE o.status = 'open';``

**order_item**
- Bảng vật lý MySQL: `order_item`, `order_item__modifiers`
- Mô tả nghiệp vụ: Dòng món trong đơn: số lượng, đơn giá, suất ăn, trạng thái chế biến và các tùy chọn đi kèm.
- Truy vấn tiêu biểu: ``SELECT oi.quantity, oi.price FROM order_item oi WHERE oi.`order` = 'order-1';``

**order_payment**
- Bảng vật lý MySQL: `order_payment`
- Mô tả nghiệp vụ: Các lần thanh toán của đơn: số tiền, số phải trả và hình thức thanh toán.
- Truy vấn tiêu biểu: `SELECT payment_type, SUM(amount) AS paid FROM order_payment GROUP BY payment_type;`

**payment_type**
- Bảng vật lý MySQL: `payment_type`, `payment_type_gateway_config`
- Mô tả nghiệp vụ: Hình thức thanh toán (tiền mặt, thẻ, ví, cổng online) và cấu hình khóa/secret của cổng.
- Truy vấn tiêu biểu: `SELECT id, name, type FROM payment_type WHERE deleted_at IS NULL;`

**payment_webhook**
- Bảng vật lý MySQL: `payment_webhook`, `payment_webhook__attrs`
- Mô tả nghiệp vụ: Webhook thanh toán đã nhận, chống trùng theo cặp khóa + cổng thanh toán.
- Truy vấn tiêu biểu: ``SELECT gateway, `key`, created_at FROM payment_webhook ORDER BY created_at DESC LIMIT 10;``

**order_merge**
- Bảng vật lý MySQL: `order_merge`, `order_merge__old_orders`, `order_merge__attrs`
- Mô tả nghiệp vụ: Gộp nhiều đơn thành một đơn mới, lưu lại các đơn bị gộp.
- Truy vấn tiêu biểu: `SELECT id, new_order, created_at FROM order_merge;`

**order_split**
- Bảng vật lý MySQL: `order_split`, `order_split__new_orders`, `order_split__attrs`
- Mô tả nghiệp vụ: Tách một đơn thành nhiều đơn, lưu đơn gốc và danh sách đơn mới.
- Truy vấn tiêu biểu: `SELECT id, old_order FROM order_split;`

**order_void**
- Bảng vật lý MySQL: `order_void`, `order_void__items`
- Mô tả nghiệp vụ: Hủy đơn hoặc hủy món, ghi lý do, người thao tác và các món bị hủy.
- Truy vấn tiêu biểu: ``SELECT id, `order`, reason FROM order_void;``

**order_refund**
- Bảng vật lý MySQL: `order_refund`, `order_refund__items`
- Mô tả nghiệp vụ: Hoàn tiền cho đơn, ghi người thao tác, quản lý duyệt và các món được hoàn.
- Truy vấn tiêu biểu: ``SELECT id, `order`, reason FROM order_refund;``

**order_print**
- Bảng vật lý MySQL: `order_print`
- Mô tả nghiệp vụ: Lịch sử in phiếu bếp/tạm tính, đánh dấu bản in lại và người in.
- Truy vấn tiêu biểu: ``SELECT `order`, print_type, printed_at FROM order_print;``

**order_meta**
- Bảng vật lý MySQL: `order_meta`, `order_meta__attrs`
- Mô tả nghiệp vụ: Metadata bổ sung của đơn không nằm trong cột cố định.
- Truy vấn tiêu biểu: `SELECT id, name FROM order_meta;`

**order_number_seq**
- Bảng vật lý MySQL: `order_number_seq`
- Mô tả nghiệp vụ: Bộ đếm số đơn tự tăng, đảm bảo số đơn không trùng.
- Truy vấn tiêu biểu: `SELECT value FROM order_number_seq;`

**order_extras**
- Bảng vật lý MySQL: `order_extras`
- Mô tả nghiệp vụ: Phụ thu cụ thể phát sinh trên một đơn.
- Truy vấn tiêu biểu: `SELECT name, value FROM order_extras;`

**printer**
- Bảng vật lý MySQL: `printer`
- Mô tả nghiệp vụ: Máy in phiếu bếp/quầy: địa chỉ, cổng, khổ giấy và chế độ in.
- Truy vấn tiêu biểu: `SELECT name, ip_address, port FROM printer WHERE deleted_at IS NULL;`

---

## Domain 5: Bếp, Chế biến & Kiểm kê bếp (8 Bảng Logic)

Điều phối chế biến theo trạm và đối soát nguyên liệu bếp.

**kitchen**
- Bảng vật lý MySQL: `kitchen`, `kitchen__items`, `kitchen__printers`
- Mô tả nghiệp vụ: Trạm bếp (bếp nóng, bếp lạnh, bar), danh sách món đảm nhận và máy in của bếp.
- Truy vấn tiêu biểu: `SELECT id, name FROM kitchen WHERE deleted_at IS NULL;`

**workflow**
- Bảng vật lý MySQL: `workflow`, `workflow_stage`
- Mô tả nghiệp vụ: Quy trình chế biến của món và các công đoạn theo thứ tự, gắn với trạm bếp.
- Truy vấn tiêu biểu: `SELECT w.name, s.name AS stage, s.sequence FROM workflow w JOIN workflow_stage s ON s.workflow = w.id ORDER BY s.sequence;`

**order_item_kitchen**
- Bảng vật lý MySQL: `order_item_kitchen`, `order_item_kitchen__completed_by`
- Mô tả nghiệp vụ: Trạng thái chế biến của từng dòng món tại bếp (chờ, đang nấu, xong), người hoàn tất công đoạn.
- Truy vấn tiêu biểu: `SELECT order_item, status FROM order_item_kitchen WHERE status = 'pending';`

**kitchen_reconciliation**
- Bảng vật lý MySQL: `kitchen_reconciliation`, `kitchen_reconciliation_item`, `kitchen_reconciliation_revision`, `kitchen_reconciliation_revision__attrs`
- Mô tả nghiệp vụ: Phiên đối soát nguyên liệu bếp theo kỳ: tồn đầu, nhập, xuất, tiêu hao thực tế, chênh lệch và lịch sử chỉnh sửa.
- Truy vấn tiêu biểu: `SELECT id, business_date, status FROM kitchen_reconciliation ORDER BY business_date DESC;`

**kitchen_staff_meal**
- Bảng vật lý MySQL: `kitchen_staff_meal`
- Mô tả nghiệp vụ: Suất ăn nhân viên trong ca, trừ vào nguyên liệu của phiên đối soát.
- Truy vấn tiêu biểu: `SELECT dish, quantity FROM kitchen_staff_meal;`

**kitchen_stock_count**
- Bảng vật lý MySQL: `kitchen_stock_count`
- Mô tả nghiệp vụ: Kiểm kê nhanh số lượng nguyên liệu tại bếp theo phiên.
- Truy vấn tiêu biểu: `SELECT item, quantity FROM kitchen_stock_count;`

**kitchen_waste**
- Bảng vật lý MySQL: `kitchen_waste`
- Mô tả nghiệp vụ: Hao hụt nguyên liệu tại bếp, gắn với phiếu hủy kho và lý do.
- Truy vấn tiêu biểu: `SELECT item, quantity, reason FROM kitchen_waste;`

**production_batch**
- Bảng vật lý MySQL: `production_batch`, `production_batch_input`, `production_batch_output`
- Mô tả nghiệp vụ: Lệnh sản xuất/sơ chế theo công thức: nguyên liệu đầu vào, thành phẩm, chi phí và hao hụt.
- Truy vấn tiêu biểu: `SELECT batch_number, status, produced_qty FROM production_batch;`


---

## Domain 6: Kho, Mua hàng, Nhà cung cấp & Luân chuyển (17 Bảng Logic)

Nghiệp vụ kho: danh mục hàng hóa, nhập – xuất – hủy – trả, kiểm kê, chuyển kho và sổ kho.

**inventory_item**
- Bảng vật lý MySQL: `inventory_item`, `inventory_item__item_types`, `inventory_item__locations`, `inventory_item__stores`, `inventory_item__suppliers`, `inventory_item__attrs`
- Mô tả nghiệp vụ: Mặt hàng trong kho: mã, tên, đơn vị tính, giá, giá vốn bình quân, loại hàng và phạm vi kho/vị trí/nhà cung cấp.
- Truy vấn tiêu biểu: `SELECT id, name, price, average_price FROM inventory_item ORDER BY name;`

**inventory_category**
- Bảng vật lý MySQL: `inventory_category`
- Mô tả nghiệp vụ: Nhóm hàng hóa trong kho (nguyên liệu, đồ uống, vật tư).
- Truy vấn tiêu biểu: `SELECT id, name FROM inventory_category ORDER BY priority;`

**inventory_item_group**
- Bảng vật lý MySQL: `inventory_item_group`, `inventory_item_group__sub_items`, `inventory_item_group_item`
- Mô tả nghiệp vụ: Bộ hàng đóng gói từ nhiều mặt hàng, kèm số lượng từng thành phần.
- Truy vấn tiêu biểu: `SELECT id, base_quantity FROM inventory_item_group;`

**inventory_location**
- Bảng vật lý MySQL: `inventory_location`
- Mô tả nghiệp vụ: Vị trí lưu trữ trong kho (kệ, tủ, quầy), liên kết tới kho và bếp sử dụng.
- Truy vấn tiêu biểu: `SELECT l.name, s.name AS store_name FROM inventory_location l JOIN inventory_store s ON s.id = l.linked_store;`

**inventory_store**
- Bảng vật lý MySQL: `inventory_store`
- Mô tả nghiệp vụ: Kho/chi nhánh quản lý hàng hóa.
- Truy vấn tiêu biểu: `SELECT id, name FROM inventory_store;`

**inventory_supplier**
- Bảng vật lý MySQL: `inventory_supplier`, `inventory_supplier__payments`, `inventory_supplier__purchases`
- Mô tả nghiệp vụ: Nhà cung cấp: thông tin liên hệ, các phiếu nhập và các lần thanh toán liên quan.
- Truy vấn tiêu biểu: `SELECT id, name, phone FROM inventory_supplier;`

**inventory_uom**
- Bảng vật lý MySQL: `inventory_uom`
- Mô tả nghiệp vụ: Đơn vị tính và hệ số quy đổi trong cùng nhóm đơn vị.
- Truy vấn tiêu biểu: `SELECT code, name, base_factor FROM inventory_uom WHERE is_active = 1;`

**inventory_ledger**
- Bảng vật lý MySQL: `inventory_ledger`
- Mô tả nghiệp vụ: Sổ kho ghi mọi biến động tăng/giảm theo chứng từ, làm căn cứ tính tồn.
- Truy vấn tiêu biểu: `SELECT inventory_item, SUM(quantity_change) AS on_hand FROM inventory_ledger GROUP BY inventory_item;`

**inventory_adjustment**
- Bảng vật lý MySQL: `inventory_adjustment`, `inventory_adjustment__items`, `inventory_adjustment_item`
- Mô tả nghiệp vụ: Phiếu điều chỉnh tồn kho và các dòng điều chỉnh theo mặt hàng.
- Truy vấn tiêu biểu: `SELECT id, status FROM inventory_adjustment WHERE status = 'posted';`

**inventory_issue**
- Bảng vật lý MySQL: `inventory_issue`, `inventory_issue__documents`, `inventory_issue__items`, `inventory_issue_item`
- Mô tả nghiệp vụ: Phiếu xuất kho cho bếp/nhân viên, kèm chứng từ và các dòng hàng xuất.
- Truy vấn tiêu biểu: `SELECT i.id, i.status, k.name AS kitchen_name FROM inventory_issue i LEFT JOIN kitchen k ON k.id = i.kitchen;`

**inventory_issue_return**
- Bảng vật lý MySQL: `inventory_issue_return`, `inventory_issue_return__documents`, `inventory_issue_return__items`, `inventory_issue_return_item`
- Mô tả nghiệp vụ: Phiếu trả lại hàng đã xuất, tham chiếu dòng xuất gốc.
- Truy vấn tiêu biểu: `SELECT id, issuance, status FROM inventory_issue_return;`

**inventory_item_waste**
- Bảng vật lý MySQL: `inventory_item_waste`, `inventory_item_waste__documents`, `inventory_item_waste__items`, `inventory_item_waste_item`, `inventory_item_waste_item__documents`
- Mô tả nghiệp vụ: Phiếu hủy hàng hỏng/hết hạn, nguồn nhập hoặc xuất của hàng bị hủy và chứng từ kèm theo.
- Truy vấn tiêu biểu: `SELECT id, status FROM inventory_item_waste;`

**inventory_purchase**
- Bảng vật lý MySQL: `inventory_purchase`, `inventory_purchase__documents`, `inventory_purchase__items`, `inventory_purchase__attrs`, `inventory_purchase_item`
- Mô tả nghiệp vụ: Phiếu nhập hàng từ nhà cung cấp: trạng thái duyệt/ghi sổ, chứng từ và các dòng hàng nhập.
- Truy vấn tiêu biểu: `SELECT p.id, s.name AS supplier_name, p.status FROM inventory_purchase p JOIN inventory_supplier s ON s.id = p.supplier;`

**inventory_purchase_order**
- Bảng vật lý MySQL: `inventory_purchase_order`, `inventory_purchase_order__documents`, `inventory_purchase_order__items`, `inventory_purchase_order_item`
- Mô tả nghiệp vụ: Đơn đặt hàng gửi nhà cung cấp và các dòng hàng đặt trước khi nhập kho.
- Truy vấn tiêu biểu: `SELECT id, po_number, status FROM inventory_purchase_order;`

**inventory_purchase_payment**
- Bảng vật lý MySQL: `inventory_purchase_payment`
- Mô tả nghiệp vụ: Thanh toán cho phiếu nhập theo hình thức thanh toán và nhà cung cấp.
- Truy vấn tiêu biểu: `SELECT purchase, SUM(amount) AS paid FROM inventory_purchase_payment GROUP BY purchase;`

**inventory_purchase_return**
- Bảng vật lý MySQL: `inventory_purchase_return`, `inventory_purchase_return__documents`, `inventory_purchase_return__items`, `inventory_purchase_return_item`
- Mô tả nghiệp vụ: Phiếu trả hàng về nhà cung cấp, tham chiếu dòng nhập gốc và chứng từ.
- Truy vấn tiêu biểu: `SELECT id, purchase, status FROM inventory_purchase_return;`

**stock_transfer**
- Bảng vật lý MySQL: `stock_transfer`, `stock_transfer_item`
- Mô tả nghiệp vụ: Phiếu chuyển kho giữa kho/vị trí/bếp, kèm các dòng hàng chuyển.
- Truy vấn tiêu biểu: `SELECT id, from_store, to_store, status FROM stock_transfer;`

---

## Domain 7: Nhân sự, Ca làm, Chấm công & Tiền lương (25 Bảng Logic)

Hồ sơ nhân viên, xếp ca, chấm công và tính lương theo chính sách lao động.

**department**
- Bảng vật lý MySQL: `department`
- Mô tả nghiệp vụ: Phòng ban trong nhà hàng (bếp, phục vụ, thu ngân, kho).
- Truy vấn tiêu biểu: `SELECT id, name FROM department WHERE deleted_at IS NULL;`

**position**
- Bảng vật lý MySQL: `position`
- Mô tả nghiệp vụ: Chức danh, gắn với phòng ban và trung tâm chi phí mặc định.
- Truy vấn tiêu biểu: `SELECT id, name FROM position WHERE is_active = 1;`

**employee**
- Bảng vật lý MySQL: `employee`, `employee__attrs`
- Mô tả nghiệp vụ: Hồ sơ nhân viên: mã nhân viên, họ tên, chức danh, phòng ban, ngày vào làm, trạng thái làm việc.
- Truy vấn tiêu biểu: `SELECT employee_number, first_name, last_name FROM employee WHERE employment_status = 'active';`

**employee_assignment_history**
- Bảng vật lý MySQL: `employee_assignment_history`
- Mô tả nghiệp vụ: Lịch sử điều chuyển phòng ban/chức danh/quản lý của nhân viên theo thời gian.
- Truy vấn tiêu biểu: `SELECT employee, department, effective_from FROM employee_assignment_history ORDER BY effective_from DESC;`

**employee_document**
- Bảng vật lý MySQL: `employee_document`
- Mô tả nghiệp vụ: Hồ sơ giấy tờ của nhân viên (hợp đồng, bằng cấp, giấy khám sức khỏe) kèm hạn hiệu lực.
- Truy vấn tiêu biểu: `SELECT employee, title, expires_at FROM employee_document;`

**employee_pay_profile**
- Bảng vật lý MySQL: `employee_pay_profile`, `employee_pay_profile__attrs`
- Mô tả nghiệp vụ: Cấu hình lương của nhân viên: mức lương, hình thức trả, giới hạn giờ và chính sách tăng ca/ngày lễ/ca đêm.
- Truy vấn tiêu biểu: `SELECT employee, pay_type, base_rate FROM employee_pay_profile WHERE effective_to IS NULL;`

**employee_performance_note**
- Bảng vật lý MySQL: `employee_performance_note`
- Mô tả nghiệp vụ: Ghi nhận đánh giá, khen thưởng hoặc kỷ luật nhân viên.
- Truy vấn tiêu biểu: `SELECT employee, title, severity FROM employee_performance_note;`

**shift**
- Bảng vật lý MySQL: `shift`
- Mô tả nghiệp vụ: Ca làm chuẩn với giờ bắt đầu/kết thúc, hỗ trợ ca qua ngày.
- Truy vấn tiêu biểu: `SELECT id, name, start_time, end_time FROM shift WHERE deleted_at IS NULL;`

**schedule_template**
- Bảng vật lý MySQL: `schedule_template`, `schedule_template__days_of_week`
- Mô tả nghiệp vụ: Mẫu xếp ca theo tuần: giờ làm, giờ nghỉ và các ngày áp dụng.
- Truy vấn tiêu biểu: `SELECT name, start_time, end_time FROM schedule_template WHERE is_active = 1;`

**work_schedule**
- Bảng vật lý MySQL: `work_schedule`
- Mô tả nghiệp vụ: Bảng xếp ca theo kỳ, trạng thái nháp/công bố và người công bố.
- Truy vấn tiêu biểu: `SELECT id, name, status FROM work_schedule WHERE status = 'published';`

**scheduled_shift**
- Bảng vật lý MySQL: `scheduled_shift`
- Mô tả nghiệp vụ: Ca cụ thể của một nhân viên trong kỳ: thời gian, chức danh, phòng ban và trạng thái.
- Truy vấn tiêu biểu: `SELECT employee, start_at, end_at FROM scheduled_shift WHERE status = 'scheduled';`

**shift_swap_request**
- Bảng vật lý MySQL: `shift_swap_request`
- Mô tả nghiệp vụ: Yêu cầu đổi ca giữa hai nhân viên và trạng thái phê duyệt.
- Truy vấn tiêu biểu: `SELECT requesting_employee, target_employee, status FROM shift_swap_request;`

**time_entry**
- Bảng vật lý MySQL: `time_entry`, `time_entry__attrs`
- Mô tả nghiệp vụ: Bản chấm công: giờ vào/ra, đi muộn, về sớm, nguồn dữ liệu và trạng thái duyệt.
- Truy vấn tiêu biểu: `SELECT employee, clock_in, clock_out, late_minutes FROM time_entry ORDER BY clock_in DESC LIMIT 20;`

**time_entry_break**
- Bảng vật lý MySQL: `time_entry_break`, `time_entry_break__attrs`
- Mô tả nghiệp vụ: Các lần nghỉ trong ca chấm công, gồm loại nghỉ và người duyệt.
- Truy vấn tiêu biểu: `SELECT time_entry, break_type, start_at, end_at FROM time_entry_break;`

**leave_type**
- Bảng vật lý MySQL: `leave_type`
- Mô tả nghiệp vụ: Loại nghỉ phép: phép năm, nghỉ ốm, không lương; quy định số ngày tối đa và yêu cầu duyệt.
- Truy vấn tiêu biểu: `SELECT id, name, max_days_per_year FROM leave_type WHERE is_active = 1;`

**leave_balance**
- Bảng vật lý MySQL: `leave_balance`
- Mô tả nghiệp vụ: Số ngày phép theo năm của từng nhân viên: đã tích lũy, đã dùng, đang chờ duyệt, chuyển từ năm trước.
- Truy vấn tiêu biểu: `SELECT employee, leave_type, accrued, used FROM leave_balance WHERE year = 2026;`

**leave_request**
- Bảng vật lý MySQL: `leave_request`
- Mô tả nghiệp vụ: Đơn xin nghỉ phép, số ngày, lý do và trạng thái duyệt.
- Truy vấn tiêu biểu: `SELECT employee, start_date, end_date, status FROM leave_request WHERE status = 'pending';`

**public_holiday**
- Bảng vật lý MySQL: `public_holiday`, `public_holiday__attrs`
- Mô tả nghiệp vụ: Ngày lễ theo quốc gia, có thể lặp hằng năm, kèm chính sách lương áp dụng.
- Truy vấn tiêu biểu: `SELECT name, date FROM public_holiday WHERE is_active = 1;`

**payroll_period**
- Bảng vật lý MySQL: `payroll_period`
- Mô tả nghiệp vụ: Kỳ tính lương theo tháng/kỳ, trạng thái khóa và thời điểm chi trả.
- Truy vấn tiêu biểu: `SELECT id, name, start_date, end_date FROM payroll_period;`

**payroll_run**
- Bảng vật lý MySQL: `payroll_run`
- Mô tả nghiệp vụ: Một lần chạy lương trong kỳ: số lần chạy, trạng thái và người duyệt.
- Truy vấn tiêu biểu: `SELECT id, run_number, status FROM payroll_run;`

**payroll_snapshot**
- Bảng vật lý MySQL: `payroll_snapshot`, `payroll_snapshot__attrs`
- Mô tả nghiệp vụ: Bảng lương từng nhân viên: giờ thường/tăng ca/ca đêm/ngày lễ, phụ cấp, khấu trừ, tổng và thực lĩnh.
- Truy vấn tiêu biểu: `SELECT employee, gross_pay, net_pay FROM payroll_snapshot;`

**labor_adjustment**
- Bảng vật lý MySQL: `labor_adjustment`
- Mô tả nghiệp vụ: Điều chỉnh lương ngoài bảng lương: thưởng, phạt, truy lĩnh.
- Truy vấn tiêu biểu: `SELECT employee, type, amount FROM labor_adjustment;`

**labor_cost_event**
- Bảng vật lý MySQL: `labor_cost_event`, `labor_cost_event__attrs`
- Mô tả nghiệp vụ: Sự kiện chi phí lao động phát sinh trong kỳ, phục vụ hạch toán chi phí.
- Truy vấn tiêu biểu: `SELECT event_type, period_start, period_end FROM labor_cost_event;`

**labor_pay_rule**
- Bảng vật lý MySQL: `labor_pay_rule`, `labor_pay_rule__attrs`
- Mô tả nghiệp vụ: Quy tắc trả lương (tăng ca, ca đêm, ngày lễ), thứ tự ưu tiên và cách cộng dồn.
- Truy vấn tiêu biểu: `SELECT id, name, priority FROM labor_pay_rule WHERE is_active = 1;`

**labor_policy**
- Bảng vật lý MySQL: `labor_policy`, `labor_policy__attrs`
- Mô tả nghiệp vụ: Chính sách lao động dùng chung, được tham chiếu từ cấu hình lương của nhân viên.
- Truy vấn tiêu biểu: `SELECT id, name, policy_type FROM labor_policy WHERE is_active = 1;`

---

## Domain 8: Kế toán & Kết ca (6 Bảng Logic)

Hệ thống tài khoản, bút toán và đối soát tiền mặt cuối ngày.

**account_group**
- Bảng vật lý MySQL: `account_group`
- Mô tả nghiệp vụ: Nhóm tài khoản kế toán và tính chất số dư (nợ/có).
- Truy vấn tiêu biểu: `SELECT id, name, head_type FROM account_group;`

**account**
- Bảng vật lý MySQL: `account`
- Mô tả nghiệp vụ: Tài khoản kế toán phân cấp cha–con, gắn nhóm và số dư thông thường.
- Truy vấn tiêu biểu: `SELECT code, name, normal_balance FROM account WHERE is_active = 1;`

**account_journal_entry**
- Bảng vật lý MySQL: `account_journal_entry`, `account_journal_entry__lines`, `account_journal_entry__documents`
- Mô tả nghiệp vụ: Bút toán: số hiệu, ngày, nguồn phát sinh, trạng thái, cùng các dòng chi tiết và chứng từ đính kèm.
- Truy vấn tiêu biểu: `SELECT id, entry_number, status FROM account_journal_entry;`

**account_journal_line**
- Bảng vật lý MySQL: `account_journal_line`
- Mô tả nghiệp vụ: Dòng bút toán: tài khoản, số tiền nợ/có và diễn giải.
- Truy vấn tiêu biểu: `SELECT l.entry, a.code, l.debit, l.credit FROM account_journal_line l JOIN account a ON a.id = l.account;`

**cost_center**
- Bảng vật lý MySQL: `cost_center`
- Mô tả nghiệp vụ: Trung tâm chi phí dùng để phân bổ chi phí theo bộ phận.
- Truy vấn tiêu biểu: `SELECT id, name FROM cost_center WHERE is_active = 1;`

**day_closing**
- Bảng vật lý MySQL: `day_closing`, `day_closing__batch_totals`, `day_closing__expenses_data`, `day_closing__attrs`
- Mô tả nghiệp vụ: Kết ca/kết ngày: quỹ đầu kỳ, tiền mặt và thanh toán khác, chi phí, chênh lệch quỹ và số liệu tổng hợp theo lô.
- Truy vấn tiêu biểu: `SELECT id, status, opening_balance, closing_balance FROM day_closing;`

---

## Luồng nghiệp vụ chính

**Bán hàng tại bàn:** `floor_table` mở `order` → thêm `order_item` (kèm `order_item__modifiers`) → bếp nhận việc qua `order_item_kitchen` theo `workflow_stage` → thu ngân ghi `order_payment` theo `payment_type` → kết thúc bằng `day_closing`. Trong quá trình phục vụ có thể `order_split`, `order_merge`, `order_void`, `order_refund`.

**Thực đơn:** `category` → `menu_item` → `menu_menu_item` (giá theo thực đơn) → `menu_item_modifier_group`/`modifier` (tùy chọn) → `menu_item_recipe` và `recipe`/`recipe_item` (định lượng nguyên liệu).

**Kho:** `inventory_purchase_order` → `inventory_purchase` + `inventory_purchase_item` → `inventory_ledger`; xuất cho bếp bằng `inventory_issue`, trả lại bằng `inventory_issue_return`, hủy bằng `inventory_item_waste`, điều chỉnh bằng `inventory_adjustment`, chuyển kho bằng `stock_transfer`.

**Bếp:** `production_batch` (sơ chế theo `recipe`) → `order_item_kitchen` (chế biến theo công đoạn) → `kitchen_reconciliation` đối soát tiêu hao, suất ăn nhân viên (`kitchen_staff_meal`), kiểm kê (`kitchen_stock_count`) và hao hụt (`kitchen_waste`).

**Nhân sự – lương:** `schedule_template` → `scheduled_shift` → `time_entry` (chấm công) → `payroll_run` → `payroll_snapshot`, điều chỉnh bằng `labor_adjustment`, tính theo `labor_pay_rule`/`labor_policy`.

## Quan hệ then chốt

- `order` 1–n `order_item`; `order_item` 1–n `order_item_kitchen`; `order` 1–n `order_payment`.
- `menu_item` 1–n `menu_menu_item`, `menu_item_recipe`, `order_item`; `recipe` 1–n `recipe_item`.
- `inventory_item` 1–n `inventory_ledger`; `inventory_purchase` 1–n `inventory_purchase_item`; `inventory_issue` 1–n `inventory_issue_item`.
- `employee` 1–n `scheduled_shift`, `time_entry`, `payroll_snapshot`.
- `account` 1–n `account_journal_line`; `account_journal_entry` 1–n `account_journal_line`.
- Bảng nối `*__*` luôn có khóa ngoại `parent_id` trỏ về bảng cha và `ref_id` trỏ về bảng được tham chiếu.
