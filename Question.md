# BỘ CÂU HỎI VẤN ĐÁP CƠ SỞ DỮ LIỆU — HỆ THỐNG QUẢN LÝ NHÀ HÀNG

## Phần 1: Lược đồ Cơ sở dữ liệu (Theo thứ tự chuẩn: ER → ERD → Lược đồ Logic → Lược đồ Vật lý & Liên kết phân hệ)

###### 1. Trình bày quy trình chuẩn gồm 4 bước thiết kế lược đồ CSDL của hệ thống (từ ER, sang ERD, sang Lược đồ Logic, rồi đến DB vật lý) và cho biết mỗi lược đồ phục vụ mục đích gì?

###### 2. Khi bắt đầu thiết kế Lược đồ ER (mô hình khái niệm Chen), dựa vào đâu để xác định được danh sách các thực thể cần có cho bài toán quản lý nhà hàng?

###### 3. Căn cứ vào đâu để quyết định một khái niệm trong bài toán là một thực thể độc lập (hình chữ nhật) hay chỉ là một thuộc tính (hình elip) gắn vào thực thể khác (ví dụ: tầng/khu vực, trạm bếp, vai trò, đơn vị tính)?

###### 4. Làm thế nào để nhận diện và phân loại các thuộc tính trên Lược đồ ER gồm thuộc tính khóa, thuộc tính đơn trị, thuộc tính đa trị và thuộc tính dẫn xuất? Cho ví dụ trên bài toán nhà hàng?

###### 5. Khi phân tích bài toán gặp các thuộc tính đa trị (như một đơn hàng có nhiều món ăn, một đơn có nhiều lần thanh toán, một món ăn dùng nhiều nguyên liệu), căn cứ vào đâu để xử lý chúng trên Lược đồ ER để đảm bảo bước sau đạt chuẩn hóa?

###### 6. Dựa vào đâu để xác định được các mối kết hợp (hình thoi) giữa các thực thể trên Lược đồ ER và đặt tên cho mối kết hợp đó?

###### 7. Căn cứ vào quy tắc nghiệp vụ nào của nhà hàng để xác định bản số (cardinality: 1–1, 1–N, N–N, 0..1) ở hai đầu của một mối kết hợp trên Lược đồ ER?

###### 8. Khi nào một mối kết hợp trên Lược đồ ER có thuộc tính riêng đi kèm (ví dụ: giá bán riêng trên mối kết hợp giữa thực đơn và món ăn, hoặc định lượng trên mối kết hợp giữa món ăn và nguyên liệu), và làm thế nào để vẽ chúng đúng ký hiệu?

###### 9. Dựa vào đâu để nhận biết một mối kết hợp đệ quy (tự tham chiếu trên chính một thực thể, như danh mục món ăn cha–con) và biểu diễn nó như thế nào trên Lược đồ ER?

###### 10. Căn cứ vào đâu để xác định thực thể tham gia vào mối kết hợp là bắt buộc hay tùy chọn (ví dụ: đơn hàng tại bàn bắt buộc gắn bàn ăn còn đơn mang đi không cần gắn bàn, hay chấm công có thể không có lịch phân ca trước)?

###### 11. Làm thế nào để chuyển đổi từ Lược đồ ER (mô hình Chen) sang Lược đồ ERD (mô hình thiết kế Crow's Foot)? Những thành phần nào thay đổi hình thức biểu diễn giữa hai lược đồ này?

###### 12. Tại sao trên Lược đồ ERD mức thiết kế, các thuộc tính lại được gom vào trong khung của thực thể và cần phân biệt rõ thuộc tính khóa chính (`PK`), khóa duy nhất (`UK`), bắt buộc (`NOT NULL`) và tùy chọn (`NULL`)?

###### 13. Tại sao ở bước vẽ Lược đồ ERD mức thiết kế lại chưa sinh các cột khóa ngoại (`FK`) vào bên trong khung thực thể mà chỉ thể hiện mối liên kết bằng đường nối?

###### 14. Giải thích ý nghĩa các ký hiệu đầu nối chân chim (Crow's Foot) trên Lược đồ ERD (một gạch, hai gạch, vòng tròn kèm gạch, vòng tròn kèm chân chim, gạch kèm chân chim) và dựa vào đâu để chọn đúng ký hiệu cho từng đầu nối?

###### 15. Trên Lược đồ ERD, căn cứ vào đâu để vẽ đường liên kết giữa hai thực thể là nét liền hay nét đứt? Cho ví dụ minh họa sự khác nhau đó trong bài toán nhà hàng?

###### 16. Làm thế nào để chuyển một mối kết hợp N–N (hình thoi viền kép) từ Lược đồ ER sang biểu diễn trên Lược đồ ERD? Thực thể trung gian mới sinh ra có mối quan hệ gì với hai thực thể gốc?

###### 17. Khi giữa hai thực thể có nhiều hơn một mối quan hệ mang ý nghĩa nghiệp vụ khác nhau (ví dụ: Nhân viên lập đơn và Thu ngân thu tiền trên Đơn hàng, hoặc Nhân viên tạo phiếu và Quản lý duyệt trên Phiếu hủy/Phiếu hoàn/Chấm công), làm thế nào để thể hiện và phân biệt rõ các liên kết đó trên lược đồ?

###### 18. Căn cứ vào những quy tắc chuẩn hóa nào để chuyển đổi từ Lược đồ ER / ERD sang Lược đồ Logic (Lược đồ Quan hệ dạng dải ô ngang)?

###### 19. Nêu cách chuyển đổi cụ thể từng trường hợp từ ER / ERD sang Lược đồ Logic: thực thể mạnh, quan hệ 1–1, quan hệ 1–N, quan hệ N–N và quan hệ đệ quy?

###### 20. Khi chuyển một mối quan hệ 1–N sang Lược đồ Logic, dựa vào nguyên tắc nào để xác định quan hệ nào giữ khóa chính và quan hệ nào phải nhận thêm thuộc tính khóa ngoại?

###### 21. Khi chuyển một mối quan hệ N–N sang Lược đồ Logic, khóa chính và các khóa ngoại của quan hệ trung gian được hình thành dựa trên căn cứ nào?

###### 22. Trong Lược đồ Logic, dựa vào dấu hiệu gì để phân biệt được thuộc tính khóa chính (`PK`), thuộc tính thường và thuộc tính khóa ngoại (`FK`), và chiều mũi tên tham chiếu giữa các quan hệ đi từ đâu đến đâu?

###### 23. Tại sao khi chuyển từ mô hình khái niệm sang Lược đồ Logic, trong hệ thống này lại gộp "Tài khoản đăng nhập" và "Hồ sơ nhân viên" (quan hệ 1–1) thành một bảng chung, và gộp "Mã QR" vào bảng bàn ăn thay vì tách thành bảng riêng?

###### 24. Dựa vào Lược đồ Logic, làm thế nào để kiểm chứng thiết kế đã đạt chuẩn 1NF, 2NF và 3NF (tránh thuộc tính đa trị, tránh phụ thuộc bộ phận và tránh phụ thuộc bắc cầu)?

###### 25. Căn cứ vào đâu để chuyển đổi từ Lược đồ Logic sang Lược đồ DB Vật lý được cài đặt trên MySQL (`DB Implemented`)? Những thông tin kỹ thuật nào chỉ xuất hiện ở bước vật lý mà không có ở Lược đồ Logic?

###### 26. Dựa vào căn cứ nghiệp vụ và kỹ thuật nào để lựa chọn kiểu dữ liệu MySQL, độ dài, giá trị mặc định (`DEFAULT`) và ràng buộc `NOT NULL` / `NULL` cho từng cột khi cài đặt DB vật lý?

###### 27. Trên Lược đồ Vật lý, dựa vào đâu để quyết định một cột khóa ngoại được phép `NULL` hay bắt buộc `NOT NULL` (ví dụ: bàn trên đơn hàng cho phép `NULL`, còn đơn hàng trên dòng món lại `NOT NULL`)?

###### 28. Tại sao khi chuyển sang Lược đồ DB Vật lý lại bổ sung thêm các cột hệ thống như thời điểm tạo bản ghi, thời điểm cập nhật bản ghi và thời điểm xóa mềm ở hầu hết các bảng?

###### 29. Làm thế nào để tổ chức và sắp xếp bố cục 33 bảng thành 6 phân hệ trên một lược đồ lớn sao cho dễ đọc, dễ theo dõi luồng nghiệp vụ và hạn chế chồng chéo đường nối?

###### 30. Phân tích cách liên kết giữa các phân hệ trong toàn bộ sơ đồ: phân hệ **Nhân sự & Ca làm** liên kết với những phân hệ nào khác và thông qua những mối nối nào?

###### 31. Phân tích cách liên kết giữa phân hệ **Khu vực & Bàn ăn**, **Thực đơn & Định lượng**, **Đơn hàng & Thanh toán** và **Kho nguyên liệu**: những thực thể nào đóng vai trò "cầu nối" xuyên suốt giữa các phân hệ này?

###### 32. Nhìn vào sơ đồ tổng thể, những thực thể nào có nhiều đường liên kết đổ về nhất (đóng vai trò thực thể trung tâm) và tại sao về mặt nghiệp vụ nhà hàng lại tập trung nhiều khóa ngoại trỏ về chúng?

###### 33. Nếu lần theo các đường liên kết trên Lược đồ Logic từ một giao dịch **Kết ca cuối ngày** hoặc **Báo cáo giá vốn nguyên liệu**, đường nối đi qua những thực thể nào để truy vết ngược về tới **Nhân viên thao tác** và **Nhà cung cấp nguyên liệu**?

###### 34. Làm thế nào để đối chiếu chéo giữa 4 lược đồ (`ER` → `ERD` → `Logic` → `DB Vật lý`) với các file mã nguồn SQL để đảm bảo số lượng bảng, tên thuộc tính, khóa chính, khóa ngoại và bản số khớp nhau hoàn toàn?

## Phần 2: Tạo Admin, Phân quyền nhân viên, Đăng nhập & Bảo mật (Bước 1–3)

###### 35. Làm thế nào để khởi tạo tài khoản Admin đầu tiên trong hệ thống dựa trên thiết kế CSDL hiện tại?

###### 36. Cơ sở dữ liệu ngăn chặn việc tạo trùng tài khoản Admin thứ hai bằng cách nào khi đã có một Admin đang hoạt động?

###### 37. Nếu hệ thống chưa có danh mục vai trò Admin trong bảng vai trò thì quá trình khởi tạo Admin đầu tiên xử lý như thế nào?

###### 38. Trong trường hợp tài khoản Admin duy nhất trước đó đã bị vô hiệu hóa hoặc xóa mềm, quy trình khởi tạo Admin mới có cho phép tạo lại không và dựa vào điều kiện nào?

###### 39. Làm thế nào để Admin tạo tài khoản cho nhân viên mới và gán vai trò, ca làm cho nhân viên đó?

###### 40. Hệ thống dùng cơ chế gì ở tầng CSDL để ngăn chặn một nhân viên bình thường (như Phục vụ hoặc Thu ngân) tự ý tạo tài khoản nhân viên mới?

###### 41. Khi Admin tạo tài khoản nhân viên mới, CSDL cần kiểm tra những điều kiện hợp lệ nào trước khi cho phép chèn dữ liệu?

###### 42. Làm thế nào để đảm bảo tên đăng nhập và mã nhân viên của từng nhân sự không bị trùng lặp trong toàn hệ thống?

###### 43. Làm thế nào để Admin thay đổi vai trò hoặc điều chuyển ca làm cho một nhân viên đã có sẵn?

###### 44. Khi Admin chỉ muốn đổi vai trò của nhân viên mà không muốn thay đổi ca làm hiện tại thì xử lý giá trị ca làm trong câu lệnh cập nhật như thế nào?

###### 45. Nếu Admin truyền vào một mã vai trò không tồn tại hoặc vai trò đó đã bị xóa mềm khi tạo hay phân quyền nhân viên thì CSDL phản ứng ra sao?

###### 46. Làm thế nào để Admin khóa hoặc mở khóa tài khoản của một nhân viên mà không làm mất lịch sử hóa đơn, chấm công cũ của người đó?

###### 47. Tại sao hệ thống phải chặn hành động Admin tự khóa tài khoản của chính mình và kiểm tra điều kiện đó như thế nào?

###### 48. Quá trình đăng nhập của Admin và nhân viên diễn ra như thế nào trên CSDL, cần thỏa mãn đồng thời những điều kiện nào?

###### 49. Khi truy vấn kiểm tra đăng nhập thành công, tại sao nên nối kiểu giữ lại bản ghi bên trái (`LEFT JOIN`) với bảng vai trò để trả về thông tin người dùng?

###### 50. Tại sao khi đăng nhập sai mật khẩu hoặc đăng nhập vào tài khoản đã bị khóa, hệ thống lại trả về cùng một thông báo lỗi chung?

###### 51. Hệ thống xử lý việc đổi mật khẩu của người dùng như thế nào và cần xác thực những gì trước khi cập nhật mật khẩu mới?

###### 52. Tại sao mật khẩu không được lưu dưới dạng văn bản thuần mà phải băm bằng hàm băm một chiều ngay trong CSDL, và cách băm hiện tại có hạn chế gì về bảo mật nếu muốn nâng cấp?

###### 53. Tại sao các thao tác tạo Admin, tạo nhân viên, phân quyền và đăng nhập lại được đóng gói thành các thủ tục lưu trữ (Stored Procedure) ngay trong MySQL thay vì chỉ viết câu lệnh rời?

## Phần 3: Nhân sự, Phân ca & Chấm công (Test 4.1 & Q12)

###### 54. Giữa nhân viên và ca làm chuẩn có mối quan hệ gì, và tại sao phải tách thêm một bảng lịch phân ca theo ngày?

###### 55. Sự khác nhau về mặt nghiệp vụ giữa "ca làm mặc định" lưu trên hồ sơ nhân viên và "lịch phân ca theo ngày" là gì?

###### 56. Làm thế nào để thiết kế ca làm chuẩn hỗ trợ được các ca làm việc qua đêm (bắt đầu tối hôm nay và kết thúc vào sáng hôm sau)?

###### 57. Bảng chấm công thực tế liên kết với những thực thể nào trong nhóm nhân sự và mỗi mối liên kết đó mang ý nghĩa gì?

###### 58. Trong bảng chấm công có tới hai khóa ngoại cùng trỏ về thực thể nhân viên (người chấm công và người duyệt), hãy giải thích ý nghĩa của từng khóa ngoại này?

###### 59. Khi nhân viên đi làm tăng ca đột xuất mà chưa có lịch phân ca trước đó, thiết kế CSDL hiện tại có cho phép chấm công không và bằng cách nào?

###### 60. Để thống kê chấm công, đi muộn của nhân viên kèm họ tên, vai trò và tên ca làm (như câu truy vấn báo cáo Q12), cần kết nối qua những thực thể nào và theo thứ tự ra sao?

###### 61. Trong câu truy vấn thống kê chấm công, tại sao nên dùng phép nối giữ bên trái (`LEFT JOIN`) khi nối sang bảng vai trò, lịch phân ca và ca làm chuẩn thay vì nối trong (`INNER JOIN`)?

###### 62. Làm thế nào để viết truy vấn tìm số lượng nhân viên có họ bắt đầu bằng một chữ cái cụ thể hoặc tên chứa một từ khóa nhất định mà không tính nhân viên đã nghỉ?

###### 63. Làm thế nào để đếm số lượng nhân viên theo từng vai trò (kể cả những vai trò mới tạo nhưng chưa có nhân viên nào đảm nhận)?

###### 64. Làm thế nào để viết truy vấn đếm số lần đi muộn và tính tổng số phút đi muộn của từng nhân viên trong một ngày hoặc một tháng cụ thể?

###### 65. Làm thế nào để tính tổng thời lượng làm việc thực tế (tính bằng giờ hoặc phút) của từng nhân viên từ dữ liệu chấm công, kể cả khi gặp ca làm qua đêm?

###### 66. Nếu một nhân viên vừa vào ca và chưa chấm công ra (giờ ra đang để trống `NULL`), câu truy vấn thống kê giờ làm việc cần xử lý thế nào để không bị lỗi hoặc sai lệch kết quả?

###### 67. Làm thế nào để tìm ra những nhân viên đã được phân ca trong một ngày nhưng lại không có dữ liệu chấm công tương ứng?

## Phần 4: Khu vực, Bàn ăn & Loại đơn hàng (Test 4.2 & Q3)

###### 68. Mối quan hệ giữa khu vực (tầng) và bàn ăn là quan hệ gì, và tại sao khi xóa một tầng lại cần cơ chế chặn nếu tầng đó vẫn còn bàn ăn?

###### 69. Làm thế nào để hệ thống hỗ trợ khách hàng quét mã QR tại bàn để gọi món và đảm bảo không có hai bàn nào bị trùng mã QR?

###### 70. Ý nghĩa của bảng loại đơn hàng (Tại bàn, Mang đi, Giao hàng) là gì và tại sao trên đó lại có cờ cho phép hay không cho phép tính phí phục vụ?

###### 71. Trong trường hợp khách đặt đơn mang đi hoặc giao hàng thì thông tin bàn ăn trên đơn hàng được xử lý như thế nào trong CSDL?

###### 72. Làm thế nào để truy vấn hiển thị sơ đồ bàn theo từng tầng và trạng thái hiện tại đúng theo thứ tự ưu tiên hiển thị (như Q3)?

###### 73. Làm thế nào để viết truy vấn tìm tất cả các bàn đang trống ở một khu vực cụ thể (ví dụ Tầng 1) có đủ sức chứa cho một đoàn khách gồm 6 người?

###### 74. Làm thế nào để thống kê số lượng bàn theo từng trạng thái (trống, đang có khách, đã đặt trước) tại mỗi khu vực/tầng?

###### 75. Làm thế nào để truy vấn từ một mã QR khách hàng vừa quét để biết được tên bàn, tầng và liệu bàn đó có đang còn hoạt động hay đã bị xóa mềm?

###### 76. Làm thế nào để tìm những bàn ăn chưa từng có đơn hàng nào được mở trên bàn đó?

## Phần 5: Thực đơn, Danh mục, Món ăn & Giá theo khung giờ (Test 4.2, Q1 & Q2)

###### 77. Làm thế nào để thiết kế hệ thống danh mục món ăn có cấu trúc phân cấp cha – con (nhiều tầng danh mục) chỉ trong một bảng duy nhất?

###### 78. Khi xóa mềm hoặc xóa hẳn một danh mục cha trong cấu trúc danh mục đệ quy, điều gì sẽ xảy ra với các danh mục con và món ăn thuộc danh mục đó theo thiết kế khóa ngoại hiện tại?

###### 79. Làm thế nào để viết truy vấn lấy danh sách các danh mục con trực thuộc một danh mục cha cụ thể, hoặc hiển thị mỗi danh mục kèm tên danh mục cha của nó?

###### 80. Giữa món ăn với danh mục món và trạm bếp có những mối quan hệ nào? Tại sao một món ăn lại cần gắn với trạm bếp ngay từ danh mục gốc?

###### 81. Tại sao hình ảnh món ăn trong CSDL chỉ lưu đường dẫn chuỗi ký tự thay vì lưu trực tiếp dữ liệu nhị phân của tệp ảnh?

###### 82. Làm thế nào để truy vấn danh sách món ăn kèm danh mục, trạm bếp và tính lợi nhuận gộp dự kiến trên mỗi món (như Q1)?

###### 83. Trong câu truy vấn liệt kê món ăn kèm danh mục và trạm bếp, tại sao lại dùng phép nối giữ bên trái (`LEFT JOIN`) thay vì nối trong (`INNER JOIN`)?

###### 84. Làm thế nào để tìm tất cả các món ăn thuộc một danh mục nhất định có giá bán nằm trong một khoảng cho trước?

###### 85. Làm thế nào để cập nhật tăng hoặc giảm giá bán hàng loạt theo phần trăm cho toàn bộ các món thuộc một danh mục cụ thể (ví dụ tăng 10% cho Đồ uống)?

###### 86. Tại sao không gán trực tiếp khung giờ bán vào từng món ăn mà lại tạo một bảng thực đơn theo khung giờ rồi nối với món ăn bằng quan hệ nhiều – nhiều?

###### 87. Trong bảng trung gian giữa thực đơn và món ăn, tại sao phải đặt ràng buộc duy nhất cho cặp khóa thực đơn và món ăn?

###### 88. Làm thế nào để truy vấn so sánh giá gốc của món ăn với giá ưu đãi áp dụng theo từng thực đơn đang kích hoạt (như Q2)?

###### 89. Làm thế nào để truy vấn lấy ra danh sách món ăn và giá bán áp dụng đúng tại một mốc thời gian trong ngày (ví dụ 12:00 trưa)?

###### 90. Nếu một món ăn không nằm trong thực đơn ưu đãi theo khung giờ nào tại thời điểm gọi món thì hệ thống lấy giá bán mặc định từ đâu?

###### 91. Thuộc tính giá bán (`price`) xuất hiện ở cả bảng món ăn gốc, bảng giá theo thực đơn và bảng chi tiết món trong đơn hàng; thiết kế như vậy có vi phạm chuẩn hóa CSDL không và vì sao?

## Phần 6: Tùy chọn món (Topping) & Công thức định lượng (Test 4.2, 4.3 & Q10)

###### 92. Ý tưởng thiết kế phần tùy chọn/topping cho món ăn gồm những thực thể nào và mối quan hệ giữa chúng ra sao?

###### 93. Tại sao lại tách thành hai cấp "Nhóm tùy chọn" và "Tùy chọn chi tiết" rồi mới liên kết nhiều – nhiều giữa "Món ăn" và "Nhóm tùy chọn"?

###### 94. Ý nghĩa của các thuộc tính số lượng chọn tối thiểu, số lượng chọn tối đa và cờ bắt buộc chọn trong cấu hình tùy chọn món ăn là gì?

###### 95. Làm thế nào để truy vấn lấy toàn bộ các nhóm tùy chọn và từng lựa chọn con hợp lệ của một món ăn cụ thể để hiển thị cho khách chọn khi gọi món?

###### 96. Tại sao cùng là tùy chọn nhưng có lựa chọn tính thêm tiền (như thêm trứng, trân châu) còn lựa chọn khác giá bằng 0 (như ít đá, 50% đường)?

###### 97. Quan hệ giữa món ăn và nguyên liệu kho được biểu diễn như thế nào trên mô hình ER, mô hình Logic và khi cài đặt thành bảng định lượng công thức?

###### 98. Tại sao trong bảng công thức định lượng của món ăn lại cần ràng buộc duy nhất cho cặp món ăn và nguyên liệu?

###### 99. Vì sao khóa ngoại từ công thức định lượng trỏ về nguyên liệu kho lại đặt chế độ cấm xóa (`RESTRICT`), trong khi khóa ngoại trỏ về món ăn lại có thể xóa theo chuỗi (`CASCADE`)?

###### 100. Làm thế nào để truy vấn xem toàn bộ nguyên liệu cần dùng, đơn vị tính và ước tính chi phí nguyên liệu cho từng món ăn (như Q10)?

###### 101. Làm thế nào để tính tổng chi phí nguyên liệu ước tính của cả một món ăn từ bảng định lượng và so sánh xem nó có chênh lệch với cột giá vốn khai báo trên món ăn đó hay không?

###### 102. Làm thế nào để tìm ra những món ăn đang bán trong thực đơn nhưng chưa được thiết lập công thức định lượng nguyên liệu?

###### 103. Dựa vào công thức định lượng và các đơn hàng đã bán trong ngày, nêu ý tưởng viết truy vấn ước tính tổng lượng từng loại nguyên liệu đã tiêu hao trong ngày đó?

## Phần 7: Kho nguyên liệu, Nhà cung cấp, Nhập kho & Xuất kho (Test 4.3, Q9 & Q11)

###### 104. Hệ thống quản lý kho gồm những nhóm thực thể chính nào và luồng dữ liệu từ lúc nhập hàng đến lúc xuất cho bếp diễn ra ra sao?

###### 105. Ý nghĩa của bảng đơn vị tính và hệ số quy đổi (`base_factor`) trong quản lý kho nguyên liệu là gì?

###### 106. Làm thế nào để truy vấn cảnh báo các nguyên liệu có số lượng tồn kho dưới ngưỡng tối thiểu và tính lượng tối thiểu cần nhập thêm (như Q9)?

###### 107. Tại sao khi truy vấn cảnh báo tồn kho nên sắp xếp giảm dần theo lượng cần nhập thêm hoặc theo mức độ thiếu hụt?

###### 108. Làm thế nào để thiết kế chức năng nhập kho theo mô hình đầu phiếu – chi tiết dòng hàng, và các ràng buộc khóa ngoại của hai bảng này khác nhau như thế nào khi xóa?

###### 109. Trạng thái phiếu nhập kho và phiếu xuất kho (`draft` / `posted`) có ý nghĩa gì trong quy trình kiểm soát kho?

###### 110. Khi nhập một nguyên liệu từ nhiều lô khác nhau, tại sao thông tin hạn sử dụng lại đặt ở bảng chi tiết dòng hàng nhập thay vì đặt ở bảng nguyên liệu kho?

###### 111. Làm thế nào để viết truy vấn tổng hợp số lượng phiếu nhập và tổng giá trị nhập kho theo từng nhà cung cấp (như Q11)?

###### 112. Trong câu truy vấn tổng hợp nhập kho theo nhà cung cấp (Q11), tại sao khi đếm số phiếu nhập lại bắt buộc phải dùng `COUNT(DISTINCT ...)` thay vì `COUNT(*)`?

###### 113. Tại sao ở đầu phiếu nhập kho đã có cột tổng tiền nhưng trong chi tiết phiếu nhập vẫn có thành tiền từng dòng, và làm thế nào viết truy vấn đối soát phát hiện các phiếu nhập bị lệch số tiền giữa tổng đầu phiếu và tổng chi tiết?

###### 114. Làm thế nào để viết truy vấn tìm các lô nguyên liệu sắp hết hạn sử dụng trong vòng một số ngày tới để kịp thời xử lý?

###### 115. Ý tưởng thiết kế bảng phiếu xuất kho hỗ trợ phân biệt giữa xuất nguyên liệu cho trạm bếp chế biến và xuất hủy hàng hỏng như thế nào?

###### 116. Làm thế nào để truy vấn tổng hợp tổng giá trị và số lượng nguyên liệu xuất kho theo từng loại phiếu (xuất bếp so với xuất hủy) và theo từng trạm bếp?

###### 117. Khi xác nhận một phiếu nhập kho hoặc phiếu xuất kho sang trạng thái đã ghi sổ, cần cập nhật những thông tin gì ở bảng nguyên liệu tồn kho và cần kỹ thuật gì để tránh sai lệch đồng bộ?

## Phần 8: Bán hàng, Bếp KDS, Thanh toán, Hủy/Hoàn & Đối soát (Test 4.4, Q4–Q7)

###### 118. Mô tả vòng đời của một đơn hàng trong CSDL từ lúc nhân viên phục vụ mở đơn, gọi món, bếp chế biến cho đến khi thu ngân thanh toán hoàn tất?

###### 119. Tại sao trên bảng đơn hàng lại cần lưu tới hai khóa ngoại trỏ về bảng nhân viên (người lập đơn và thu ngân), và trên dòng món cũng có hai khóa ngoại trỏ về nhân viên (người gọi món và đầu bếp chế biến)?

###### 120. Làm thế nào để thiết kế lưu trữ các tùy chọn/topping mà khách đã chọn cho từng dòng món trong đơn hàng?

###### 121. Tại sao bảng lưu tùy chọn đã chọn của dòng món lại phải lưu thêm cột đơn giá thay vì chỉ nối sang bảng danh mục tùy chọn để lấy giá?

###### 122. Trong một đơn hàng có nhiều món (có món đã phục vụ, có món bị hủy), có tùy chọn tính thêm tiền và có phí phục vụ; nêu ý tưởng tính tổng tiền thanh toán chính xác của từng đơn hàng (như Q4)?

###### 123. Trong câu truy vấn tính tổng tiền hóa đơn (Q4), tại sao phải tách phần tính tổng tiền tùy chọn/topping thành một truy vấn con (subquery) riêng rồi mới nối vào bảng đơn hàng thay vì nối trực tiếp cả ba bảng đơn hàng, dòng món và tùy chọn dòng món để cộng?

###### 124. Nếu lỡ nối trực tiếp bảng đơn hàng, dòng món và tùy chọn dòng món rồi cộng tổng tiền món ăn như bình thường thì sai số gì sẽ xảy ra khi một món có từ hai topping trở lên?

###### 125. Trong câu truy vấn chi tiết hóa đơn (Q4), hàm `COALESCE` được sử dụng ở những chỗ nào và giải quyết vấn đề gì trong dữ liệu?

###### 126. Khi tính tổng tiền món và tiền topping cho hóa đơn, tại sao phải lọc bỏ các dòng món có trạng thái bếp là đã hủy (`cancelled`)?

###### 127. Với thiết kế bảng tùy chọn dòng món hiện tại, nếu một dòng món có số lượng lớn hơn 1 (ví dụ 2 ly trà đào đều thêm trân châu), cần lưu ý gì khi tính tổng tiền topping?

###### 128. Màn hình điều phối bếp (KDS) hoạt động dựa trên câu truy vấn nào (như Q5)? Cần lọc những trạng thái nào và sắp xếp thứ tự hiển thị như thế nào để hợp lý trong vận hành bếp?

###### 129. Tại sao trên bảng dòng món trong đơn hàng lại lưu riêng cột trạm bếp dù bảng món ăn gốc đã có cột trạm bếp?

###### 130. Câu truy vấn màn hình bếp (Q5) hiện mới lấy thông tin món ăn và ghi chú; làm thế nào mở rộng truy vấn để đầu bếp nhìn thấy đầy đủ các tùy chọn (ví dụ ít đá, 50% đường, thêm trứng) của từng dòng món?

###### 131. Làm thế nào hệ thống hỗ trợ một đơn hàng có thể thanh toán kết hợp nhiều hình thức khác nhau cùng lúc (ví dụ một phần tiền mặt, một phần chuyển khoản QR)?

###### 132. Làm thế nào để truy vấn thống kê tổng số lượt giao dịch và tổng doanh thu theo từng hình thức thanh toán (như Q6)?

###### 133. Nếu muốn báo cáo doanh thu thanh toán hiển thị tất cả các hình thức thanh toán đang có trong danh mục (kể cả hình thức chưa có giao dịch nào thì hiện 0) thì cần thay đổi phương pháp viết truy vấn ra sao?

###### 134. Làm thế nào để truy vấn danh sách Top món ăn bán chạy nhất theo số lượng và doanh thu (như Q7)? Cần lọc bỏ những điều kiện nào để số liệu không bị ảo?

###### 135. Tại sao khi lọc bỏ đơn hàng bị hủy hoặc món bị hủy trong báo cáo món bán chạy (Q7) lại phải kiểm tra điều kiện trên cả trạng thái dòng món lẫn trạng thái đơn hàng?

###### 136. Nếu cần lấy Top 3 món bán chạy nhất nhưng có hai món đứng thứ 3 bằng số lượng nhau thì dùng `LIMIT 3` có hạn chế gì và có cách nào xử lý chính xác hơn?

###### 137. Làm thế nào để tìm ra những món ăn chưa từng có ai gọi lần nào trong hệ thống? Nêu ít nhất hai phương pháp viết truy vấn và so sánh điểm khác nhau?

###### 138. Nếu một món ăn chỉ từng xuất hiện trong các dòng món đã bị hủy (`cancelled`) chứ chưa từng được phục vụ thành công lần nào, làm sao viết truy vấn phát hiện những món "chưa từng bán thành công" đó?

###### 139. Làm thế nào để tìm tất cả các đơn hàng có tổng tiền món vượt quá một ngưỡng (ví dụ trên 150.000 đồng)? Tại sao điều kiện này bắt buộc phải dùng `HAVING` chứ không đặt được ở `WHERE`?

###### 140. Làm thế nào để viết truy vấn kiểm tra đối soát toàn bộ các hóa đơn đã hoàn tất hoặc hoàn tiền xem tổng số tiền khách đã thanh toán có khớp với tổng tiền phải trả của hóa đơn hay không?

###### 141. Phân biệt sự khác nhau về mặt nghiệp vụ và cách lưu trữ dữ liệu giữa "hủy món/hủy đơn" (`order_void`) và "hoàn tiền" (`order_refund`)?

###### 142. Tại sao trên cả hai bảng hủy món và hoàn tiền, cột khóa ngoại trỏ về dòng món lại cho phép giá trị rỗng (`NULL`)?

###### 143. Trong quy trình hủy món và hoàn tiền, tại sao đều phải lưu cả người thực hiện yêu cầu lẫn người phê duyệt?

###### 144. Khi thực hiện nghiệp vụ hủy một dòng món đang chờ bếp, cần thực hiện những thao tác gì trên các bảng liên quan để dữ liệu luôn nhất quán?

## Phần 9: Kết ca cuối ngày & Đối soát quỹ (Test 4.4 & Q8)

###### 145. Ý tưởng thiết kế bảng kết ca cuối ngày là gì và nó lưu giữ những thành phần tiền tệ nào?

###### 146. Trong một phiếu kết ca cuối ngày, tại sao lại phân biệt hai khóa ngoại khác nhau là người mở ca và người chốt ca?

###### 147. Làm thế nào để kiểm tra tính đúng đắn của quỹ chốt ca trên phiếu kết ca (như Q8)? Nêu công thức cân đối quỹ?

###### 148. Làm thế nào để đối soát chéo số liệu "tổng tiền mặt" và "tổng thanh toán khác" ghi trên phiếu kết ca với dữ liệu giao dịch thanh toán thực tế phát sinh trong khung giờ của ca đó?

###### 149. Khi có giao dịch hoàn tiền cho khách trong ca làm, số tiền hoàn đó được phản ánh như thế nào vào công thức tính quỹ chốt ca cuối ngày?

###### 150. Nếu nhà hàng có nhiều ca làm trong một ngày (ca sáng, ca chiều) hoặc nhiều quầy thu ngân chốt ca riêng, thiết kế bảng kết ca hiện tại đáp ứng như thế nào nhờ khung thời gian từ lúc bắt đầu đến lúc kết thúc?

## Phần 10: Toàn vẹn dữ liệu, Kỹ thuật MySQL, Kiểm thử hệ thống & Mở rộng (Test 4.5–4.7)

###### 151. Tại sao các thuộc tính tính toán được (như tổng tiền đơn hàng) lại không lưu cứng thành một cột trên bảng đơn hàng mà phải tính động qua truy vấn?

###### 152. Ngược lại, tại sao một số bảng như đầu phiếu nhập kho hay phiếu kết ca lại lưu sẵn cột tổng tiền dù có thể cộng từ chi tiết, và làm sao kiểm soát rủi ro lệch số liệu?

###### 153. Trong thiết kế có những loại khóa nào (khóa chính, khóa ngoại, khóa duy nhất đơn cột, khóa duy nhất tổ hợp nhiều cột)? Hãy nêu vai trò và ví dụ cho từng loại?

###### 154. Tại sao trong nhiều bảng trung gian N–N (như bảng giá món theo thực đơn, bảng gán nhóm tùy chọn cho món, bảng công thức định lượng), ngoài khóa chính riêng còn tạo thêm ràng buộc duy nhất cho cặp hai khóa ngoại?

###### 155. Tại sao file tạo bảng và file tạo khóa ngoại lại được tách thành hai script riêng biệt thay vì viết gộp khóa ngoại ngay trong lệnh tạo bảng?

###### 156. Trong file tạo khóa ngoại có sử dụng lệnh tạm tắt kiểm tra khóa ngoại ở đầu và bật lại ở cuối; ý nghĩa của việc này là gì?

###### 157. Giải thích sự khác biệt giữa ba hành vi xóa trên khóa ngoại: `ON DELETE CASCADE`, `ON DELETE RESTRICT` và `ON DELETE SET NULL`, kèm ví dụ áp dụng trong CSDL nhà hàng?

###### 158. Tại sao khi cập nhật khóa chính (`ON UPDATE CASCADE`), toàn bộ 51 khóa ngoại đều đặt chế độ tự động cập nhật theo bảng cha?

###### 159. Phân tích ưu điểm và nhược điểm của cơ chế "xóa mềm" (dùng cột thời gian xóa) so với "xóa cứng" (lệnh `DELETE`), và cơ chế xóa mềm đòi hỏi phải lưu ý điều gì khi viết mọi câu truy vấn?

###### 160. Nếu một bản ghi có ràng buộc duy nhất (như mã nhân viên, tên đăng nhập hoặc mã món ăn) bị xóa mềm, sau đó người dùng muốn tạo lại một bản ghi mới trùng mã đó thì vấn đề gì sẽ xảy ra với ràng buộc `UNIQUE` hiện tại?

###### 161. Tại sao tất cả các bảng đều chọn Storage Engine là `InnoDB` thay vì `MyISAM`?

###### 162. Ý nghĩa của Transaction (`START TRANSACTION`, `COMMIT`, `ROLLBACK`) trong CSDL là gì? Hãy nêu ít nhất ba nghiệp vụ trong hệ thống nhà hàng bắt buộc phải dùng Transaction?

###### 163. Khi xảy ra lỗi ràng buộc khóa ngoại trong lúc đang chạy một Transaction nhiều bước (ví dụ chèn đơn hàng xong rồi chèn dòng món bị lỗi), cơ chế `ROLLBACK` giúp bảo vệ dữ liệu như thế nào (như bài test 4.5)?

###### 164. Điều gì xảy ra nếu cố tình chèn một dòng món ăn trỏ tới một mã đơn hàng không tồn tại (dữ liệu mồ côi)?

###### 165. Tại sao CSDL lại sử dụng bộ mã `utf8mb4` và collation `utf8mb4_bin`? Điều này ảnh hưởng như thế nào đến việc tìm kiếm chuỗi tiếng Việt có dấu và phân biệt chữ hoa/thường?

###### 166. Trong môi trường `utf8mb4_bin` phân biệt hoa thường, làm thế nào để viết câu truy vấn tìm kiếm tên món ăn hoặc tên nhân viên mà không phân biệt chữ hoa và chữ thường?

###### 167. Việc đặt độ dài khóa chính là `VARCHAR(512)` trong hệ thống mang lại lợi ích gì và cần lưu ý gì khi đánh chỉ mục tổ hợp hai khóa ngoại (ví dụ giới hạn chiều dài tiền tố chỉ mục trong MySQL)?

###### 168. Trong thiết kế hiện tại, các cột tiền tệ và số lượng đang dùng kiểu số thực dấu phẩy động (`DOUBLE`); ưu nhược điểm của kiểu này so với kiểu số thập phân chính xác (`DECIMAL`) là gì khi làm hệ thống tài chính/kế toán?

###### 169. Tại sao các cột thời gian hệ thống và thời gian giao dịch lại sử dụng độ chính xác đến mili-giây (`DATETIME(3)` / `TIMESTAMP(3)`), và sự khác nhau giữa `DATETIME` và `TIMESTAMP` trong MySQL là gì?

###### 170. Hệ thống sử dụng các chỉ mục (`INDEX`) nào ngoài khóa chính và khóa duy nhất? Giải thích tác dụng của việc đánh chỉ mục kép trên cặp cột như `(status, created_at)` hay `(kitchen, kitchen_status)`?

###### 171. Làm thế nào để viết truy vấn kiểm tra trên siêu dữ liệu của MySQL (`information_schema`) xem toàn bộ các bảng đã đủ số lượng, dùng đúng engine `InnoDB`, đúng collation và không có bảng nào bị thiếu khóa chính hay không (như Test 4.7)?

###### 172. Làm thế nào để dùng `information_schema` kiểm tra toàn bộ các khóa ngoại trong CSDL xem có khóa ngoại nào bị gãy tham chiếu hay không?

###### 173. Làm thế nào để kiểm tra trong CSDL đã nạp đủ số lượng Stored Procedure hay chưa?

###### 174. Khi chèn dữ liệu mẫu cho toàn bộ 33 bảng (như `003_seed_data.sql` và Test 4.6), tại sao phải sắp xếp thứ tự chèn các nhóm bảng (ví dụ phải chèn danh mục kho và nguyên liệu trước bảng công thức món ăn) dù nhóm thực đơn nằm trước nhóm kho?

###### 175. Giả sử giảng viên yêu cầu bổ sung tính năng quản lý "Khách hàng thân thiết / Tích điểm" hoặc "Đặt bàn trước (Reservation)" vào CSDL hiện tại, bạn sẽ thêm bảng mới nào và nối khóa ngoại vào đâu?

###### 176. Giả sử giảng viên yêu cầu bổ sung tính năng "Khuyến mãi / Mã giảm giá (Voucher)" áp dụng trên hóa đơn, cần thay đổi hoặc bổ sung cấu trúc bảng nào và điều chỉnh công thức tính tiền ở truy vấn hóa đơn (Q4) ra sao?

###### 177. Giả sử một món ăn trên thực tế có thể được chế biến bởi nhiều trạm bếp khác nhau hoặc thay đổi giá vốn theo thời điểm, cấu trúc CSDL hiện tại xử lý được đến đâu và cần điều chỉnh thế nào nếu mở rộng?

###### 178. Giả sử có hai nhân viên thu ngân bấm thanh toán cho cùng một đơn hàng tại cùng một thời điểm, cơ chế nào của CSDL hỗ trợ khóa dòng dữ liệu để tránh thu tiền hai lần?

###### 179. Khi nhìn tổng thể cả 12 câu truy vấn báo cáo (`Q1`–`Q12`), đâu là câu truy vấn dễ viết sai số liệu nhất nếu không cẩn thận với phép nối (`JOIN`), và nguyên tắc chung để kiểm soát độ chính xác khi tổng hợp dữ liệu nhiều bảng là gì?
