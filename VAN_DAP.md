# TÀI LIỆU ÔN VẤN ĐÁP CƠ SỞ DỮ LIỆU — HỆ THỐNG QUẢN LÝ NHÀ HÀNG

Tài liệu tổng hợp các câu hỏi vấn đáp thực tế của giảng viên xoay quanh **33 bảng**, **51 khóa ngoại**, **6 Stored Procedures** và **4 bộ lược đồ** (`00_er`, `01_erd`, `02_logic`, `03_db_implemented`), kèm **câu trả lời nói bằng mồm** và **lệnh SQL chạy kiểm chứng trực tiếp trên DB**.

---

## Phần 1: Câu hỏi về ERD, Lược đồ Logic, Khóa, Thuộc tính & Quan hệ (1–1, 1–N, N–N)

### 1. Trong DB của em có những loại quan hệ nào? Cho ví dụ cụ thể từng loại?
> **Nói khi vấn đáp:**
> Thưa thầy/cô, trong DB quản lý nhà hàng của em có đầy đủ các loại quan hệ:
> - **Quan hệ 1–N (một – nhiều):** Đây là quan hệ phổ biến nhất trong DB (chiếm phần lớn trong 51 khóa ngoại). Ví dụ:
>   - `floor` (1) — (N) `floor_table`: 1 tầng/khu vực có nhiều bàn ăn.
>   - `order` (1) — (N) `order_item`: 1 đơn hàng có nhiều dòng món.
>   - `order` (1) — (N) `order_payment`: 1 đơn hàng có thể thanh toán nhiều lần (nhiều hình thức).
>   - `user_role` (0..1) — (N) `user`: 1 vai trò gán cho nhiều nhân viên.
> - **Quan hệ N–N (nhiều – nhiều):** Trên mô hình ER (`00_er`) biểu diễn bằng hình thoi viền kép có thuộc tính, khi chuyển sang Logic (`02_logic`) và SQL thì tách thành bảng trung gian gồm 2 khóa ngoại trỏ về 2 bảng cha:
>   - `menu` (M) — (N) `menu_item` → tách thành `menu_menu_item` (lưu giá riêng theo khung giờ thực đơn).
>   - `menu_item` (M) — (N) `modifier_group` → tách thành `menu_item_modifier_group`.
>   - `menu_item` (M) — (N) `inventory_item` → tách thành `menu_item_recipe` (định lượng nguyên liệu của món).
>   - `user` (M) — (N) `shift` → tách thành `scheduled_shift` (lịch phân ca theo ngày).
>   - `order_item` (M) — (N) `modifier` → tách thành `order_item_modifier`.
>   - `inventory_purchase` (M) — (N) `inventory_item` → tách thành `inventory_purchase_item`.
>   - `inventory_issue` (M) — (N) `inventory_item` → tách thành `inventory_issue_item`.
> - **Quan hệ đệ quy / tự tham chiếu (1–N trên chính 1 bảng):**
>   - `category.parent` → `category.id`: dùng để phân cấp danh mục món cha–con (ví dụ `Món ăn` là cha của `Khai vị` và `Món chính`).
> - **Quan hệ 1–1 (mở rộng nếu thầy/cô hỏi tại sao ít thấy 1–1):**
>   - Ban đầu `user` (tài khoản) và `employee` (hồ sơ nhân viên) có thể tách 1–1, nhưng để tránh thừa bảng 1–1 không cần thiết cho bài tập lớn, em gộp chung vào bảng `user` (giữ `login` và `employee_number` đều là `UNIQUE`). Tương tự `qr_token` của bàn em gộp thành cột `UNIQUE` ngay trên `floor_table` thay vì tách thêm bảng `1–1`.

### 2. Em chuyển từ lược đồ ER (`00_er`) sang Lược đồ Logic (`02_logic`) và Tạo bảng SQL (`001_tables.sql`) theo quy tắc nào?
> **Nói khi vấn đáp:**
> Em thực hiện theo đúng 4 quy tắc chuẩn hóa:
> 1. **Mỗi thực thể mạnh** (`user`, `order`, `menu_item`, `floor_table`...) thành 1 bảng, khóa chính là `id` (gạch chân liền).
> 2. **Quan hệ 1–N:** đem khóa chính `id` của bảng bên `1` sang làm khóa ngoại `FK` (gạch chân nét đứt) ở bảng bên `N`. Ví dụ `floor` → `floor_table.floor`.
> 3. **Quan hệ N–N:** tách thành 1 bảng mới mang khóa ngoại trỏ tới cả 2 bảng cha (ví dụ `menu_item_recipe` chứa `menu_item` và `item`) kèm thuộc tính riêng của quan hệ (`quantity`), và đặt cặp `UNIQUE(menu_item, item)` để không nhập trùng cùng 1 nguyên liệu 2 lần cho 1 món.
> 4. **Cài đặt vật lý (`03_db_implemented`):** chọn kiểu dữ liệu MySQL (`VARCHAR`, `INT`, `DOUBLE`, `DATE`, `TIME`, `DATETIME(3)`, `TINYINT(1)`), gắn `NOT NULL`/`NULL`, `DEFAULT`, `INDEX` cho cột khóa ngoại và bổ sung cột theo dõi thời gian (`row_created_at`, `row_updated_at`, `deleted_at`).

### 3. Trong thiết kế có những loại Khóa (Key) nào? Chỉ ra trên DB của em.
> **Nói khi vấn đáp:**
> - **Khóa chính (`PRIMARY KEY`):** cột `id` ở cả 33 bảng dùng để định danh duy nhất mỗi dòng.
> - **Khóa ngoại (`FOREIGN KEY`):** tổng cộng 51 khóa ngoại (ví dụ `order.table` → `floor_table.id`, `order_item.order` → `order.id`) để đảm bảo toàn vẹn tham chiếu, không có dữ liệu mồ côi.
> - **Khóa duy nhất / Khóa ứng viên (`UNIQUE KEY`):** dùng chặn trùng nghiệp vụ trên các cột không phải `id`, ví dụ:
>   - Đơn cột: `user.login`, `user.employee_number`, `floor_table.qr_token`, `menu_item.number`, `order.order_number`, `inventory_uom.code`, `inventory_item.code`, `inventory_purchase.invoice_number`, `inventory_issue.issue_number`.
>   - Kết hợp 2 cột: `UNIQUE(menu, menu_item)` trên `menu_menu_item`, `UNIQUE(menu_item, modifier_group)` trên `menu_item_modifier_group`, `UNIQUE(menu_item, item)` trên `menu_item_recipe`.

### 4. Giải thích các loại thuộc tính trên lược đồ ER (`00_er`): khóa, đơn trị, đa trị, dẫn xuất?
> **Nói khi vấn đáp:**
> - **Thuộc tính khóa:** `id` (tô vàng, gạch chân).
> - **Thuộc tính đơn trị:** hầu hết các cột như `name`, `price`, `capacity`, `status`.
> - **Thuộc tính đa trị:** khi thiết kế, một đơn hàng có nhiều món hoặc nhiều lần thanh toán — thay vì nhét vào 1 cột đa trị thì em tách thành thực thể con `order_item` và `order_payment` (1–N) để đạt chuẩn 1NF.
> - **Thuộc tính dẫn xuất (tính toán được):** ví dụ `tổng tiền đơn hàng` không lưu cứng thành 1 cột trên bảng `order` mà tính động từ `SUM(order_item.quantity * order_item.price) + SUM(order_item_modifier.price) + order.service_charge` để tránh sai lệch dữ liệu khi thêm/hủy món.

### 5. Khi tạo bảng trong MySQL, tại sao em tách `001_tables.sql` và `002_foreign_keys.sql` riêng? Có lưu ý gì về thứ tự tạo bảng?
> **Nói khi vấn đáp:**
> Nếu viết khóa ngoại ngay trong `CREATE TABLE`, ta bắt buộc phải tạo bảng cha trước bảng con — đặc biệt bảng tự tham chiếu (`category.parent`) hay tham chiếu chéo dễ bị lỗi thứ tự nếu chạy không đúng lúc. Tách riêng `001_tables.sql` (tạo toàn bộ 33 bảng và `INDEX`) rồi mới chạy `002_foreign_keys.sql` (dùng `ALTER TABLE ... ADD CONSTRAINT ... FOREIGN KEY`) giúp tạo bảng không phụ thuộc thứ tự, sạch sẽ và dễ kiểm soát toàn bộ 51 khóa ngoại ở một chỗ.

### 6. CSDL đạt chuẩn mấy (1NF, 2NF, 3NF)? Cho ví dụ tránh phụ thuộc bắc cầu (3NF).
> **Nói khi vấn đáp:**
> Đạt chuẩn **3NF**:
> - **1NF:** mọi ô chứa 1 giá trị nguyên tử, không lưu mảng hay danh sách cách nhau dấu phẩy.
> - **2NF:** khóa chính đơn `id` nên không phụ thuộc bộ phận; các bảng nối N–N chỉ chứa thuộc tính phụ thuộc cả cặp khóa.
> - **3NF:** không có phụ thuộc bắc cầu. Ví dụ bảng `order` chỉ giữ `table` trỏ sang `floor_table`, **không lưu thêm cột `floor`** (vì `table → floor` đã biết tầng); bảng `order_item` chỉ giữ `item` trỏ sang `menu_item`, **không lưu thêm `category`** (vì `item → category` đã biết danh mục).

### 7. Tại sao cột `price` có ở 3 nơi (`menu_item`, `menu_menu_item`, `order_item`)? Có vi phạm chuẩn hóa không?
> **Nói khi vấn đáp:**
> Không vi phạm vì 3 cột mang ý nghĩa khác nhau theo thời gian: `menu_item.price` là giá gốc hiện tại, `menu_menu_item.price` là giá ưu đãi theo khung giờ thực đơn (ví dụ Phở bò giá gốc 75k nhưng thực đơn Trưa 70k), còn `order_item.price` là **giá lịch sử tại thời điểm khách gọi** — để sau này nhà hàng tăng giá món thì hóa đơn cũ không bị đổi tiền theo.

### 8. Giải thích `ON DELETE CASCADE`, `RESTRICT`, `SET NULL` khi xóa dữ liệu.
> **Nói khi vấn đáp:**
> - `CASCADE`: xóa cha thì xóa luôn chi tiết con đi kèm (xóa `order` → xóa `order_item`, `order_payment`).
> - `RESTRICT`: cấm xóa danh mục nếu đã có giao dịch phát sinh (cấm xóa `menu_item` nếu đã có trong `order_item`, cấm xóa `inventory_supplier` nếu đã có phiếu nhập).
> - `SET NULL`: xóa bản ghi tham chiếu phụ mà cột FK cho phép `NULL` thì tự gán `NULL` để giữ lịch sử (xóa `floor_table` thì `order.table` thành `NULL` nhưng hóa đơn vẫn còn).

---

## Phần 2: Câu hỏi về Truy vấn MySQL (Kiểu thầy/cô hỏi trực tiếp trên DB)

*(Toàn bộ câu SQL dưới đây chạy trực tiếp được trên DB đã nạp `003_seed_data.sql`)*

### 9. "Tìm số lượng nhân viên có họ bắt đầu bằng chữ `'N'`?" (hoặc tên nhân viên chứa chữ `'a'`)
> **Nói khi vấn đáp:** Em dùng toán tử `LIKE 'N%'` trên cột họ (`last_name`) kết hợp `COUNT(*)`, nhớ lọc `deleted_at IS NULL` để không đếm nhân viên đã nghỉ.
```sql
SELECT COUNT(*) AS so_luong_nv
FROM `user`
WHERE last_name LIKE 'N%'
  AND deleted_at IS NULL;
```
*(Nếu tìm theo tên riêng bắt đầu bằng chữ nào đó thì thay `last_name` bằng `first_name`.)*

### 10. "Tìm tất cả món ăn có chữ `'Bò'` hoặc bắt đầu bằng chữ `'Phở'`?"
> **Nói khi vấn đáp:** Em truy vấn bảng `menu_item` với `LIKE '%bò%'` hoặc `LIKE 'Phở%'`. Lưu ý DB của em dùng `utf8mb4_bin` phân biệt hoa thường, nên nếu muốn tìm không phân biệt hoa thường thì dùng `LOWER(name) LIKE '%bò%'`.
```sql
SELECT number, name, price
FROM menu_item
WHERE (LOWER(name) LIKE '%bò%' OR name LIKE 'Phở%')
  AND deleted_at IS NULL;
```

### 11. "Đếm số lượng nhân viên theo từng vai trò (Thu ngân, Phục vụ, Đầu bếp...)?"
> **Nói khi vấn đáp:** Em `LEFT JOIN` từ `user_role` sang `user`, sau đó `GROUP BY` theo vai trò và dùng `COUNT(u.id)`. Dùng `LEFT JOIN` + `COUNT(u.id)` (thay vì `COUNT(*)`) để vai trò nào chưa có nhân viên vẫn hiện số lượng là `0`.
```sql
SELECT r.name AS vai_tro, COUNT(u.id) AS so_nhan_vien
FROM user_role r
LEFT JOIN `user` u ON u.user_role = r.id AND u.deleted_at IS NULL
WHERE r.deleted_at IS NULL
GROUP BY r.id, r.name;
```

### 12. "Tìm các bàn đang trống ở `'Tầng 1'` có sức chứa từ `4` người trở lên?"
> **Nói khi vấn đáp:** Em `JOIN` bảng `floor_table` với `floor`, lọc `f.name LIKE '%Tầng 1%'`, `ft.status = 'available'` và `ft.capacity >= 4`.
```sql
SELECT f.name AS khu_vuc, ft.name AS ten_ban, ft.capacity, ft.status
FROM floor_table ft
JOIN `floor` f ON f.id = ft.`floor`
WHERE f.name LIKE 'Tầng 1%'
  AND ft.status = 'available'
  AND ft.capacity >= 4
  AND ft.deleted_at IS NULL;
```

### 13. "Tìm các món ăn thuộc danh mục `'Món chính'` có giá từ `50.000` đến `70.000`?"
> **Nói khi vấn đáp:** Em `JOIN` `menu_item` với `category`, lọc `c.name = 'Món chính'` và dùng `BETWEEN 50000 AND 70000`.
```sql
SELECT mi.number, mi.name, mi.price
FROM menu_item mi
JOIN category c ON c.id = mi.category
WHERE c.name = 'Món chính'
  AND mi.price BETWEEN 50000 AND 70000
  AND mi.deleted_at IS NULL;
```

### 14. "Làm thế nào tìm ra những món ăn CHƯA TỪNG có ai gọi lần nào?" *(Câu hỏi kinh điển)*
> **Nói khi vấn đáp:** Có 2 cách chuẩn: dùng **`LEFT JOIN` với `order_item` rồi lọc `WHERE oi.id IS NULL`**, hoặc dùng **`NOT EXISTS`**. Nghĩa là lấy toàn bộ món trong `menu_item`, món nào không tìm thấy dòng khớp bên `order_item` thì giữ lại.
```sql
-- Cách 1: LEFT JOIN + IS NULL
SELECT mi.id, mi.number, mi.name, mi.price
FROM menu_item mi
LEFT JOIN order_item oi ON oi.item = mi.id
WHERE oi.id IS NULL
  AND mi.deleted_at IS NULL;

-- Cách 2: NOT EXISTS
SELECT mi.id, mi.number, mi.name, mi.price
FROM menu_item mi
WHERE mi.deleted_at IS NULL
  AND NOT EXISTS (SELECT 1 FROM order_item oi WHERE oi.item = mi.id);
```

### 15. "Tìm top 3 món bán chạy nhất (theo số lượng đã bán, không tính món bị hủy)?"
> **Nói khi vấn đáp:** Em `JOIN` `order_item` với `menu_item` và `order`, loại bỏ `oi.kitchen_status <> 'cancelled'` và `o.status <> 'voided'`, `GROUP BY` theo món, `SUM(oi.quantity)` rồi `ORDER BY ... DESC LIMIT 3`.
```sql
SELECT mi.name AS ten_mon, SUM(oi.quantity) AS tong_da_ban
FROM order_item oi
JOIN menu_item mi ON mi.id = oi.item
JOIN `order` o ON o.id = oi.`order`
WHERE oi.kitchen_status <> 'cancelled'
  AND o.status <> 'voided'
GROUP BY mi.id, mi.name
ORDER BY tong_da_ban DESC
LIMIT 3;
```

### 16. "Tìm các đơn hàng có tổng tiền món trên `150.000`?"
> **Nói khi vấn đáp:** Vì điều kiện lọc đặt trên giá trị tổng hợp `SUM(...)` nên bắt buộc phải `GROUP BY` theo đơn hàng trước rồi lọc bằng **`HAVING`** chứ không dùng `WHERE`.
```sql
SELECT o.order_number, SUM(oi.quantity * oi.price) AS tien_mon
FROM `order` o
JOIN order_item oi ON oi.`order` = o.id
WHERE oi.kitchen_status <> 'cancelled'
GROUP BY o.id, o.order_number
HAVING tien_mon > 150000;
```

### 17. "Trong câu tính tổng tiền đơn hàng có topping (`Q4`), tại sao phải viết subquery riêng cho `order_item_modifier`?"
> **Nói khi vấn đáp:** Vì 1 `order_item` có thể có 2–3 topping trong `order_item_modifier`. Nếu `JOIN` trực tiếp `order_item` với `order_item_modifier` rồi `SUM(oi.quantity * oi.price)`, dòng món ăn sẽ bị nhân bản lên 2–3 lần dẫn đến **tính tiền món bị gấp đôi, gấp ba**. Phải gom nhóm tính tổng topping theo từng đơn ở subquery `mod_sum` trước rồi mới `LEFT JOIN` vào `order`.

### 18. "Làm sao xem tất cả nguyên liệu cần dùng để làm món `'Phở bò đặc biệt'`?"
> **Nói khi vấn đáp:** Em nối 4 bảng `menu_item` → `menu_item_recipe` → `inventory_item` → `inventory_uom`, lọc tên món `'Phở bò đặc biệt'`.
```sql
SELECT ii.name AS nguyen_lieu, mir.quantity AS dinh_luong, u.code AS don_vi
FROM menu_item mi
JOIN menu_item_recipe mir ON mir.menu_item = mi.id
JOIN inventory_item ii ON ii.id = mir.item
LEFT JOIN inventory_uom u ON u.id = ii.uom
WHERE mi.name = 'Phở bò đặc biệt';
```

### 19. "Tìm các nguyên liệu sắp hết hàng cần nhập thêm và tính số lượng cần nhập?"
> **Nói khi vấn đáp:** Em truy vấn bảng `inventory_item` với điều kiện `stock_quantity < min_stock`, phần cần nhập ít nhất là `min_stock - stock_quantity`.
```sql
SELECT code, name, stock_quantity, min_stock, (min_stock - stock_quantity) AS can_nhap_them
FROM inventory_item
WHERE stock_quantity < min_stock;
```

### 20. "Đếm số nhân viên đi làm muộn trong ngày `'2026-12-03'` và tính tổng số phút đi muộn của từng người?"
> **Nói khi vấn đáp:** Em lọc `time_entry` theo ngày chấm công (`clock_in >= '2026-12-03 00:00:00' AND clock_in < '2026-12-04 00:00:00'`) và `late_minutes > 0`, rồi `JOIN` với `user` để hiện tên nhân viên.
```sql
SELECT u.employee_number, CONCAT(u.last_name, ' ', u.first_name) AS ho_ten,
       COUNT(te.id) AS so_lan_muon, SUM(te.late_minutes) AS tong_phut_muon
FROM time_entry te
JOIN `user` u ON u.id = te.user
WHERE te.clock_in >= '2026-12-03 00:00:00'
  AND te.clock_in < '2026-12-04 00:00:00'
  AND te.late_minutes > 0
GROUP BY u.id, u.employee_number, ho_ten;
```

### 21. "Tìm tất cả đơn hàng đã thanh toán nhưng tổng tiền thu chưa khớp với tổng hóa đơn?"
> **Nói khi vấn đáp:** Em tính tổng tiền phải trả (tiền món hợp lệ + tiền topping + `service_charge`) trừ đi `SUM(order_payment.amount)` theo từng đơn, dùng `HAVING ABS(expected_total - paid_total) > 0.01` để phát hiện đơn thu thiếu hoặc thu dư.

### 22. "Thay đổi dữ liệu: Giả sử muốn tăng giá bán tất cả `'Đồ uống'` thêm `10%`, hoặc hủy 1 món đang chờ bếp thì viết SQL thế nào?"
> **Nói khi vấn đáp:**
> - **Tăng giá đồ uống 10%:** dùng `UPDATE` kết hợp `JOIN` với `category` để lọc đúng danh mục `'Đồ uống'`.
> - **Hủy 1 món đang gọi:** bọc trong `START TRANSACTION ... COMMIT`, cập nhật `order_item.kitchen_status = 'cancelled'` và thêm 1 dòng lý do vào `order_void`.
```sql
UPDATE menu_item mi
JOIN category c ON c.id = mi.category
SET mi.price = mi.price * 1.1
WHERE c.name = 'Đồ uống';
```

---

## Phần 3: Những gì DB làm được (Tóm tắt nhanh khi thầy/cô hỏi tổng kết)

> **Nói khi vấn đáp:**
> - **Quản lý tài khoản & bảo mật ngay trên DB:** khởi tạo Admin (`sp_bootstrap_admin`), Admin tạo/đổi vai trò/khóa mềm nhân viên (`sp_admin_*`), đăng nhập băm `SHA2` (`sp_login`) và đổi mật khẩu (`sp_change_password`).
> - **Nghiệp vụ bán hàng nhà hàng:** quản lý tầng/bàn + QR gọi món, thực đơn theo khung giờ, tùy chọn/topping, điều phối bếp theo trạm, thanh toán hỗn hợp nhiều hình thức, hủy món/hoàn tiền và kết ca cuối ngày.
> - **Quản lý kho & định lượng:** định lượng nguyên liệu theo từng món, nhập kho từ nhà cung cấp, xuất kho cho bếp/xuất hủy và cảnh báo tồn kho tối thiểu.
> - **Đảm bảo toàn vẹn dữ liệu:** 51 khóa ngoại (`CASCADE`/`RESTRICT`/`SET NULL`), các `UNIQUE KEY` chống trùng mã, `InnoDB` hỗ trợ Transaction `ROLLBACK` và `utf8mb4_bin` hỗ trợ tiếng Việt đầy đủ.
