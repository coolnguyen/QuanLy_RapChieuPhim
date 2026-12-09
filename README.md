# 🎬 Hệ Thống Quản Lý Rạp Chiếu Phim (SQL Server 3NF)

![SQL Server](https://img.shields.io/badge/Database-Microsoft%20SQL%20Server%202012%2B-CC2927?style=flat-square&logo=microsoftsqlserver&logoColor=white)
![Normalization](https://img.shields.io/badge/Schema-28%20Tables%20(3NF)-0078D4?style=flat-square)
![Web Studio](https://img.shields.io/badge/App-Cinema%20DB%20Studio%20(Offline)-2EA44F?style=flat-square)
![Tests](https://img.shields.io/badge/Tests-Python%203%20Unittest-3776AB?style=flat-square&logo=python&logoColor=white)

> **Bài tập lớn môn Hệ Cơ Sở Dữ Liệu** — Trường Đại học Thủy Lợi  
> **Lớp:** `67KTPM2` | **Nhóm:** `11` | **Giảng viên hướng dẫn:** TS. Lê Thị Tú Kiên  
> **Hồ sơ bàn giao:** Mã nguồn SQL Server chuẩn 3NF + Sơ đồ ERD & Lược đồ quan hệ + Báo cáo chi tiết + Web Studio trực quan & Bộ kiểm thử tự động.

---

## 👥 Danh Sách Thành Viên Nhóm 11

| STT | Họ và tên | Mã sinh viên | Vai trò & Phân hệ phụ trách |
| :---: | :--- | :---: | :--- |
| **1** | **Nguyễn Hoàng Hải** | `2551170884` | **Nhóm trưởng** — Phụ trách Tổng quát & Tích hợp hệ thống |
| **2** | **Nguyễn Xuân Trường** | `2551170940` | **Phân hệ 1:** Lịch chiếu & Phim và Vé & Đặt chỗ |
| **3** | **Nguyễn Văn Đức** | `2551170879` | **Phân hệ 2:** Khách hàng và Nhân sự |
| **4** | **Cung Thành Trung** | `2551170938` | **Phân hệ 3:** Cơ sở vật chất kỹ thuật và Tài chính |
| **5** | **Ngụy Công Vinh** | `2551170949` | **Phân hệ 4:** Marketing & Truyền thông và Đối tác |

---

## 📂 Cấu Trúc Thư Mục Dự Án

```text
QuanLy_RapChieuPhim-main/
│
├── sql/                                                     # Kịch bản Microsoft SQL Server 2012+ chuẩn UTF-8 BOM
│   ├── 00_Master_Script_Tao_CSDL_Va_28Bang_TongHop.sql      # Khởi tạo CSDL tích hợp 28 bảng 3NF, 18 Index, 3 View & Dữ liệu mẫu
│   ├── 01_PhanHe1_LichChieu_VeDatCho_NguyenXuanTruong.sql   # CSDL độc lập Phân hệ 1: 6 bảng, dữ liệu mẫu & 5 câu truy vấn
│   ├── 02_PhanHe2_KhachHang_NhanSu_NguyenVanDuc.sql         # CSDL độc lập Phân hệ 2: 13 bảng, 3 View, dữ liệu mẫu & 5 câu truy vấn
│   ├── 03_PhanHe3_TaiChinh_CoSoVatChat_CungThanhTrung.sql   # CSDL độc lập Phân hệ 3: 9 bảng, dữ liệu mẫu & 5 câu truy vấn
│   ├── 04_PhanHe4_Marketing_DoiTac_NguyCongVinh.sql         # CSDL độc lập Phân hệ 4: 9 bảng, dữ liệu mẫu & 5 câu truy vấn
│   ├── 05_TongHop_20_CauTruyVan_SQL_Va_DSQH.sql             # Tổng hợp 20 câu truy vấn kèm đủ 20 biểu thức Đại số quan hệ & SQL
│   └── 06_ThuTuc_Trigger_NghiepVu_NangCao.sql               # Triggers set-based & Stored Procedures giao dịch ACID nâng cao
│
├── erd/                                                     # Sơ đồ ERD Chen & Lược đồ quan hệ Crow's Foot
│   ├── 01_ERD_TongHop_ToanHeThong_YC2.png                   # Biểu đồ ERD tổng hợp toàn hệ thống (Yêu cầu 2)
│   ├── 02_Luoc_Do_Quan_He_CrowFoot_TongHop_YC3.png          # Lược đồ quan hệ Crow's Foot 28 bảng (Yêu cầu 3)
│   ├── ERD_PhanHe1.png                                      # Sơ đồ ERD Phân hệ 1
│   ├── ERD_PhanHe2.jpg                                      # Sơ đồ ERD Phân hệ 2
│   ├── ERD_PhanHe3.jpg                                      # Sơ đồ ERD Phân hệ 3
│   ├── LuocDoQuanHe_PhanHe1.png                             # Lược đồ quan hệ Phân hệ 1
│   ├── LuocDoQuanHe_PhanHe2.png                             # Lược đồ quan hệ Phân hệ 2
│   └── LuocDoQuanHe_PhanHe3.jpg                             # Lược đồ quan hệ Phân hệ 3
│
├── docs/                                                    # Tài liệu báo cáo chi tiết Word (.docx)
│   ├── Nhom11_67KTPM2_BTL_Lan3.docx                         # Báo cáo tổng hợp toàn nhóm hoàn chỉnh
│   ├── lịch chiếu film + vé đặt chỗ.docx                    # Báo cáo chi tiết Phân hệ 1
│   ├── Khách hàng, nhân sự.docx                             # Báo cáo chi tiết Phân hệ 2
│   ├── Cơ sở vật chất kỹ thuật + tài chính.docx             # Báo cáo chi tiết Phân hệ 3
│   └── marketting, truyền thông + đối tác, nhà cung cấp.docx# Báo cáo chi tiết Phân hệ 4
│
├── app/
│   └── Cinema_DB_Studio.html                                # Ứng dụng Web trực quan 100% Offline duyệt 28 bảng, 20 câu SQL & mô phỏng đặt vé
│
├── tests/
│   └── verify_sql_suite.py                                  # Bộ kiểm thử tự động kiểm tra cú pháp T-SQL, ràng buộc 3NF & kết quả truy vấn
│
└── README.md                                                # Tài liệu hướng dẫn cài đặt và thực thi dự án
