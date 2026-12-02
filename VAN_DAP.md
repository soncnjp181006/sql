# CÂU HỎI VẤN ĐÁP BẢO VỆ BÀI TẬP LỚN — HỆ THỐNG QUẢN LÝ NHÀ HÀNG

Tổng hợp các câu hỏi giảng viên thường hỏi khi vấn đáp đồ án Cơ sở dữ liệu (xoay quanh **33 bảng**, **51 khóa ngoại**, **6 Stored Procedures**, **12 truy vấn báo cáo** và **4 bộ lược đồ** hiện có), kèm câu trả lời dạng **nói trực tiếp bằng miệng** ngắn gọn, đúng trọng tâm.

---

## Phần 1: Tổng quan dự án & Những gì DB làm được

### 1. Hệ thống của em quản lý những nghiệp vụ gì và làm được những gì hoàn toàn trên DB?
> **Trả lời:**
> Thưa thầy/cô, hệ thống của em quản lý trọn vẹn vòng đời vận hành của một nhà hàng trên MySQL 8.0 với **33 bảng** chia làm **6 phân hệ**:
> 1. **Nhân sự, phân quyền & ca làm:** quản lý vai trò, tài khoản nhân viên, xếp ca và chấm công.
> 2. **Khu vực & bàn ăn:** sơ đồ tầng, bàn, sức chứa, mã QR bàn và loại đơn (tại bàn, mang đi, giao hàng).
> 3. **Thực đơn & định lượng:** danh mục cha–con, món ăn, thực đơn theo khung giờ, nhóm tùy chọn/topping và định lượng nguyên liệu làm món.
> 4. **Đơn hàng, bếp & thanh toán:** mở đơn, gọi món, điều phối chế biến theo trạm bếp, thanh toán đa hình thức, hủy món/hủy đơn và hoàn tiền.
> 5. **Kho nguyên liệu:** nhà cung cấp, đơn vị tính, nhập kho, xuất bếp/xuất hủy và cảnh báo tồn kho thấp.
> 6. **Kết ca cuối ngày:** tổng hợp tiền đầu ca, tiền mặt, chuyển khoản/thẻ, chi phí hoàn tiền và số dư chốt ca.
>
> Ngoài lưu trữ và truy vấn báo cáo, DB còn tự xử lý **tạo Admin, quản lý nhân viên, đăng nhập, đổi mật khẩu** qua 6 Stored Procedures mà không cần backend.

### 2. Không có Backend thì em xử lý Login, tạo Admin và phân quyền nhân viên trên DB như thế nào?
> **Trả lời:**
> Em cài đặt bằng **6 Stored Procedures** trong file `005_auth_procedures.sql`:
> - `sp_bootstrap_admin`: tạo tài khoản Admin đầu tiên, tự kiểm tra nếu đã có Admin đang hoạt động thì chặn bằng `SIGNAL SQLSTATE '45000'`.
> - `sp_admin_create_employee`, `sp_admin_set_employee_role`, `sp_admin_set_employee_status`: trước khi thêm/sửa/khóa nhân viên đều kiểm tra người gọi phải có `user_role = 'role-admin'`, `employment_status = 'active'` và `deleted_at IS NULL`.
> - `sp_login`: đối chiếu `login` và mật khẩu băm `SHA2(p_password, 256)`, chỉ cho phép đăng nhập khi tài khoản còn `active` và chưa bị xóa mềm, rồi trả về thông tin kèm vai trò (`role_id`, `role_name`).
> - `sp_change_password`: kiểm tra đúng mật khẩu cũ mới cho cập nhật mật khẩu mới bằng `SHA2`.

### 3. Tại sao mật khẩu phải băm `SHA2`? Và khi nhân viên nghỉ việc sao không `DELETE` luôn dòng trong `user`?
> **Trả lời:**
> - Phải băm bằng `SHA2(..., 256)` để không lưu mật khẩu dạng văn bản thuần (plaintext) trong DB, tránh lộ mật khẩu nếu bị xem bảng `user`.
> - Khi nhân viên nghỉ việc, em **khóa mềm** bằng cách cập nhật `employment_status = 'inactive'` và gán `deleted_at = NOW(3)` chứ không `DELETE` cứng. Vì nhân viên đó từng tạo đơn hàng (`order.user`), thu tiền (`order.cashier`), nấu món (`order_item.prepared_by`) hay chấm công (`time_entry.user`) — nếu xóa cứng sẽ mất dấu vết lịch sử vận hành và báo cáo doanh thu theo nhân viên.

### 4. Làm sao chặn Admin tự khóa tài khoản của chính mình?
> **Trả lời:**
> Trong thủ tục `sp_admin_set_employee_status`, em có điều kiện kiểm tra nếu `p_admin_id = p_target_user_id` và `p_status <> 'active'` thì ném lỗi `SIGNAL SQLSTATE '45000'` chặn lại ngay, tránh trường hợp hệ thống bị mất sạch tài khoản quản trị.

---

## Phần 2: Thiết kế lược đồ, Chuẩn hóa & Quan hệ

### 5. Em giải thích sự khác nhau giữa 4 lược đồ `00_er`, `01_erd`, `02_logic`, `03_db_implemented`?
> **Trả lời:**
> Đó là **4 bước chuyển tiếp từ phân tích nghiệp vụ sang cài đặt thực tế**:
> - **`00_er` (Mô hình ER Chen):** biểu diễn ở mức khái niệm bằng chữ nhật (thực thể), elip (thuộc tính) và hình thoi (mối kết hợp kèm bản số `1`, `N`, `M`, `0..1`); các quan hệ `M–N` có thuộc tính như `Phân công ca`, `Giá thực đơn`, `Định lượng`, `Chi tiết nhập/xuất` nằm ngay trên hình thoi.
> - **`01_erd`:** chuyển các quan hệ `M–N` thành thực thể trung gian đầy đủ thuộc tính nghiệp vụ, biểu diễn theo ký hiệu Crow's Foot (`||--o<`, `|o--o<`), chưa sinh các cột khóa ngoại `FK`.
> - **`02_logic` (Lược đồ quan hệ):** đã chuyển các đường liên kết thành cột **khóa ngoại `FK`** (gạch chân nét đứt) trỏ về **khóa chính `PK`** (nền vàng, gạch chân liền).
> - **`03_db_implemented` (Lược đồ vật lý MySQL):** bản cài đặt thật trên MySQL, bổ sung đầy đủ kiểu dữ liệu (`VARCHAR(512)`, `DATETIME(3)`, `TINYINT(1)`, `DOUBLE`...) và các cột kỹ thuật (`row_created_at`, `row_updated_at`, `deleted_at`).

### 6. CSDL của em đạt chuẩn mấy (1NF, 2NF, 3NF)? Cho ví dụ chứng minh.
> **Trả lời:**
> Thiết kế của em đạt chuẩn **3NF**:
> - **1NF:** mọi cột đều chứa giá trị nguyên tử, không có cột đa trị hay mảng lặp (ví dụ 1 đơn nhiều món tách ra `order_item`, 1 món nhiều topping tách ra `order_item_modifier`, không nhồi vào 1 chuỗi text).
> - **2NF:** mọi bảng đều có khóa chính đơn `id` nên không có phụ thuộc hàm bộ phận; các bảng liên kết `N–N` như `menu_menu_item(menu, menu_item)`, `menu_item_recipe(menu_item, item)` chỉ chứa thuộc tính phụ thuộc vào cả cặp liên kết.
> - **3NF:** không có phụ thuộc bắc cầu từ cột không khóa sang cột không khóa khác. Ví dụ:
>   - Bảng `order` chỉ lưu `table` (trỏ `floor_table`), **không lưu thừa cột `floor`** vì tầng đã suy ra được từ `floor_table.floor`.
>   - Bảng `order_item` chỉ lưu `item` (trỏ `menu_item`), **không lưu thừa tên danh mục** vì danh mục lấy qua `menu_item.category`.
>   - Bảng `menu_item_recipe` không lưu tên hay giá nguyên liệu vì lấy qua `inventory_item`.

### 7. Tại sao cột giá xuất hiện ở cả `menu_item.price`, `menu_menu_item.price` và `order_item.price`? Có bị dư thừa dữ liệu (vi phạm 3NF) không?
> **Trả lời:**
> Không hề vi phạm 3NF vì 3 cột này mang **3 ý nghĩa nghiệp vụ hoàn toàn khác nhau**:
> - `menu_item.price`: **giá niêm yết gốc** của món ăn.
> - `menu_menu_item.price`: **giá áp dụng theo từng thực đơn/khung giờ** (ví dụ `Phở bò` giá gốc 75k nhưng trong `Thực đơn Trưa ưu đãi` bán 70k).
> - `order_item.price`: **giá bán lịch sử tại thời điểm khách gọi món** (price snapshot). Nhờ lưu giá tại thời điểm gọi, sau này nhà hàng có tăng giá trên menu thì doanh thu các hóa đơn cũ vẫn giữ nguyên chính xác, không bị tính sai. (Tương tự `order_item_modifier.price` cũng lưu snapshot giá topping).

### 8. Tại sao có bảng `shift` rồi lại còn `scheduled_shift` và `time_entry`?
> **Trả lời:**
> Ba bảng này tách rõ **Danh mục mẫu – Kế hoạch – Thực tế**:
> - `shift` là **ca làm chuẩn** (Ca sáng 7h–15h, Ca chiều 15h–23h).
> - `scheduled_shift` là **lịch phân ca theo ngày cụ thể** (ngày 03/12 ai làm ca nào).
> - `time_entry` là **giờ chấm công thực tế** nhân viên bấm vào/ra (`clock_in`, `clock_out`, `late_minutes`), liên kết `scheduled_shift` để đối chiếu xem nhân viên đi làm đúng lịch hay đi muộn/về sớm.

### 9. Tại sao trong `order_void` và `order_refund` lại có cả khóa ngoại `order` (`NOT NULL`) lẫn `order_item` (`NULL`)?
> **Trả lời:**
> Để xử lý linh hoạt **cả 2 tình huống thực tế** tại nhà hàng:
> - Nếu hủy hoặc hoàn **từng món lẻ** trong đơn: `order` trỏ về đơn, `order_item` trỏ đúng dòng món bị hủy/hoàn.
> - Nếu hủy hoặc hoàn **cả đơn hàng**: `order` trỏ về đơn, còn `order_item` để `NULL`.

### 10. Giải thích quy tắc `ON DELETE` (`CASCADE`, `RESTRICT`, `SET NULL`) trong `002_foreign_keys.sql`.
> **Trả lời:**
> Em chọn quy tắc `ON DELETE` theo đúng bản chất nghiệp vụ từng quan hệ:
> - **`ON DELETE CASCADE`:** dùng cho các dòng chi tiết phụ thuộc hoàn toàn vào phiếu cha — ví dụ xóa `order` thì xóa theo `order_item`, `order_payment`; xóa `inventory_purchase` thì xóa theo `inventory_purchase_item`.
> - **`ON DELETE RESTRICT`:** dùng để **bảo vệ dữ liệu danh mục đang có phát sinh** — ví dụ không cho xóa `menu_item` nếu đã có khách gọi trong `order_item`, không cho xóa `inventory_supplier` nếu đã có phiếu nhập `inventory_purchase`, không cho xóa `floor` nếu còn bàn `floor_table`.
> - **`ON DELETE SET NULL`:** dùng cho các tham chiếu phụ/tùy chọn có cột cho phép `NULL` — ví dụ xóa ca mẫu `shift` hay bàn `floor_table` thì `user.user_shift` hoặc `order.table` tự về `NULL` mà không làm mất lịch sử nhân viên hay đơn hàng.

### 11. Tại sao chọn kiểu `VARCHAR(512)` cho `id` thay vì `INT AUTO_INCREMENT`, và dùng collation `utf8mb4_bin`?
> **Trả lời:**
> - Dùng `VARCHAR(512)` để hỗ trợ linh hoạt cả mã chuỗi có ý nghĩa (như `'role-admin'`, `'ord-01'`) lẫn UUID khi mở rộng đa chi nhánh, dễ đọc khi demo dữ liệu mẫu.
> - Dùng `InnoDB` để hỗ trợ đầy đủ khóa ngoại và Transaction (`COMMIT`/`ROLLBACK`).
> - Dùng `utf8mb4` để lưu trọn vẹn tiếng Việt có dấu và ký tự đặc biệt/emoji, còn `utf8mb4_bin` so sánh chính xác từng ký tự (phân biệt hoa/thường chính xác cho `login` và mã `id`).

---

## Phần 3: Câu hỏi về Truy vấn SQL (`004_queries.sql` — `Q1` → `Q12`)

### 12. Trong câu `Q4` (tính tổng tiền hóa đơn), tại sao em phải tách bảng con `mod_sum` rồi mới `LEFT JOIN` mà không `JOIN` thẳng `order_item` với `order_item_modifier`?
> **Trả lời:**
> Đây là chỗ rất dễ sai (lỗi **fan-out / nhân bản dòng**):
> Nếu 1 dòng `order_item` (ví dụ 2 tô Phở bò × 75.000 = 150.000) có **2 topping** (`Trứng chần` và `Thêm thịt bò`), khi `JOIN` thẳng `order_item` với `order_item_modifier`, dòng Phở bò sẽ bị nhân đôi thành 2 dòng → hàm `SUM(oi.quantity * oi.price)` sẽ cộng 150.000 thành **300.000 (sai gấp đôi)**!
> Vì vậy trong `Q4`, em tính tổng tiền topping theo từng `order` trong subquery `mod_sum` trước, rồi mới `LEFT JOIN` vào `order` để đảm bảo tiền món và tiền topping cộng đúng tuyệt đối.

### 13. Trong `Q4` và `Q7`, tại sao em phải lọc `oi.kitchen_status <> 'cancelled'` và `o.status <> 'voided'`?
> **Trả lời:**
> Vì khi khách hủy 1 món (`oi-03` Chè khúc bạch trên đơn `ORD-20261203-01`), dòng đó vẫn được giữ lại trong `order_item` với `kitchen_status = 'cancelled'` để lưu vết hủy (`order_void`). Nếu không lọc điều kiện này, hóa đơn và thống kê món bán chạy sẽ tính nhầm cả tiền và số lượng của món khách đã hủy.

### 14. Trong `Q4`, hàm `COALESCE(ft.name, ot.name)` dùng để làm gì?
> **Trả lời:**
> Với đơn ăn tại bàn thì `o.table` có giá trị nên hiển thị tên bàn (`Bàn 101`). Còn với đơn mang đi hoặc giao hàng (`ORD-20261203-03`) thì `o.table` là `NULL`, nên `COALESCE(ft.name, ot.name)` sẽ tự lấy tên loại đơn (`Mang đi`) để cột vị trí không bị trống `NULL`.

### 15. Khi nào trong các câu query em dùng `LEFT JOIN`, khi nào dùng `INNER JOIN` (`JOIN`)?
> **Trả lời:**
> - Em dùng **`INNER JOIN`** khi hai bảng bắt buộc phải có cặp khớp (như `menu_menu_item` nối `menu` và `menu_item` ở `Q2`, `order_payment` nối `payment_type` ở `Q6`, `inventory_purchase` nối `inventory_supplier` ở `Q11`).
> - Em dùng **`LEFT JOIN`** khi cột khóa ngoại có thể `NULL` và em không muốn bị mất dòng gốc — ví dụ `Q1` `LEFT JOIN category` / `kitchen` (món chưa gán bếp vẫn hiện trong danh sách), `Q4` / `Q5` `LEFT JOIN floor_table` (đơn mang đi không có bàn vẫn hiện lên hóa đơn và màn hình bếp), `Q12` `LEFT JOIN scheduled_shift` (nhân viên chấm công ngoài lịch vẫn lên bảng công).

### 16. Trong câu đối soát hóa đơn và phiếu nhập ở cuối `TESTING.md`, tại sao phải dùng `HAVING` mà không dùng `WHERE`?
> **Trả lời:**
> Vì điều kiện đối soát cần so sánh với **giá trị tổng hợp sau khi gom nhóm** (`SUM(ipi.total_cost)`, `SUM(oi.quantity * oi.price)`). Trong SQL, `WHERE` lọc từng dòng **trước khi** `GROUP BY`, còn `HAVING` lọc trên kết quả **sau khi** đã `GROUP BY` và tính hàm `SUM`.

### 17. Làm sao DB cảnh báo được nguyên liệu sắp hết và tính chi phí nguyên liệu của một món ăn?
> **Trả lời:**
> - **Cảnh báo nguyên liệu (`Q9`):** so sánh `stock_quantity < min_stock` trên bảng `inventory_item` để liệt kê ngay các mặt hàng cần nhập thêm (`min_stock - stock_quantity`), như `Bánh phở tươi` và `Đào ngâm hộp` trong dữ liệu mẫu.
> - **Chi phí nguyên liệu món (`Q10`):** `JOIN` từ `menu_item` → `menu_item_recipe` → `inventory_item`, lấy `ROUND(mir.quantity * ii.average_price, 0)` để tính giá vốn nguyên liệu ước tính cho từng món ăn.

---

## Phần 4: Toàn vẹn dữ liệu, Giao dịch & Tình huống mở rộng

### 18. Nếu khách trả một nửa tiền mặt, một nửa chuyển khoản cho cùng 1 hóa đơn thì DB có lưu được không?
> **Trả lời:**
> Hoàn toàn lưu được nhờ quan hệ **1–N** giữa `order` và `order_payment`. Ví dụ trong dữ liệu mẫu của em, đơn `ORD-20261203-01` tổng `273.000` được tách thành 2 dòng trong `order_payment`: `150.000` Tiền mặt và `123.000` Chuyển khoản QR.

### 19. Nếu đang nhập 5 mặt hàng vào phiếu nhập kho (`inventory_purchase_item`) mà dòng thứ 4 bị lỗi thì xử lý sao?
> **Trả lời:**
> Toàn bộ thao tác tạo phiếu nhập và chi tiết dòng nhập (hoặc tạo đơn + các món + thanh toán) phải bọc trong **Transaction** (`START TRANSACTION ... COMMIT`, gặp lỗi thì `ROLLBACK`). Nhờ engine `InnoDB`, nếu lỗi ở dòng thứ 4 thì cả phiếu nhập sẽ tự quay lui sạch sẽ, không sinh ra phiếu nhập rỗng hay thiếu dòng. Em đã có test kiểm chứng `ROLLBACK` này ở Bước 4.5.

### 20. CSDL có những ràng buộc `UNIQUE` nào để chống trùng dữ liệu nghiệp vụ?
> **Trả lời:**
> Em đặt `UNIQUE KEY` ở các điểm cốt lõi:
> - `user.login` và `user.employee_number`: không trùng tài khoản đăng nhập và mã nhân viên.
> - `floor_table.qr_token`: mỗi bàn có 1 mã QR duy nhất.
> - `menu_menu_item(menu, menu_item)`: 1 món chỉ xuất hiện 1 lần trong cùng 1 thực đơn.
> - `menu_item_modifier_group(menu_item, modifier_group)`: không gán trùng 1 nhóm tùy chọn 2 lần cho cùng 1 món.
> - `menu_item_recipe(menu_item, item)`: 1 nguyên liệu chỉ xuất hiện 1 dòng định lượng cho 1 món.
> - `order.order_number`, `inventory_purchase.invoice_number`, `inventory_issue.issue_number`, `inventory_uom.code`, `inventory_item.code`: đảm bảo mã chứng từ và mã danh mục không bị trùng.

### 21. Nếu sau này muốn phát triển thêm (tự động trừ kho khi bếp nấu xong, tích điểm khách hàng) thì thiết kế hiện tại có mở rộng được không?
> **Trả lời:**
> Rất dễ mở rộng mà không phải đập đi làm lại:
> - **Tự động trừ kho:** chỉ cần viết thêm 1 `TRIGGER AFTER UPDATE ON order_item` khi `kitchen_status` chuyển sang `'served'` thì đọc định lượng trong `menu_item_recipe` để giảm `inventory_item.stock_quantity`.
> - **Quản lý khách hàng / tích điểm:** thêm 1 bảng `customer` và thêm 1 khóa ngoại `customer` (cho phép `NULL`) vào bảng `order` là xong.
