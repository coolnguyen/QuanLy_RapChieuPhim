===============================================================================
BÀI TẬP LỚN MÔN HỆ CƠ SỞ DỮ LIỆU - TRƯỜNG ĐẠI HỌC THỦY LỢI
LỚP: 67KTPM2 | NHÓM: 11
ĐỀ TÀI: QUẢN LÝ RẠP CHIẾU PHIM
GIẢNG VIÊN HƯỚNG DẪN: TS. LÊ THỊ TÚ KIÊN
===============================================================================
HỒ SƠ BÀI TẬP LỚN: MÃ NGUỒN SQL SERVER CHUẨN 3NF + SƠ ĐỒ ERD + BÁO CÁO + STUDIO

DANH SÁCH THÀNH VIÊN NHÓM 11:
1. Nguyễn Hoàng Hải  - 2551170884 (Nhóm trưởng - Phụ trách Tổng quát & Tích hợp hệ thống)
2. Nguyễn Xuân Trường - 2551170940 (Phân hệ 1: Lịch chiếu & Phim và Vé & Đặt chỗ)
3. Nguyễn Văn Đức    - 2551170879 (Phân hệ 2: Khách hàng và Nhân sự)
4. Cung Thành Trung  - 2551170938 (Phân hệ 3: Cơ sở vật chất kỹ thuật và Tài chính)
5. Ngụy Công Vinh    - 2551170949 (Phân hệ 4: Marketing & Truyền thông và Đối tác)

===============================================================================
CẤU TRÚC THƯ MỤC DỰ ÁN (ĐỒNG BỘ 100% REPOSITORY THỰC TẾ):
===============================================================================
QuanLy_RapChieuPhim-main/
│
├── sql/                                                     (Kịch bản Microsoft SQL Server 2012+ chuẩn UTF-8 BOM)
│   ├── 00_Master_Script_Tao_CSDL_Va_28Bang_TongHop.sql      (Khởi tạo CSDL tích hợp 28 bảng 3NF, 18 Index, 3 View & Dữ liệu mẫu)
│   ├── 01_PhanHe1_LichChieu_VeDatCho_NguyenXuanTruong.sql   (CSDL độc lập Phân hệ 1: 6 bảng, dữ liệu mẫu & 5 câu truy vấn)
│   ├── 02_PhanHe2_KhachHang_NhanSu_NguyenVanDuc.sql         (CSDL độc lập Phân hệ 2: 13 bảng, 3 View, dữ liệu mẫu & 5 câu truy vấn)
│   ├── 03_PhanHe3_TaiChinh_CoSoVatChat_CungThanhTrung.sql   (CSDL độc lập Phân hệ 3: 9 bảng, dữ liệu mẫu & 5 câu truy vấn)
│   ├── 04_PhanHe4_Marketing_DoiTac_NguyCongVinh.sql         (CSDL độc lập Phân hệ 4: 9 bảng, dữ liệu mẫu & 5 câu truy vấn)
│   ├── 05_TongHop_20_CauTruyVan_SQL_Va_DSQH.sql             (Tổng hợp 20 câu truy vấn kèm đủ 20 biểu thức Đại số quan hệ & SQL)
│   └── 06_ThuTuc_Trigger_NghiepVu_NangCao.sql               (Triggers set-based & Stored Procedures giao dịch ACID nâng cao)
│
├── erd/                                                     (Sơ đồ ERD Chen & Lược đồ quan hệ Crow's Foot)
│   ├── 01_ERD_TongHop_ToanHeThong_YC2.png                   (Biểu đồ ERD tổng hợp toàn hệ thống - Yêu cầu 2)
│   ├── 02_Luoc_Do_Quan_He_CrowFoot_TongHop_YC3.png          (Lược đồ quan hệ Crow's Foot 28 bảng - Yêu cầu 3)
│   ├── ERD_PhanHe1.png, ERD_PhanHe2.jpg, ERD_PhanHe3.jpg    (Sơ đồ ERD thành phần các phân hệ)
│   └── LuocDoQuanHe_PhanHe1.png, LuocDoQuanHe_PhanHe2.png, LuocDoQuanHe_PhanHe3.jpg
│
├── docs/                                                    (Tài liệu báo cáo chi tiết Word .docx)
│   ├── Nhom11_67KTPM2_BTL_Lan3.docx                         (Báo cáo tổng hợp toàn nhóm hoàn chỉnh)
│   ├── lịch chiếu film + vé đặt chỗ.docx                    (Báo cáo chi tiết Phân hệ 1)
│   ├── Khách hàng, nhân sự.docx                             (Báo cáo chi tiết Phân hệ 2)
│   ├── Cơ sở vật chất kỹ thuật + tài chính.docx             (Báo cáo chi tiết Phân hệ 3)
│   └── marketting, truyền thông + đối tác, nhà cung cấp.docx(Báo cáo chi tiết Phân hệ 4)
│
├── app/
│   └── Cinema_DB_Studio.html                                (Ứng dụng Web trực quan 100% Offline duyệt 28 bảng, 20 câu SQL & mô phỏng đặt vé)
│
├── tests/
│   └── verify_sql_suite.py                                  (Bộ kiểm thử tự động kiểm tra cú pháp T-SQL, ràng buộc 3NF & kết quả truy vấn)
│
└── README_HuongDan_Nhom11.txt                               (Tài liệu hướng dẫn thực thi này)

===============================================================================
HƯỚNG DẪN THỰC THI CODE SQL TRÊN SQL SERVER MANAGEMENT STUDIO (SSMS):
===============================================================================
Cách 1 - Chạy kịch bản tích hợp toàn hệ thống (Khuyên dùng):
  1. Mở file `sql/00_Master_Script_Tao_CSDL_Va_28Bang_TongHop.sql` trong SSMS và nhấn F5.
     -> Tự động tạo mới CSDL `QL_RapChieuPhim_TongHop` (hỗ trợ chạy lại nhiều lần không lỗi),
        tạo đủ 28 bảng chuẩn 3NF, 18 chỉ mục tối ưu, 3 View tính toán động và nạp đầy đủ dữ liệu mẫu.
  2. Mở file `sql/05_TongHop_20_CauTruyVan_SQL_Va_DSQH.sql` và nhấn F5 để kiểm thử toàn bộ 20 câu truy vấn.
  3. (Tùy chọn nâng cao) Mở file `sql/06_ThuTuc_Trigger_NghiepVu_NangCao.sql` và nhấn F5 để cài đặt
     các Trigger kiểm soát trùng lịch phòng chiếu (kể cả suất chiếu qua nửa đêm), kiểm tra ghế đúng phòng,
     tự động trừ tồn kho F&B và Stored Procedure đặt vé giao dịch an toàn (`USP_DatVeXemPhim`).

Cách 2 - Chạy kịch bản độc lập của từng phân hệ:
  - Mở lần lượt từng file `sql/01_...sql`, `sql/02_...sql`, `sql/03_...sql`, `sql/04_...sql` trên SSMS
    và nhấn F5. Mỗi file tự khởi tạo CSDL riêng của thành viên, nạp dữ liệu mẫu và chạy trọn vẹn 5 câu truy vấn.

===============================================================================
HƯỚNG DẪN MỞ GIAO DIỆN TRỰC QUAN & CHẠY BỘ KIỂM THỬ TỰ ĐỘNG:
===============================================================================
1. Trải nghiệm trực quan không cần cài SQL Server:
   - Nhấp đúp mở trực tiếp file `app/Cinema_DB_Studio.html` trên bất kỳ trình duyệt nào (Chrome, Edge, Safari).
   - Hoạt động 100% Offline: tra cứu lược đồ 28 bảng 3NF, xem & xuất CSV kết quả 20 câu truy vấn SQL/ĐSQH,
     và trải nghiệm mô phỏng đặt vé chọn ghế trực quan có kiểm soát chống trùng ghế & tồn kho bắp nước.

2. Chạy kiểm thử tự động (Python 3 chuẩn, không cần cài thư viện ngoài):
   - Chạy lệnh: `python3 -m unittest discover -s tests -p "verify_*.py" -v`
