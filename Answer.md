# BỘ CÂU TRẢ LỜI VẤN ĐÁP CƠ SỞ DỮ LIỆU — HỆ THỐNG QUẢN LÝ NHÀ HÀNG

> Tài liệu trình bày câu trả lời theo định hướng **vấn đáp trực tiếp**: tập trung vào **ý tưởng thiết kế**, **quan hệ nghiệp vụ**, **căn cứ phân tích** và **phương pháp xử lý / kiểm chứng**, giúp trả lời mạch lạc mà không cần đọc thuộc lòng code SQL hay tên cột máy móc.

---

## Phần 1: Lược đồ Cơ sở dữ liệu (Theo thứ tự chuẩn: ER → ERD → Lược đồ Logic → Lược đồ Vật lý & Liên kết phân hệ)

###### 1. Trình bày quy trình chuẩn gồm 4 bước thiết kế lược đồ CSDL của hệ thống (từ ER, sang ERD, sang Lược đồ Logic, rồi đến DB vật lý) và cho biết mỗi lược đồ phục vụ mục đích gì?
- **Bước 1 — Lược đồ ER (mô hình khái niệm Chen):** Mô tả bức tranh nghiệp vụ thuần túy của nhà hàng bằng thực thể, thuộc tính và mối kết hợp, chưa phụ thuộc vào hệ quản trị CSDL nào, dùng để thống nhất yêu cầu với người dùng/nghiệp vụ.
- **Bước 2 — Lược đồ ERD (mức thiết kế Crow's Foot):** Chuyển hóa các mối kết hợp N–N thành thực thể liên kết trung gian, gom thuộc tính vào từng khung thực thể, xác định khóa chính (`PK`), khóa duy nhất (`UK`) và bản số chi tiết ở hai đầu nối (bắt buộc/tùy chọn, một/nhiều).
- **Bước 3 — Lược đồ Logic (Quan hệ):** Áp dụng quy tắc chuẩn hóa (1NF–3NF) để biến đổi thành các bảng quan hệ, sinh tường minh các cột khóa ngoại (`FK`) và vẽ mũi tên tham chiếu từ `FK` về `PK`.
- **Bước 4 — Lược đồ Vật lý (DB Implemented trên MySQL):** Cụ thể hóa lược đồ Logic thành cấu trúc cài đặt thật trên MySQL: chọn kiểu dữ liệu, độ dài, `NOT NULL`/`NULL`, `DEFAULT`, chỉ mục (`INDEX`), cột theo dõi thời gian và hành vi khóa ngoại khi xóa/sửa.

###### 2. Khi bắt đầu thiết kế Lược đồ ER (mô hình khái niệm Chen), dựa vào đâu để xác định được danh sách các thực thể cần có cho bài toán quản lý nhà hàng?
- Căn cứ vào **các đối tượng nghiệp vụ cốt lõi (danh từ chính)** xuất hiện xuyên suốt trong quy trình vận hành nhà hàng thực tế, chia thành 6 nhóm:
  1. Nhân sự & ca làm (vai trò, nhân viên, ca chuẩn, lịch phân ca, chấm công).
  2. Không gian phục vụ (khu vực/tầng, bàn ăn, loại đơn).
  3. Thực đơn & định lượng (danh mục, món ăn, thực đơn theo giờ, nhóm tùy chọn, tùy chọn, công thức món, trạm bếp).
  4. Bán hàng & thu ngân (đơn hàng, dòng món, tùy chọn của món, hình thức thanh toán, giao dịch thanh toán, hủy món, hoàn tiền).
  5. Kho nguyên liệu (nhóm nguyên liệu, đơn vị tính, nhà cung cấp, nguyên liệu, phiếu nhập & chi tiết, phiếu xuất & chi tiết).
  6. Kết ca cuối ngày.
- Mỗi đối tượng được giữ làm thực thể khi nó cần lưu trữ nhiều thuộc tính riêng và phát sinh định danh độc lập để các nghiệp vụ khác tham chiếu tới.

###### 3. Căn cứ vào đâu để quyết định một khái niệm trong bài toán là một thực thể độc lập (hình chữ nhật) hay chỉ là một thuộc tính (hình elip) gắn vào thực thể khác (ví dụ: tầng/khu vực, trạm bếp, vai trò, đơn vị tính)?
- Dựa vào **3 tiêu chí phân tích**:
  1. **Có bộ thuộc tính riêng hay không:** Ví dụ "Tầng/Khu vực" ngoài tên còn có thứ tự ưu tiên hiển thị; "Ca làm" có giờ bắt đầu, giờ kết thúc, cờ qua đêm; "Đơn vị tính" có mã, tên, hệ số quy đổi.
  2. **Có tái sử dụng và tham chiếu ở nhiều nơi hay không:** Ví dụ "Trạm bếp" vừa gắn với món ăn trong thực đơn, vừa gắn với từng dòng món khi order, vừa gắn với phiếu xuất kho.
  3. **Có cần chuẩn hóa danh mục để tránh nhập sai/lặp chữ hay không:** Nếu lưu "Vai trò" hay "Hình thức thanh toán" dưới dạng chữ tự do trên từng dòng sẽ dễ sai chính tả, khó thống kê và khó đổi tên đồng loạt. Vì vậy phải tách thành thực thể danh mục độc lập.

###### 4. Làm thế nào để nhận diện và phân loại các thuộc tính trên Lược đồ ER gồm thuộc tính khóa, thuộc tính đơn trị, thuộc tính đa trị và thuộc tính dẫn xuất? Cho ví dụ trên bài toán nhà hàng?
- **Thuộc tính khóa:** Thuộc tính xác định duy nhất một cá thể trong tập thực thể (ví dụ mã định danh `id` của nhân viên, đơn hàng, món ăn; hoặc mã ứng viên như tên đăng nhập, mã QR bàn).
- **Thuộc tính đơn trị:** Tại một thời điểm chỉ mang đúng một giá trị nguyên tử cho mỗi thực thể (ví dụ: tên món, giá bán, sức chứa bàn, số lượng khách).
- **Thuộc tính đa trị:** Một thực thể có thể mang nhiều giá trị cùng lúc cho thuộc tính đó (ví dụ: một đơn hàng có danh sách nhiều món, một đơn thanh toán bằng nhiều hình thức).
- **Thuộc tính dẫn xuất:** Giá trị không cần nhập cứng mà suy ra/tính được từ các thuộc tính hoặc thực thể khác (ví dụ: tổng tiền phải trả của một đơn hàng tính từ tổng tiền món + topping + phí phục vụ; hay lượng nguyên liệu cần nhập thêm tính từ ngưỡng tối thiểu trừ tồn hiện tại).

###### 5. Khi phân tích bài toán gặp các thuộc tính đa trị (như một đơn hàng có nhiều món ăn, một đơn có nhiều lần thanh toán, một món ăn dùng nhiều nguyên liệu), căn cứ vào đâu để xử lý chúng trên Lược đồ ER để đảm bảo bước sau đạt chuẩn hóa?
- Căn cứ vào **nguyên tắc chuẩn 1NF (mỗi ô dữ liệu chỉ chứa một giá trị đơn)**: tuyệt đối không dồn nhiều giá trị vào một chuỗi cách nhau bởi dấu phẩy.
- Khi gặp thuộc tính đa trị, ta **tách nó thành một thực thể con riêng** và nối với thực thể ban đầu bằng **mối kết hợp 1–N** (hoặc N–N nếu dùng chung danh mục). Ví dụ: danh sách món trong đơn tách thành thực thể "Dòng món trong đơn"; nhiều lần thanh toán tách thành "Giao dịch thanh toán"; nhiều nguyên liệu của món tách thành mối kết hợp N–N "Định lượng công thức".

###### 6. Dựa vào đâu để xác định được các mối kết hợp (hình thoi) giữa các thực thể trên Lược đồ ER và đặt tên cho mối kết hợp đó?
- Dựa vào **các hành động hoặc sự tương tác nghiệp vụ (động từ)** kết nối giữa các thực thể trong quy trình vận hành thực tế:
  - Nhân viên **được gán** vai trò; Nhân viên **đăng ký/phân** ca làm; Nhân viên **chấm công** theo lịch ca.
  - Khu vực **chứa** bàn ăn; Đơn hàng **đặt tại** bàn ăn.
  - Món ăn **thuộc** danh mục và **chế biến tại** trạm bếp; Món ăn **định lượng bằng** nguyên liệu kho.
  - Đơn hàng **gồm** dòng món; Thu ngân **ghi nhận** thanh toán; Quản lý **duyệt** phiếu hủy/hoàn.
- Cách đặt tên bằng động từ/cụm động từ ngắn giúp người đọc mô hình hiểu ngay ngữ nghĩa nghiệp vụ của đường nối.

###### 7. Căn cứ vào quy tắc nghiệp vụ nào của nhà hàng để xác định bản số (cardinality: 1–1, 1–N, N–N, 0..1) ở hai đầu của một mối kết hợp trên Lược đồ ER?
- Ta đặt hai câu hỏi xuôi và ngược theo đúng thực tế vận hành nhà hàng:
  - **1–N:** "Một tầng có nhiều bàn ăn, nhưng một bàn chỉ nằm ở một tầng" → `1` ở đầu Tầng, `N` ở đầu Bàn. Tương tự: một đơn hàng có nhiều lần thanh toán, một lần thanh toán chỉ thuộc về một đơn hàng.
  - **N–N:** "Một món ăn có thể nằm trong nhiều thực đơn (trưa, tối, cả ngày) và một thực đơn cũng có nhiều món ăn" → `N` ở cả hai đầu. Tương tự cho Món ăn – Nguyên liệu, Nhân viên – Ca làm chuẩn, Món ăn – Nhóm tùy chọn.
  - **0..1 (tùy chọn ở đầu 1):** "Một đơn hàng có thể gắn với 1 bàn (ăn tại chỗ) hoặc không gắn bàn nào (mang đi/giao hàng)" → đầu Bàn mang bản số `0..1`.

###### 8. Khi nào một mối kết hợp trên Lược đồ ER có thuộc tính riêng đi kèm (ví dụ: giá bán riêng trên mối kết hợp giữa thực đơn và món ăn, hoặc định lượng trên mối kết hợp giữa món ăn và nguyên liệu), và làm thế nào để vẽ chúng đúng ký hiệu?
- Một mối kết hợp mang thuộc tính riêng khi **giá trị đó không thuộc riêng về bên A cũng không thuộc riêng về bên B, mà chỉ xuất hiện khi A và B kết hợp với nhau**:
  - Cùng một món Phở bò nhưng nằm ở "Thực đơn Trưa" có giá ưu đãi 70.000, nằm ở "Thực đơn Cả ngày" giá 75.000 → giá bán là thuộc tính của cặp `(Thực đơn, Món ăn)`.
  - Cùng một nguyên liệu Thịt bò, nhưng cho món Phở thì định lượng 0.18 kg, cho món Cơm rang thì định lượng khác → số lượng định lượng là thuộc tính của cặp `(Món ăn, Nguyên liệu)`.
- Trên Lược đồ ER Chen, mối kết hợp N–N có thuộc tính riêng được vẽ bằng **hình thoi (thường viền kép / thực thể kết hợp)** và gắn các hình elip thuộc tính riêng vào hình thoi đó.

###### 9. Dựa vào đâu để nhận biết một mối kết hợp đệ quy (tự tham chiếu trên chính một thực thể, như danh mục món ăn cha–con) và biểu diễn nó như thế nào trên Lược đồ ER?
- Nhận biết khi các phần tử trong **cùng một tập thực thể có quan hệ phân cấp hoặc phụ thuộc lẫn nhau** (như danh mục "Món ăn" chứa danh mục con "Khai vị", "Món chính"; hoặc nhân viên quản lý nhân viên khác).
- Trên Lược đồ ER, ta vẽ một **hình thoi nối hai đường quay về cùng một hình chữ nhật thực thể**, ghi rõ vai trò và bản số ở hai nhánh (một danh mục cha có thể có `0..N` danh mục con; một danh mục con có tối đa `0..1` danh mục cha vì danh mục gốc không có cha).

###### 10. Căn cứ vào đâu để xác định thực thể tham gia vào mối kết hợp là bắt buộc hay tùy chọn (ví dụ: đơn hàng tại bàn bắt buộc gắn bàn ăn còn đơn mang đi không cần gắn bàn, hay chấm công có thể không có lịch phân ca trước)?
- Căn cứ vào **các trường hợp ngoại lệ hợp lệ trong thực tế vận hành**:
  - Đơn hàng **tùy chọn** gắn bàn (`0..1`) vì nhà hàng còn bán mang đi và giao hàng.
  - Chấm công **tùy chọn** gắn lịch phân ca (`0..1`) để hỗ trợ trường hợp nhân viên đi làm đột xuất hoặc tăng ca ngoài lịch xếp sẵn.
  - Ngược lại, một bàn ăn **bắt buộc** thuộc về một tầng (`1..1`), một dòng món **bắt buộc** thuộc về một đơn hàng (`1..1`), một dòng chi tiết nhập kho **bắt buộc** thuộc một phiếu nhập và một nguyên liệu (`1..1`).

###### 11. Làm thế nào để chuyển đổi từ Lược đồ ER (mô hình Chen) sang Lược đồ ERD (mô hình thiết kế Crow's Foot)? Những thành phần nào thay đổi hình thức biểu diễn giữa hai lược đồ này?
- **Thu gọn thuộc tính:** Toàn bộ hình elip xung quanh được đưa vào bên trong khung chữ nhật của thực thể để dễ đọc khi hệ thống có hàng chục bảng.
- **Loại bỏ hình thoi mối kết hợp:** Thay bằng đường nối trực tiếp giữa hai thực thể kèm ký hiệu đầu nối chân chim (Crow's Foot) ở hai đầu.
- **Biến hình mối kết hợp N–N:** Mọi hình thoi N–N (kể cả có thuộc tính riêng) đều được tách thành một **thực thể liên kết (bảng trung gian)** nằm giữa, nối với hai thực thể gốc bằng hai quan hệ 1–N.
- **Định danh khóa:** Gắn nhãn khóa chính (`PK`), khóa duy nhất (`UK`) và phân biệt thuộc tính bắt buộc/tùy chọn ngay trong khung thực thể.

###### 12. Tại sao trên Lược đồ ERD mức thiết kế, các thuộc tính lại được gom vào trong khung của thực thể và cần phân biệt rõ thuộc tính khóa chính (`PK`), khóa duy nhất (`UK`), bắt buộc (`NOT NULL`) và tùy chọn (`NULL`)?
- Với hệ thống lớn (33 bảng, gần 300 thuộc tính), vẽ hình elip rời cho từng thuộc tính sẽ làm sơ đồ rối và quá khổ; gom vào khung chữ nhật giúp nhìn trọn cấu trúc từng đối tượng trên một trang.
- Việc đánh dấu rõ `PK` (định danh duy nhất), `UK` (chống trùng mã nghiệp vụ như tên đăng nhập, mã QR bàn, số hóa đơn) và ký hiệu bắt buộc/tùy chọn giúp người thiết kế kiểm tra ngay tính đầy đủ của dữ liệu đầu vào trước khi sinh cấu trúc bảng quan hệ.

###### 13. Tại sao ở bước vẽ Lược đồ ERD mức thiết kế lại chưa sinh các cột khóa ngoại (`FK`) vào bên trong khung thực thể mà chỉ thể hiện mối liên kết bằng đường nối?
- Vì ở mức ERD thiết kế, ta đang tập trung vào **thuộc tính nghiệp vụ thuần túy** và **mối quan hệ logic** giữa các thực thể.
- Các cột khóa ngoại (`FK`) thực chất là **thuộc tính kỹ thuật phát sinh** từ quy tắc ánh xạ quan hệ (đem `PK` bên 1 sang bên N). Việc chưa vẽ cột `FK` ở bước ERD giúp tránh trùng lặp thông tin trên hình và giữ rõ ranh giới sư phạm giữa bước **ERD thiết kế** (nhấn mạnh quan hệ) và bước **Lược đồ Logic** (nhấn mạnh cột tham chiếu `FK → PK`).

###### 14. Giải thích ý nghĩa các ký hiệu đầu nối chân chim (Crow's Foot) trên Lược đồ ERD (một gạch, hai gạch, vòng tròn kèm gạch, vòng tròn kèm chân chim, gạch kèm chân chim) và dựa vào đâu để chọn đúng ký hiệu cho từng đầu nối?
- Mỗi đầu đường nối gồm **2 ký hiệu** (phía trong là tối thiểu `0` hoặc `1`, phía ngoài là tối đa `1` hoặc `N`):
  - **Hai gạch (`||`):** Đúng 1 và bắt buộc 1 (ví dụ: mỗi dòng món bắt buộc thuộc đúng 1 đơn hàng).
  - **Vòng tròn kèm gạch (`o|`):** 0 hoặc 1, tức tùy chọn tối đa 1 (ví dụ: một đơn hàng có 0 hoặc 1 bàn ăn; một danh mục có 0 hoặc 1 danh mục cha).
  - **Gạch kèm chân chim (`|<`):** Từ 1 đến nhiều, bắt buộc ít nhất 1 (ví dụ: nếu quy ước một phiếu nhập đã lập phải có ít nhất 1 dòng hàng nhập).
  - **Vòng tròn kèm chân chim (`o<`):** Từ 0 đến nhiều, tùy chọn nhiều (ví dụ: một tầng có 0 hoặc nhiều bàn; một món ăn có thể nằm trong 0 hoặc nhiều dòng đơn hàng khi mới tạo món chưa ai gọi).
- Ta chọn ký hiệu dựa vào bản số tối thiểu và tối đa của quy tắc nghiệp vụ thực tế tại từng đầu liên kết.

###### 15. Trên Lược đồ ERD, căn cứ vào đâu để vẽ đường liên kết giữa hai thực thể là nét liền hay nét đứt? Cho ví dụ minh họa sự khác nhau đó trong bài toán nhà hàng?
- **Đường nét liền (quan hệ phụ thuộc chặt / Identifying hoặc bắt buộc tồn tại theo cha):** Khi thực thể con phụ thuộc trực tiếp vào vòng đời của thực thể cha hoặc khóa ngoại là bắt buộc (`NOT NULL`) và gắn kết chặt với cha (ví dụ: `Đơn hàng` — `Dòng món trong đơn`, `Đơn hàng` — `Thanh toán`, `Phiếu nhập` — `Chi tiết phiếu nhập`, `Thực đơn` — `Món trong thực đơn`).
- **Đường nét đứt (quan hệ không phụ thuộc định danh / Non-identifying hoặc tham chiếu tùy chọn):** Khi hai thực thể có vòng đời độc lập, hoặc đầu tham chiếu cho phép rỗng (`NULL`), chỉ mang tính tra cứu/gắn nhãn (ví dụ: `Bàn ăn` — `Đơn hàng`, `Món ăn` — `Danh mục`, `Nhân viên` — `Vai trò`, `Người duyệt` — `Phiếu hủy`).

###### 16. Làm thế nào để chuyển một mối kết hợp N–N (hình thoi viền kép) từ Lược đồ ER sang biểu diễn trên Lược đồ ERD? Thực thể trung gian mới sinh ra có mối quan hệ gì với hai thực thể gốc?
- Bỏ hình thoi N–N ở giữa và tạo ra một **thực thể liên kết trung gian** mang các thuộc tính riêng của mối kết hợp đó (nếu có).
- Thực thể trung gian mới này sẽ có **hai quan hệ 1–N** hướng về hai thực thể gốc: mỗi thực thể gốc đứng ở đầu `1` (một hoặc không–một) và thực thể trung gian đứng ở đầu `N` (nhiều). Ví dụ: `Thực đơn` (1) — (N) `Món trong thực đơn` (N) — (1) `Món ăn`.

###### 17. Khi giữa hai thực thể có nhiều hơn một mối quan hệ mang ý nghĩa nghiệp vụ khác nhau (ví dụ: Nhân viên lập đơn và Thu ngân thu tiền trên Đơn hàng, hoặc Nhân viên tạo phiếu và Quản lý duyệt trên Phiếu hủy/Phiếu hoàn/Chấm công), làm thế nào để thể hiện và phân biệt rõ các liên kết đó trên lược đồ?
- Vẽ **nhiều đường nối độc lập** giữa cùng cặp thực thể đó, mỗi đường nối đại diện cho một vai trò nghiệp vụ riêng biệt và **ghi nhãn vai trò (role label)** rõ ràng (ví dụ: nhánh "phục vụ mở đơn" và nhánh "thu ngân thu tiền").
- Khi chuyển sang Lược đồ Logic và Vật lý, mỗi đường nối đó trở thành một cột khóa ngoại riêng biệt cùng trỏ về `PK` của bảng Nhân viên nhưng mang tên khác nhau (`user` vs `cashier`, `created_by` vs `prepared_by`, `voided_by` vs `approved_by`, `opened_by` vs `closed_by`).

###### 18. Căn cứ vào những quy tắc chuẩn hóa nào để chuyển đổi từ Lược đồ ER / ERD sang Lược đồ Logic (Lược đồ Quan hệ dạng dải ô ngang)?
- Dựa theo **4 quy tắc ánh xạ chuẩn hóa mô hình quan hệ**:
  1. Mỗi thực thể mạnh thành một quan hệ (bảng) với các thuộc tính đơn trị của nó và giữ nguyên khóa chính.
  2. Mọi quan hệ 1–N được ánh xạ bằng cách đưa khóa chính của bảng bên `1` sang làm khóa ngoại ở bảng bên `N`.
  3. Mọi quan hệ N–N được tách thành một quan hệ trung gian chứa hai khóa ngoại trỏ về hai bảng gốc kèm các thuộc tính riêng của quan hệ.
  4. Mọi thuộc tính đa trị đã được tách thành bảng con 1–N; mọi thuộc tính dẫn xuất không lưu dư thừa (trừ trường hợp tổng hợp có chủ đích để đối soát).

###### 19. Nêu cách chuyển đổi cụ thể từng trường hợp từ ER / ERD sang Lược đồ Logic: thực thể mạnh, quan hệ 1–1, quan hệ 1–N, quan hệ N–N và quan hệ đệ quy?
- **Thực thể mạnh:** Chuyển thành 1 bảng quan hệ độc lập, giữ lại toàn bộ thuộc tính đơn trị và chọn khóa chính (ở đây thống nhất là `id`).
- **Quan hệ 1–1:** Có thể lấy khóa chính của một bảng làm khóa ngoại (đặt `UNIQUE`) ở bảng còn lại, hoặc **gộp thành 1 bảng duy nhất** nếu hai đối tượng luôn đi cùng nhau để tránh dư bảng.
- **Quan hệ 1–N:** Lấy khóa chính của bảng phía `1` đưa sang bảng phía `N` làm thuộc tính khóa ngoại.
- **Quan hệ N–N:** Tạo 1 bảng trung gian mới chứa 2 khóa ngoại trỏ về 2 bảng cha, kết hợp các thuộc tính riêng của mối kết hợp và đặt cặp khóa ngoại đó thành khóa duy nhất (hoặc khóa chính tổ hợp).
- **Quan hệ đệ quy:** Thêm một cột khóa ngoại ngay trong chính bảng đó trỏ về khóa chính của chính nó (ví dụ cột danh mục cha trỏ về mã danh mục).

###### 20. Khi chuyển một mối quan hệ 1–N sang Lược đồ Logic, dựa vào nguyên tắc nào để xác định quan hệ nào giữ khóa chính và quan hệ nào phải nhận thêm thuộc tính khóa ngoại?
- Nguyên tắc bất biến là **bên `1` cho khóa chính đi, bên `N` nhận khóa ngoại vào**.
- Lý do: mỗi dòng bên `N` chỉ gắn với tối đa 1 dòng bên `1` nên lưu vừa vặn trong 1 ô đơn trị (đạt chuẩn 1NF); nếu làm ngược lại (đưa khóa bên `N` sang bên `1`) thì một dòng bên `1` sẽ phải chứa danh sách nhiều mã của bên `N`, vi phạm ngay chuẩn 1NF.

###### 21. Khi chuyển một mối quan hệ N–N sang Lược đồ Logic, khóa chính và các khóa ngoại của quan hệ trung gian được hình thành dựa trên căn cứ nào?
- Quan hệ trung gian bắt buộc phải có **2 khóa ngoại** trỏ về khóa chính của 2 bảng tham gia để liên kết được cả hai đầu.
- Về khóa chính của bảng trung gian, có 2 cách làm chuẩn: dùng chính cặp `(FK1, FK2)` làm khóa chính tổ hợp, hoặc dùng một khóa chính đại diện `id` riêng (giống quy ước đồng bộ cho cả 33 bảng trong hệ thống này) **kết hợp với ràng buộc duy nhất `UNIQUE(FK1, FK2)`** để vẫn đảm bảo không bị lặp cặp liên kết.

###### 22. Trong Lược đồ Logic, dựa vào dấu hiệu gì để phân biệt được thuộc tính khóa chính (`PK`), thuộc tính thường và thuộc tính khóa ngoại (`FK`), và chiều mũi tên tham chiếu giữa các quan hệ đi từ đâu đến đâu?
- Trong quy ước trình bày Lược đồ Logic của hệ thống (`02_logic`):
  - **Khóa chính (`PK`):** ô nền màu vàng, tên thuộc tính **gạch chân nét liền**.
  - **Khóa ngoại (`FK`):** tên thuộc tính **gạch chân nét đứt**.
  - **Thuộc tính thường:** ô nền trắng, không gạch chân.
  - **Chiều mũi tên tham chiếu:** luôn xuất phát từ **cột khóa ngoại (`FK`) ở bảng con/bên nhiều** và trỏ mũi tên thẳng tới **ô khóa chính (`PK`) của bảng cha/bên một**.

###### 23. Tại sao khi chuyển từ mô hình khái niệm sang Lược đồ Logic, trong hệ thống này lại gộp "Tài khoản đăng nhập" và "Hồ sơ nhân viên" (quan hệ 1–1) thành một bảng chung, và gộp "Mã QR" vào bảng bàn ăn thay vì tách thành bảng riêng?
- Trong thực tế vận hành nhà hàng tại dự án này, mỗi nhân viên chỉ có đúng một tài khoản đăng nhập hệ thống và mỗi bàn ăn chỉ có một mã QR cố định.
- Nếu tách thành hai bảng có quan hệ 1–1 sẽ làm tăng số bảng không cần thiết, phát sinh thêm phép nối (`JOIN`) ở mọi truy vấn đăng nhập, chấm công, lập hóa đơn. Gộp chung lại nhưng vẫn giữ **khóa duy nhất (`UNIQUE`)** cho tên đăng nhập, mã nhân viên và mã QR giúp mô hình gọn nhẹ mà vẫn bảo đảm không bao giờ trùng lặp dữ liệu.

###### 24. Dựa vào Lược đồ Logic, làm thế nào để kiểm chứng thiết kế đã đạt chuẩn 1NF, 2NF và 3NF (tránh thuộc tính đa trị, tránh phụ thuộc bộ phận và tránh phụ thuộc bắc cầu)?
- **Kiểm chứng 1NF:** Quan sát mọi ô thuộc tính trên Lược đồ Logic đều chứa đúng 1 giá trị đơn nguyên tử, không có cột nào lưu danh sách (món ăn trong đơn, topping, nguyên liệu đã được tách hết thành bảng con).
- **Kiểm chứng 2NF:** Mọi bảng đều dùng khóa chính đơn `id` nên không có hiện tượng thuộc tính chỉ phụ thuộc vào một phần của khóa; các bảng trung gian N–N chỉ chứa thuộc tính phụ thuộc vào đồng thời cả hai thực thể gốc (như định lượng phụ thuộc cả món ăn lẫn nguyên liệu).
- **Kiểm chứng 3NF:** Không có thuộc tính không khóa nào phụ thuộc bắc cầu qua một thuộc tính không khóa khác. Ví dụ: bảng Đơn hàng chỉ giữ khóa ngoại trỏ về Bàn ăn chứ **không lưu thêm cột Tầng** (vì biết Bàn đã suy ra được Tầng); dòng món trong đơn chỉ trỏ về Món ăn chứ **không lưu thêm Danh mục** (vì biết Món ăn đã suy ra được Danh mục).

###### 25. Căn cứ vào đâu để chuyển đổi từ Lược đồ Logic sang Lược đồ DB Vật lý được cài đặt trên MySQL (`DB Implemented`)? Những thông tin kỹ thuật nào chỉ xuất hiện ở bước vật lý mà không có ở Lược đồ Logic?
- Căn cứ vào **đặc tả của hệ quản trị CSDL mục tiêu (MySQL 8.0 / InnoDB)** và **yêu cầu hiệu năng, toàn vẹn vận hành**.
- Những thông tin chỉ xuất hiện ở bước vật lý gồm:
  1. Kiểu dữ liệu cụ thể và kích thước (`VARCHAR`, `INT`, `DOUBLE`, `DATETIME(3)`, `TINYINT(1)`).
  2. Ràng buộc rỗng (`NOT NULL` / `NULL`) và giá trị mặc định (`DEFAULT`).
  3. Ràng buộc duy nhất (`UNIQUE KEY`) và các chỉ mục tăng tốc truy vấn (`INDEX`).
  4. Storage Engine (`InnoDB`), bảng mã/collation (`utf8mb4_bin`), các cột dấu vết hệ thống (`row_created_at`, `row_updated_at`, `deleted_at`) và hành vi khóa ngoại (`ON DELETE` / `ON UPDATE`).

###### 26. Dựa vào căn cứ nghiệp vụ và kỹ thuật nào để lựa chọn kiểu dữ liệu MySQL, độ dài, giá trị mặc định (`DEFAULT`) và ràng buộc `NOT NULL` / `NULL` cho từng cột khi cài đặt DB vật lý?
- **Theo bản chất dữ liệu:** Chuỗi văn bản dùng `VARCHAR` (ngắn như mã nhân viên/mã đơn 64 ký tự, tên 128–255 ký tự) hoặc `TEXT` (ghi chú, lý do dài); số nguyên dùng `INT` (sức chứa bàn, số phút đi muộn, thứ tự ưu tiên); giá/số lượng lẻ dùng số thực `DOUBLE`; đúng/sai dùng `TINYINT(1)`; ngày dùng `DATE`, giờ ca làm dùng `TIME`, thời điểm giao dịch dùng `DATETIME(3)`.
- **Theo quy tắc bắt buộc (`NOT NULL` / `DEFAULT`):** Các trường trạng thái khởi tạo mặc định (như trạng thái đơn `'open'`, trạng thái bếp `'pending'`, trạng thái bàn `'available'`, phí/số lượng mặc định `0`) được gán `NOT NULL` kèm `DEFAULT` để tránh lỗi `NULL` khi tính toán hoặc quên truyền giá trị.

###### 27. Trên Lược đồ Vật lý, dựa vào đâu để quyết định một cột khóa ngoại được phép `NULL` hay bắt buộc `NOT NULL` (ví dụ: bàn trên đơn hàng cho phép `NULL`, còn đơn hàng trên dòng món lại `NOT NULL`)?
- Dựa vào **hai căn cứ: bản số tùy chọn của nghiệp vụ và hành vi `ON DELETE SET NULL`**:
  - Nếu nghiệp vụ cho phép vắng mặt đối tượng tham chiếu (như đơn mang đi không cần bàn, chấm công đột xuất không có lịch ca, phiếu hủy/hoàn cả đơn không gắn một dòng món riêng lẻ) → khóa ngoại phải cho phép `NULL`.
  - Nếu khóa ngoại dùng chế độ `ON DELETE SET NULL` để giữ lịch sử khi danh mục cha bị xóa (như danh mục món, nhân viên duyệt) → cột đó bắt buộc phải cho phép `NULL` thì MySQL mới gán về `NULL` được.
  - Ngược lại, các dòng chi tiết phụ thuộc hoàn toàn vào phiếu cha (dòng món của đơn, giao dịch thanh toán của đơn, chi tiết phiếu nhập/xuất) thì khóa ngoại bắt buộc `NOT NULL`.

###### 28. Tại sao khi chuyển sang Lược đồ DB Vật lý lại bổ sung thêm các cột hệ thống như thời điểm tạo bản ghi, thời điểm cập nhật bản ghi và thời điểm xóa mềm ở hầu hết các bảng?
- Các cột `row_created_at` và `row_updated_at` tự động ghi nhận dấu vết thời gian ở tầng DB giúp kiểm toán (audit), gỡ lỗi đồng bộ và sắp xếp lịch sử biến động dữ liệu mà không phụ thuộc vào ứng dụng ngoài.
- Cột `deleted_at` phục vụ cơ chế **xóa mềm** ở các bảng danh mục/chính (nhân viên, bàn, món ăn, đơn hàng), giúp ẩn bản ghi khỏi giao diện vận hành hiện tại nhưng vẫn giữ nguyên toàn vẹn lịch sử hóa đơn và báo cáo cũ.

###### 29. Làm thế nào để tổ chức và sắp xếp bố cục 33 bảng thành 6 phân hệ trên một lược đồ lớn sao cho dễ đọc, dễ theo dõi luồng nghiệp vụ và hạn chế chồng chéo đường nối?
- Gom nhóm theo **6 khối nghiệp vụ có liên kết nội bộ chặt nhất**: (1) Nhân sự & Ca làm, (2) Khu vực & Bàn ăn, (3) Thực đơn & Định lượng, (4) Đơn hàng, Bếp & Thanh toán, (5) Kho nguyên liệu, (6) Kết ca cuối ngày.
- Sắp xếp các phân hệ theo **trình tự dòng chảy dữ liệu** (nhân sự + thực đơn + bàn làm nền → đổ vào đơn hàng/bếp/thanh toán → đối soát sang kết ca; kho cung cấp nguyên liệu cho công thức món và xuất cho trạm bếp), đồng thời đưa các đường nối liên phân hệ chạy theo các kênh biên ngoài để không đè lên chữ bên trong các bảng.

###### 30. Phân tích cách liên kết giữa các phân hệ trong toàn bộ sơ đồ: phân hệ **Nhân sự & Ca làm** liên kết với những phân hệ nào khác và thông qua những mối nối nào?
- Phân hệ **Nhân sự & Ca làm** đóng vai trò tác nhân vận hành, kết nối tới hầu hết các phân hệ còn lại thông qua định danh nhân viên:
  - Sang **Đơn hàng, Bếp & Thanh toán:** nhân viên phục vụ mở đơn, thu ngân thu tiền đơn, nhân viên gọi từng dòng món, đầu bếp chế biến xong dòng món, người lập và người duyệt phiếu hủy món / phiếu hoàn tiền.
  - Sang **Kho nguyên liệu:** nhân viên/quản lý lập phiếu nhập kho và lập phiếu xuất kho.
  - Sang **Kết ca cuối ngày:** thu ngân mở ca và quản lý/thu ngân chốt ca cuối ngày.

###### 31. Phân tích cách liên kết giữa phân hệ **Khu vực & Bàn ăn**, **Thực đơn & Định lượng**, **Đơn hàng & Thanh toán** và **Kho nguyên liệu**: những thực thể nào đóng vai trò "cầu nối" xuyên suốt giữa các phân hệ này?
- **Khu vực & Bàn ăn → Đơn hàng:** Nối qua bàn ăn và loại đơn hàng trên đầu đơn hàng.
- **Thực đơn → Đơn hàng:** Nối qua Món ăn vào Dòng món trong đơn, và qua Tùy chọn món vào Tùy chọn của dòng món; đồng thời nối qua **Trạm bếp** để điều phối món lên màn hình bếp.
- **Thực đơn ↔ Kho nguyên liệu:** Thực thể **"Công thức định lượng"** đóng vai trò cầu nối N–N giữa Món ăn và Nguyên liệu kho.
- **Kho nguyên liệu ↔ Bếp (Đơn hàng):** Thực thể **"Trạm bếp"** là cầu nối giữa Phiếu xuất kho (xuất cho bếp nào) và Dòng món chế biến (chế biến ở trạm bếp nào).

###### 32. Nhìn vào sơ đồ tổng thể, những thực thể nào có nhiều đường liên kết đổ về nhất (đóng vai trò thực thể trung tâm) và tại sao về mặt nghiệp vụ nhà hàng lại tập trung nhiều khóa ngoại trỏ về chúng?
- Có **4 thực thể trung tâm** đón nhiều đường nối nhất:
  1. **Nhân viên:** Mọi thao tác trong nhà hàng (chấm công, mở đơn, thu tiền, nấu bếp, hủy/hoàn, nhập/xuất kho, mở/chốt ca) đều phải truy vết người thực hiện và người phê duyệt.
  2. **Đơn hàng:** Điểm hội tụ của bàn ăn, loại đơn, nhân viên và là gốc của toàn bộ dòng món, giao dịch thanh toán, hủy món, hoàn tiền.
  3. **Món ăn:** Trung tâm của thực đơn theo giờ, nhóm tùy chọn, công thức định lượng và các dòng món đã bán.
  4. **Trạm bếp / Nguyên liệu kho:** Điểm hội tụ của quy trình sản xuất chế biến và biến động nhập–xuất kho.

###### 33. Nếu lần theo các đường liên kết trên Lược đồ Logic từ một giao dịch **Kết ca cuối ngày** hoặc **Báo cáo giá vốn nguyên liệu**, đường nối đi qua những thực thể nào để truy vết ngược về tới **Nhân viên thao tác** và **Nhà cung cấp nguyên liệu**?
- **Từ Kết ca cuối ngày truy vết nhân sự & giao dịch:** Từ Kết ca đi qua khóa ngoại người mở/chốt ca về **Nhân viên**; đồng thời đối chiếu khung thời gian sang **Giao dịch thanh toán** → **Hình thức thanh toán** và **Đơn hàng** → truy ngược ra thu ngân và phục vụ lập đơn.
- **Từ Giá vốn/Chi phí nguyên liệu truy vết Nhà cung cấp:** Từ **Dòng món đã bán** → **Món ăn** → **Công thức định lượng** → **Nguyên liệu kho** → **Chi tiết phiếu nhập kho** → **Phiếu nhập kho** → **Nhà cung cấp** (và người lập phiếu nhập bên bảng **Nhân viên**).

###### 34. Làm thế nào để đối chiếu chéo giữa 4 lược đồ (`ER` → `ERD` → `Logic` → `DB Vật lý`) với các file mã nguồn SQL để đảm bảo số lượng bảng, tên thuộc tính, khóa chính, khóa ngoại và bản số khớp nhau hoàn toàn?
- Kiểm tra theo 4 điểm đối chiếu cố định:
  1. Đếm tổng số thực thể ở bước Logic/Vật lý và kiểm tra danh mục bảng trong CSDL (`33 bảng`).
  2. Đếm tổng số đường liên kết ở ERD/Logic và kiểm tra số ràng buộc khóa ngoại trong `information_schema` (`51 khóa ngoại`).
  3. Với mỗi mối kết hợp `N–N` ở ER, xác nhận đã có đúng 1 bảng trung gian ở ERD/Logic/SQL kèm 2 khóa ngoại và 1 ràng buộc `UNIQUE` cặp khóa.
  4. Kiểm tra từng thuộc tính bắt buộc/tùy chọn trên ERD khớp với `NOT NULL`/`NULL` và kiểu dữ liệu ở DB Vật lý.

---

## Phần 2: Tạo Admin, Phân quyền nhân viên, Đăng nhập & Bảo mật (Bước 1–3)

###### 35. Làm thế nào để khởi tạo tài khoản Admin đầu tiên trong hệ thống dựa trên thiết kế CSDL hiện tại?
- Thực hiện thông qua thủ tục khởi tạo Admin ban đầu ngay trên DB (`sp_bootstrap_admin`).
- Quy trình gồm 3 ý chính:
  1. Kiểm tra trong bảng nhân viên xem đã tồn tại tài khoản nào giữ vai trò Admin đang hoạt động và chưa bị xóa mềm hay chưa.
  2. Nếu chưa có, hệ thống tự đảm bảo vai trò Admin đã tồn tại trong bảng vai trò (tự thêm nếu chưa có).
  3. Chèn tài khoản Admin mới vào bảng nhân viên với mã nhân viên mặc định (`ADMIN01`), gán vai trò Admin, trạng thái hoạt động (`active`) và băm mật khẩu bằng `SHA-256` trước khi lưu.

###### 36. Cơ sở dữ liệu ngăn chặn việc tạo trùng tài khoản Admin thứ hai bằng cách nào khi đã có một Admin đang hoạt động?
- Trước khi thêm mới, thủ tục khởi tạo Admin thực hiện đếm số bản ghi trong bảng nhân viên có vai trò là Admin, trạng thái đang hoạt động và chưa bị xóa mềm.
- Nếu số lượng đếm được lớn hơn 0, CSDL lập tức phát tín hiệu lỗi nghiệp vụ (`SIGNAL SQLSTATE '45000'`) và hủy thao tác chèn, đảm bảo chỉ duy nhất một Admin được khởi tạo ban đầu qua đường này.

###### 37. Nếu hệ thống chưa có danh mục vai trò Admin trong bảng vai trò thì quá trình khởi tạo Admin đầu tiên xử lý như thế nào?
- Để tránh lỗi vi phạm khóa ngoại khi chèn tài khoản Admin vào bảng nhân viên trong một DB vừa tạo trắng, thủ tục khởi tạo thực hiện thao tác **chèn bỏ qua nếu trùng (`INSERT IGNORE`)** dòng vai trò Admin vào bảng vai trò ngay trước khi tạo người dùng.
- Nhờ vậy, dù người dùng chưa nạp sẵn vai trò Admin từ trước thì lệnh khởi tạo vẫn tự tạo vai trò này an toàn và chạy thành công.

###### 38. Trong trường hợp tài khoản Admin duy nhất trước đó đã bị vô hiệu hóa hoặc xóa mềm, quy trình khởi tạo Admin mới có cho phép tạo lại không và dựa vào điều kiện nào?
- **Có thể tạo lại được**, vì điều kiện đếm Admin đang tồn tại kiểm tra đồng thời 3 yếu tố: đúng vai trò Admin, trạng thái đang hoạt động (`active`) và chưa bị xóa mềm (`deleted_at IS NULL`).
- Tuy nhiên khi tạo lại, cần dùng một tên đăng nhập và mã định danh mới nếu tài khoản Admin cũ vẫn nằm trong bảng (vì tên đăng nhập bị ràng buộc duy nhất `UNIQUE`).

###### 39. Làm thế nào để Admin tạo tài khoản cho nhân viên mới và gán vai trò, ca làm cho nhân viên đó?
- Admin gọi thủ tục tạo nhân viên trên DB (`sp_admin_create_employee`), truyền vào mã định danh của chính Admin đang thực hiện cùng đầy đủ thông tin nhân viên mới (mã NV, tên đăng nhập, mật khẩu thô, họ tên, liên hệ, mã vai trò và mã ca làm mặc định).
- DB sẽ tự động xác thực quyền của người gọi, kiểm tra tính hợp lệ của vai trò và mật khẩu, băm mật khẩu sang `SHA-256`, tự gán ngày vào làm là ngày hiện tại và đặt trạng thái hoạt động.

###### 40. Hệ thống dùng cơ chế gì ở tầng CSDL để ngăn chặn một nhân viên bình thường (như Phục vụ hoặc Thu ngân) tự ý tạo tài khoản nhân viên mới?
- Hệ thống dùng **kiểm tra phân quyền ngay đầu các thủ tục quản trị**: mọi thủ tục tạo nhân viên, đổi vai trò hay khóa tài khoản đều bắt buộc truyền vào mã định danh của người thực hiện (`p_admin_id`).
- DB truy vấn kiểm tra người thực hiện đó có đúng đang giữ vai trò Admin, đang ở trạng thái hoạt động và chưa bị xóa mềm hay không. Nếu không thỏa mãn (ví dụ tài khoản Phục vụ gọi vào), DB phát lỗi từ chối thực thi ngay lập tức.

###### 41. Khi Admin tạo tài khoản nhân viên mới, CSDL cần kiểm tra những điều kiện hợp lệ nào trước khi cho phép chèn dữ liệu?
- Kiểm tra 4 lớp điều kiện:
  1. Người ra lệnh tạo phải là một Admin đang hoạt động hợp lệ.
  2. Vai trò được gán phải tồn tại trong bảng vai trò và chưa bị xóa mềm.
  3. Mật khẩu truyền vào không được rỗng hoặc `NULL`.
  4. Tên đăng nhập và mã nhân viên không trùng với người đã có (do ràng buộc `UNIQUE KEY` tự động chặn), đồng thời ca làm (nếu có) phải tồn tại trong bảng ca làm (do ràng buộc khóa ngoại kiểm soát).

###### 42. Làm thế nào để đảm bảo tên đăng nhập và mã nhân viên của từng nhân sự không bị trùng lặp trong toàn hệ thống?
- DB đặt **chỉ mục duy nhất (`UNIQUE KEY`)** trên cả hai cột là tên đăng nhập (`login`) và mã nhân viên (`employee_number`) ngay trong định nghĩa bảng nhân viên.
- Nhờ ràng buộc ở mức vật lý này, dù có thao tác từ bất kỳ ứng dụng hay lệnh SQL trực tiếp nào cố chèn trùng, MySQL đều chặn lại bằng lỗi trùng khóa.

###### 43. Làm thế nào để Admin thay đổi vai trò hoặc điều chuyển ca làm cho một nhân viên đã có sẵn?
- Admin thực hiện qua thủ tục phân quyền và chuyển ca (`sp_admin_set_employee_role`) với tham số là mã Admin, mã nhân viên đích, mã vai trò mới và mã ca làm mới.
- Hệ thống kiểm tra người thực hiện là Admin hợp lệ, nhân viên đích đang tồn tại (chưa bị xóa mềm) và vai trò mới có tồn tại hợp lệ, sau đó mới cập nhật lại vai trò và ca làm cho nhân viên đó.

###### 44. Khi Admin chỉ muốn đổi vai trò của nhân viên mà không muốn thay đổi ca làm hiện tại thì xử lý giá trị ca làm trong câu lệnh cập nhật như thế nào?
- Trong câu lệnh cập nhật, ca làm được gán bằng hàm **`COALESCE(ca_mới, ca_hiện_tại)`**.
- Điều này có nghĩa: nếu Admin truyền vào mã ca mới khác `NULL` thì hệ thống cập nhật sang ca mới; còn nếu truyền vào `NULL` (không muốn đổi ca) thì hệ thống giữ nguyên giá trị ca làm cũ đang lưu của nhân viên đó.

###### 45. Nếu Admin truyền vào một mã vai trò không tồn tại hoặc vai trò đó đã bị xóa mềm khi tạo hay phân quyền nhân viên thì CSDL phản ứng ra sao?
- Ngay trước khi thực hiện lệnh thêm hoặc sửa nhân viên, thủ tục sẽ đếm trong bảng vai trò xem có bản ghi nào khớp mã vai trò và chưa bị xóa mềm (`deleted_at IS NULL`) hay không.
- Nếu kết quả bằng 0, DB lập tức dừng lại và báo lỗi nghiệp vụ `"Vai trò không tồn tại"`, không chờ đến lỗi khóa ngoại khó hiểu ở tầng dưới (và vẫn chặn được cả trường hợp vai trò đã bị xóa mềm mà khóa ngoại thuần túy không tự biết).

###### 46. Làm thế nào để Admin khóa hoặc mở khóa tài khoản của một nhân viên mà không làm mất lịch sử hóa đơn, chấm công cũ của người đó?
- Hệ thống áp dụng cơ chế **khóa mềm / xóa mềm** thay vì lệnh xóa cứng (`DELETE`):
  - **Khi khóa:** cập nhật trạng thái làm việc thành không hoạt động (`inactive`) và ghi nhận mốc thời gian hiện tại vào cột xóa mềm (`deleted_at`).
  - **Khi mở khóa:** cập nhật trạng thái trở lại hoạt động (`active`) và đặt lại cột xóa mềm về `NULL`.
- Nhờ dữ liệu nhân viên vẫn còn nguyên trong bảng, mọi hóa đơn, phiếu nhập, lịch sử chấm công cũ liên kết qua khóa ngoại tới nhân viên đó đều được bảo toàn nguyên vẹn.

###### 47. Tại sao hệ thống phải chặn hành động Admin tự khóa tài khoản của chính mình và kiểm tra điều kiện đó như thế nào?
- Nếu Admin tự khóa chính mình khi hệ thống chỉ có 1 tài khoản Admin, toàn bộ hệ thống sẽ rơi vào trạng thái **mất quyền quản trị ("tự khóa ngoài cửa")** và không ai còn quyền mở khóa lại hay tạo tài khoản mới.
- Trong thủ tục đổi trạng thái, DB kiểm tra điều kiện: nếu mã người thực hiện trùng với mã người bị tác động và trạng thái mới khác `'active'`, hệ thống lập tức báo lỗi và từ chối thực hiện.

###### 48. Quá trình đăng nhập của Admin và nhân viên diễn ra như thế nào trên CSDL, cần thỏa mãn đồng thời những điều kiện nào?
- Người dùng truyền tên đăng nhập và mật khẩu thô vào thủ tục đăng nhập (`sp_login`).
- CSDL đối chiếu trong bảng nhân viên thỏa mãn đồng thời **4 điều kiện**:
  1. Khớp tên đăng nhập.
  2. Mật khẩu sau khi băm `SHA-256` khớp với chuỗi băm đang lưu.
  3. Trạng thái làm việc phải là đang hoạt động (`active`).
  4. Chưa bị xóa mềm (`deleted_at IS NULL`).
- Nếu hợp lệ, DB trả về thông tin nhân viên kèm mã vai trò và tên vai trò để ứng dụng biết phân quyền giao diện tương ứng.

###### 49. Khi truy vấn kiểm tra đăng nhập thành công, tại sao nên nối kiểu giữ lại bản ghi bên trái (`LEFT JOIN`) với bảng vai trò để trả về thông tin người dùng?
- Vì trên thiết kế bảng nhân viên, cột vai trò cho phép `NULL` (ví dụ trong trường hợp một tài khoản mới tạo chưa gán vai trò hoặc vai trò từng bị xóa khiến khóa ngoại tự động về `NULL`).
- Dùng `LEFT JOIN` đảm bảo người dùng vẫn lấy được thông tin tài khoản hợp lệ của mình thay vì bị rỗng kết quả một cách bất thường như khi dùng `INNER JOIN`.

###### 50. Tại sao khi đăng nhập sai mật khẩu hoặc đăng nhập vào tài khoản đã bị khóa, hệ thống lại trả về cùng một thông báo lỗi chung?
- Đây là nguyên tắc bảo mật chuẩn để **chống dò quét tài khoản (Account Enumeration)**: nếu báo riêng "tài khoản này tồn tại nhưng đang bị khóa" hoặc "sai mật khẩu", kẻ tấn công sẽ biết được tên đăng nhập nào đang tồn tại thật trong hệ thống.
- Gộp chung thông báo *"Sai tên đăng nhập, mật khẩu hoặc tài khoản đã bị khóa"* giúp che giấu thông tin trạng thái nội bộ của tài khoản.

###### 51. Hệ thống xử lý việc đổi mật khẩu của người dùng như thế nào và cần xác thực những gì trước khi cập nhật mật khẩu mới?
- Khi gọi thủ tục đổi mật khẩu (`sp_change_password`), người dùng phải cung cấp mã nhân viên, mật khẩu cũ và mật khẩu mới.
- DB xác thực **3 yếu tố**: (1) tài khoản tồn tại, đang hoạt động và chưa xóa mềm; (2) mật khẩu cũ sau khi băm `SHA-256` khớp với mật khẩu hiện tại trong DB; (3) mật khẩu mới không được rỗng hoặc `NULL`. Sau đó mới băm mật khẩu mới và ghi đè vào DB.

###### 52. Tại sao mật khẩu không được lưu dưới dạng văn bản thuần mà phải băm bằng hàm băm một chiều ngay trong CSDL, và cách băm hiện tại có hạn chế gì về bảo mật nếu muốn nâng cấp?
- Lưu dạng băm một chiều (`SHA-256`) đảm bảo nếu dữ liệu bị lộ hoặc người quản trị xem trực tiếp bảng vẫn **không đọc ngược ra được mật khẩu gốc** của nhân viên.
- **Hạn chế nếu muốn nâng cấp:** Hàm băm `SHA-256` thuần tốc độ quá nhanh và chưa có **chuỗi muối riêng cho từng người dùng (per-user salt)** — hai người đặt cùng mật khẩu sẽ có chuỗi băm giống hệt nhau. Khi triển khai thực tế với backend, nên nâng cấp lên thuật toán băm chậm có salt như `bcrypt` hoặc `Argon2`.

###### 53. Tại sao các thao tác tạo Admin, tạo nhân viên, phân quyền và đăng nhập lại được đóng gói thành các thủ tục lưu trữ (Stored Procedure) ngay trong MySQL thay vì chỉ viết câu lệnh rời?
- Vì trong đồ án CSDL thuần (chưa cần dựng web server trung gian), Stored Procedure giúp **đóng gói toàn bộ quy tắc kiểm tra quyền Admin, kiểm tra dữ liệu hợp lệ, băm mật khẩu và thông báo lỗi nghiệp vụ ngay trên DB**.
- Bất kỳ công cụ kiểm thử nào (MySQL CLI, Workbench hay script test) chỉ cần gọi đúng một lệnh thủ tục là thực hiện trọn vẹn nghiệp vụ an toàn và nhất quán, không lo người thao tác bỏ qua bước kiểm tra quyền.

---

## Phần 3: Câu hỏi Xoáy sâu về Quan hệ Thực thể & Trường hợp Biên Quyền hạn (Nhiều Admin, Đa vai trò, Bẫy thiết kế)

###### 54. Hệ thống có thể tạo nhiều tài khoản Admin cùng lúc hay không? Phân tích sự khác nhau giữa cơ chế chặn ở bước khởi tạo Admin đầu tiên và bước Admin tạo hoặc phân quyền nhân viên?
- **Câu trả lời trung thực theo đúng DB hiện tại:** **Có thể tạo được nhiều Admin**, nhưng phải do chính Admin đầu tiên cấp quyền, chứ không tạo trùng bằng bước khởi tạo ban đầu được:
  - Ở thủ tục **khởi tạo Admin đầu tiên (`sp_bootstrap_admin`)**, hệ thống **chặn cứng**: đếm xem đã có tài khoản nào giữ vai trò Admin đang hoạt động chưa; nếu có rồi thì báo lỗi không cho tạo thêm.
  - Ở hai thủ tục **Admin tạo nhân viên (`sp_admin_create_employee`)** và **Admin phân quyền (`sp_admin_set_employee_role`)**, hệ thống chỉ kiểm tra người gọi phải là Admin và vai trò truyền vào có tồn tại trong bảng vai trò hay không — nên nếu Admin hiện tại cố tình truyền mã vai trò Admin khi tạo hoặc nâng cấp một nhân viên khác thì **vẫn tạo được thêm Admin thứ hai** (vì quan hệ giữa Vai trò và Nhân viên là `1–N`).

###### 55. Nếu giảng viên yêu cầu hệ thống tuyệt đối chỉ được tồn tại duy nhất một tài khoản Admin đang hoạt động trong mọi tình huống, cần bổ sung ràng buộc hoặc kiểm tra gì thêm ở tầng CSDL?
- Có thể siết chặt ở **hai tầng** để không ai lách được:
  1. **Tầng Stored Procedure:** Trong cả hai thủ tục tạo nhân viên và đổi vai trò nhân viên, bổ sung điều kiện từ chối nếu mã vai trò mới là `'role-admin'`.
  2. **Tầng bảng vật lý (chặn cả lệnh `INSERT`/`UPDATE` trực tiếp):** Tạo **Trigger** trước khi chèn/sửa trên bảng nhân viên kiểm tra nếu vai trò là Admin đang hoạt động mà hệ thống đã có sẵn 1 Admin khác thì báo lỗi `45000`; hoặc dùng cột sinh ảo kết hợp `UNIQUE` chỉ ép duy nhất khi tài khoản đang giữ vai trò Admin và chưa bị xóa mềm.

###### 56. Quy trình hiện tại đã chặn Admin tự khóa tài khoản của chính mình; vậy còn trường hợp Admin tự hạ vai trò của chính mình xuống nhân viên thường (làm mất sạch tài khoản Admin của hệ thống) thì CSDL hiện tại đã chặn chưa và cần xử lý thế nào?
- Trong thủ tục khóa tài khoản (`sp_admin_set_employee_status`) đã có dòng chặn Admin tự khóa chính mình; tuy nhiên trong thủ tục đổi vai trò (`sp_admin_set_employee_role`) hiện tại **chưa chặn** trường hợp Admin tự đổi vai trò của chính mình sang vai trò thấp hơn.
- **Cách xử lý chuẩn khi hoàn thiện:** Bổ sung kiểm tra: nếu mã người thực hiện trùng với mã người bị đổi và vai trò mới không còn là Admin (hoặc kiểm tra nếu đây là Admin đang hoạt động cuối cùng của hệ thống) thì báo lỗi từ chối, tránh tình trạng hệ thống không còn ai giữ quyền Admin.

###### 57. Phân biệt vai trò Admin và Quản lý trong thiết kế CSDL: Admin có quyền thực hiện các nghiệp vụ nhà hàng như duyệt hủy món, duyệt hoàn tiền, chốt ca hay không?
- **Về ý nghĩa phân quyền:** **Admin (`role-admin`)** là quản trị hệ thống (duy nhất Admin được tạo tài khoản, phân quyền, khóa/mở khóa nhân viên qua các thủ tục `sp_admin_*`); còn **Quản lý (`role-mgr`)** là quản lý vận hành nhà hàng (nhận ca, duyệt công, duyệt hủy/hoàn tiền, chốt ca).
- **Về mặt khóa ngoại trong DB:** Các cột người duyệt (`approved_by`, `closed_by`, `created_by`) ở các bảng chấm công, hủy món, hoàn tiền, nhập kho và kết ca đều tham chiếu chung tới bảng **Nhân viên (`user`)**. Do đó về mặt dữ liệu DB, Admin vẫn có thể đứng tên thực hiện hoặc duyệt các nghiệp vụ vận hành nếu cần (như trong kịch bản test E2E đã dùng tài khoản Admin duyệt công và chốt ca).

###### 58. Một nhân viên có thể đảm nhận nhiều vai trò cùng lúc (ví dụ vừa làm Thu ngân vừa kiêm Phục vụ hoặc Quản lý) trong thiết kế hiện tại không? Dựa vào quan hệ nào để trả lời và nếu muốn hỗ trợ đa vai trò phải sửa thiết kế ra sao?
- **Hiện tại là KHÔNG**, vì giữa **Vai trò** và **Nhân viên** đang thiết kế là **quan hệ 1–N** (trên bảng Nhân viên chỉ có đúng một cột khóa ngoại đơn `user_role`), nên tại một thời điểm mỗi nhân viên chỉ gắn được với tối đa 1 vai trò chính.
- **Nếu muốn hỗ trợ 1 nhân viên kiêm nhiều vai trò:** Đổi quan hệ `1–N` sang **N–N** bằng cách bỏ cột `user_role` trên bảng Nhân viên và tạo thêm bảng trung gian **Phân quyền nhân viên (`user_user_role`)** gồm hai khóa ngoại trỏ về Nhân viên và Vai trò (kèm `UNIQUE` cho cặp khóa).

###### 59. Có thể tạo tài khoản nhân viên mà chưa gán vai trò hoặc chưa gán ca làm được không? Giải thích sự khác nhau giữa mức ràng buộc trên bảng vật lý và mức kiểm tra trong thủ tục tạo nhân viên?
- **Ở mức bảng vật lý:** Cả cột vai trò (`user_role`) và cột ca làm (`user_shift`) đều cho phép giá trị **`NULL`** (vì dùng chế độ `ON DELETE SET NULL`), nên chèn trực tiếp bằng lệnh `INSERT` hoàn toàn có thể để trống cả hai.
- **Ở mức thủ tục nghiệp vụ (`sp_admin_create_employee`):** Thủ tục **bắt buộc vai trò phải tồn tại** và chưa bị xóa mềm (không cho gán vai trò bừa hoặc để trống qua đường này), còn **ca làm (`p_shift_id`) có thể để `NULL`** (như tài khoản Admin trong dữ liệu mẫu có `user_shift = NULL` vì không trực theo ca cố định).

###### 60. Trong toàn bộ 33 bảng có tồn tại quan hệ 1–1 thuần túy hay quan hệ 3 ngôi nào không? Nếu giảng viên yêu cầu phân tích một tình huống có thể tách thành 1–1 hoặc 3 ngôi thì bạn giải thích thế nào?
- **Trong 33 bảng cài đặt vật lý hiện tại: không giữ quan hệ 1–1 tách bảng nào và không có quan hệ 3 ngôi thuần túy nào.**
- **Giải thích:**
  - Các cặp 1–1 tự nhiên (Tài khoản ↔ Hồ sơ nhân viên; Bàn ăn ↔ Mã QR bàn) đã được **chủ động gộp chung vào một bảng** kèm ràng buộc `UNIQUE` để giảm phép nối không cần thiết; nếu muốn tách 1–1 cho thầy cô xem, có thể tách bảng Hồ sơ nhân sự mở rộng (CCCD, tài khoản ngân hàng, lương) nối 1–1 (PK đồng thời là FK, hoặc FK có `UNIQUE`) với bảng Tài khoản đăng nhập.
  - Mọi quan hệ nhiều chiều đều đã chuẩn hóa bằng thực thể trung gian nối các nhánh 1–N (ví dụ nếu gắn **Lịch phân ca** vừa nối Nhân viên, Ca làm chuẩn, vừa nối Khu vực/Tầng phụ trách thì thực thể trung gian đó chính là cách cài đặt của mối kết hợp 3 ngôi `Nhân viên – Ca làm – Tầng`).

###### 61. Giữa Nhân viên và Ca làm chuẩn có tới hai đường liên kết (một đường nối 1–N trực tiếp cho ca mặc định, một đường nối N–N qua lịch phân ca theo ngày); thiết kế như vậy có bị dư thừa quan hệ không?
- **Không dư thừa**, vì hai đường liên kết phục vụ **hai thời điểm và mục đích khác nhau**:
  - Đường nối trực tiếp `1–N` trên hồ sơ nhân viên lưu **ca làm việc cố định mặc định** (dùng để tham chiếu nhanh hoặc gợi ý khi xếp lịch hàng tuần).
  - Đường nối `N–N` qua **Lịch phân ca theo ngày** lưu **lịch phân công thực tế từng ngày** (hỗ trợ nhân viên đổi ca, tăng ca hoặc làm ca khác vào cuối tuần mà không làm mất thông tin ca mặc định gốc).

###### 62. Giữa Bàn ăn và Đơn hàng là quan hệ 1–N hay 1–1? Tại sao không đặt 1–1, và tại cùng một thời điểm một bàn ăn có thể có từ hai đơn hàng đang mở (`open`) trở lên không?
- Đây là **quan hệ 1–N**: một bàn ăn phục vụ rất nhiều đơn hàng qua các lượt khách trong ngày và qua nhiều tháng; nếu đặt `1–1` thì mỗi bàn chỉ bán được đúng 1 hóa đơn trong suốt vòng đời.
- **Tại cùng một thời điểm có thể mở từ 2 đơn trở lên trên cùng 1 bàn không:** **Có thể**, vì bảng Đơn hàng không đặt ràng buộc `UNIQUE` trên cột bàn ăn. Điều này thậm chí rất hữu ích khi **hai nhóm khách ghép chung một bàn lớn và yêu cầu tách thành 2 hóa đơn riêng**; còn nếu nghiệp vụ quán chỉ cho 1 bàn tối đa 1 đơn mở tại một thời điểm thì kiểm soát điều kiện đó ở tầng ứng dụng hoặc Trigger.

###### 63. Tại sao trên Đơn hàng đã có khóa ngoại nhân viên mở đơn, nhưng trên Dòng món trong đơn lại tiếp tục có khóa ngoại người gọi món — hai quan hệ này có dư thừa không?
- **Không dư thừa.** Trên thực tế vận hành nhà hàng, bạn phục vụ A có thể là người nhận khách và **mở đơn ban đầu** (`order.user`), nhưng trong bữa ăn khách vẫy bạn phục vụ B đứng gần đó gọi thêm nước hoặc tráng miệng (`order_item.created_by`).
- Lưu riêng người gọi trên từng dòng món giúp truy vết chính xác ai đã bấm gọi (hoặc gọi nhầm) món nào trong một bàn ăn kéo dài.

###### 64. Tại sao Trạm bếp nối 1–N với Món ăn, rồi Trạm bếp lại nối tiếp 1–N trực tiếp với Dòng món trong đơn hàng — cấu trúc tạo thành tam giác quan hệ này có vi phạm chuẩn 3NF không?
- **Không vi phạm chuẩn 3NF**, bởi vì hai cột trạm bếp này không phải lúc nào cũng giống hệt nhau:
  - Trạm bếp trên **Món ăn** là **cấu hình mặc định** của món đó trong thực đơn.
  - Trạm bếp trên **Dòng món trong đơn** là **trạm bếp thực tế nhận nấu** dòng món đó tại thời điểm phục vụ (giúp giữ lịch sử nếu sau này món ăn đổi sang trạm bếp khác, cho phép điều phối linh hoạt sang bếp phụ khi quá tải, và tối ưu tốc độ lọc màn hình KDS).

###### 65. Tương tự, Phiếu hủy món và Phiếu hoàn tiền đều có khóa ngoại trỏ trực tiếp tới cả Đơn hàng lẫn Dòng món trong đơn tạo thành tam giác quan hệ — có bị dư thừa không và vì sao phải giữ cả hai?
- **Không dư thừa và bắt buộc phải giữ cả hai**, vì cột khóa ngoại trỏ tới **Dòng món** trên cả hai bảng này đều **cho phép `NULL`**.
- Khi khách **hủy cả đơn hàng** hoặc **hoàn tiền toàn bộ đơn** (không chỉ đích danh 1 dòng món nào), cột dòng món bị `NULL` — nếu không có khóa ngoại trỏ trực tiếp tới **Đơn hàng** thì phiếu hủy/phiếu hoàn sẽ trở thành mồ côi, không biết thuộc đơn hàng nào. Ngoài ra, giữ khóa ngoại tới Đơn hàng giúp tổng hợp tiền hoàn theo từng đơn hàng nhanh hơn nhiều.

###### 66. Tại sao bảng Tùy chọn của dòng món (thực chất là bảng nối N–N giữa Dòng món và Tùy chọn) lại không đặt ràng buộc duy nhất cho cặp hai khóa ngoại như các bảng N–N khác (Công thức món, Món trong thực đơn)?
- Vì trong thực tế gọi món, cùng một dòng món ăn có thể **chọn lặp lại cùng một tùy chọn nhiều lần** (ví dụ gọi 1 tô Phở nhưng khách muốn thêm "2 phần Trứng chần" hoặc "gấp đôi Topping thịt bò").
- Nếu đặt `UNIQUE(order_item, modifier)` như các bảng danh mục công thức hay thực đơn thì hệ thống sẽ báo lỗi không cho chọn thêm phần thứ hai cùng loại topping trên một dòng món. Vì vậy bỏ ràng buộc `UNIQUE` cặp khóa ở bảng này là hoàn toàn hợp lý với nghiệp vụ.

###### 67. Hiện tại một Món ăn chỉ thuộc đúng một Danh mục (quan hệ 1–N); nếu nhà hàng muốn một món vừa nằm ở danh mục "Món chính" vừa nằm ở danh mục "Món đặc biệt / Bán chạy" thì cần thay đổi quan hệ như thế nào?
- Cần chuyển quan hệ giữa **Danh mục** và **Món ăn** từ `1–N` sang **N–N**: bỏ cột khóa ngoại danh mục trên bảng Món ăn và tạo thêm một **bảng trung gian (Món ăn – Danh mục)** gồm 2 khóa ngoại trỏ về Món ăn và Danh mục (kèm `UNIQUE` cặp khóa và có thể thêm cột đánh dấu danh mục chính).

###### 68. Trong nhóm Kho, Nguyên liệu và Công thức định lượng món ăn có liên kết trực tiếp; vậy khi bán một món ăn trên Đơn hàng, tồn kho nguyên liệu có tự động bị trừ ngay không? Giải thích ý tưởng tách bạch giữa định lượng và xuất kho thực tế?
- **Trong DB thuần hiện tại: chưa tự động trừ ngay khi bán đơn hàng**, vì thiết kế tách rõ hai luồng:
  - **Công thức định lượng (`menu_item_recipe`)** dùng để tính giá vốn/chi phí ước tính cho từng món (Q10) và đối chiếu mức tiêu hao lý thuyết cuối ngày.
  - **Phiếu xuất kho (`inventory_issue`)** dùng để ghi nhận lượng xuất thực tế cho từng trạm bếp theo ca/ngày (ví dụ sáng đầu bếp nhận 1.5 kg thịt bò, 4 kg bánh phở nấu chung cả nồi nước dùng chứ không cân từng lát khi ra từng bát).
- Nếu muốn trừ kho tự động từng bát (thích hợp cho quầy pha chế trà sữa/cà phê định lượng chính xác), có thể bổ sung Trigger hoặc Stored Procedure sau khi dòng món chuyển sang `served` để nhân `số lượng × định lượng` và trừ vào tồn kho.

###### 69. Tại sao giữa Kết ca cuối ngày với Đơn hàng và Giao dịch thanh toán lại không có đường khóa ngoại trực tiếp nối với nhau trên sơ đồ? Nếu muốn gắn chặt mỗi giao dịch vào đúng một phiên kết ca thì cần bổ sung quan hệ gì?
- Hiện tại bảng Kết ca cuối ngày đóng vai trò là **phiếu tổng hợp theo khung thời gian (`date_from` – `date_to`)**, không nối khóa ngoại trực tiếp tới từng đơn hàng để bảng đơn hàng và thanh toán giữ được tính gọn nhẹ (không phụ thuộc phải có phiếu kết ca mở sẵn mới bán được hàng).
- Nếu muốn gắn chặt 1–1 mỗi hóa đơn/giao dịch vào đúng một ca làm việc của thu ngân (để không bị sót hoặc trùng hóa đơn giữa 2 ca chuyển giao), chỉ cần thêm một khóa ngoại tùy chọn `day_closing_id` trên bảng **Giao dịch thanh toán** (hoặc **Đơn hàng**) trỏ về **Kết ca cuối ngày**.

###### 70. Nếu một nguyên liệu cần quy đổi đơn vị tính theo tỷ lệ khác nhau cho từng mặt hàng (ví dụ 1 thùng sữa 24 hộp nhưng 1 thùng nước ngọt 12 chai), thiết kế bảng đơn vị tính hiện tại đáp ứng được đến đâu và cần đổi sang quan hệ gì để xử lý tổng quát?
- Thiết kế hiện tại đặt hệ số quy đổi `base_factor` cố định trên bảng **Đơn vị tính** (phù hợp tuyệt đối cho các đơn vị vật lý chuẩn toàn cầu như `kg` = `1000 g`, `lít` = `1000 ml`).
- Tuy nhiên với các đơn vị đóng gói đặc thù thay đổi theo từng mặt hàng (thùng 24 hộp vs thùng 12 chai), `base_factor` cố định sẽ không dùng chung được. Để mở rộng tổng quát, cần thêm bảng **Quy đổi đơn vị theo nguyên liệu** (`item_uom_conversion`: nối `N–N` giữa Nguyên liệu và Đơn vị tính kèm hệ số quy đổi riêng cho từng mặt hàng).

###### 71. Khi một nhà hàng mở rộng thành chuỗi nhiều chi nhánh, các thực thể nào hiện tại có thể dùng chung cho cả chuỗi và cần bổ sung thực thể, quan hệ gì để tách bạch bàn ăn, nhân sự, đơn hàng và tồn kho theo từng chi nhánh?
- **Có thể dùng chung toàn chuỗi:** Vai trò, Danh mục món, Món ăn gốc, Nhóm tùy chọn/Tùy chọn, Công thức định lượng, Danh mục kho, Đơn vị tính, Hình thức thanh toán, Loại đơn hàng.
- **Cần thêm bảng Chi nhánh (`branch`)** và gắn khóa ngoại `branch_id` vào các bảng vận hành riêng tại điểm bán: **Nhân viên** (và lịch phân ca/chấm công), **Khu vực/Tầng** (kéo theo bàn ăn), **Trạm bếp**, **Đơn hàng**, **Tồn kho chi nhánh** (tách số lượng tồn của từng nguyên liệu theo từng chi nhánh bằng bảng nối `branch_inventory`), **Phiếu nhập/xuất kho** và **Kết ca cuối ngày**.

---

## Phần 4: Nhân sự, Phân ca & Chấm công (Test 4.1 & Q12)

###### 72. Giữa nhân viên và ca làm chuẩn có mối quan hệ gì, và tại sao phải tách thêm một bảng lịch phân ca theo ngày?
- Về bản chất vận hành, một nhân viên có thể làm nhiều ca theo từng ngày khác nhau và một ca làm có nhiều nhân viên cùng trực — đây là **quan hệ nhiều – nhiều (N–N)**.
- Vì vậy, phải tách thành bảng trung gian **lịch phân ca theo ngày** để gắn thêm ngày làm việc cụ thể, thời điểm bắt đầu/kết thúc thực tế của ngày hôm đó, trạng thái ca (đã xếp lịch, hoàn thành) và ghi chú công việc.

###### 73. Sự khác nhau về mặt nghiệp vụ giữa "ca làm mặc định" lưu trên hồ sơ nhân viên và "lịch phân ca theo ngày" là gì?
- **Ca làm mặc định** trên hồ sơ nhân viên chỉ cho biết khung ca cố định thông thường của nhân viên đó (dùng để gợi ý khi xếp lịch nhanh).
- **Lịch phân ca theo ngày** là lịch làm việc thực tế phát sinh từng ngày (hỗ trợ nhân viên đổi ca, làm thay ca cho đồng nghiệp, hoặc làm tăng ca sang khung giờ khác). Nhờ tách ra, việc đổi ca hôm nay không làm sai lệch lịch sử các ngày trước.

###### 74. Làm thế nào để thiết kế ca làm chuẩn hỗ trợ được các ca làm việc qua đêm (bắt đầu tối hôm nay và kết thúc vào sáng hôm sau)?
- Trong bảng ca làm chuẩn, ngoài giờ bắt đầu (`start_time`) và giờ kết thúc (`end_time`), thiết kế bổ sung thêm một **cờ logic đánh dấu ca qua ngày hôm sau (`ends_next_day`)**.
- Khi giờ kết thúc nhỏ hơn giờ bắt đầu (ví dụ ca đêm 22:00 đến 06:00), cờ này bật lên (`1`) để hệ thống hiểu giờ kết thúc thuộc ngày `work_date + 1` khi sinh lịch phân ca và tính công.

###### 75. Bảng chấm công thực tế liên kết với những thực thể nào trong nhóm nhân sự và mỗi mối liên kết đó mang ý nghĩa gì?
- Liên kết tới **3 đầu mối**:
  1. **Nhân viên (bắt buộc):** xác định ai là người chấm công.
  2. **Lịch phân ca theo ngày (tùy chọn):** đối chiếu xem lượt chấm công này thuộc ca làm nào đã xếp để tính số phút đi muộn hay về sớm.
  3. **Nhân viên duyệt (tùy chọn):** ghi nhận người quản lý/Admin đã kiểm tra và phê duyệt bảng công đó.

###### 76. Trong bảng chấm công có tới hai khóa ngoại cùng trỏ về thực thể nhân viên (người chấm công và người duyệt), hãy giải thích ý nghĩa của từng khóa ngoại này?
- Khóa ngoại **người chấm công** xác định đối tượng thực hiện ca làm việc (nhân viên phục vụ, thu ngân, đầu bếp).
- Khóa ngoại **người duyệt** xác định cấp quản lý chịu trách nhiệm xác nhận dữ liệu chấm công (ví dụ duyệt lý do đi muộn 10 phút do kẹt xe). Hai khóa ngoại tách biệt giúp truy vết minh bạch ai làm và ai duyệt trên cùng một bảng nhân sự.

###### 77. Khi nhân viên đi làm tăng ca đột xuất mà chưa có lịch phân ca trước đó, thiết kế CSDL hiện tại có cho phép chấm công không và bằng cách nào?
- **Có cho phép**, vì khóa ngoại nối từ bảng chấm công sang lịch phân ca được thiết kế **cho phép giá trị rỗng (`NULL`)**.
- Khi nhân viên đi làm đột xuất không có lịch xếp trước, hệ thống vẫn tạo được bản ghi chấm công gắn với nhân viên và ghi nhận giờ vào/ra bình thường, còn liên kết tới lịch phân ca để trống.

###### 78. Để thống kê chấm công, đi muộn của nhân viên kèm họ tên, vai trò và tên ca làm (như câu truy vấn báo cáo Q12), cần kết nối qua những thực thể nào và theo thứ tự ra sao?
- Xuất phát từ bảng **Chấm công** (làm trung tâm vì chứa giờ vào/ra và số phút đi muộn), nối sang:
  1. **Nhân viên** để lấy mã nhân viên và ghép họ tên.
  2. Từ Nhân viên nối tiếp sang **Vai trò** để biết chức vụ.
  3. Từ Chấm công nối sang **Lịch phân ca theo ngày**, rồi từ Lịch phân ca nối tiếp sang **Ca làm chuẩn** để lấy tên ca (Ca sáng, Ca chiều...).
- Kết quả sắp xếp theo thời gian vào ca để theo dõi theo trình tự thời gian.

###### 79. Trong câu truy vấn thống kê chấm công, tại sao nên dùng phép nối giữ bên trái (`LEFT JOIN`) khi nối sang bảng vai trò, lịch phân ca và ca làm chuẩn thay vì nối trong (`INNER JOIN`)?
- Vì các liên kết tới vai trò hay lịch phân ca đều có thể để trống (`NULL`) trong thực tế (ví dụ nhân viên làm tăng ca đột xuất không có lịch phân ca, hoặc chưa gán vai trò).
- Nếu dùng `INNER JOIN`, toàn bộ các dòng chấm công hợp lệ nhưng thiếu lịch phân ca sẽ bị loại mất khỏi báo cáo công. Dùng `LEFT JOIN` đảm bảo không bị sót bất kỳ lượt chấm công nào của nhân viên.

###### 80. Làm thế nào để viết truy vấn tìm số lượng nhân viên có họ bắt đầu bằng một chữ cái cụ thể hoặc tên chứa một từ khóa nhất định mà không tính nhân viên đã nghỉ?
- Truy vấn trực tiếp trên bảng nhân viên, dùng toán tử **so khớp mẫu chuỗi (`LIKE`)** trên cột họ hoặc tên (chuyển về chữ thường trước nếu cần tìm không phân biệt hoa thường), kết hợp điều kiện lọc **chưa bị xóa mềm** (và đang hoạt động nếu cần), rồi dùng hàm đếm tổng số dòng phù hợp.

###### 81. Làm thế nào để đếm số lượng nhân viên theo từng vai trò (kể cả những vai trò mới tạo nhưng chưa có nhân viên nào đảm nhận)?
- Xuất phát từ bảng **Vai trò** làm gốc, dùng phép nối giữ bên trái (`LEFT JOIN`) sang bảng **Nhân viên** (đặt điều kiện chưa xóa mềm của nhân viên ngay trong điều kiện nối).
- Sau đó gom nhóm theo từng vai trò và **đếm theo mã định danh của nhân viên** (chú ý không đếm `*`, vì đếm `*` sẽ ra `1` cho cả vai trò chưa có ai, còn đếm theo mã nhân viên sẽ trả về đúng `0`).

###### 82. Làm thế nào để viết truy vấn đếm số lần đi muộn và tính tổng số phút đi muộn của từng nhân viên trong một ngày hoặc một tháng cụ thể?
- Từ bảng **Chấm công** nối sang **Nhân viên**, lọc khoảng thời gian theo ngày hoặc tháng trên cột giờ vào ca (nên dùng dạng lớn hơn hoặc bằng đầu ngày và nhỏ hơn đầu ngày kế tiếp để tận dụng được chỉ mục thời gian) kết hợp điều kiện số phút đi muộn lớn hơn 0.
- Sau đó gom nhóm theo từng nhân viên, dùng hàm đếm số lượt chấm công và hàm cộng tổng số phút đi muộn.

###### 83. Làm thế nào để tính tổng thời lượng làm việc thực tế (tính bằng giờ hoặc phút) của từng nhân viên từ dữ liệu chấm công, kể cả khi gặp ca làm qua đêm?
- Vì trên bảng chấm công, cả giờ vào (`clock_in`) và giờ ra (`clock_out`) đều lưu đầy đủ **ngày + giờ** chứ không chỉ lưu giờ riêng lẻ, nên ca qua đêm đã tự động mang ngày hôm sau ở giờ ra.
- Do đó, chỉ cần dùng hàm tính hiệu thời gian theo phút giữa giờ ra và giờ vào (ví dụ `TIMESTAMPDIFF`), rồi gom nhóm theo nhân viên và cộng tổng lại (có thể chia 60 để ra số giờ).

###### 84. Nếu một nhân viên vừa vào ca và chưa chấm công ra (giờ ra đang để trống `NULL`), câu truy vấn thống kê giờ làm việc cần xử lý thế nào để không bị lỗi hoặc sai lệch kết quả?
- Nếu để giờ ra là `NULL`, phép trừ thời gian sẽ ra `NULL`. Tùy mục đích báo cáo sẽ xử lý theo một trong hai hướng:
  - **Chỉ tính các ca đã hoàn tất:** lọc điều kiện giờ ra khác `NULL` (hoặc trạng thái đã đóng/đã duyệt) để không lẫn ca đang làm dở.
  - **Tính tạm đến thời điểm hiện tại:** dùng hàm thay thế giá trị rỗng `COALESCE(giờ_ra, thời_điểm_hiện_tại)` để ước tính số giờ nhân viên đã làm tính tới lúc xem báo cáo.

###### 85. Làm thế nào để tìm ra những nhân viên đã được phân ca trong một ngày nhưng lại không có dữ liệu chấm công tương ứng?
- Xuất phát từ bảng **Lịch phân ca** lọc đúng ngày cần kiểm tra (nối sang Nhân viên và Ca làm để hiển thị tên), sau đó dùng **`LEFT JOIN` sang bảng Chấm công** theo mã lịch phân ca rồi lọc những dòng có mã chấm công bị rỗng (`IS NULL`) — hoặc dùng toán tử **`NOT EXISTS`** kiểm tra không có bản ghi chấm công nào khớp với lịch phân ca đó.

---

## Phần 5: Khu vực, Bàn ăn & Loại đơn hàng (Test 4.2 & Q3)

###### 86. Mối quan hệ giữa khu vực (tầng) và bàn ăn là quan hệ gì, và tại sao khi xóa một tầng lại cần cơ chế chặn nếu tầng đó vẫn còn bàn ăn?
- Đây là **quan hệ 1–N**: một tầng/khu vực có nhiều bàn ăn, mỗi bàn ăn thuộc về đúng một tầng.
- Khi xóa tầng đặt chế độ **cấm xóa (`RESTRICT`)** nếu còn bàn thuộc tầng đó, vì nếu cho phép xóa ngang tầng hoặc xóa theo chuỗi cả bàn ăn sẽ làm mất vị trí bàn hoặc ảnh hưởng trực tiếp đến sơ đồ bàn đang phục vụ khách. Muốn xóa tầng thì phải dọn/chuyển hết bàn sang tầng khác hoặc dùng xóa mềm.

###### 87. Làm thế nào để hệ thống hỗ trợ khách hàng quét mã QR tại bàn để gọi món và đảm bảo không có hai bàn nào bị trùng mã QR?
- Mỗi bàn ăn được gắn một thuộc tính mã định danh QR riêng (`qr_token`) và được bảo vệ bằng **ràng buộc duy nhất (`UNIQUE KEY`)** ngay trên bảng bàn ăn.
- Khi khách quét mã QR ở bàn, ứng dụng gửi mã này lên hệ thống để tra cứu chính xác 1 bàn duy nhất thuộc tầng nào, sức chứa bao nhiêu và mở đơn cho đúng bàn đó.

###### 88. Ý nghĩa của bảng loại đơn hàng (Tại bàn, Mang đi, Giao hàng) là gì và tại sao trên đó lại có cờ cho phép hay không cho phép tính phí phục vụ?
- Bảng loại đơn hàng dùng để phân loại hình thức phục vụ (tại chỗ, mang về, giao tận nơi), phục vụ thống kê doanh thu theo kênh bán và điều phối quy trình (đơn mang đi/giao hàng cần đóng hộp, không cần bàn).
- Cờ cho phép tính phí phục vụ giúp **tự động hóa quy tắc tính phí theo loại hình**: khách ăn tại bàn được phục vụ tại chỗ nên có thể thu phí phục vụ (`1`), còn khách mang đi hoặc giao hàng thì không áp dụng phí này (`0`).

###### 89. Trong trường hợp khách đặt đơn mang đi hoặc giao hàng thì thông tin bàn ăn trên đơn hàng được xử lý như thế nào trong CSDL?
- Khóa ngoại trỏ từ đơn hàng về bàn ăn được thiết kế **cho phép rỗng (`NULL`)**.
- Với đơn mang đi hoặc giao hàng, cột bàn ăn để `NULL`, còn cột loại đơn hàng vẫn trỏ tới "Mang đi" hoặc "Giao hàng". Khi hiển thị hóa đơn (như Q4), ta dùng hàm `COALESCE(tên_bàn, tên_loại_đơn)` để hóa đơn luôn hiện thông tin vị trí hoặc hình thức phục vụ rõ ràng.

###### 90. Làm thế nào để truy vấn hiển thị sơ đồ bàn theo từng tầng và trạng thái hiện tại đúng theo thứ tự ưu tiên hiển thị (như Q3)?
- Nối bảng **Bàn ăn** với bảng **Khu vực/Tầng**, lọc các bàn chưa bị xóa mềm (`deleted_at IS NULL`) và sắp xếp theo hai cấp độ: **thứ tự ưu tiên của tầng trước, rồi đến thứ tự ưu tiên của bàn**.
- Phương pháp này giúp giao diện thu ngân/phục vụ luôn hiển thị đúng bố cục từng tầng từ thấp lên cao và từng bàn theo đúng vị trí sắp đặt trong quán.

###### 91. Làm thế nào để viết truy vấn tìm tất cả các bàn đang trống ở một khu vực cụ thể (ví dụ Tầng 1) có đủ sức chứa cho một đoàn khách gồm 6 người?
- Nối bảng **Bàn ăn** với **Khu vực/Tầng**, đặt đồng thời các điều kiện lọc: tên hoặc mã khu vực thuộc Tầng 1, trạng thái bàn là đang trống (`available`), sức chứa lớn hơn hoặc bằng 6 và bàn chưa bị xóa mềm, sắp xếp tăng dần theo sức chứa hoặc độ ưu tiên để ưu tiên chọn bàn vừa khít cho đoàn khách.

###### 92. Làm thế nào để thống kê số lượng bàn theo từng trạng thái (trống, đang có khách, đã đặt trước) tại mỗi khu vực/tầng?
- Nối bảng **Khu vực/Tầng** (bên trái) sang **Bàn ăn** (chưa xóa mềm), gom nhóm theo từng tầng rồi dùng kỹ thuật **đếm có điều kiện (`SUM(CASE WHEN trạng_thái = ... THEN 1 ELSE 0 END)`)** cho từng cột trạng thái (hoặc gom nhóm theo cặp `(tầng, trạng_thái)` rồi dùng `COUNT`). Cách đếm có điều kiện bằng `CASE WHEN` giúp trình bày gọn thành một bảng tổng hợp ngang theo từng tầng.

###### 93. Làm thế nào để truy vấn từ một mã QR khách hàng vừa quét để biết được tên bàn, tầng và liệu bàn đó có đang còn hoạt động hay đã bị xóa mềm?
- Truy vấn trên bảng **Bàn ăn** nối sang **Khu vực/Tầng**, lọc chính xác theo giá trị `qr_token` vừa quét (nhờ có `UNIQUE KEY` nên tìm cực nhanh).
- Kết hợp kiểm tra điều kiện chưa bị xóa mềm ở cả bàn ăn và tầng; nếu không trả về dòng nào thì hệ thống báo mã QR không hợp lệ hoặc bàn tạm ngưng sử dụng.

###### 94. Làm thế nào để tìm những bàn ăn chưa từng có đơn hàng nào được mở trên bàn đó?
- Xuất phát từ bảng **Bàn ăn** (lọc bàn chưa xóa mềm), nối giữ bên trái (`LEFT JOIN`) sang bảng **Đơn hàng**, rồi lọc những dòng có mã đơn hàng bên phải bị rỗng (`IS NULL`) — hoặc dùng điều kiện **`NOT EXISTS`** kiểm tra không có đơn hàng nào tham chiếu tới bàn đó.

---

## Phần 6: Thực đơn, Danh mục, Món ăn & Giá theo khung giờ (Test 4.2, Q1 & Q2)

###### 95. Làm thế nào để thiết kế hệ thống danh mục món ăn có cấu trúc phân cấp cha – con (nhiều tầng danh mục) chỉ trong một bảng duy nhất?
- Sử dụng **quan hệ đệ quy (tự tham chiếu)** bằng cách thêm một cột lưu mã danh mục cha (`parent`) ngay trên chính bảng Danh mục và tạo khóa ngoại trỏ về khóa chính của chính bảng đó.
- Danh mục cấp cao nhất (như Món ăn, Đồ uống) để cột cha là `NULL`; các danh mục con (như Khai vị, Món chính) điền cột cha bằng mã của danh mục "Món ăn". Thiết kế này hỗ trợ cây danh mục nhiều cấp linh hoạt mà không cần tạo nhiều bảng tách rời.

###### 96. Khi xóa mềm hoặc xóa hẳn một danh mục cha trong cấu trúc danh mục đệ quy, điều gì sẽ xảy ra với các danh mục con và món ăn thuộc danh mục đó theo thiết kế khóa ngoại hiện tại?
- **Nếu xóa cứng bản ghi cha:** Vì cả khóa ngoại tự tham chiếu trên danh mục và khóa ngoại từ món ăn về danh mục đều đặt chế độ **`ON DELETE SET NULL`**, các danh mục con sẽ tự động trở thành danh mục gốc (`parent = NULL`) và các món ăn không bị xóa theo mà chỉ tạm trống danh mục, bảo toàn lịch sử.
- **Nếu xóa mềm:** Dữ liệu cha vẫn còn trong bảng nên liên kết khóa ngoại không bị gãy; tuy nhiên các câu truy vấn hiển thị cần lọc thêm điều kiện chưa xóa mềm ở cả danh mục cha lẫn con.

###### 97. Làm thế nào để viết truy vấn lấy danh sách các danh mục con trực thuộc một danh mục cha cụ thể, hoặc hiển thị mỗi danh mục kèm tên danh mục cha của nó?
- Để lấy con của một danh mục cụ thể: chỉ cần lọc trực tiếp trên bảng Danh mục với điều kiện cột cha bằng mã (hoặc nối tự thân theo tên) danh mục cha đó.
- Để hiển thị mỗi danh mục kèm tên danh mục cha: dùng kỹ thuật **tự nối (`SELF JOIN` dạng `LEFT JOIN`)** — coi bảng danh mục làm 2 bí danh là `con` và `cha`, nối `con.parent = cha.id`. Dùng `LEFT JOIN` để các danh mục gốc (không có cha) vẫn hiển thị bình thường với tên cha là rỗng.

###### 98. Giữa món ăn với danh mục món và trạm bếp có những mối quan hệ nào? Tại sao một món ăn lại cần gắn với trạm bếp ngay từ danh mục gốc?
- Cả hai đều là **quan hệ 1–N**: một danh mục chứa nhiều món ăn; một trạm bếp (Bếp nóng, Bếp lạnh, Quầy pha chế) phụ trách chế biến nhiều món ăn.
- Gắn sẵn trạm bếp mặc định ngay trên món ăn gốc giúp khi nhân viên vừa bấm gọi món, hệ thống **tự động định tuyến dòng món đó xuống đúng màn hình KDS của bếp/bar tương ứng** mà nhân viên không phải chọn tay thủ công cho từng món.

###### 99. Tại sao hình ảnh món ăn trong CSDL chỉ lưu đường dẫn chuỗi ký tự thay vì lưu trực tiếp dữ liệu nhị phân của tệp ảnh?
- Lưu tệp ảnh nhị phân (`BLOB`) trực tiếp trong DB sẽ làm kích thước CSDL phình to nhanh chóng, tốn bộ nhớ đệm, làm chậm sao lưu/khôi phục và gây nghẽn băng thông kết nối DB.
- Lưu đường dẫn tương đối hoặc URL (`image_url`) giúp bảng món ăn nhẹ, truy vấn danh sách thực đơn cực nhanh, còn tệp ảnh được lưu trên hệ thống tệp hoặc CDN để trình duyệt/ứng dụng tải trực tiếp.

###### 100. Làm thế nào để truy vấn danh sách món ăn kèm danh mục, trạm bếp và tính lợi nhuận gộp dự kiến trên mỗi món (như Q1)?
- Xuất phát từ bảng **Món ăn**, nối giữ bên trái (`LEFT JOIN`) sang **Danh mục** và **Trạm bếp** để lấy tên danh mục, tên trạm bếp.
- Lọc các món chưa bị xóa mềm, tính cột dẫn xuất lợi nhuận gộp dự kiến bằng biểu thức **`giá bán - giá vốn`**, và sắp xếp theo thứ tự ưu tiên của danh mục rồi đến thứ tự ưu tiên của món ăn.

###### 101. Trong câu truy vấn liệt kê món ăn kèm danh mục và trạm bếp, tại sao lại dùng phép nối giữ bên trái (`LEFT JOIN`) thay vì nối trong (`INNER JOIN`)?
- Vì trên thiết kế bảng món ăn, cả hai khóa ngoại danh mục và trạm bếp đều cho phép giá trị `NULL` (phòng trường hợp món mới tạo tạm chưa phân loại hoặc danh mục cũ bị xóa khiến giá trị về `NULL`).
- Dùng `LEFT JOIN` đảm bảo danh sách thực đơn không bao giờ bị mất món oan khi thiếu danh mục hoặc trạm bếp.

###### 102. Làm thế nào để tìm tất cả các món ăn thuộc một danh mục nhất định có giá bán nằm trong một khoảng cho trước?
- Nối bảng **Món ăn** với **Danh mục**, lọc chính xác tên danh mục (hoặc bao gồm cả danh mục con nếu cần), dùng toán tử **`BETWEEN giá_thấp AND giá_cao`** trên cột giá bán và kèm điều kiện món chưa bị xóa mềm.

###### 103. Làm thế nào để cập nhật tăng hoặc giảm giá bán hàng loạt theo phần trăm cho toàn bộ các món thuộc một danh mục cụ thể (ví dụ tăng 10% cho Đồ uống)?
- Thực hiện câu lệnh cập nhật kết hợp phép nối (`UPDATE ... JOIN`) giữa bảng **Món ăn** và bảng **Danh mục** để lọc đúng tên danh mục (và điều kiện chưa xóa mềm), rồi gán lại cột giá bán bằng giá hiện tại nhân với hệ số tương ứng (ví dụ `1.1`). Nên bọc trong Transaction và kiểm tra lại bằng câu `SELECT` trước khi chạy.

###### 104. Tại sao không gán trực tiếp khung giờ bán vào từng món ăn mà lại tạo một bảng thực đơn theo khung giờ rồi nối với món ăn bằng quan hệ nhiều – nhiều?
- Vì một món ăn có thể xuất hiện trong nhiều khung giờ thực đơn khác nhau với **mức giá khác nhau** (ví dụ Phở bò nằm trong "Thực đơn Trưa ưu đãi" giá 70.000 và nằm trong "Thực đơn Cả ngày" giá 75.000).
- Nếu gắn khung giờ trực tiếp trên món ăn thì một món chỉ có 1 khung giờ và 1 giá duy nhất. Tách bảng Thực đơn riêng và nối N–N qua bảng trung gian giúp linh hoạt thiết lập nhiều thực đơn theo mùa, theo buổi với giá riêng biệt mà không phải nhân bản món ăn.

###### 105. Trong bảng trung gian giữa thực đơn và món ăn, tại sao phải đặt ràng buộc duy nhất cho cặp khóa thực đơn và món ăn?
- Để đảm bảo **trong cùng một thực đơn, mỗi món ăn chỉ xuất hiện tối đa một lần với một mức giá áp dụng duy nhất**. Nếu không có ràng buộc này, người quản lý có thể gán nhầm cùng một món 2 lần với 2 mức giá khác nhau trong cùng 1 thực đơn gây xung đột khi bán hàng.

###### 106. Làm thế nào để truy vấn so sánh giá gốc của món ăn với giá ưu đãi áp dụng theo từng thực đơn đang kích hoạt (như Q2)?
- Xuất phát từ bảng trung gian **Món trong thực đơn**, nối sang bảng **Thực đơn** và bảng **Món ăn** để lấy đồng thời tên thực đơn, tên món, giá gốc niêm yết trên món ăn và giá áp dụng trên thực đơn đó.
- Lọc điều kiện cả thực đơn lẫn dòng món trong thực đơn đều đang kích hoạt (`active = 1`), và có thể tính thêm hiệu số chênh lệch để thấy mức giảm giá.

###### 107. Làm thế nào để truy vấn lấy ra danh sách món ăn và giá bán áp dụng đúng tại một mốc thời gian trong ngày (ví dụ 12:00 trưa)?
- Từ bảng trung gian nối với **Thực đơn** và **Món ăn**, lọc trạng thái đang kích hoạt (`active = 1`) và thêm điều kiện **mốc giờ cần kiểm tra nằm trong khoảng `[giờ bắt đầu, giờ kết thúc]`** của thực đơn (ví dụ `'12:00:00' BETWEEN start_from AND end_time`), hoặc so sánh với giờ hiện tại của hệ thống (`CURTIME()`). Nếu món nằm ở nhiều thực đơn trùng giờ thì ưu tiên giá thấp hơn hoặc thực đơn có khung giờ hẹp hơn.

###### 108. Nếu một món ăn không nằm trong thực đơn ưu đãi theo khung giờ nào tại thời điểm gọi món thì hệ thống lấy giá bán mặc định từ đâu?
- Hệ thống lấy **giá gốc niêm yết trực tiếp trên bảng Món ăn (`menu_item.price`)**. Thực đơn theo khung giờ chỉ đóng vai trò ghi đè/áp dụng giá riêng cho các món được chọn đưa vào khung giờ đó.

###### 109. Thuộc tính giá bán (`price`) xuất hiện ở cả bảng món ăn gốc, bảng giá theo thực đơn và bảng chi tiết món trong đơn hàng; thiết kế như vậy có vi phạm chuẩn hóa CSDL không và vì sao?
- **Hoàn toàn không vi phạm chuẩn hóa**, vì ba cột giá này mang **ba ngữ nghĩa nghiệp vụ khác nhau theo vòng đời thời gian**:
  1. Giá trên **Món ăn** là giá gốc niêm yết hiện hành.
  2. Giá trên **Thực đơn theo giờ** là giá ưu đãi/áp dụng riêng theo từng thực đơn.
  3. Giá trên **Dòng món trong đơn hàng** là **giá chụp lịch sử (snapshot)** tại đúng thời điểm khách gọi món — đảm bảo sau này nhà hàng tăng/giảm giá món trên thực đơn thì tất cả hóa đơn cũ trong lịch sử không bị nhảy sai số tiền.

---

## Phần 7: Tùy chọn món (Topping) & Công thức định lượng (Test 4.2, 4.3 & Q10)

###### 110. Ý tưởng thiết kế phần tùy chọn/topping cho món ăn gồm những thực thể nào và mối quan hệ giữa chúng ra sao?
- Gồm 3 thực thể phối hợp với Món ăn:
  1. **Nhóm tùy chọn** (như Topping thêm, Mức đá, Mức đường) — có **quan hệ 1–N** với **Tùy chọn chi tiết** (Trứng chần, Ít đá, 50% đường...).
  2. **Bảng gán Nhóm tùy chọn cho Món ăn** — giải quyết **quan hệ N–N** giữa Món ăn và Nhóm tùy chọn (vì nhóm "Mức đá" dùng chung cho cả Trà đào và Cà phê, còn 1 món Trà đào gắn cả 3 nhóm: Topping, Mức đá, Mức đường).

###### 111. Tại sao lại tách thành hai cấp "Nhóm tùy chọn" và "Tùy chọn chi tiết" rồi mới liên kết nhiều – nhiều giữa "Món ăn" và "Nhóm tùy chọn"?
- Tách hai cấp giúp **tái sử dụng và kiểm soát luật chọn theo nhóm**: chỉ cần tạo nhóm "Mức đá" một lần rồi gán cho hàng chục món đồ uống thay vì phải gán từng lựa chọn lẻ (ít đá, vừa đá, nhiều đá) cho từng món; đồng thời dễ cài đặt luật chọn trên từng nhóm (ví dụ mức đá chỉ được chọn 1, còn topping được chọn tối đa 3).

###### 112. Ý nghĩa của các thuộc tính số lượng chọn tối thiểu, số lượng chọn tối đa và cờ bắt buộc chọn trong cấu hình tùy chọn món ăn là gì?
- **Số lượng tối thiểu (`min_select`) và tối đa (`max_select`)** trên nhóm tùy chọn quy định luật chọn nội bộ trong nhóm (ví dụ: Mức đá `min = 1, max = 1` tương đương nút chọn đơn radio; Topping `min = 0, max = 3` tương đương ô tích chọn nhiều tối đa 3 loại).
- **Cờ bắt buộc (`is_required`)** khi gắn nhóm vào từng món quy định món đó có ép nhân viên/khách phải chọn nhóm này trước khi gửi bếp hay không (như Trà đào bắt buộc chọn đá và đường, còn Phở bò không bắt buộc chọn topping).

###### 113. Làm thế nào để truy vấn lấy toàn bộ các nhóm tùy chọn và từng lựa chọn con hợp lệ của một món ăn cụ thể để hiển thị cho khách chọn khi gọi món?
- Xuất phát từ **Món ăn**, nối qua bảng trung gian **Gán nhóm tùy chọn cho món** → **Nhóm tùy chọn** → **Tùy chọn chi tiết**.
- Lọc đúng món cần hiển thị và lọc điều kiện chưa bị xóa mềm ở nhóm tùy chọn cũng như tùy chọn con, sau đó sắp xếp theo thứ tự ưu tiên hiển thị của nhóm tùy chọn.

###### 114. Tại sao cùng là tùy chọn nhưng có lựa chọn tính thêm tiền (như thêm trứng, trân châu) còn lựa chọn khác giá bằng 0 (như ít đá, 50% đường)?
- Về bản chất kỹ thuật, cả ghi chú pha chế có cấu trúc (mức đường, mức đá) lẫn topping tính phí đều là các lựa chọn gắn vào món ăn khi order.
- Gom chung vào một mô hình tùy chọn thống nhất nhưng đặt giá bằng `0` cho các tùy chọn không thu phí giúp giảm số lượng bảng, đồng thời khi cộng tiền hóa đơn không gây sai lệch mà vẫn truyền được thông tin chính xác xuống quầy pha chế/bếp.

###### 115. Quan hệ giữa món ăn và nguyên liệu kho được biểu diễn như thế nào trên mô hình ER, mô hình Logic và khi cài đặt thành bảng định lượng công thức?
- Trên **ER:** là một mối kết hợp **N–N** giữa Món ăn và Nguyên liệu kho (1 món dùng nhiều nguyên liệu, 1 nguyên liệu dùng cho nhiều món) có thuộc tính riêng là **định lượng**.
- Trên **Logic & Cài đặt SQL:** tách thành bảng trung gian **Công thức món ăn** (`menu_item_recipe`) mang 2 khóa ngoại trỏ về Món ăn và Nguyên liệu kho, kèm cột số lượng định lượng cho 1 phần món ăn.

###### 116. Tại sao trong bảng công thức định lượng của món ăn lại cần ràng buộc duy nhất cho cặp món ăn và nguyên liệu?
- Để tránh việc cùng một nguyên liệu (ví dụ Thịt bò) bị nhập trùng làm hai dòng riêng biệt trong công thức của cùng một món Phở bò, gây tính sai gấp đôi định lượng tiêu hao và sai chi phí nguyên liệu.

###### 117. Vì sao khóa ngoại từ công thức định lượng trỏ về nguyên liệu kho lại đặt chế độ cấm xóa (`RESTRICT`), trong khi khóa ngoại trỏ về món ăn lại có thể xóa theo chuỗi (`CASCADE`)?
- Nếu xóa một **Món ăn** (chưa từng bán), toàn bộ công thức đi kèm món đó không còn ý nghĩa tồn tại độc lập nên xóa theo chuỗi (`CASCADE`) là hợp lý.
- Ngược lại, một **Nguyên liệu kho** thường nằm trong công thức của nhiều món ăn khác nhau; nếu cho xóa nguyên liệu hoặc xóa theo chuỗi dòng công thức sẽ âm thầm làm hỏng công thức định lượng của hàng loạt món đang bán. Vì vậy phải cấm xóa (`RESTRICT`) để buộc người dùng kiểm tra/gỡ công thức trước.

###### 118. Làm thế nào để truy vấn xem toàn bộ nguyên liệu cần dùng, đơn vị tính và ước tính chi phí nguyên liệu cho từng món ăn (như Q10)?
- Xuất phát từ bảng **Công thức định lượng**, nối vào **Món ăn** để lấy tên món, nối vào **Nguyên liệu kho** để lấy tên nguyên liệu và giá nhập bình quân, và nối giữ bên trái (`LEFT JOIN`) sang **Đơn vị tính** để lấy ký hiệu đơn vị.
- Nhân **`định lượng × giá bình quân`** (làm tròn bằng `ROUND`) để ra chi phí ước tính cho từng thành phần nguyên liệu, sắp xếp theo tên món và tên nguyên liệu.

###### 119. Làm thế nào để tính tổng chi phí nguyên liệu ước tính của cả một món ăn từ bảng định lượng và so sánh xem nó có chênh lệch với cột giá vốn khai báo trên món ăn đó hay không?
- Nối **Món ăn** với **Công thức định lượng** và **Nguyên liệu kho**, gom nhóm theo từng món ăn để tính `SUM(định_lượng × giá_bình_quân)` làm giá vốn thực tế theo công thức.
- Sau đó lấy giá vốn khai báo trừ đi tổng chi phí tính được (hoặc dùng `HAVING` lọc độ chênh lệch lớn hơn một ngưỡng) để phát hiện những món ăn đang khai báo sai giá vốn do giá nguyên liệu đầu vào thay đổi.

###### 120. Làm thế nào để tìm ra những món ăn đang bán trong thực đơn nhưng chưa được thiết lập công thức định lượng nguyên liệu?
- Dùng phương pháp tương tự tìm dữ liệu vắng mặt: từ bảng **Món ăn** (lọc chưa xóa mềm và đang bán) nối giữ bên trái (`LEFT JOIN`) sang **Công thức định lượng**, rồi lọc các dòng có mã công thức bị rỗng (`IS NULL`) — hoặc dùng **`NOT EXISTS`** kiểm tra món đó chưa có dòng nào trong bảng công thức.

###### 121. Dựa vào công thức định lượng và các đơn hàng đã bán trong ngày, nêu ý tưởng viết truy vấn ước tính tổng lượng từng loại nguyên liệu đã tiêu hao trong ngày đó?
- Kết nối từ **Dòng món trong đơn hàng** (lọc đúng ngày cần xem và loại bỏ món hủy/đơn hủy) sang **Công thức định lượng** theo mã món ăn, rồi nối sang **Nguyên liệu kho** và **Đơn vị tính**.
- Với mỗi nguyên liệu, tính **`SUM(số_lượng_món_bán × định_lượng_nguyên_liệu)`** và gom nhóm theo nguyên liệu để ra tổng lượng tiêu hao lý thuyết trong ngày, làm cơ sở đối chiếu với lượng thực xuất kho cho bếp.

---

## Phần 8: Kho nguyên liệu, Nhà cung cấp, Nhập kho & Xuất kho (Test 4.3, Q9 & Q11)

###### 122. Hệ thống quản lý kho gồm những nhóm thực thể chính nào và luồng dữ liệu từ lúc nhập hàng đến lúc xuất cho bếp diễn ra ra sao?
- Gồm 3 nhóm chính:
  1. **Danh mục gốc:** Nhóm nguyên liệu, Đơn vị tính, Nhà cung cấp và Nguyên liệu tồn kho.
  2. **Nghiệp vụ Nhập kho:** Phiếu nhập kho (gắn Nhà cung cấp, người lập) và Chi tiết dòng hàng nhập.
  3. **Nghiệp vụ Xuất kho:** Phiếu xuất kho (xuất cho Trạm bếp hoặc xuất hủy, gắn người lập) và Chi tiết dòng hàng xuất.
- **Luồng đi:** Nhập hàng từ nhà cung cấp làm tăng tồn kho và cập nhật giá bình quân → Định lượng gắn vào món ăn hoặc xuất kho nguyên liệu sang các trạm bếp chế biến (hoặc xuất hủy nếu hư hỏng) làm giảm tồn kho.

###### 123. Ý nghĩa của bảng đơn vị tính và hệ số quy đổi (`base_factor`) trong quản lý kho nguyên liệu là gì?
- Trong nhà hàng, nguyên liệu có thể dùng nhiều đơn vị khác nhau giữa lúc mua và lúc định lượng (ví dụ `kg` với `g` có `base_factor = 0.001`).
- Lưu đơn vị tính kèm hệ số quy đổi chuẩn (`base_factor`) giúp hệ thống **quy đổi thống nhất về cùng một đơn vị cơ sở** khi tính tồn kho, tính định lượng công thức và quy đổi giá vốn, tránh nhầm lẫn số liệu giữa các đơn vị lớn/nhỏ.

###### 124. Làm thế nào để truy vấn cảnh báo các nguyên liệu có số lượng tồn kho dưới ngưỡng tối thiểu và tính lượng tối thiểu cần nhập thêm (như Q9)?
- Truy vấn bảng **Nguyên liệu tồn kho**, nối giữ bên trái (`LEFT JOIN`) sang **Nhóm nguyên liệu** và **Đơn vị tính** để hiển thị đầy đủ thông tin phân loại.
- Lọc điều kiện **`tồn hiện tại < ngưỡng tối thiểu`** và tính cột dẫn xuất lượng cần nhập thêm tối thiểu bằng **`ngưỡng tối thiểu - tồn hiện tại`**.

###### 125. Tại sao khi truy vấn cảnh báo tồn kho nên sắp xếp giảm dần theo lượng cần nhập thêm hoặc theo mức độ thiếu hụt?
- Để đẩy những nguyên liệu đang thiếu nhiều nhất (như Bánh phở hay Đào ngâm trong dữ liệu mẫu) lên đầu danh sách, giúp quản lý kho ưu tiên đặt hàng ngay những mặt hàng có nguy cơ đứt gãy bếp cao nhất.

###### 126. Làm thế nào để thiết kế chức năng nhập kho theo mô hình đầu phiếu – chi tiết dòng hàng, và các ràng buộc khóa ngoại của hai bảng này khác nhau như thế nào khi xóa?
- **Đầu phiếu nhập** lưu thông tin chung của cả hóa đơn nhập (số hóa đơn, nhà cung cấp, người tạo, trạng thái, tổng tiền, ngày nhập); **Chi tiết phiếu nhập** lưu từng mặt hàng bên trong (nguyên liệu, số lượng, đơn giá, thành tiền, hạn sử dụng).
- **Khác biệt khi xóa:**
  - Từ chi tiết trỏ lên đầu phiếu dùng **`CASCADE`** (xóa phiếu nháp thì tự dọn sạch các dòng hàng bên trong phiếu đó).
  - Từ đầu phiếu trỏ về nhà cung cấp và từ chi tiết trỏ về nguyên liệu đều dùng **`RESTRICT`** (cấm xóa nhà cung cấp hay nguyên liệu nếu đã từng phát sinh lịch sử nhập hàng).

###### 127. Trạng thái phiếu nhập kho và phiếu xuất kho (`draft` / `posted`) có ý nghĩa gì trong quy trình kiểm soát kho?
- Trạng thái **`draft` (nháp)** dùng khi thủ kho đang lập dở hoặc chờ kiểm đếm đối chiếu hàng thực tế, chưa tác động vào sổ sách báo cáo.
- Trạng thái **`posted` (đã ghi sổ)** xác nhận phiếu đã hoàn tất hợp lệ. Các báo cáo giá trị nhập/xuất (như Q11) chỉ thống kê những phiếu đã `posted` để tránh tính nhầm phiếu nháp hoặc phiếu hủy.

###### 128. Khi nhập một nguyên liệu từ nhiều lô khác nhau, tại sao thông tin hạn sử dụng lại đặt ở bảng chi tiết dòng hàng nhập thay vì đặt ở bảng nguyên liệu kho?
- Vì cùng một mặt hàng (như Thịt bò thăn hoặc Sữa đặc) có thể nhập nhiều đợt khác nhau, mỗi đợt/lô giao hàng lại có một ngày hết hạn khác nhau.
- Đặt hạn sử dụng ở bảng **Chi tiết phiếu nhập** giúp theo dõi chính xác hạn dùng của từng lô nhập thay vì chỉ lưu được một ngày duy nhất trên mặt hàng gốc.

###### 129. Làm thế nào để viết truy vấn tổng hợp số lượng phiếu nhập và tổng giá trị nhập kho theo từng nhà cung cấp (như Q11)?
- Nối bảng **Phiếu nhập kho** với **Nhà cung cấp** và **Chi tiết phiếu nhập**, lọc chỉ lấy các phiếu đã ghi sổ (`status = 'posted'`), sau đó gom nhóm theo từng nhà cung cấp để đếm số phiếu nhập và cộng tổng thành tiền các dòng chi tiết.

###### 130. Trong câu truy vấn tổng hợp nhập kho theo nhà cung cấp (Q11), tại sao khi đếm số phiếu nhập lại bắt buộc phải dùng `COUNT(DISTINCT ...)` thay vì `COUNT(*)`?
- Vì một phiếu nhập thường có **nhiều dòng chi tiết hàng nhập** (ví dụ phiếu `PN-01` có 2 mặt hàng, phiếu `PN-02` có 3 mặt hàng).
- Khi nối đầu phiếu với chi tiết phiếu, mỗi phiếu nhập bị nhân bản thành nhiều dòng tương ứng với số mặt hàng. Nếu dùng `COUNT(*)` sẽ đếm nhầm số mặt hàng thành số phiếu nhập; dùng `COUNT(DISTINCT mã_phiếu_nhập)` mới đếm đúng số phiếu thực tế.

###### 131. Tại sao ở đầu phiếu nhập kho đã có cột tổng tiền nhưng trong chi tiết phiếu nhập vẫn có thành tiền từng dòng, và làm thế nào viết truy vấn đối soát phát hiện các phiếu nhập bị lệch số tiền giữa tổng đầu phiếu và tổng chi tiết?
- Thành tiền từng dòng phục vụ xem chi tiết giá vốn từng mặt hàng trong lô, còn cột tổng tiền ở đầu phiếu giúp hiển thị nhanh danh sách chứng từ mà không phải cộng lại hàng nghìn dòng chi tiết mỗi lần mở màn hình.
- Để đối soát tính nhất quán (như bài test cuối bộ kiểm thử), ta nối đầu phiếu với chi tiết phiếu, gom nhóm theo từng phiếu để tính tổng thành tiền chi tiết, rồi dùng mệnh đề **`HAVING ABS(tổng_đầu_phiếu - tổng_chi_tiết) > 0.01`** (dùng sai số `0.01` để tránh sai số dấu phẩy động của `DOUBLE`) nhằm phát hiện mọi phiếu bị lệch tiền.

###### 132. Làm thế nào để viết truy vấn tìm các lô nguyên liệu sắp hết hạn sử dụng trong vòng một số ngày tới để kịp thời xử lý?
- Xuất phát từ **Chi tiết phiếu nhập** nối sang **Phiếu nhập** (chỉ lấy phiếu đã ghi sổ) và **Nguyên liệu kho**, lọc cột hạn sử dụng khác `NULL` và nằm trong khoảng từ ngày hiện tại đến `ngày hiện tại + N ngày` (dùng hàm cộng ngày `DATE_ADD`), sắp xếp tăng dần theo hạn sử dụng để ưu tiên lô gần hết hạn nhất.

###### 133. Ý tưởng thiết kế bảng phiếu xuất kho hỗ trợ phân biệt giữa xuất nguyên liệu cho trạm bếp chế biến và xuất hủy hàng hỏng như thế nào?
- Trên bảng **Phiếu xuất kho** có thuộc tính phân loại phiếu xuất (`issue_type`), nhận các giá trị phân biệt như xuất cho bếp (`kitchen`) hoặc xuất hủy hàng hỏng/hết hạn (`waste`).
- Đồng thời gắn khóa ngoại tùy chọn tới **Trạm bếp** (để biết xuất cho Bếp nóng, Bếp lạnh hay Quầy pha chế) và khóa ngoại tới **Nhân viên** lập phiếu cùng lý do/ghi chú cụ thể ở từng dòng chi tiết xuất.

###### 134. Làm thế nào để truy vấn tổng hợp tổng giá trị và số lượng nguyên liệu xuất kho theo từng loại phiếu (xuất bếp so với xuất hủy) và theo từng trạm bếp?
- Nối bảng **Phiếu xuất kho** với **Chi tiết phiếu xuất** và `LEFT JOIN` sang **Trạm bếp**, lọc các phiếu đã ghi sổ (`status = 'posted'`), gom nhóm theo cặp **(loại phiếu xuất, trạm bếp)** rồi tính tổng số lượng xuất và tổng giá trị xuất (`SUM(số_lượng × đơn_giá_xuất)`). Cách này giúp quản lý tách bạch ngay chi phí nguyên liệu dùng cho bán hàng và chi phí thất thoát do hư hỏng.

###### 135. Khi xác nhận một phiếu nhập kho hoặc phiếu xuất kho sang trạng thái đã ghi sổ, cần cập nhật những thông tin gì ở bảng nguyên liệu tồn kho và cần kỹ thuật gì để tránh sai lệch đồng bộ?
- **Khi ghi sổ phiếu nhập:** cộng thêm số lượng nhập vào cột tồn kho hiện tại và tính lại **giá bình quân gia quyền** mới của nguyên liệu.
- **Khi ghi sổ phiếu xuất:** kiểm tra tồn kho còn đủ không rồi trừ số lượng xuất khỏi tồn kho hiện tại.
- **Kỹ thuật bắt buộc:** toàn bộ thao tác đổi trạng thái phiếu, cập nhật tồn kho và cập nhật giá bình quân phải được bọc trong một **Transaction** (và khóa dòng nguyên liệu đang cập nhật nếu có nhiều người thao tác đồng thời) để đảm bảo hoặc tất cả cùng thành công, hoặc rollback hoàn toàn khi có lỗi.

---

## Phần 9: Bán hàng, Bếp KDS, Thanh toán, Hủy/Hoàn & Đối soát (Test 4.4, Q4–Q7)

###### 136. Mô tả vòng đời của một đơn hàng trong CSDL từ lúc nhân viên phục vụ mở đơn, gọi món, bếp chế biến cho đến khi thu ngân thanh toán hoàn tất?
- **Bước 1 (Mở đơn):** Phục vụ mở một đơn hàng mới (gắn bàn nếu ăn tại chỗ hoặc để trống nếu mang về, gắn loại đơn, số khách, trạng thái ban đầu là mở `open`).
- **Bước 2 (Gọi món & tùy chọn):** Thêm từng dòng món vào đơn hàng (kèm số lượng, giá chụp tại thời điểm gọi, trạm bếp nhận, người gọi) và các tùy chọn đi kèm (đá, đường, topping). Trạng thái bếp ban đầu là chờ làm (`pending`).
- **Bước 3 (Bếp chế biến):** Các trạm bếp nhận món qua màn hình KDS, cập nhật dần trạng thái từ chờ làm → đang nấu (`preparing`) → sẵn sàng (`ready`) → đã phục vụ (`served`) và ghi nhận đầu bếp thực hiện, hoặc hủy (`cancelled`) nếu khách đổi ý kịp thời.
- **Bước 4 (Thanh toán & Hoàn tất):** Thu ngân ghi nhận một hoặc nhiều giao dịch thanh toán tương ứng cho đơn hàng, sau đó cập nhật trạng thái đơn sang hoàn tất (`completed`) kèm thời điểm hoàn tất (hoặc ghi nhận hoàn tiền `refunded` nếu phát sinh sự cố).

###### 137. Tại sao trên bảng đơn hàng lại cần lưu tới hai khóa ngoại trỏ về bảng nhân viên (người lập đơn và thu ngân), và trên dòng món cũng có hai khóa ngoại trỏ về nhân viên (người gọi món và đầu bếp chế biến)?
- Vì trong nhà hàng thực tế có **sự phân công tách bạch giữa các vị trí**: người mở bàn/ghi order thường là Phục vụ, còn người chốt bill/thu tiền là Thu ngân; tương tự trên một đơn hàng có thể nhiều bạn phục vụ bấm gọi thêm món ở các lượt khác nhau (`created_by`) và các đầu bếp ở từng trạm khác nhau chế biến xong từng món (`prepared_by`).
- Lưu riêng từng vai trò khóa ngoại giúp tính doanh số phục vụ, quy trách nhiệm món làm lỗi và đối soát quỹ thu ngân chính xác.

###### 138. Làm thế nào để thiết kế lưu trữ các tùy chọn/topping mà khách đã chọn cho từng dòng món trong đơn hàng?
- Tách thành một bảng con riêng (**Tùy chọn của dòng món** — `order_item_modifier`) nối **1–N** với **Dòng món trong đơn hàng** (`order_item`) và nối tới danh mục **Tùy chọn gốc** (`modifier`).
- Nhờ thiết kế này, một ly Trà đào có thể gắn cùng lúc nhiều tùy chọn (Ít đá, 50% đường, Trân châu trắng) một cách có cấu trúc, dễ lọc thống kê và dễ cộng tiền tự động.

###### 139. Tại sao bảng lưu tùy chọn đã chọn của dòng món lại phải lưu thêm cột đơn giá thay vì chỉ nối sang bảng danh mục tùy chọn để lấy giá?
- Để **bảo toàn giá lịch sử tại thời điểm khách gọi món** (cùng nguyên tắc snapshot như giá món ăn). Nếu sau này quán tăng giá topping "Thêm thịt bò" từ 25.000 lên 30.000, các hóa đơn đã thanh toán trong quá khứ vẫn giữ nguyên tiền topping cũ là 25.000, không bị sai lệch sổ sách.

###### 140. Trong một đơn hàng có nhiều món (có món đã phục vụ, có món bị hủy), có tùy chọn tính thêm tiền và có phí phục vụ; nêu ý tưởng tính tổng tiền thanh toán chính xác của từng đơn hàng (như Q4)?
- Tổng tiền phải trả của một đơn hàng là tổng của **3 thành phần**:
  1. **Tiền món hợp lệ:** cộng `số lượng × đơn giá` của tất cả các dòng món thuộc đơn đó mà **không bị hủy** (`kitchen_status <> 'cancelled'`).
  2. **Tiền tùy chọn/topping:** cộng giá các tùy chọn gắn vào những dòng món **không bị hủy** của đơn đó (tính riêng theo từng đơn trước rồi mới ghép vào).
  3. **Phí phục vụ:** lấy cột phí phục vụ (`service_charge`) trên đầu đơn hàng.
- Cộng cả ba thành phần lại sẽ ra đúng số tiền khách phải thanh toán.

###### 141. Trong câu truy vấn tính tổng tiền hóa đơn (Q4), tại sao phải tách phần tính tổng tiền tùy chọn/topping thành một truy vấn con (subquery) riêng rồi mới nối vào bảng đơn hàng thay vì nối trực tiếp cả ba bảng đơn hàng, dòng món và tùy chọn dòng món để cộng?
- Vì giữa **Đơn hàng → Dòng món** là quan hệ `1–N`, và từ **Dòng món → Tùy chọn của dòng món** lại là quan hệ `1–N` nữa.
- Khi nối trực tiếp cả 3 bảng cùng lúc, một dòng món có 2 hoặc 3 topping sẽ bị nhân bản lên thành 2 hoặc 3 dòng kết quả giống hệt nhau về số lượng và giá món. Tách riêng một truy vấn con gom tổng tiền topping theo từng mã đơn hàng trước (`mod_sum`) giúp đảm bảo mỗi đơn hàng chỉ nối với **tối đa 1 dòng tổng topping**, loại bỏ hoàn toàn lỗi nhân bản dòng khi tính tiền món.

###### 142. Nếu lỡ nối trực tiếp bảng đơn hàng, dòng món và tùy chọn dòng món rồi cộng tổng tiền món ăn như bình thường thì sai số gì sẽ xảy ra khi một món có từ hai topping trở lên?
- Mỗi dòng món sẽ bị lặp lại đúng bằng số lượng topping mà nó có, dẫn đến khi dùng `SUM(số_lượng × giá_món)` thì **tiền món ăn đó bị nhân gấp 2, gấp 3 lần thực tế** (ví dụ bát Phở 75.000 gọi 2 tô = 150.000, thêm 2 topping trứng + bò sẽ bị tính nhầm tiền phở thành 300.000). Đây là lỗi kinh điển (fan-out / Cartesian product) khi tổng hợp nhiều nhánh `1–N` song song.

###### 143. Trong câu truy vấn chi tiết hóa đơn (Q4), hàm `COALESCE` được sử dụng ở những chỗ nào và giải quyết vấn đề gì trong dữ liệu?
- Dùng ở **3 chỗ** rất thực tế:
  1. **`COALESCE(tên_bàn, tên_loại_đơn)`:** để hóa đơn mang đi hoặc giao hàng (không có bàn ăn, bàn bị `NULL`) vẫn hiển thị được nhãn "Mang đi" / "Giao hàng" thay vì trống trơn.
  2. **Bọc ngoài tổng tiền món:** nếu đơn hàng vừa mở chưa kịp gọi món nào (hoặc mọi món đều bị hủy), trả về `0` thay vì `NULL`.
  3. **Bọc ngoài tiền topping từ truy vấn con:** nếu đơn hàng không gọi thêm topping nào, kết quả `LEFT JOIN` sẽ là `NULL`; dùng `COALESCE(..., 0)` chuyển thành `0` để phép cộng tổng hóa đơn không bị biến thành `NULL` (vì trong SQL, bất kỳ số nào cộng với `NULL` đều ra `NULL`).

###### 144. Khi tính tổng tiền món và tiền topping cho hóa đơn, tại sao phải lọc bỏ các dòng món có trạng thái bếp là đã hủy (`cancelled`)?
- Vì khi khách hủy món trước khi bếp làm, dòng món đó vẫn được giữ lại trong CSDL để lưu vết kiểm soát (gắn với phiếu hủy `order_void`) chứ không xóa mất. Nếu không lọc bỏ trạng thái `cancelled` ở cả phần tính tiền món lẫn truy vấn con tính tiền topping thì hóa đơn sẽ tính nhầm cả tiền món và tiền topping của món đã hủy vào tiền khách phải trả.

###### 145. Với thiết kế bảng tùy chọn dòng món hiện tại, nếu một dòng món có số lượng lớn hơn 1 (ví dụ 2 ly trà đào đều thêm trân châu), cần lưu ý gì khi tính tổng tiền topping?
- Cần thống nhất quy ước tính theo một trong hai cách:
  - Nếu cột giá trên tùy chọn dòng món là **đơn giá cho 1 phần** (như hiện tại giá trân châu 8.000), thì khi khách gọi 2 ly đều có trân châu, công thức đúng phải là **`tổng(số_lượng_dòng_món × giá_tùy_chọn)`** (hoặc tách thành 2 dòng món riêng mỗi dòng số lượng 1 nếu mỗi ly có mức đường/đá khác nhau).
  - Trong bộ dữ liệu kiểm thử Q4 hiện tại, quy ước đơn giản là cộng tổng cột giá tùy chọn (hoặc hiểu giá đó đã nhân sẵn / dòng có topping tương ứng 1 phần); khi trình bày vấn đáp, chỉ rõ sự khác biệt này thể hiện sự nắm rất chắc nghiệp vụ.

###### 146. Màn hình điều phối bếp (KDS) hoạt động dựa trên câu truy vấn nào (như Q5)? Cần lọc những trạng thái nào và sắp xếp thứ tự hiển thị như thế nào để hợp lý trong vận hành bếp?
- Câu truy vấn lấy từ bảng **Dòng món trong đơn hàng**, nối với **Đơn hàng**, **Món ăn**, và `LEFT JOIN` với **Trạm bếp**, **Bàn ăn** để hiện đủ: trạm bếp, số đơn, tên bàn, tên món, số lượng, trạng thái bếp và ghi chú món.
- **Lọc trạng thái:** chỉ lấy các món đang cần xử lý ở bếp gồm chờ làm (`pending`), đang chế biến (`preparing`) và đã xong chờ bưng (`ready`), loại bỏ món đã phục vụ hoặc đã hủy.
- **Sắp xếp:** ưu tiên theo **thời gian tạo đơn tăng dần** (ai gọi trước nấu trước — FIFO), sau đó theo thứ tự ưu tiên trạm bếp.

###### 147. Tại sao trên bảng dòng món trong đơn hàng lại lưu riêng cột trạm bếp dù bảng món ăn gốc đã có cột trạm bếp?
- Có 2 lý do thực tế:
  1. **Tối ưu hiệu năng cho màn hình KDS:** màn hình bếp cần lọc và nhóm liên tục theo trạm bếp (`INDEX(kitchen, kitchen_status)`); lưu trực tiếp trên dòng món giúp truy vấn KDS lọc ngay mà không bắt buộc phải nối qua bảng món ăn mới biết trạm bếp.
  2. **Linh hoạt điều phối khi quá tải:** nếu Bếp nóng quá tải, hệ thống có thể chuyển tạm dòng món đang chờ sang trạm bếp khác mà không làm thay đổi cấu hình gốc của món ăn.

###### 148. Câu truy vấn màn hình bếp (Q5) hiện mới lấy thông tin món ăn và ghi chú; làm thế nào mở rộng truy vấn để đầu bếp nhìn thấy đầy đủ các tùy chọn (ví dụ ít đá, 50% đường, thêm trứng) của từng dòng món?
- Nối giữ bên trái (`LEFT JOIN`) từ **Dòng món** sang **Tùy chọn của dòng món** và sang **Tùy chọn gốc** để lấy tên các tùy chọn.
- Để không làm dòng món bị lặp nhiều hàng trên màn hình bếp, gom nhóm theo từng dòng món và dùng hàm gộp chuỗi của MySQL (**`GROUP_CONCAT`** ngăn cách bởi dấu phẩy) để ghép tất cả tùy chọn của món đó vào chung một ô hiển thị gọn ngay bên cạnh ghi chú món.

###### 149. Làm thế nào hệ thống hỗ trợ một đơn hàng có thể thanh toán kết hợp nhiều hình thức khác nhau cùng lúc (ví dụ một phần tiền mặt, một phần chuyển khoản QR)?
- Nhờ tách bảng **Giao dịch thanh toán** thành quan hệ **1–N** với bảng **Đơn hàng**, mỗi dòng giao dịch nối sang bảng **Hình thức thanh toán**.
- Như vậy, một đơn hàng có tổng tiền 273.000 có thể phát sinh 2 dòng thanh toán tách biệt (1 dòng Tiền mặt 150.000, 1 dòng Chuyển khoản QR 123.000) cùng trỏ về một mã đơn hàng duy nhất, thay vì bó cứng một cột hình thức thanh toán trên đầu đơn.

###### 150. Làm thế nào để truy vấn thống kê tổng số lượt giao dịch và tổng doanh thu theo từng hình thức thanh toán (như Q6)?
- Từ bảng **Giao dịch thanh toán**, nối với bảng **Hình thức thanh toán**, gom nhóm theo từng hình thức thanh toán rồi dùng hàm đếm số giao dịch (`COUNT`) và hàm cộng tổng số tiền đã thu (`SUM`), sắp xếp giảm dần theo tổng tiền để thấy kênh thanh toán nào được khách dùng nhiều nhất.

###### 151. Nếu muốn báo cáo doanh thu thanh toán hiển thị tất cả các hình thức thanh toán đang có trong danh mục (kể cả hình thức chưa có giao dịch nào thì hiện 0) thì cần thay đổi phương pháp viết truy vấn ra sao?
- Đảo chiều xuất phát từ bảng danh mục **Hình thức thanh toán** làm bảng gốc bên trái (lọc chưa xóa mềm), dùng **`LEFT JOIN` sang Giao dịch thanh toán**, đếm theo mã giao dịch thanh toán (để ra `0` khi không có giao dịch) và dùng **`COALESCE(SUM(số_tiền), 0)`** để tổng tiền hiển thị là `0` thay vì `NULL`.

###### 152. Làm thế nào để truy vấn danh sách Top món ăn bán chạy nhất theo số lượng và doanh thu (như Q7)? Cần lọc bỏ những điều kiện nào để số liệu không bị ảo?
- Nối bảng **Dòng món trong đơn** với **Món ăn** và **Đơn hàng**, gom nhóm theo từng món để tính tổng số lượng bán ra (`SUM(quantity)`) và tổng doanh thu món (`SUM(quantity * price)`), sau đó sắp xếp giảm dần theo số lượng và doanh thu.
- Cần lọc bỏ **món bị hủy** (`kitchen_status <> 'cancelled'`) và **đơn bị hủy hoàn toàn** (`order.status <> 'voided'`) để không tính nhầm đơn ảo/đơn hủy vào thành tích bán hàng.

###### 153. Tại sao khi lọc bỏ đơn hàng bị hủy hoặc món bị hủy trong báo cáo món bán chạy (Q7) lại phải kiểm tra điều kiện trên cả trạng thái dòng món lẫn trạng thái đơn hàng?
- Vì có hai tình huống hủy khác nhau: khách hủy **riêng một món** (trạng thái dòng món chuyển thành `cancelled` nhưng đơn hàng vẫn đang mở hoặc hoàn tất với các món khác), hoặc hủy **cả đơn hàng** (trạng thái đầu đơn chuyển thành `voided` mà có thể chưa cập nhật từng dòng món con). Kiểm tra đồng thời cả hai đảm bảo loại sạch dữ liệu hủy ở cả hai cấp độ.

###### 154. Nếu cần lấy Top 3 món bán chạy nhất nhưng có hai món đứng thứ 3 bằng số lượng nhau thì dùng `LIMIT 3` có hạn chế gì và có cách nào xử lý chính xác hơn?
- Dùng `LIMIT 3` chỉ cắt cứng đúng 3 dòng đầu, dẫn đến việc một món đồng hạng 3 có thể bị loại bỏ một cách thiếu công bằng (hoặc phụ thuộc vào thứ tự ngẫu nhiên nếu không có tiêu chí sắp xếp phụ).
- Cách xử lý chính xác hơn trên MySQL 8.0 là dùng **hàm cửa sổ xếp hạng (`RANK()` hoặc `DENSE_RANK()`)** theo tổng số lượng bán giảm dần trong một CTE/subquery, rồi lọc lấy những món có thứ hạng `<= 3` để giữ đầy đủ tất cả các món đồng hạng.

###### 155. Làm thế nào để tìm ra những món ăn chưa từng có ai gọi lần nào trong hệ thống? Nêu ít nhất hai phương pháp viết truy vấn và so sánh điểm khác nhau?
- **Phương pháp 1 (`LEFT JOIN ... IS NULL`):** Lấy toàn bộ món ăn nối giữ bên trái sang bảng dòng món trong đơn, sau đó lọc các dòng có mã dòng món bị rỗng (`IS NULL`). Cách này trực quan, dễ đọc nhưng lưu ý nếu nối không cẩn thận có thể sinh dòng trung gian trước khi lọc.
- **Phương pháp 2 (`NOT EXISTS`):** Lấy từng món ăn trong bảng gốc với điều kiện không tồn tại bất kỳ dòng nào trong bảng dòng món khớp mã món đó. Cách này tối ưu tốt hơn khi bảng giao dịch lớn vì MySQL có thể dừng tìm ngay khi thấy bản ghi đầu tiên khớp, và không gặp bẫy `NULL` như `NOT IN`.

###### 156. Nếu một món ăn chỉ từng xuất hiện trong các dòng món đã bị hủy (`cancelled`) chứ chưa từng được phục vụ thành công lần nào, làm sao viết truy vấn phát hiện những món "chưa từng bán thành công" đó?
- Chỉ cần bổ sung điều kiện lọc **"không bị hủy"** vào đúng vị trí liên kết:
  - Nếu dùng `LEFT JOIN`, đặt điều kiện `kitchen_status <> 'cancelled'` (và đơn `<> 'voided'`) **ngay trong mệnh đề `ON`** (không đặt ở `WHERE`, vì đặt ở `WHERE` sẽ biến `LEFT JOIN` thành `INNER JOIN` và làm mất các món chưa có dòng nào).
  - Nếu dùng `NOT EXISTS`, đặt điều kiện món hợp lệ (`<> 'cancelled'`) vào bên trong truy vấn con kiểm tra tồn tại.

###### 157. Làm thế nào để tìm tất cả các đơn hàng có tổng tiền món vượt quá một ngưỡng (ví dụ trên 150.000 đồng)? Tại sao điều kiện này bắt buộc phải dùng `HAVING` chứ không đặt được ở `WHERE`?
- Nối Đơn hàng với Dòng món (lọc bỏ món hủy ở `WHERE`), gom nhóm (`GROUP BY`) theo từng đơn hàng để tính tổng `SUM(số_lượng × giá)`, rồi dùng **`HAVING tổng_tiền_món > 150000`**.
- **Lý do bắt buộc dùng `HAVING`:** theo thứ tự thực thi của SQL, `WHERE` chạy **trước khi gom nhóm** nên chỉ lọc được từng dòng lẻ; còn tổng tiền của cả đơn là giá trị tổng hợp sinh ra **sau khi `GROUP BY` và chạy hàm `SUM`**, nên chỉ có `HAVING` mới lọc được trên kết quả tổng hợp này.

###### 158. Làm thế nào để viết truy vấn kiểm tra đối soát toàn bộ các hóa đơn đã hoàn tất hoặc hoàn tiền xem tổng số tiền khách đã thanh toán có khớp với tổng tiền phải trả của hóa đơn hay không?
- Đây là truy vấn kiểm chứng toàn vẹn tài chính cực kỳ quan trọng:
  - Với mỗi đơn hàng có trạng thái hoàn tất hoặc hoàn tiền (`completed`, `refunded`), tính **tổng tiền phải trả kỳ vọng** (tiền món hợp lệ + tổng tiền topping hợp lệ + phí phục vụ) và **tổng tiền khách đã trả thực tế** (tổng `amount` trong bảng Giao dịch thanh toán của đơn đó).
  - Gom nhóm theo từng đơn hàng và dùng **`HAVING ABS(tiền_kỳ_vọng - tiền_đã_trả) > 0.01`**. Nếu kết quả trả về `0 dòng`, chứng tỏ 100% hóa đơn đã hoàn tất đều thu đúng và đủ tiền.

###### 159. Phân biệt sự khác nhau về mặt nghiệp vụ và cách lưu trữ dữ liệu giữa "hủy món/hủy đơn" (`order_void`) và "hoàn tiền" (`order_refund`)?
- **Hủy món / Hủy đơn (`order_void`):** Xảy ra **trước khi thanh toán** (thường trước khi bếp làm hoặc khi khách đổi ý hủy đơn), không phát sinh dòng tiền chi trả lại cho khách; dòng món chuyển trạng thái `cancelled` và ghi lý do hủy vào bảng hủy món.
- **Hoàn tiền (`order_refund`):** Xảy ra **sau khi khách đã thanh toán tiền** (ví dụ món ra chậm khách khiếu nại đòi lại tiền một món), có phát sinh **số tiền hoàn trả thực tế** (`amount`), cần cập nhật trạng thái đơn sang `refunded` (nếu hoàn đáng kể/theo quy định) và trừ vào chi phí/quỹ khi kết ca cuối ngày.

###### 160. Tại sao trên cả hai bảng hủy món và hoàn tiền, cột khóa ngoại trỏ về dòng món lại cho phép giá trị rỗng (`NULL`)?
- Vì trong thực tế có **hai phạm vi hủy hoặc hoàn**:
  - Hủy/hoàn **một món cụ thể** trong đơn → điền cả mã đơn hàng và mã dòng món bị hủy/hoàn.
  - Hủy/hoàn **toàn bộ đơn hàng** (hoặc hoàn một khoản phí phục vụ chung của cả đơn) → chỉ cần gắn mã đơn hàng, còn cột mã dòng món để `NULL`.

###### 161. Trong quy trình hủy món và hoàn tiền, tại sao đều phải lưu cả người thực hiện yêu cầu lẫn người phê duyệt?
- Để **kiểm soát gian lận nội bộ** trong nhà hàng: nhân viên phục vụ hoặc thu ngân không được tự ý hủy món hay tự hoàn tiền bỏ túi mà phải có bước quản lý/Admin kiểm tra xác nhận. Lưu riêng hai khóa ngoại (`người yêu cầu` và `người duyệt`) giúp truy trách nhiệm rõ ràng khi kiểm toán cuối ngày.

###### 162. Khi thực hiện nghiệp vụ hủy một dòng món đang chờ bếp, cần thực hiện những thao tác gì trên các bảng liên quan để dữ liệu luôn nhất quán?
- Bọc trong một **Transaction** gồm 2 bước đồng bộ:
  1. Cập nhật trạng thái bếp của dòng món đó thành đã hủy (`cancelled`) để màn hình KDS ngừng hiển thị và công thức tính tiền hóa đơn (Q4) không còn cộng tiền món/topping của dòng đó.
  2. Chèn thêm một bản ghi vào bảng **Phiếu hủy món** ghi rõ mã đơn, mã dòng món, số lượng hủy, lý do, người yêu cầu và người phê duyệt.

---

## Phần 10: Ý tưởng Truy vấn Vận hành Chi tiết (Bàn – Khách – Gọi món – Thanh toán – Nhân viên phụ trách)

###### 163. Tại sao trong thiết kế CSDL hiện tại chưa truy xuất được danh tính "khách hàng nào" (theo tên hoặc số điện thoại) mà chỉ truy xuất được theo bàn ăn, loại đơn hàng và số lượng khách?
- Vì trong 33 bảng hiện tại, hệ thống thiết kế theo mô hình **POS phục vụ trực tiếp tại bàn/quầy**, chưa tách thực thể Khách hàng (`customer`) và không lưu tên hay số điện thoại khách trên đầu đơn hàng.
- Thay vào đó, một lượt phục vụ khách được nhận diện qua **bàn ăn** (với khách ăn tại chỗ), **loại đơn hàng** (Tại bàn, Mang đi, Giao hàng), **số lượng khách (`covers`)** và phần **ghi chú (`notes`)** trên đơn hàng. Muốn biết định danh khách hàng cá nhân thì phải mở rộng thêm bảng Khách hàng.

###### 164. Làm thế nào để viết truy vấn xem chi tiết một bàn cụ thể đang ngồi (hoặc tra từ mã QR bàn) đã gọi những món gì, kèm tùy chọn/topping, số lượng, thành tiền và trạng thái bếp hiện tại của từng món?
- Xuất phát từ bảng **Bàn ăn** (lọc theo tên bàn hoặc mã `qr_token`), nối sang **Đơn hàng** với điều kiện đơn đang mở (`status = 'open'`), rồi nối sang **Dòng món trong đơn**, **Món ăn**, và `LEFT JOIN` sang **Tùy chọn của dòng món** cùng **Tùy chọn gốc**.
- Gom nhóm theo từng dòng món (dùng `GROUP_CONCAT` ghép tên các tùy chọn của món đó thành một chuỗi gọn, và `COALESCE(SUM(giá_topping), 0)` tính tổng tiền topping đi kèm), giúp nhân viên hoặc khách quét QR thấy rõ từng món đã gọi, tổng tiền từng dòng và món nào đã bưng ra hay đang nấu.

###### 165. Khác với màn hình bếp (Q5) chỉ hiện món đang chờ hoặc đang nấu, làm sao viết truy vấn để thu ngân và phục vụ xem được toàn bộ lịch sử gọi món của một bàn (gồm cả món đã phục vụ và món đã hủy) để đối chiếu với khách?
- Dùng cấu trúc nối bảng tương tự màn hình bếp (Bàn ăn → Đơn hàng → Dòng món → Món ăn), nhưng **bỏ bộ lọc trạng thái bếp chỉ lấy món chưa xong**, giữ lại mọi trạng thái gồm chờ làm, đang nấu, đã phục vụ (`served`) lẫn đã hủy (`cancelled`), và có thể nối thêm `LEFT JOIN` sang **Phiếu hủy món** để hiện luôn lý do nếu món bị hủy.
- Nhờ vậy, khi khách thắc mắc tại bàn *"món này gọi rồi sao chưa thấy lên"* hoặc *"món này đã hủy chưa"*, thu ngân kiểm tra được toàn bộ diễn biến của bàn đó.

###### 166. Làm thế nào để viết truy vấn xác định những bàn nào đang có khách ngồi (hoặc đơn hàng đang mở) nhưng chưa thanh toán đồng nào, hoặc mới thanh toán một phần (còn thiếu tiền)?
- Xuất phát từ **Đơn hàng** (lọc trạng thái đang mở `open` hoặc chưa hoàn tất), nối `LEFT JOIN` sang **Bàn ăn** và **Loại đơn**, đồng thời tính **tổng tiền phải trả** (tiền món hợp lệ + tiền topping hợp lệ + phí phục vụ) và **tổng tiền đã thanh toán** (từ bảng Giao dịch thanh toán gom nhóm theo từng đơn hàng trong truy vấn con).
- Sau đó dùng điều kiện lọc **`tiền_đã_thanh_toán = 0`** để ra các bàn chưa trả đồng nào, hoặc **`tiền_đã_thanh_toán < tổng_phải_trả`** để phát hiện các bàn/đơn còn thiếu tiền chưa thu đủ.

###### 167. Làm thế nào để viết truy vấn xem lịch sử thanh toán chi tiết của từng bàn / từng đơn hàng (biết chính xác đơn nào đã trả bao nhiêu tiền, trả bằng hình thức nào, lúc nào và do thu ngân nào thu)?
- Xuất phát từ bảng **Giao dịch thanh toán**, nối lên **Đơn hàng**, nối sang **Hình thức thanh toán**, `LEFT JOIN` sang **Bàn ăn** (hoặc Loại đơn cho đơn mang về) và `LEFT JOIN` sang **Nhân viên** theo khóa ngoại **thu ngân (`cashier`)** trên đầu đơn hàng.
- Sắp xếp theo thời gian thanh toán (`paid_at`) để xem trọn vẹn từng lượt thu tiền: bàn nào, mã đơn nào, thu ngân nào thu, hình thức trả (tiền mặt/chuyển khoản/thẻ) và số tiền từng lần.

###### 168. Khi một đơn hàng thanh toán nhiều lần bằng nhiều hình thức (ví dụ tiền mặt kết hợp chuyển khoản), làm sao viết truy vấn hiển thị gọn mỗi đơn một dòng kèm danh sách các hình thức đã trả và tổng tiền đã thu?
- Nối **Đơn hàng** với **Giao dịch thanh toán** và **Hình thức thanh toán**, rồi **gom nhóm theo từng đơn hàng**.
- Trong phần hiển thị, dùng **`SUM(amount)`** để cộng tổng số tiền đã thu của đơn đó và dùng **`GROUP_CONCAT`** ghép tên hình thức kèm số tiền (hoặc tên các hình thức đã dùng) thành một cột tóm tắt gọn trên một dòng duy nhất cho mỗi hóa đơn.

###### 169. Làm thế nào để viết truy vấn kiểm tra xem nhân viên phục vụ nào đang phụ trách những bàn hoặc đơn hàng nào, và thống kê doanh số bán hàng theo từng nhân viên phục vụ?
- Xuất phát từ bảng **Nhân viên** (hoặc nối với Vai trò lọc nhân viên Phục vụ), nối sang **Đơn hàng** theo khóa ngoại **người lập đơn (`user`)** và `LEFT JOIN` sang **Bàn ăn**.
- Nếu xem các bàn đang phục vụ hiện tại: lọc `order.status = 'open'` để biết mỗi phục vụ đang chăm những bàn nào. Nếu thống kê doanh số bán hàng: lọc các đơn đã hoàn tất, nối sang **Dòng món** (không hủy) và gom nhóm theo nhân viên phục vụ để đếm số đơn (`COUNT(DISTINCT order.id)`) và cộng tổng doanh số món do nhân viên đó phục vụ.

###### 170. Làm thế nào để thống kê tổng số hóa đơn và tổng số tiền thu được theo từng nhân viên thu ngân trong một ngày hoặc một ca làm việc để đối chiếu trách nhiệm thu quỹ?
- Xuất phát từ **Đơn hàng** nối sang **Nhân viên** theo khóa ngoại **thu ngân (`cashier`)** và nối sang **Giao dịch thanh toán**.
- Lọc theo khoảng thời gian thanh toán trong ngày hoặc khung giờ của ca làm việc, gom nhóm theo từng thu ngân để tính số hóa đơn đã thu (`COUNT(DISTINCT order.id)`) và tổng số tiền thực thu (`SUM(order_payment.amount)`). Cách này giúp quản lý đối chiếu ngay thu ngân nào đang cầm bao nhiêu tiền trước khi chốt ca.

###### 171. Làm thế nào để truy vấn xem lịch sử các lượt khách đã từng ngồi và đặt món tại một bàn ăn cụ thể trong ngày (hôm nay bàn đó đón mấy lượt khách, tổng số khách và tổng doanh thu bàn đó mang lại)?
- Lọc bảng **Đơn hàng** theo đúng mã bàn cần xem và khoảng thời gian tạo đơn trong ngày hôm đó (loại bỏ đơn bị hủy hoàn toàn `voided`), nối sang phần tính tổng tiền từng đơn (hoặc nối với tổng thanh toán).
- Để xem chi tiết từng lượt khách: liệt kê từng đơn hàng kèm giờ vào (`created_at`), giờ đi (`completed_at`), số khách (`covers`) và tổng tiền của lượt đó. Để tổng hợp trong ngày: gom nhóm theo bàn ăn để tính số lượt khách (`COUNT(order.id)`), tổng số khách (`SUM(covers)`) và tổng doanh thu bàn đó tạo ra.

###### 172. Nếu khách hàng quét mã QR tại bàn để xem hóa đơn tạm tính hiện tại của bàn mình, câu truy vấn cần đi qua những điều kiện lọc nào để lấy đúng đơn đang mở hiện tại mà không lẫn các đơn đã hoàn tất trước đó trong ngày?
- Một bàn trong ngày có thể phục vụ nhiều lượt khách nên sẽ có nhiều đơn hàng gắn cùng mã bàn đó (các lượt trước có trạng thái `completed`, chỉ lượt đang ngồi hiện tại mới có trạng thái `open`).
- Vì vậy, khi tra từ `qr_token` của bảng **Bàn ăn** nối sang **Đơn hàng**, bắt buộc phải lọc đồng thời: bàn chưa bị xóa mềm, **trạng thái đơn hàng phải là đang mở (`status = 'open'`)** và đơn chưa bị xóa mềm, sắp xếp theo thời gian tạo mới nhất.

###### 173. Với các đơn hàng Mang đi hoặc Giao hàng (không gắn bàn ăn), làm thế nào để truy vấn danh sách các đơn đang mở chờ chế biến hoặc chờ giao, kèm toàn bộ món ăn và ghi chú đóng gói?
- Xuất phát từ **Đơn hàng** nối với **Loại đơn hàng**, lọc tên loại đơn thuộc nhóm Mang đi / Giao hàng (hoặc đơn có cột bàn ăn là `NULL`) và trạng thái đơn đang mở (`status = 'open'`).
- Sau đó nối sang **Dòng món trong đơn** (loại bỏ món hủy) và **Món ăn** để lấy danh sách từng món, số lượng, trạng thái bếp và cả ghi chú đóng gói của từng món (như *"Đóng hộp riêng"* trong dữ liệu mẫu) lẫn ghi chú chung trên đầu đơn hàng.

###### 174. Làm thế nào để viết truy vấn thống kê tổng doanh thu, số lượng đơn hàng và tổng số lượt khách (`covers`) theo từng loại hình phục vụ (Tại bàn, Mang đi, Giao hàng)?
- Xuất phát từ bảng **Loại đơn hàng** (bên trái), dùng `LEFT JOIN` sang **Đơn hàng** (lọc bỏ đơn hủy `voided` và đơn chưa xóa mềm) và ghép với truy vấn con tính tổng tiền của từng đơn hàng.
- Gom nhóm theo từng loại đơn hàng để đếm số đơn (`COUNT`), cộng tổng số khách (`SUM(covers)`) và cộng tổng doanh thu. Cách này giúp chủ quán đánh giá ngay tỷ trọng doanh thu giữa ăn tại chỗ và bán mang đi/giao hàng.

###### 175. Làm thế nào để tính giá trị trung bình trên mỗi hóa đơn và mức chi tiêu trung bình trên mỗi đầu khách (`covers`) từ dữ liệu bán hàng?
- Từ tập các **Đơn hàng đã hoàn tất**, tính tổng doanh thu của từng đơn (từ chi tiết món hợp lệ + topping + phí phục vụ).
- Lấy **Tổng doanh thu tất cả các đơn chia cho Tổng số đơn hàng** để ra giá trị trung bình một hóa đơn (`AOV`), và lấy **Tổng doanh thu chia cho Tổng số khách (`SUM(covers)`)** (tránh chia cho 0 bằng `NULLIF`) để ra mức chi tiêu trung bình trên mỗi khách hàng.

###### 176. Làm thế nào để viết truy vấn tìm khung giờ cao điểm trong ngày (thống kê số lượng đơn hàng hoặc lượng món gọi theo từng khung giờ) để bố trí nhân sự ca làm hợp lý?
- Truy vấn trên bảng **Đơn hàng** (hoặc **Dòng món**), dùng hàm trích xuất giờ trong ngày từ mốc thời gian tạo đơn (`HOUR(created_at)`) trong một khoảng ngày cần phân tích, loại bỏ đơn hủy.
- Gom nhóm theo từng khung giờ (`0`–`23`), đếm số lượng đơn hàng mở mới, tổng số khách (`SUM(covers)`) và tổng số món được gọi ở khung giờ đó, rồi sắp xếp giảm dần để nhận diện ngay những giờ cao điểm (như trưa 11h–13h, tối 18h–20h).

###### 177. Trong nghiệp vụ chuyển bàn (khách đang ngồi bàn này chuyển sang bàn khác khi đang ăn dở), CSDL cần cập nhật những thực thể nào và bọc xử lý ra sao để dữ liệu bàn và đơn hàng luôn đồng bộ?
- Bọc toàn bộ thao tác trong một **Transaction** gồm 3 cập nhật đồng bộ:
  1. Kiểm tra bàn đích đang ở trạng thái trống (`available`) và chưa bị xóa mềm.
  2. Cập nhật khóa ngoại bàn ăn trên **Đơn hàng** đang mở sang mã bàn mới (toàn bộ dòng món, topping và thanh toán cũ tự động đi theo đơn hàng mà không phải sửa từng dòng con).
  3. Cập nhật trạng thái **Bàn cũ** về trống (`available`) và **Bàn mới** sang đang có khách (`occupied`).

###### 178. Trong nghiệp vụ gộp bàn hoặc gộp hai đơn hàng của cùng một nhóm khách, ý tưởng xử lý dữ liệu trên CSDL đối với các dòng món, tùy chọn, thanh toán và trạng thái bàn như thế nào?
- Chọn một đơn hàng làm **đơn chính** giữ lại, đơn còn lại là **đơn nguồn** cần gộp vào, thực hiện trong một **Transaction**:
  1. Chuyển toàn bộ các **Dòng món** (tùy chọn của dòng món tự động đi theo dòng món) và các **Giao dịch thanh toán** (nếu có) từ đơn nguồn sang trỏ về mã đơn chính; cộng dồn số khách (`covers`) và phí phục vụ (nếu cần) vào đơn chính.
  2. Đánh dấu đơn nguồn sang trạng thái đã hủy/đã gộp (hoặc xóa mềm) và giải phóng bàn cũ của đơn nguồn về trạng thái trống (`available`).

###### 179. Trong nghiệp vụ tách bàn hoặc tách hóa đơn (một bàn đông khách muốn chia thành 2 hóa đơn tính tiền riêng), thiết kế DB hiện tại hỗ trợ xử lý theo ý tưởng nào?
- Vì đơn hàng chỉ giữ bàn là khóa ngoại cho phép một bàn có thể có nhiều đơn (hoặc chuyển sang bàn khác), để tách hóa đơn ta thực hiện trong một **Transaction**:
  1. Tạo một **Đơn hàng mới** (có thể gắn cùng bàn đó hoặc gắn sang bàn mới tách).
  2. Chuyển một số **Dòng món** được tách từ đơn cũ sang trỏ về mã đơn hàng mới (nếu tách một phần số lượng trên cùng một dòng món, ví dụ 4 tô phở tách 2 tô sang đơn mới, thì giảm số lượng ở dòng cũ xuống 2 và tạo dòng mới số lượng 2 ở đơn mới kèm bản sao tùy chọn).

###### 180. Tại sao sau khi thu ngân hoàn tất thanh toán một đơn hàng tại bàn, ngoài việc đổi trạng thái đơn hàng thì cần chú ý cập nhật trạng thái bàn ăn, và nếu quên cập nhật sẽ ảnh hưởng gì tới truy vấn sơ đồ bàn (Q3)?
- Vì thuộc tính trạng thái trên **Bàn ăn (`floor_table.status`)** được lưu độc lập với trạng thái **Đơn hàng (`order.status`)** để truy vấn sơ đồ bàn (Q3) chạy nhanh trực tiếp trên 2 bảng mà không cần kiểm tra toàn bộ lịch sử đơn hàng.
- Nếu khi thanh toán xong đơn hàng mà quên đổi trạng thái bàn về `available`, sơ đồ bàn (Q3) và truy vấn tìm bàn trống sẽ **báo nhầm bàn đó vẫn đang có khách**, khiến lễ tân/phục vụ không xếp được khách mới vào ngồi.

###### 181. Làm thế nào để truy vấn phát hiện những bàn đang giữ trạng thái "đang có khách" (`occupied`) nhưng thực tế lại không có đơn hàng nào đang mở (`open`) do lỗi thao tác?
- Xuất phát từ bảng **Bàn ăn**, lọc những bàn chưa bị xóa mềm và đang có trạng thái là `occupied`.
- Dùng **`NOT EXISTS`** (hoặc `LEFT JOIN ... IS NULL` với điều kiện `order.status = 'open'` đặt trong `ON`) kiểm tra sang bảng **Đơn hàng** để tìm những bàn không có bất kỳ đơn hàng nào đang mở gắn với bàn đó — qua đó giúp quản lý phát hiện và đặt lại trạng thái bàn về trống kịp thời.

###### 182. Nếu nhà hàng mở rộng thêm bảng Khách hàng (`customer`) nối vào bảng Đơn hàng, câu truy vấn kiểm tra "khách hàng nào đặt món gì và thanh toán bằng hình thức nào" sẽ bổ sung phép nối và cách gom nhóm ra sao?
- Từ bảng **Khách hàng** nối sang **Đơn hàng**, rồi mở ra hai hướng:
  - Để xem **khách nào đặt món gì**: nối từ Đơn hàng → Dòng món (không hủy) → Món ăn (kèm `LEFT JOIN` tùy chọn món), giúp liệt kê từng món khách đã gọi hoặc gom nhóm theo `(khách hàng, món ăn)` để biết món ruột của từng khách.
  - Để xem **khách nào thanh toán thế nào**: nối từ Đơn hàng → Giao dịch thanh toán → Hình thức thanh toán (lưu ý không nối song song hai nhánh 1–N Dòng món và Giao dịch thanh toán cùng lúc để tính tổng tiền, mà tách truy vấn con giống cách làm của Q4 để tránh nhân bản sai số tiền).

---

## Phần 11: Kết ca cuối ngày & Đối soát quỹ (Test 4.4 & Q8)

###### 183. Ý tưởng thiết kế bảng kết ca cuối ngày là gì và nó lưu giữ những thành phần tiền tệ nào?
- Bảng kết ca cuối ngày (`day_closing`) đóng vai trò là **biên bản bàn giao và chốt sổ quỹ tiền** cuối ca hoặc cuối ngày của thu ngân, lưu lại mốc thời gian của phiên làm việc (`date_from`, `date_to`), trạng thái mở/đóng (`open`/`closed`), ghi chú và **5 thành phần tiền tệ**:
  1. Quỹ đầu ca (`opening_balance` — tiền lẻ chuẩn bị đầu ngày).
  2. Tổng tiền mặt thu được trong ca (`total_cash`).
  3. Tổng các hình thức thanh toán khác như chuyển khoản, thẻ (`total_other_payments`).
  4. Chi phí hoặc khoản hoàn tiền chi ra (`expenses`).
  5. Quỹ chốt ca thực tế bàn giao (`closing_balance`).

###### 184. Trong một phiếu kết ca cuối ngày, tại sao lại phân biệt hai khóa ngoại khác nhau là người mở ca và người chốt ca?
- Để phân tách **trách nhiệm bàn giao theo ca trực**: thường nhân viên thu ngân ca sáng là người kiểm đếm quỹ đầu giờ để **mở ca (`opened_by`)**, còn đến cuối ngày thì quản lý hoặc thu ngân trực cuối ngày kiểm tra tiền thực tế, đối chiếu giao dịch hoàn tiền để **chốt ca (`closed_by`)**.

###### 185. Làm thế nào để kiểm tra tính đúng đắn của quỹ chốt ca trên phiếu kết ca (như Q8)? Nêu công thức cân đối quỹ?
- Công thức cân đối quỹ chuẩn (đã kiểm chứng trong báo cáo Q8 và test 4.4) là:
  `Quỹ tính toán = Quỹ đầu ca + Tổng tiền mặt + Tổng thanh toán khác - Chi phí/Hoàn tiền`.
- Nếu `Quỹ tính toán` khớp đúng bằng cột `Quỹ chốt ca` (`closing_balance`), sổ quỹ kết ca cân đối chính xác; nếu lệch chứng tỏ có sai sót hoặc thất thoát tiền khi kiểm đếm bàn giao.

###### 186. Làm thế nào để đối soát chéo số liệu "tổng tiền mặt" và "tổng thanh toán khác" ghi trên phiếu kết ca với dữ liệu giao dịch thanh toán thực tế phát sinh trong khung giờ của ca đó?
- Truy vấn trên bảng **Giao dịch thanh toán** nối sang **Hình thức thanh toán**, lọc các giao dịch có thời điểm thanh toán (`paid_at`) nằm giữa `date_from` và `date_to` của phiếu kết ca.
- Dùng tổng hợp có điều kiện (`SUM(CASE WHEN loại = 'cash' THEN amount ELSE 0 END)`) để tính tổng tiền mặt thực tế và `SUM(CASE WHEN loại <> 'cash' THEN amount ELSE 0 END)` để tính tổng thanh toán khác, rồi so sánh trực tiếp với hai cột tương ứng trên phiếu kết ca.

###### 187. Khi có giao dịch hoàn tiền cho khách trong ca làm, số tiền hoàn đó được phản ánh như thế nào vào công thức tính quỹ chốt ca cuối ngày?
- Tổng số tiền đã hoàn trả trong ca (như 55.000 hoàn tiền món gỏi cuốn trong dữ liệu mẫu hoặc 10.000 hoàn tiền topping ở test 4.4) được ghi nhận cộng vào khoản **chi phí/hoàn tiền (`expenses`)** và **trừ đi** khi tính quỹ chốt ca cuối ngày, giúp tổng quỹ cuối ngày khớp với số tiền thực còn lại sau khi đã hoàn trả cho khách.

###### 188. Nếu nhà hàng có nhiều ca làm trong một ngày (ca sáng, ca chiều) hoặc nhiều quầy thu ngân chốt ca riêng, thiết kế bảng kết ca hiện tại đáp ứng như thế nào nhờ khung thời gian từ lúc bắt đầu đến lúc kết thúc?
- Vì mỗi phiếu kết ca lưu cặp thời điểm **`date_from` và `date_to` kiểu `DATETIME(3)`** (có cả ngày lẫn giờ đến mili-giây) kèm người mở ca/chốt ca riêng, nhà hàng hoàn toàn có thể mở nhiều phiếu kết ca trong cùng một ngày (ví dụ 07:00–15:00 cho ca sáng, 15:00–23:00 cho ca chiều) và lọc đối soát giao dịch chính xác theo từng khung giờ hoặc theo thu ngân phụ trách.

---

## Phần 12: Toàn vẹn dữ liệu, Kỹ thuật MySQL, Kiểm thử hệ thống & Mở rộng (Test 4.5–4.7)

###### 189. Tại sao các thuộc tính tính toán được (như tổng tiền đơn hàng) lại không lưu cứng thành một cột trên bảng đơn hàng mà phải tính động qua truy vấn?
- Vì trong suốt lúc khách đang ăn, đơn hàng liên tục thay đổi (gọi thêm món, thêm topping, hủy một món, thay đổi phí phục vụ). Nếu lưu cứng một cột tổng tiền trên đầu đơn mà quên cập nhật đồng bộ ở một thao tác nào đó, dữ liệu đầu đơn và chi tiết món sẽ lập tức **mâu thuẫn nhau (dị thường cập nhật)**. Tính động từ chi tiết món hợp lệ + topping + phí giúp số liệu luôn đúng tuyệt đối.

###### 190. Ngược lại, tại sao một số bảng như đầu phiếu nhập kho hay phiếu kết ca lại lưu sẵn cột tổng tiền dù có thể cộng từ chi tiết, và làm sao kiểm soát rủi ro lệch số liệu?
- Các chứng từ như **phiếu nhập kho** và **phiếu kết ca** mang tính **chốt sổ kế toán** (ít biến động sau khi ghi sổ/đóng ca) và thường được in hoặc đối chiếu trực tiếp với hóa đơn giấy của nhà cung cấp hoặc tiền mặt thực đếm trong két.
- Lưu sẵn giúp phát hiện ngay nếu chi tiết bị sửa ngầm hoặc hóa đơn nhà cung cấp cộng sai, đồng thời được kiểm soát chặt bằng **truy vấn đối soát tự động** (`HAVING ABS(tổng_đầu_phiếu - tổng_chi_tiết) > 0.01`) trong bộ test.

###### 191. Trong thiết kế có những loại khóa nào (khóa chính, khóa ngoại, khóa duy nhất đơn cột, khóa duy nhất tổ hợp nhiều cột)? Hãy nêu vai trò và ví dụ cho từng loại?
- **Khóa chính (`PRIMARY KEY`):** cột `id` ở cả 33 bảng, định danh duy nhất mỗi dòng dữ liệu và làm đích cho các tham chiếu.
- **Khóa ngoại (`FOREIGN KEY`):** tổng cộng 51 khóa ngoại liên kết giữa các bảng, đảm bảo toàn vẹn tham chiếu và chặn dữ liệu mồ côi.
- **Khóa duy nhất đơn cột (`UNIQUE KEY`):** chống trùng mã nghiệp vụ trên các cột không phải `id` (ví dụ: tên đăng nhập, mã nhân viên, mã QR bàn, mã món, số đơn hàng, mã đơn vị tính, mã nguyên liệu, số phiếu nhập, số phiếu xuất).
- **Khóa duy nhất tổ hợp nhiều cột:** chống trùng cặp liên kết trong các bảng trung gian N–N (ví dụ cặp Thực đơn – Món ăn, Món ăn – Nhóm tùy chọn, Món ăn – Nguyên liệu).

###### 192. Tại sao trong nhiều bảng trung gian N–N (như bảng giá món theo thực đơn, bảng gán nhóm tùy chọn cho món, bảng công thức định lượng), ngoài khóa chính riêng còn tạo thêm ràng buộc duy nhất cho cặp hai khóa ngoại?
- Vì khi chọn dùng một cột `id` riêng làm khóa chính thống nhất cho cả 33 bảng, nếu không thêm `UNIQUE` lên cặp `(FK1, FK2)` thì CSDL vẫn cho phép chèn nhiều dòng có cùng một cặp liên kết nhưng khác `id` (ví dụ gán 2 lần Thịt bò vào cùng món Phở). Ràng buộc duy nhất tổ hợp giúp khóa chặt tính duy nhất của cặp quan hệ N–N.

###### 193. Tại sao file tạo bảng và file tạo khóa ngoại lại được tách thành hai script riêng biệt thay vì viết gộp khóa ngoại ngay trong lệnh tạo bảng?
- Vì nếu viết khóa ngoại ngay trong `CREATE TABLE`, người chạy script bắt buộc phải sắp xếp chính xác thứ tự tạo bảng cha trước bảng con; đặc biệt các bảng **tự tham chiếu** (như danh mục cha–con) hoặc tham chiếu vòng dễ gặp lỗi thứ tự.
- Tách riêng file tạo 33 bảng + chỉ mục trước rồi mới chạy file thêm 51 khóa ngoại bằng `ALTER TABLE` giúp chạy không phụ thuộc thứ tự, dễ kiểm soát toàn bộ 51 ràng buộc tại một chỗ.

###### 194. Trong file tạo khóa ngoại có sử dụng lệnh tạm tắt kiểm tra khóa ngoại ở đầu và bật lại ở cuối; ý nghĩa của việc này là gì?
- Lệnh `SET FOREIGN_KEY_CHECKS = 0` tạm thời bỏ qua kiểm tra ràng buộc trong lúc đang chạy hàng loạt lệnh `ALTER TABLE ADD CONSTRAINT` nối chéo giữa 33 bảng, tránh lỗi vướng thứ tự hoặc dữ liệu nền tạm thời, sau đó bật lại `= 1` ngay khi xong để đảm bảo mọi thao tác chèn/sửa/xóa sau này đều được kiểm tra khóa ngoại nghiêm ngặt.

###### 195. Giải thích sự khác biệt giữa ba hành vi xóa trên khóa ngoại: `ON DELETE CASCADE`, `ON DELETE RESTRICT` và `ON DELETE SET NULL`, kèm ví dụ áp dụng trong CSDL nhà hàng?
- **`CASCADE` (xóa theo chuỗi):** Xóa bản ghi cha thì tự động xóa toàn bộ dòng con phụ thuộc (ví dụ: xóa đơn hàng thì xóa luôn dòng món và thanh toán của đơn đó; xóa phiếu nhập thì xóa các dòng hàng nhập bên trong).
- **`RESTRICT` (cấm xóa):** Từ chối không cho xóa cha nếu đã có dữ liệu con tham chiếu tới (ví dụ: cấm xóa món ăn nếu đã từng nằm trong đơn hàng; cấm xóa nhà cung cấp hay nguyên liệu nếu đã từng nhập/xuất kho hoặc nằm trong công thức).
- **`SET NULL` (gán rỗng):** Cho phép xóa bản ghi tham chiếu phụ và tự động đặt cột khóa ngoại ở bảng con về `NULL` để giữ lại lịch sử giao dịch (ví dụ: xóa bàn ăn thì đơn hàng cũ giữ nguyên tiền và chi tiết, chỉ có cột bàn thành `NULL`).

###### 196. Tại sao khi cập nhật khóa chính (`ON UPDATE CASCADE`), toàn bộ 51 khóa ngoại đều đặt chế độ tự động cập nhật theo bảng cha?
- Để đảm bảo **tính nhất quán đồng bộ**: nếu vì lý do kỹ thuật cần đổi mã định danh `id` ở bảng cha (ví dụ đổi mã vai trò hoặc mã bàn), toàn bộ các cột khóa ngoại đang tham chiếu tới nó ở các bảng con sẽ tự động cập nhật theo mã mới, không bao giờ bị gãy liên kết.

###### 197. Phân tích ưu điểm và nhược điểm của cơ chế "xóa mềm" (dùng cột thời gian xóa) so với "xóa cứng" (lệnh `DELETE`), và cơ chế xóa mềm đòi hỏi phải lưu ý điều gì khi viết mọi câu truy vấn?
- **Ưu điểm:** Giữ lại toàn bộ lịch sử hóa đơn, chấm công, báo cáo doanh thu nhiều năm trước dù nhân viên đã nghỉ việc hay món ăn đã ngừng bán; dễ dàng khôi phục lại dữ liệu nếu lỡ thao tác nhầm.
- **Nhược điểm & lưu ý bắt buộc:** Dữ liệu vẫn nằm trong bảng nên mọi câu truy vấn nghiệp vụ (hiển thị danh sách, đăng nhập, đếm số lượng, báo cáo) **bắt buộc phải kèm điều kiện `deleted_at IS NULL`** để không lấy nhầm dữ liệu đã xóa.

###### 198. Nếu một bản ghi có ràng buộc duy nhất (như mã nhân viên, tên đăng nhập hoặc mã món ăn) bị xóa mềm, sau đó người dùng muốn tạo lại một bản ghi mới trùng mã đó thì vấn đề gì sẽ xảy ra với ràng buộc `UNIQUE` hiện tại?
- Vì bản ghi đã xóa mềm vẫn nằm vật lý trong bảng với giá trị mã/tên đăng nhập cũ, ràng buộc `UNIQUE` của MySQL sẽ **báo lỗi trùng khóa và chặn không cho tạo mới** trùng tên/mã đó nữa.
- Cách khắc phục khi mở rộng thực tế là: hoặc nối thêm hậu tố thời gian vào mã khi xóa mềm, hoặc dùng cột sinh ảo kết hợp với trạng thái chưa xóa để chỉ ép duy nhất trên các bản ghi đang hoạt động.

###### 199. Tại sao tất cả các bảng đều chọn Storage Engine là `InnoDB` thay vì `MyISAM`?
- Vì **`InnoDB`** là engine mặc định hỗ trợ đầy đủ **ràng buộc khóa ngoại (`FOREIGN KEY`)**, **giao dịch ACID (`Transaction` / `COMMIT` / `ROLLBACK`)**, và **khóa mức dòng (`row-level locking`)** cho nhiều thu ngân/phục vụ thao tác song song mà không bị khóa cứng cả bảng. Trong khi đó `MyISAM` không hỗ trợ khóa ngoại lẫn Transaction.

###### 200. Ý nghĩa của Transaction (`START TRANSACTION`, `COMMIT`, `ROLLBACK`) trong CSDL là gì? Hãy nêu ít nhất ba nghiệp vụ trong hệ thống nhà hàng bắt buộc phải dùng Transaction?
- Transaction đảm bảo tính **"tất cả hoặc không gì cả" (Atomicity)**: một chuỗi nhiều câu lệnh SQL liên quan phải cùng thành công hết mới lưu vĩnh viễn (`COMMIT`); nếu bất kỳ bước nào lỗi thì hủy toàn bộ quay về trạng thái ban đầu (`ROLLBACK`).
- **3 nghiệp vụ bắt buộc dùng Transaction:**
  1. **Thanh toán hoàn tất đơn hàng:** ghi các dòng giao dịch thanh toán + đổi trạng thái đơn sang hoàn tất + giải phóng bàn về trống.
  2. **Ghi sổ nhập/xuất kho:** đổi trạng thái phiếu sang `posted` + cộng/trừ tồn kho + cập nhật giá bình quân nguyên liệu.
  3. **Hủy món hoặc hoàn tiền:** cập nhật trạng thái dòng món/đơn hàng + tạo phiếu hủy hoặc phiếu hoàn tiền.

###### 201. Khi xảy ra lỗi ràng buộc khóa ngoại trong lúc đang chạy một Transaction nhiều bước (ví dụ chèn đơn hàng xong rồi chèn dòng món bị lỗi), cơ chế `ROLLBACK` giúp bảo vệ dữ liệu như thế nào (như bài test 4.5)?
- Nếu không có Transaction, phần đầu đơn hàng vừa chèn sẽ bị kẹt lại trong CSDL thành một **"đơn hàng rỗng không có món"** gây rác dữ liệu.
- Nhờ bọc trong Transaction, khi câu lệnh sau gặp lỗi (hoặc ứng dụng ném lỗi rồi gọi `ROLLBACK`), toàn bộ thao tác chèn đơn hàng trước đó bị hoàn tác sạch sẽ (trả về `0` bản ghi như trong test 4.5), giữ cho CSDL luôn nhất quán.

###### 202. Điều gì xảy ra nếu cố tình chèn một dòng món ăn trỏ tới một mã đơn hàng không tồn tại (dữ liệu mồ côi)?
- Nhờ ràng buộc khóa ngoại trên Engine `InnoDB`, MySQL sẽ **lập tức từ chối câu lệnh chèn với mã lỗi toàn vẹn tham chiếu (lỗi 1452 — Cannot add or update a child row: a foreign key constraint fails)**, ngăn chặn triệt để việc sinh ra dòng món mồ côi không có đơn cha.

###### 203. Tại sao CSDL lại sử dụng bộ mã `utf8mb4` và collation `utf8mb4_bin`? Điều này ảnh hưởng như thế nào đến việc tìm kiếm chuỗi tiếng Việt có dấu và phân biệt chữ hoa/thường?
- **`utf8mb4`** hỗ trợ đầy đủ 4 byte trên mỗi ký tự, giúp lưu trọn vẹn tiếng Việt có dấu và các ký tự biểu tượng cảm xúc (emoji, như đã kiểm chứng ở test 4.2).
- Collation **`utf8mb4_bin`** so sánh chuỗi theo mã nhị phân chính xác từng byte, nghĩa là **phân biệt tuyệt đối chữ hoa – chữ thường và phân biệt dấu tiếng Việt** (khác với `_ci` không phân biệt hoa thường), rất tốt để kiểm tra chính xác mã định danh, tên đăng nhập hay mật khẩu.

###### 204. Trong môi trường `utf8mb4_bin` phân biệt hoa thường, làm thế nào để viết câu truy vấn tìm kiếm tên món ăn hoặc tên nhân viên mà không phân biệt chữ hoa và chữ thường?
- Khi tìm kiếm gần đúng cho người dùng (như tìm món có chữ `"bò"` trong `"Phở bò"` hay `"Bò lúc lắc"`), ta chuyển cả cột dữ liệu và từ khóa tìm kiếm về cùng dạng chữ thường bằng hàm **`LOWER(...)`** trước khi dùng `LIKE` (hoặc ép collation tạm thời sang dạng không phân biệt hoa thường `_unicode_ci` ngay trong mệnh đề tìm kiếm).

###### 205. Việc đặt độ dài khóa chính là `VARCHAR(512)` trong hệ thống mang lại lợi ích gì và cần lưu ý gì khi đánh chỉ mục tổ hợp hai khóa ngoại (ví dụ giới hạn chiều dài tiền tố chỉ mục trong MySQL)?
- **Lợi ích:** Độ dài `512` đủ rộng để chứa linh hoạt cả mã chuỗi minh họa dễ đọc (như `'u-admin'`, `'ord-01'`), UUID, lẫn khóa ghép hoặc định danh sinh từ hệ thống ngoài mà không sợ tràn độ dài.
- **Lưu ý kỹ thuật rất hay:** Trong MySQL `InnoDB` với bộ mã `utf8mb4` (tốn tối đa 4 byte/ký tự), giới hạn tối đa cho một khóa chỉ mục là `3072 bytes` (~768 ký tự). Nếu đánh `UNIQUE KEY` tổ hợp hai cột `VARCHAR(512)` (tổng 1024 ký tự = 4096 bytes) sẽ vượt quá giới hạn nên trong file tạo bảng phải chỉ định **tiền tố chỉ mục (`(250)` ký tự cho mỗi cột)** để tổng nằm gọn trong ngưỡng cho phép.

###### 206. Trong thiết kế hiện tại, các cột tiền tệ và số lượng đang dùng kiểu số thực dấu phẩy động (`DOUBLE`); ưu nhược điểm của kiểu này so với kiểu số thập phân chính xác (`DECIMAL`) là gì khi làm hệ thống tài chính/kế toán?
- **`DOUBLE`** tính toán nhanh, gọn và linh hoạt với cả số lượng định lượng rất nhỏ (như `0.001 kg`), nhưng là số thực dấu phẩy động nhị phân nên có thể phát sinh **sai số làm tròn rất nhỏ ở phần thập phân** (chính vì vậy các câu truy vấn đối soát phải dùng ngưỡng so sánh `ABS(a - b) > 0.01`).
- **`DECIMAL(15, 2)`** lưu chính xác tuyệt đối từng chữ số thập phân (không sai số làm tròn), nên trong hệ thống kế toán/tài chính thực tế ngoài sản phẩm thường ưu tiên dùng `DECIMAL` cho các cột tiền tệ.

###### 207. Tại sao các cột thời gian hệ thống và thời gian giao dịch lại sử dụng độ chính xác đến mili-giây (`DATETIME(3)` / `TIMESTAMP(3)`), và sự khác nhau giữa `DATETIME` và `TIMESTAMP` trong MySQL là gì?
- Độ chính xác đến **mili-giây `(3)`** giúp phân biệt chính xác thứ tự các giao dịch diễn ra liên tiếp trong cùng một giây (như nhiều món gọi liên tục hoặc thanh toán sát nhau).
- **Khác biệt giữa `DATETIME` và `TIMESTAMP`:** `DATETIME` lưu đúng giá trị ngày giờ độc lập múi giờ với dải năm rộng (1000–9999), phù hợp cho giờ giao dịch nghiệp vụ (`clock_in`, `paid_at`, `created_at`); còn `TIMESTAMP` lưu theo UTC tự chuyển đổi theo múi giờ kết nối (dải đến năm 2038), thường dùng cho dấu vết kỹ thuật của hệ thống (`row_created_at`, `row_updated_at`).

###### 208. Hệ thống sử dụng các chỉ mục (`INDEX`) nào ngoài khóa chính và khóa duy nhất? Giải thích tác dụng của việc đánh chỉ mục kép trên cặp cột như `(status, created_at)` hay `(kitchen, kitchen_status)`?
- Ngoài `PK` và `UNIQUE`, toàn bộ các cột khóa ngoại đều được đánh chỉ mục đơn để tăng tốc độ phép nối (`JOIN`) và kiểm tra ràng buộc cha–con.
- **Chỉ mục kép (Composite Index)** được đánh đúng theo các truy vấn trọng yếu nhất:
  - `(status, created_at)` trên Đơn hàng: tăng tốc lọc các đơn đang mở/hoàn tất và sắp xếp theo thời gian (phục vụ màn hình thu ngân và báo cáo theo ngày).
  - `(kitchen, kitchen_status)` trên Dòng món: tăng tốc trực tiếp màn hình bếp KDS khi lọc món đang chờ/đang nấu theo từng trạm bếp (Q5).
  - `(user, work_date)` trên Lịch phân ca và `(user, clock_in)` trên Chấm công: tăng tốc tra cứu công và ca làm của từng nhân viên.

###### 209. Làm thế nào để viết truy vấn kiểm tra trên siêu dữ liệu của MySQL (`information_schema`) xem toàn bộ các bảng đã đủ số lượng, dùng đúng engine `InnoDB`, đúng collation và không có bảng nào bị thiếu khóa chính hay không (như Test 4.7)?
- Truy vấn trực tiếp vào bảng hệ thống **`information_schema.tables`** (lọc đúng tên database hiện tại và loại bảng là `BASE TABLE`):
  1. Đếm tổng số bảng phải đạt đúng `33`.
  2. Lọc tìm những bảng có `engine <> 'InnoDB'` hoặc `table_collation <> 'utf8mb4_bin'` — phải trả về `0 dòng`.
  3. Nối giữ bên trái từ `information_schema.tables` sang `information_schema.table_constraints` (loại `PRIMARY KEY`) và tìm dòng bị rỗng — phải trả về `0 dòng` để đảm bảo 100% bảng đều có khóa chính.

###### 210. Làm thế nào để dùng `information_schema` kiểm tra toàn bộ các khóa ngoại trong CSDL xem có khóa ngoại nào bị gãy tham chiếu hay không?
- Đếm trong **`information_schema.table_constraints`** với điều kiện loại ràng buộc là `FOREIGN KEY` để xác nhận đủ `51 khóa ngoại`.
- Sau đó nối giữ bên trái từ **`information_schema.referential_constraints`** sang **`information_schema.key_column_usage`** theo tên ràng buộc, lọc tìm các dòng có tên bảng được tham chiếu (`referenced_table_name`) bị `NULL` — nếu kết quả là `0 dòng` thì mọi khóa ngoại đều liên kết hợp lệ.

###### 211. Làm thế nào để kiểm tra trong CSDL đã nạp đủ số lượng Stored Procedure hay chưa?
- Truy vấn vào **`information_schema.routines`** (lọc theo tên database và `routine_type = 'PROCEDURE'`) hoặc chạy lệnh **`SHOW PROCEDURE STATUS`** theo tên database để kiểm đếm đủ `6 thủ tục` xác thực và quản lý tài khoản đã được nạp thành công.

###### 212. Khi chèn dữ liệu mẫu cho toàn bộ 33 bảng (như `003_seed_data.sql` và Test 4.6), tại sao phải sắp xếp thứ tự chèn các nhóm bảng (ví dụ phải chèn danh mục kho và nguyên liệu trước bảng công thức món ăn) dù nhóm thực đơn nằm trước nhóm kho?
- Vì khi bật kiểm tra khóa ngoại (`FOREIGN_KEY_CHECKS = 1`), MySQL bắt buộc **dòng cha phải tồn tại trước khi chèn dòng con**.
- Bảng **Công thức món ăn** thuộc nhóm Thực đơn nhưng lại có khóa ngoại trỏ sang bảng **Nguyên liệu kho** thuộc nhóm Kho; tương tự nhóm Đơn hàng trỏ sang cả Nhân sự, Bàn ăn và Món ăn. Do đó thứ tự chèn dữ liệu mẫu bắt buộc phải đi từ các bảng danh mục gốc trước, rồi mới chèn kho nguyên liệu, công thức món và cuối cùng mới chèn đơn hàng, thanh toán, kết ca.

###### 213. Giả sử giảng viên yêu cầu bổ sung tính năng quản lý "Khách hàng thân thiết / Tích điểm" hoặc "Đặt bàn trước (Reservation)" vào CSDL hiện tại, bạn sẽ thêm bảng mới nào và nối khóa ngoại vào đâu?
- **Khách hàng thân thiết:** Thêm bảng **Khách hàng** (`customer`: mã, họ tên, số điện thoại `UNIQUE`, điểm tích lũy, hạng thành viên) và bảng **Lịch sử tích/đổi điểm**; sau đó thêm một khóa ngoại tùy chọn (`NULL`) trên bảng **Đơn hàng** trỏ về Khách hàng (vì khách vãng lai không cần tài khoản).
- **Đặt bàn trước:** Thêm bảng **Phiếu đặt bàn** (`reservation`: mã đặt, khách hàng/tên SĐT khách, bàn ăn dự kiến, số người, giờ đến, trạng thái đã nhận bàn/hủy) có khóa ngoại trỏ về **Bàn ăn** (và **Khách hàng** nếu có); khi khách tới nhận bàn thì mở đơn hàng trên bàn đó và liên kết về phiếu đặt bàn.

###### 214. Giả sử giảng viên yêu cầu bổ sung tính năng "Khuyến mãi / Mã giảm giá (Voucher)" áp dụng trên hóa đơn, cần thay đổi hoặc bổ sung cấu trúc bảng nào và điều chỉnh công thức tính tiền ở truy vấn hóa đơn (Q4) ra sao?
- Thêm bảng **Chương trình khuyến mãi / Voucher** (mã code `UNIQUE`, loại giảm theo `%` hay số tiền cố định, thời gian hiệu lực, điều kiện đơn tối thiểu) và trên bảng **Đơn hàng** bổ sung khóa ngoại tùy chọn trỏ về Voucher kèm một cột lưu **số tiền được giảm thực tế (`discount_amount`)** chụp tại thời điểm áp dụng.
- Khi đó, công thức tính tổng tiền thanh toán ở truy vấn hóa đơn (Q4) sẽ điều chỉnh thành: **`Tiền món hợp lệ + Tiền topping + Phí phục vụ - Tiền giảm giá`** (đảm bảo kết quả không âm).

###### 215. Giả sử một món ăn trên thực tế có thể được chế biến bởi nhiều trạm bếp khác nhau hoặc thay đổi giá vốn theo thời điểm, cấu trúc CSDL hiện tại xử lý được đến đâu và cần điều chỉnh thế nào nếu mở rộng?
- **Về trạm bếp:** Thiết kế hiện tại gán `1` trạm bếp mặc định trên Món ăn, nhưng trên **Dòng món trong đơn hàng** đã có cột trạm bếp riêng nên vẫn điều phối linh hoạt được từng món khi gọi; nếu một món mặc định cần chia qua nhiều trạm (ví dụ vừa nướng vừa pha sốt), cần tách thêm bảng nối N–N giữa Món ăn và Trạm bếp.
- **Về giá vốn theo thời điểm:** Hiện tại giá vốn lưu giá hiện hành trên món ăn và giá bình quân trên nguyên liệu. Nếu muốn thống kê chính xác biên lợi nhuận lịch sử theo từng tháng khi giá nguyên liệu biến động mạnh, cần bổ sung thêm **cột giá vốn chụp (`cost`) ngay trên Dòng món trong đơn hàng** tại thời điểm bán (tương tự như đang làm với cột `price`).

###### 216. Giả sử có hai nhân viên thu ngân bấm thanh toán cho cùng một đơn hàng tại cùng một thời điểm, cơ chế nào của CSDL hỗ trợ khóa dòng dữ liệu để tránh thu tiền hai lần?
- Trên Engine `InnoDB`, ta bọc quy trình thanh toán trong một **Transaction** và dùng cơ chế **khóa bi quan ở mức dòng (`SELECT ... FOR UPDATE`)** khi đọc bản ghi đơn hàng cần thanh toán.
- Khi thu ngân A đang giữ khóa trên dòng đơn hàng đó để kiểm tra trạng thái `open` và ghi nhận giao dịch thanh toán, thu ngân B bấm đồng thời sẽ phải chờ; đến khi thu ngân A `COMMIT` chuyển đơn sang `completed`, thu ngân B đọc lại thấy đơn đã `completed` nên hệ thống chặn lại, không bao giờ thu tiền trùng 2 lần.

###### 217. Khi nhìn tổng thể cả 12 câu truy vấn báo cáo (`Q1`–`Q12`), đâu là câu truy vấn dễ viết sai số liệu nhất nếu không cẩn thận với phép nối (`JOIN`), và nguyên tắc chung để kiểm soát độ chính xác khi tổng hợp dữ liệu nhiều bảng là gì?
- Hai câu dễ sai số liệu nhất là **Q4 (Chi tiết hóa đơn có topping)** do nối hai nhánh 1–N nối tiếp gây nhân bản tiền món, và **Q11 (Tổng hợp nhập kho)** nếu dùng `COUNT(*)` thay vì `COUNT(DISTINCT ...)` khi nối đầu phiếu với chi tiết.
- **Nguyên tắc chung kiểm soát độ chính xác:**
  1. Hiểu rõ **bản số (1–N hay N–N)** trước khi nối bảng: nếu tổng hợp số liệu từ nhiều nhánh 1–N độc lập thì phải **gom nhóm từng nhánh ở truy vấn con (subquery/CTE) trước khi ghép lại**.
  2. Dùng `LEFT JOIN` cho các liên kết tùy chọn để không làm rơi mất dòng dữ liệu hợp lệ, và dùng `COALESCE` chống `NULL`.
  3. Luôn lọc rõ điều kiện **xóa mềm (`deleted_at IS NULL`)** và **trạng thái nghiệp vụ hợp lệ** (loại món hủy, đơn hủy, chỉ lấy phiếu nhập đã ghi sổ).
  4. Luôn đối soát kết quả cuối bằng các truy vấn kiểm chứng tổng tiền (`HAVING ABS(...) > 0.01`).
