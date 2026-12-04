# Báo cáo nghiệp vụ nhà hàng

## Nhân sự, phân quyền và chấm công

Admin là tài khoản quản trị riêng, không phải nhân viên nên không gán vào vai trò nhân viên. Admin có quyền quản trị toàn hệ thống. Admin đầu tiên được khởi tạo khi bắt đầu vận hành; chỉ tạo được khi chưa có Admin đang hoạt động. Chưa có quy trình thông thường để tạo thêm Admin thứ hai.

Admin tạo hồ sơ nhân viên, cấp tài khoản đăng nhập, mã nhân viên, vai trò, ca mặc định và mức lương giờ. Quyền của nhân viên phụ thuộc vai trò như Quản lý, Thu ngân, Phục vụ, Đầu bếp hoặc Pha chế. Admin gán vai trò; Quản lý có thể phân ca cho nhân viên.

Lịch làm việc do Admin hoặc Quản lý có quyền phân ca sắp xếp. Nhân viên không tự đăng ký ca trong quy trình hiện tại. Ca mẫu gồm ca sáng 07:00–15:00, ca chiều 15:00–23:00 và ca đêm 22:00–06:00 hôm sau; ca đêm có hệ số lương 1,3.

Nhân viên tự chấm giờ vào và giờ ra. Quản lý hoặc Admin duyệt công. Báo cáo đối chiếu giờ chấm với lịch để nhận biết đi muộn, về sớm, đang làm, chưa chấm hoặc làm ngoài lịch. Danh sách phân ca cho biết ai được xếp vào ca nào; trạng thái chấm công cho biết ai đã vào hoặc đã ra. Lịch đang trong khung giờ chỉ cho biết ca dự kiến đang diễn ra, không tự xác nhận nhân viên có mặt.

Lương giờ được lưu trong hồ sơ nhân viên. Lương dự kiến tháng được tính theo công thức:

**Lương tháng = tổng của (phút làm được duyệt ÷ 60 × lương giờ × hệ số ca), làm tròn đến đồng.**

Chỉ công đã kết thúc và được duyệt mới được tính; công đang chờ duyệt được hiển thị riêng. Báo cáo hiện tính lương dự kiến, chưa ghi nhận trạng thái đã trả lương hay các khoản thưởng, phụ cấp, khấu trừ, thuế và bảo hiểm.

## Khách hàng, đặt món và hóa đơn

Khách không cần tài khoản. Khách có thể gọi món qua nhân viên tại bàn hoặc quầy, quét QR tại bàn, hoặc đặt giao hàng qua điện thoại. Hồ sơ khách hàng là tùy chọn; tên, số điện thoại và địa chỉ có thể được lưu theo từng đơn, đặc biệt với đơn giao hàng.

Nhân viên có thể thêm món và tùy chọn vào đơn. Khi khách đổi ý, nhân viên lập phiếu hủy, ghi lý do và số lượng; hủy một phần thì chỉ tính phần món còn lại. Dòng món và lịch sử hủy được giữ để đối chiếu, không xóa khỏi lịch sử. Đơn đã thanh toán cần làm thủ tục hoàn tiền thay vì hủy như đơn chưa trả.

**Tổng hóa đơn = tiền món còn hiệu lực + tiền tùy chọn/topping + phụ thu phục vụ (nếu loại đơn cho phép).** Tiền món tính theo số lượng nhân đơn giá đã chốt. Đơn bị hủy toàn bộ có tổng tiền bằng 0. Báo cáo hóa đơn tách riêng đã thu, đang chờ thu, đã hoàn, doanh thu ròng và số còn phải thu.

Khách thanh toán bằng chuyển khoản QR hoặc thẻ; hiện không dùng tiền mặt. Nhân viên có quyền nhận thanh toán tạo giao dịch. Phục vụ có thể ghi nhận yêu cầu đang chờ; Thu ngân, Quản lý hoặc Admin xác nhận đã nhận tiền. Người tạo giao dịch và người xác nhận nhận tiền được theo dõi riêng. Việc đối chiếu tiền thực nhận từ ngân hàng hoặc thẻ do nhân viên thực hiện; báo cáo không tự xác nhận giao dịch với ngân hàng.

Sau khi thu đủ, đơn được ghi nhận hoàn tất. Nếu cần trả lại tiền cho khách, Thu ngân lập yêu cầu hoàn và Quản lý hoặc Admin duyệt. Tiền hoàn được trừ khỏi doanh thu ròng.

Phiếu thanh toán có số đơn, thời gian, loại và kênh đặt, bàn, thông tin khách, số khách, từng món, số lượng, đơn giá, tùy chọn, thành tiền, phụ thu, tổng hóa đơn, số đã thu, đang chờ, đã hoàn và còn phải thu. Phiếu này chưa có đủ thông tin pháp lý như tên/địa chỉ cửa hàng, mã số thuế, ký hiệu hóa đơn và thuế VAT; vì vậy chưa thay thế hóa đơn điện tử.

## Mở ca, kết ca và doanh thu

Người được phân quyền mở ca ghi nhận thời điểm bắt đầu và người mở. Cuối ca, Thu ngân hoặc Quản lý chốt ca; Quản lý hoặc Admin duyệt kết quả. Báo cáo kết ca tổng hợp các khoản thanh toán và hoàn tiền đã gắn với ca đó. Giao dịch chưa gắn ca được theo dõi riêng. Báo cáo hiện chưa ghi nhận tiền đầu ca, tiền bàn giao hay chênh lệch quỹ.

Doanh thu ròng được tính bằng **tiền đã thu trừ tiền đã hoàn**. Giao dịch đang chờ chưa phải tiền thực thu. Báo cáo ngày và tháng tách hai mốc: số đơn và lượt khách theo ngày tạo đơn; tiền thu theo ngày thanh toán và tiền hoàn theo ngày hoàn. Vì vậy đơn tạo hôm trước nhưng thanh toán hôm sau được tính vào ngày tạo đơn về số đơn, còn tiền thu nằm ở ngày thanh toán. Số khách là tổng lượt khách khai báo trên đơn, không phải số người duy nhất.

Ngoài tổng ngày/tháng, báo cáo còn xem doanh thu theo loại đơn, nguồn đặt, phương thức thanh toán, khung giờ và ca; đồng thời thống kê số đơn hoàn tất, đang mở, đã hoàn hoặc bị hủy.

## Quản lý kho và nhập hàng

Mỗi nguyên liệu có số tồn, mức tồn tối thiểu, đơn vị tính và giá bình quân. Giá trị phiếu nhập được tính bằng **số lượng nhập × đơn giá nhập**, cộng tất cả các dòng hàng. Phiếu nháp chưa được cộng vào tồn; phiếu đã duyệt và ghi nhận mới làm tăng tồn kho.

Nguyên liệu xuất cho bếp hoặc xuất hủy làm giảm tồn. Tồn theo chứng từ được đối chiếu theo công thức **tồn đầu kỳ + lượng nhập đã ghi nhận − lượng xuất đã ghi nhận**. Báo cáo cảnh báo khi tồn dưới mức tối thiểu, theo dõi hạn sử dụng và so sánh định lượng món bán với lượng nguyên liệu thực xuất. Tiền nhập hàng được theo dõi riêng, không phải doanh thu bán hàng.

## Báo cáo quản lý khác

Báo cáo còn hỗ trợ theo dõi món bán chạy, hiệu suất nhân viên, thời gian chế biến tại bếp, tiền hoàn, món/đơn hủy, hàng xuất hủy, chênh lệch tồn và trạng thái duyệt các nghiệp vụ.
