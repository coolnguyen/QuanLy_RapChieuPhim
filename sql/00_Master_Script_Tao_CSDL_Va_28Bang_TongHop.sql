-- ===============================================================================
-- HỌC VIỆN / TRƯỜNG ĐẠI HỌC THỦY LỢI - KHOA CÔNG NGHỆ THÔNG TIN
-- BÀI TẬP LỚN MÔN CƠ SỞ DỮ LIỆU - LỚP: 67KTPM2
-- ĐỀ TÀI: HỆ THỐNG QUẢN LÝ RẠP CHIẾU PHIM
-- NHÓM 11 | GIẢNG VIÊN HƯỚNG DẪN: TS. LÊ THỊ TÚ KIÊN
-- ===============================================================================
-- FILE 00: MASTER SCRIPT KHỞI TẠO CSDL, 28 BẢNG CHUẨN 3NF, INDEX, VIEW & DỮ LIỆU MẪU
-- Thứ tự khởi tạo 5 tầng (DDL & DML Dependency Order) chống lỗi khóa ngoại (FK)
-- Tương thích: Microsoft SQL Server 2012 / 2014 / 2016 / 2019 / 2022 (Idempotent F5)
-- ===============================================================================

USE master;
GO
IF DB_ID(N'QL_RapChieuPhim_TongHop') IS NOT NULL
BEGIN
    ALTER DATABASE QL_RapChieuPhim_TongHop SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE QL_RapChieuPhim_TongHop;
END
GO

CREATE DATABASE QL_RapChieuPhim_TongHop;
GO
USE QL_RapChieuPhim_TongHop;
GO

-- ===============================================================================
-- TẦNG 1: CÁC BẢNG DANH MỤC GỐC ĐỘC LẬP (Không chứa khóa ngoại - 8 Bảng)
-- ===============================================================================

-- 1. Bảng CHI_NHANH (Phân hệ 2 - Quản lý nhân sự & vận hành)
CREATE TABLE CHI_NHANH (
    MaCN VARCHAR(10) PRIMARY KEY,
    TenCN NVARCHAR(100) NOT NULL UNIQUE,
    DiaChi NVARCHAR(255) NOT NULL,
    SDT VARCHAR(15) NOT NULL UNIQUE
);

-- 2. Bảng LOAI_THANH_VIEN (Phân hệ 2 - Khách hàng & hội viên)
CREATE TABLE LOAI_THANH_VIEN (
    MaLoaiTV VARCHAR(10) PRIMARY KEY,
    TenLoaiTV NVARCHAR(50) NOT NULL UNIQUE,
    ChietKhau DECIMAL(5,2) NOT NULL DEFAULT 0 CHECK (ChietKhau BETWEEN 0 AND 100),
    TyLeTichDiem DECIMAL(5,2) NOT NULL DEFAULT 0 CHECK (TyLeTichDiem >= 0)
);

-- 3. Bảng PHIM (Bảng trung tâm liên kết Phân hệ 1, 3, 4)
CREATE TABLE PHIM (
    MaPhim VARCHAR(10) PRIMARY KEY,
    TenPhim NVARCHAR(150) NOT NULL,
    TheLoai NVARCHAR(100) NOT NULL,
    DaoDien NVARCHAR(100),
    DienVien NVARCHAR(200),
    ThoiLuong INT NOT NULL CHECK (ThoiLuong > 0),
    DoTuoi INT NOT NULL DEFAULT 0 CHECK (DoTuoi >= 0),
    NgayKhoiChieu DATE NOT NULL,
    NgonNgu NVARCHAR(50),
    TrangThaiPhim NVARCHAR(50) NOT NULL DEFAULT N'Đang chiếu'
);

-- 4. Bảng LOAI_GHE (Phân hệ 1 - Vé & phòng chiếu)
CREATE TABLE LOAI_GHE (
    MaLoaiGhe VARCHAR(10) PRIMARY KEY,
    TenLoaiGhe NVARCHAR(50) NOT NULL UNIQUE,
    PhuThu DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (PhuThu >= 0)
);

-- 5. Bảng SAN_PHAM_KHO (Phân hệ 2 - Bắp nước & Dịch vụ F&B)
CREATE TABLE SAN_PHAM_KHO (
    MaSP VARCHAR(10) PRIMARY KEY,
    TenSP NVARCHAR(100) NOT NULL,
    DonViTinh NVARCHAR(30) NOT NULL,
    DonGia DECIMAL(12,2) NOT NULL CHECK (DonGia >= 0),
    SoLuongTon INT NOT NULL DEFAULT 0 CHECK (SoLuongTon >= 0)
);

-- 6. Bảng LOAI_THIET_BI (Phân hệ 3 - Cơ sở vật chất kỹ thuật)
CREATE TABLE LOAI_THIET_BI (
    MaLoaiTB VARCHAR(10) PRIMARY KEY,
    TenLoaiTB NVARCHAR(100) NOT NULL UNIQUE,
    MoTa NVARCHAR(255)
);

-- 7. Bảng CHIEN_DICH (Phân hệ 4 - Marketing & Truyền thông)
CREATE TABLE CHIEN_DICH (
    MaCD VARCHAR(10) PRIMARY KEY,
    TenCD NVARCHAR(150) NOT NULL,
    MucTieu NVARCHAR(200),
    NgayBatDau DATE NOT NULL,
    NgayKetThuc DATE NOT NULL,
    NganSach DECIMAL(15,2) NOT NULL CHECK (NganSach >= 0),
    KenhTrienKhai NVARCHAR(100),
    CONSTRAINT CHK_ChienDich_Ngay CHECK (NgayKetThuc >= NgayBatDau)
);

-- 8. Bảng DOI_TAC (Phân hệ 4 - Nhà cung cấp & Nhà phát hành)
CREATE TABLE DOI_TAC (
    MaDT VARCHAR(10) PRIMARY KEY,
    TenDT NVARCHAR(150) NOT NULL,
    LoaiDT NVARCHAR(50) NOT NULL,
    SoDienThoai VARCHAR(15),
    Email VARCHAR(100),
    DiaChi NVARCHAR(200),
    TrangThaiHopTac NVARCHAR(50) DEFAULT N'Đang hợp tác'
);

-- ===============================================================================
-- TẦNG 2: CÁC BẢNG NGHIỆP VỤ CẤP 1 (Tham chiếu đến Tầng 1 - 8 Bảng)
-- ===============================================================================

-- 9. Bảng BO_PHAN (Thuộc Chi nhánh)
CREATE TABLE BO_PHAN (
    MaBP VARCHAR(10) PRIMARY KEY,
    TenBP NVARCHAR(100) NOT NULL,
    MoTa NVARCHAR(255),
    MaCN VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES CHI_NHANH(MaCN)
);

-- 10. Bảng NHAN_SU (Chuẩn hóa 3NF: bỏ MaCN, tra cứu qua MaBP)
CREATE TABLE NHAN_SU (
    MaNS VARCHAR(10) PRIMARY KEY,
    HoTen NVARCHAR(100) NOT NULL,
    GioiTinh NVARCHAR(10),
    NgaySinh DATE,
    SDT VARCHAR(15) NOT NULL UNIQUE,
    ChucVu NVARCHAR(50) NOT NULL,
    LuongCoBan DECIMAL(12,2) NOT NULL CHECK (LuongCoBan > 0),
    MaBP VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES BO_PHAN(MaBP),
    MaQuanLy VARCHAR(10) NULL FOREIGN KEY REFERENCES NHAN_SU(MaNS)
);

-- 11. Bảng KHACH_HANG (Thuộc Loại thành viên)
CREATE TABLE KHACH_HANG (
    MaKH VARCHAR(10) PRIMARY KEY,
    HoTen NVARCHAR(100) NOT NULL,
    SDT VARCHAR(15) NOT NULL UNIQUE,
    Email VARCHAR(100) UNIQUE,
    NgaySinh DATE,
    MaLoaiTV VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES LOAI_THANH_VIEN(MaLoaiTV)
);

-- 12. Bảng PHONG_CHIEU (Thuộc Chi nhánh)
CREATE TABLE PHONG_CHIEU (
    MaPhong VARCHAR(10) PRIMARY KEY,
    TenPhong NVARCHAR(50) NOT NULL,
    LoaiPhong NVARCHAR(50) NOT NULL,
    SucChua INT NOT NULL CHECK (SucChua > 0),
    TinhTrang NVARCHAR(50) DEFAULT N'Hoạt động',
    MaCN VARCHAR(10) NULL FOREIGN KEY REFERENCES CHI_NHANH(MaCN)
);

-- 13. Bảng GHE (Thuộc Phòng chiếu & Loại ghế)
CREATE TABLE GHE (
    MaGhe VARCHAR(10) PRIMARY KEY,
    SoGhe VARCHAR(10) NOT NULL,
    HangGhe VARCHAR(5) NOT NULL,
    TrangThaiGhe NVARCHAR(30) DEFAULT N'Hoạt động',
    MaPhong VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES PHONG_CHIEU(MaPhong),
    MaLoaiGhe VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES LOAI_GHE(MaLoaiGhe),
    CONSTRAINT UQ_Ghe_Phong UNIQUE (MaPhong, HangGhe, SoGhe)
);

-- 14. Bảng SU_KIEN (Thuộc Chiến dịch & Phim)
CREATE TABLE SU_KIEN (
    MaSK VARCHAR(10) PRIMARY KEY,
    TenSK NVARCHAR(150) NOT NULL,
    NgayToChuc DATE NOT NULL,
    DiaDiem NVARCHAR(200),
    ChiPhiDuKien DECIMAL(15,2) CHECK (ChiPhiDuKien >= 0),
    MaCD VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES CHIEN_DICH(MaCD),
    MaPhim VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES PHIM(MaPhim)
);

-- 15. Bảng KHUYEN_MAI (Thuộc Chiến dịch & Khách hàng)
CREATE TABLE KHUYEN_MAI (
    MaKM VARCHAR(10) PRIMARY KEY,
    TenKM NVARCHAR(150) NOT NULL,
    LoaiKM NVARCHAR(50),
    GiaTriGiam DECIMAL(10,2) NOT NULL CHECK (GiaTriGiam > 0),
    NgayBatDau DATE NOT NULL,
    NgayKetThuc DATE NOT NULL,
    MaCD VARCHAR(10) NULL FOREIGN KEY REFERENCES CHIEN_DICH(MaCD),
    MaKH VARCHAR(10) NULL FOREIGN KEY REFERENCES KHACH_HANG(MaKH),
    CONSTRAINT CHK_KhuyenMai_Ngay CHECK (NgayKetThuc >= NgayBatDau)
);

-- 16. Bảng HOP_DONG (Ký với Đối tác)
CREATE TABLE HOP_DONG (
    MaHD VARCHAR(10) PRIMARY KEY,
    SoHopDong VARCHAR(30) NOT NULL UNIQUE,
    NgayKy DATE NOT NULL,
    NgayHieuLuc DATE NOT NULL,
    NgayHetHan DATE NOT NULL,
    GiaTriHopDong DECIMAL(15,2) NOT NULL CHECK (GiaTriHopDong > 0),
    MaDT VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES DOI_TAC(MaDT),
    CONSTRAINT CHK_HopDong_Ngay CHECK (NgayHetHan >= NgayHieuLuc AND NgayHieuLuc >= NgayKy)
);

-- ===============================================================================
-- TẦNG 3: CÁC BẢNG GIAO DỊCH, LỊCH CHIẾU, KỸ THUẬT & LIÊN KẾT M-N (12 Bảng)
-- ===============================================================================

-- 17. Bảng CA_LAM_VIEC (Phân ca trực cho Nhân sự - hỗ trợ ca đêm qua 00:00)
CREATE TABLE CA_LAM_VIEC (
    MaCa VARCHAR(10) PRIMARY KEY,
    TenCa NVARCHAR(50) NOT NULL,
    GioBatDau TIME NOT NULL,
    GioKetThuc TIME NOT NULL,
    MaNS VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES NHAN_SU(MaNS),
    CONSTRAINT CHK_CaLamViec_Gio CHECK (GioKetThuc <> GioBatDau)
);

-- 18. Bảng SUAT_CHIEU (Nối Phim & Phòng chiếu - hỗ trợ suất chiếu khuya qua 00:00)
CREATE TABLE SUAT_CHIEU (
    MaSuatChieu VARCHAR(10) PRIMARY KEY,
    NgayChieu DATE NOT NULL,
    GioBatDau TIME NOT NULL,
    GioKetThuc TIME NOT NULL,
    GiaVeCoBan DECIMAL(12,2) NOT NULL CHECK (GiaVeCoBan > 0),
    MaPhim VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES PHIM(MaPhim),
    MaPhong VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES PHONG_CHIEU(MaPhong),
    CONSTRAINT CHK_SuatChieu_Gio CHECK (GioKetThuc <> GioBatDau)
);

-- 19. Bảng HOA_DON_TONG (Hóa đơn dịch vụ tổng hợp)
CREATE TABLE HOA_DON_TONG (
    MaHD VARCHAR(10) PRIMARY KEY,
    NgayLap DATETIME NOT NULL DEFAULT GETDATE(),
    MaKH VARCHAR(10) NULL FOREIGN KEY REFERENCES KHACH_HANG(MaKH),
    MaNS VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES NHAN_SU(MaNS),
    MaKM VARCHAR(10) NULL FOREIGN KEY REFERENCES KHUYEN_MAI(MaKM)
);

-- 20. Bảng THANH_TOAN (Ghi nhận phương thức & số tiền thanh toán)
CREATE TABLE THANH_TOAN (
    MaThanhToan VARCHAR(10) PRIMARY KEY,
    PhuongThucThanhToan NVARCHAR(50) NOT NULL,
    NgayThanhToan DATETIME NOT NULL DEFAULT GETDATE(),
    SoTien DECIMAL(15,2) NOT NULL CHECK (SoTien >= 0),
    TrangThaiTT NVARCHAR(50) DEFAULT N'Thành công',
    MaHD VARCHAR(10) NULL FOREIGN KEY REFERENCES HOA_DON_TONG(MaHD)
);

-- 21. Bảng VE (Chuẩn hóa 3NF: Bỏ PhuongThucThanhToan, có ràng buộc chống bán trùng ghế)
CREATE TABLE VE (
    MaVe VARCHAR(10) PRIMARY KEY,
    NgayDat DATETIME NOT NULL DEFAULT GETDATE(),
    GiaVe DECIMAL(12,2) NOT NULL CHECK (GiaVe >= 0),
    TrangThaiVe NVARCHAR(50) NOT NULL DEFAULT N'Đã thanh toán',
    MaSuatChieu VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES SUAT_CHIEU(MaSuatChieu),
    MaGhe VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES GHE(MaGhe),
    MaKH VARCHAR(10) NULL FOREIGN KEY REFERENCES KHACH_HANG(MaKH),
    MaThanhToan VARCHAR(10) NULL FOREIGN KEY REFERENCES THANH_TOAN(MaThanhToan),
    CONSTRAINT UQ_Ve_SuatChieu_Ghe UNIQUE (MaSuatChieu, MaGhe)
);

-- 22. Bảng CHI_TIET_BAN_SP (Bảng trung gian M-N giữa Hóa đơn và Sản phẩm F&B)
CREATE TABLE CHI_TIET_BAN_SP (
    MaHD VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES HOA_DON_TONG(MaHD),
    MaSP VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES SAN_PHAM_KHO(MaSP),
    SoLuong INT NOT NULL CHECK (SoLuong > 0),
    DonGiaBan DECIMAL(12,2) NOT NULL CHECK (DonGiaBan >= 0),
    PRIMARY KEY (MaHD, MaSP)
);

-- 23. Bảng THIET_BI (Thiết bị lắp đặt tại phòng chiếu)
CREATE TABLE THIET_BI (
    MaTB VARCHAR(10) PRIMARY KEY,
    TenTB NVARCHAR(100) NOT NULL,
    HangSanXuat NVARCHAR(100),
    NgayLapDat DATE NOT NULL,
    GiaMua DECIMAL(15,2) CHECK (GiaMua >= 0),
    TinhTrang NVARCHAR(50) DEFAULT N'Hoạt động tốt',
    MaPhong VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES PHONG_CHIEU(MaPhong),
    MaLoaiTB VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES LOAI_THIET_BI(MaLoaiTB)
);

-- 24. Bảng BAO_TRI (Lịch sử bảo dưỡng thiết bị)
CREATE TABLE BAO_TRI (
    MaBaoTri VARCHAR(10) PRIMARY KEY,
    MaTB VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES THIET_BI(MaTB),
    NgayBaoTri DATE NOT NULL,
    LoaiBaoTri NVARCHAR(50) NOT NULL,
    ChiPhiBaoTri DECIMAL(15,2) NOT NULL CHECK (ChiPhiBaoTri >= 0),
    DonViThucHien NVARCHAR(150),
    KetQua NVARCHAR(100)
);

-- 25. Bảng SU_CO (Xử lý sự cố kỹ thuật phòng chiếu)
CREATE TABLE SU_CO (
    MaSuCo VARCHAR(10) PRIMARY KEY,
    MaTB VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES THIET_BI(MaTB),
    NgayPhatHien DATE NOT NULL,
    MoTaSuCo NVARCHAR(255) NOT NULL,
    MucDoNghiemTrong NVARCHAR(50) NOT NULL,
    ChiPhiXuLy DECIMAL(15,2) DEFAULT 0 CHECK (ChiPhiXuLy >= 0),
    TrangThaiXuLy NVARCHAR(50) DEFAULT N'Đã khắc phục'
);

-- 26. Bảng DOANH_THU (Doanh thu suất chiếu - đảm bảo TongDoanhThu = DoanhThuVe + DoanhThuDichVu)
CREATE TABLE DOANH_THU (
    MaDoanhThu VARCHAR(10) PRIMARY KEY,
    MaSuatChieu VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES SUAT_CHIEU(MaSuatChieu),
    NgayGhiNhan DATE NOT NULL,
    SoVeBan INT NOT NULL CHECK (SoVeBan >= 0),
    DoanhThuVe DECIMAL(15,2) NOT NULL CHECK (DoanhThuVe >= 0),
    DoanhThuDichVu DECIMAL(15,2) DEFAULT 0 CHECK (DoanhThuDichVu >= 0),
    TongDoanhThu DECIMAL(15,2) NOT NULL CHECK (TongDoanhThu >= 0),
    CONSTRAINT CHK_DoanhThu_Tong CHECK (TongDoanhThu = DoanhThuVe + DoanhThuDichVu)
);

-- 27. Bảng DOI_TAC_SU_KIEN (Bảng trung gian M-N giữa Sự kiện và Đối tác)
CREATE TABLE DOI_TAC_SU_KIEN (
    MaSK VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES SU_KIEN(MaSK),
    MaDT VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES DOI_TAC(MaDT),
    VaiTro NVARCHAR(100) NOT NULL,
    GiaTriTaiTro DECIMAL(15,2) DEFAULT 0 CHECK (GiaTriTaiTro >= 0),
    PRIMARY KEY (MaSK, MaDT)
);

-- 28. Bảng HOP_DONG_PHIM (Chi tiết bản quyền phim theo từng hợp đồng)
CREATE TABLE HOP_DONG_PHIM (
    MaHD VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES HOP_DONG(MaHD),
    MaPhim VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES PHIM(MaPhim),
    GiaBanQuyen DECIMAL(15,2) NOT NULL CHECK (GiaBanQuyen > 0),
    TyLeChiaDoanhThu DECIMAL(5,2) NOT NULL CHECK (TyLeChiaDoanhThu BETWEEN 0 AND 100),
    PRIMARY KEY (MaHD, MaPhim)
);
GO

-- ===============================================================================
-- CHỈ MỤC TỐI ƯU HIỆU NĂNG TRUY VẤN KHÓA NGOẠI & LỌC THƯỜNG XUYÊN (INDEXES)
-- ===============================================================================

CREATE NONCLUSTERED INDEX IX_BO_PHAN_MaCN ON BO_PHAN(MaCN);
CREATE NONCLUSTERED INDEX IX_NHAN_SU_MaBP ON NHAN_SU(MaBP);
CREATE NONCLUSTERED INDEX IX_KHACH_HANG_MaLoaiTV ON KHACH_HANG(MaLoaiTV);
CREATE NONCLUSTERED INDEX IX_PHONG_CHIEU_MaCN ON PHONG_CHIEU(MaCN);
CREATE NONCLUSTERED INDEX IX_GHE_MaPhong ON GHE(MaPhong, MaLoaiGhe);
CREATE NONCLUSTERED INDEX IX_SUAT_CHIEU_Phim_Ngay ON SUAT_CHIEU(MaPhim, NgayChieu);
CREATE NONCLUSTERED INDEX IX_SUAT_CHIEU_Phong_Ngay ON SUAT_CHIEU(MaPhong, NgayChieu);
CREATE NONCLUSTERED INDEX IX_HOA_DON_TONG_MaKH ON HOA_DON_TONG(MaKH, NgayLap);
CREATE NONCLUSTERED INDEX IX_THANH_TOAN_MaHD ON THANH_TOAN(MaHD, TrangThaiTT);
CREATE NONCLUSTERED INDEX IX_VE_MaSuatChieu ON VE(MaSuatChieu);
CREATE NONCLUSTERED INDEX IX_VE_MaKH ON VE(MaKH);
CREATE NONCLUSTERED INDEX IX_VE_MaThanhToan ON VE(MaThanhToan);
CREATE NONCLUSTERED INDEX IX_THIET_BI_MaPhong ON THIET_BI(MaPhong, MaLoaiTB);
CREATE NONCLUSTERED INDEX IX_BAO_TRI_MaTB ON BAO_TRI(MaTB);
CREATE NONCLUSTERED INDEX IX_SU_CO_MaTB ON SU_CO(MaTB);
CREATE NONCLUSTERED INDEX IX_DOANH_THU_MaSuatChieu ON DOANH_THU(MaSuatChieu);
CREATE NONCLUSTERED INDEX IX_KHUYEN_MAI_MaCD ON KHUYEN_MAI(MaCD);
CREATE NONCLUSTERED INDEX IX_HOP_DONG_MaDT ON HOP_DONG(MaDT);
GO

-- ===============================================================================
-- TẦNG 4: CÁC KHUNG NHÌN TÍNH TOÁN ĐỘNG (VIEWS ĐẠT CHUẨN 3NF - CHỐNG FAN-OUT)
-- ===============================================================================

IF OBJECT_ID(N'dbo.VW_KHACH_HANG_DIEM', N'V') IS NOT NULL
    DROP VIEW dbo.VW_KHACH_HANG_DIEM;
GO
-- View 1: Tính điểm tích lũy động (Chỉ ghi nhận giao dịch 'Thành công', giữ nguyên khách 0 điểm)
CREATE VIEW VW_KHACH_HANG_DIEM AS
SELECT 
    kh.MaKH,
    kh.HoTen,
    kh.SDT,
    ltv.TenLoaiTV,
    ISNULL(SUM(tt.SoTien * ltv.TyLeTichDiem / 100), 0) AS TongDiemTichLuy
FROM KHACH_HANG kh
JOIN LOAI_THANH_VIEN ltv ON kh.MaLoaiTV = ltv.MaLoaiTV
LEFT JOIN HOA_DON_TONG hd ON kh.MaKH = hd.MaKH
LEFT JOIN THANH_TOAN tt ON hd.MaHD = tt.MaHD AND tt.TrangThaiTT = N'Thành công'
GROUP BY kh.MaKH, kh.HoTen, kh.SDT, ltv.TenLoaiTV;
GO

IF OBJECT_ID(N'dbo.VW_HOA_DON_TONG_TIEN', N'V') IS NOT NULL
    DROP VIEW dbo.VW_HOA_DON_TONG_TIEN;
GO
-- View 2: Tính tổng tiền hóa đơn động từ vé và F&B theo đúng MaHD (Chống nhân bản 1:N x 1:M)
CREATE VIEW VW_HOA_DON_TONG_TIEN AS
SELECT 
    hd.MaHD,
    hd.NgayLap,
    hd.MaKH,
    hd.MaNS,
    ISNULL(sp.TienDichVu, 0) AS TienDichVu,
    ISNULL(ve_hd.TienVe, 0) AS TienVe,
    ISNULL(sp.TienDichVu, 0) + ISNULL(ve_hd.TienVe, 0) AS TongTienTruocGiam
FROM HOA_DON_TONG hd
LEFT JOIN (
    SELECT MaHD, SUM(SoLuong * DonGiaBan) AS TienDichVu
    FROM CHI_TIET_BAN_SP
    GROUP BY MaHD
) sp ON hd.MaHD = sp.MaHD
LEFT JOIN (
    SELECT tt.MaHD, SUM(v.GiaVe) AS TienVe
    FROM VE v
    JOIN THANH_TOAN tt ON v.MaThanhToan = tt.MaThanhToan
    WHERE v.TrangThaiVe <> N'Đã hủy'
      AND tt.TrangThaiTT = N'Thành công'
      AND tt.MaHD IS NOT NULL
    GROUP BY tt.MaHD
) ve_hd ON hd.MaHD = ve_hd.MaHD;
GO

IF OBJECT_ID(N'dbo.VW_CHI_TIET_BAN_SP', N'V') IS NOT NULL
    DROP VIEW dbo.VW_CHI_TIET_BAN_SP;
GO
-- View 3: Khung nhìn thành tiền chi tiết F&B theo hóa đơn (Đồng bộ Bảng 5.1 báo cáo tổng hợp)
CREATE VIEW VW_CHI_TIET_BAN_SP AS
SELECT
    ct.MaHD,
    ct.MaSP,
    sp.TenSP,
    sp.DonViTinh,
    ct.SoLuong,
    ct.DonGiaBan,
    ct.SoLuong * ct.DonGiaBan AS ThanhTien
FROM CHI_TIET_BAN_SP ct
JOIN SAN_PHAM_KHO sp ON ct.MaSP = sp.MaSP;
GO

-- ===============================================================================
-- TẦNG 5: DỮ LIỆU MẪU TÍCH HỢP TOÀN HỆ THỐNG (PHỦ KÍN 28/28 BẢNG CHUẨN 3NF)
-- ===============================================================================

-- [Tầng 1 - Danh mục gốc]
INSERT INTO CHI_NHANH (MaCN, TenCN, DiaChi, SDT) VALUES
('CN01', N'Rạp Thủy Lợi Cinema - Hà Nội',     N'175 Tây Sơn, Đống Đa, Hà Nội',       '02438522201'),
('CN02', N'Rạp Thủy Lợi Cinema - TP.HCM',     N'02 Trường Sa, Bình Thạnh, TP.HCM',   '02838400532'),
('CN03', N'Rạp Thủy Lợi Cinema - Hải Phòng',  N'25 Lạch Tray, Ngô Quyền, Hải Phòng', '02253841122');

INSERT INTO LOAI_THANH_VIEN (MaLoaiTV, TenLoaiTV, ChietKhau, TyLeTichDiem) VALUES
('LTV01', N'Standard', 0.00,  2.00),
('LTV02', N'Silver',   5.00,  4.00),
('LTV03', N'Gold',     10.00, 6.00),
('LTV04', N'VIP',      15.00, 10.00);

-- Gồm 4 phim đang chiếu có suất chiếu và 2 phim sắp chiếu chưa xếp lịch (phục vụ Câu 5)
INSERT INTO PHIM (MaPhim, TenPhim, TheLoai, DaoDien, DienVien, ThoiLuong, DoTuoi, NgayKhoiChieu, NgonNgu, TrangThaiPhim) VALUES
('P01', N'Mai',                                N'Tâm lý, Tình cảm',    N'Trấn Thành',       N'Phương Anh Đào, Tuấn Trần',      131, 18, '2026-02-10', N'Tiếng Việt',            N'Đang chiếu'),
('P02', N'Đào, Phở và Piano',                  N'Lịch sử',             N'Phi Tiến Sơn',     N'Doãn Quốc Đam, Cao Thùy Linh',   100, 13, '2026-02-10', N'Tiếng Việt',            N'Đang chiếu'),
('P03', N'Dune: Hành Tinh Cát 2',              N'Khoa học viễn tưởng', N'Denis Villeneuve', N'Timothée Chalamet, Zendaya',     166, 16, '2026-03-01', N'Phụ đề Tiếng Việt',     N'Đang chiếu'),
('P04', N'Lật Mặt 7: Một Điều Ước',            N'Gia đình',            N'Lý Hải',           N'Thanh Hiền, Trương Minh Cường',  138, 13, '2026-04-26', N'Tiếng Việt',            N'Đang chiếu'),
('P05', N'Địa Đạo: Mặt Trời Trong Bóng Tối',   N'Lịch sử, Hành động',  N'Bùi Thạc Chuyên',  N'Thái Hòa, Quang Tuấn',           128, 16, '2026-12-20', N'Tiếng Việt',            N'Sắp chiếu'),
('P06', N'Thám Tử Kiên: Kỳ Án Không Đầu',      N'Trinh thám, Cổ trang',N'Victor Vũ',        N'Quốc Huy, Đinh Ngọc Diệp',       135, 16, '2026-12-25', N'Tiếng Việt',            N'Sắp chiếu');

INSERT INTO LOAI_GHE (MaLoaiGhe, TenLoaiGhe, PhuThu) VALUES
('LG01', N'Ghế Thường',   0.00),
('LG02', N'Ghế VIP',      30000.00),
('LG03', N'Ghế Sweetbox', 60000.00);

INSERT INTO SAN_PHAM_KHO (MaSP, TenSP, DonViTinh, DonGia, SoLuongTon) VALUES
('SP01', N'Bắp rang bơ lớn',          N'Hộp',   60000.00,  180),
('SP02', N'Bắp phô mai Hokkaido',     N'Hộp',   65000.00,  140),
('SP03', N'Pepsi tươi 500ml',         N'Ly',    30000.00,  250),
('SP04', N'Trà đào cam sả',           N'Ly',    45000.00,  120),
('SP05', N'Combo Solo (1 Bắp + 1 Nước)', N'Combo', 85000.00,  100),
('SP06', N'Combo Couple VIP + Ly Limited', N'Combo', 145000.00, 75);

INSERT INTO LOAI_THIET_BI (MaLoaiTB, TenLoaiTB, MoTa) VALUES
('LTB01', N'Máy chiếu kỹ thuật số', N'Máy chiếu Laser 4K / IMAX công suất cao'),
('LTB02', N'Hệ thống âm thanh',     N'Hệ thống loa vòm Dolby Atmos 7.1 & Amplifier'),
('LTB03', N'Điều hòa & Chiếu sáng', N'Hệ thống HVAC trung tâm và đèn dẫn hướng');

INSERT INTO CHIEN_DICH (MaCD, TenCD, MucTieu, NgayBatDau, NgayKetThuc, NganSach, KenhTrienKhai) VALUES
('CD01', N'Chào Hè Rực Rỡ 2026',       N'Tăng 30% doanh số vé học sinh sinh viên', '2026-05-01', '2026-06-30', 150000000.00, N'Facebook, TikTok, OOH'),
('CD02', N'Đại Tiệc Bom Tấn Mùa Thu',   N'Đẩy mạnh tỷ lệ lấp đầy phòng IMAX',       '2026-09-01', '2026-10-31', 220000000.00, N'TikTok, YouTube, Báo chí'),
('CD03', N'Tuần Lễ Phim Việt Nam',     N'Tôn vinh tác phẩm điện ảnh Việt',         '2026-02-05', '2026-03-05', 75000000.00,  N'Facebook, Fanpage Rạp'),
('CD04', N'Lễ Hội Điện Ảnh Cuối Năm',   N'Kích cầu thẻ thành viên VIP dịp lễ',      '2026-11-15', '2026-12-31', 120000000.00, N'Facebook, TikTok, Zalo OA');

INSERT INTO DOI_TAC (MaDT, TenDT, LoaiDT, SoDienThoai, Email, DiaChi, TrangThaiHopTac) VALUES
('DT01', N'Công ty Cổ phần CJ HK Entertainment', N'Nhà phát hành phim',    '02838221199', 'distribution@cjhk.vn', N'Quận 1, TP. Hồ Chí Minh', N'Đang hợp tác'),
('DT02', N'Công ty TNHH Galaxy Studio',          N'Nhà phát hành phim',    '02839331234', 'contact@galaxy.vn',    N'Quận 3, TP. Hồ Chí Minh', N'Đang hợp tác'),
('DT03', N'Tập đoàn JBL Harman Việt Nam',        N'Nhà cung cấp thiết bị', '02437668899', 'enterprise@harman.vn', N'Cầu Giấy, Hà Nội',        N'Đang hợp tác'),
('DT04', N'Công ty Cổ phần Beatvn Media',        N'Đối tác truyền thông',  '02435556677', 'booking@beatvn.com',   N'Đống Đa, Hà Nội',         N'Đang hợp tác'),
('DT05', N'Công ty Suntory PepsiCo Việt Nam',    N'Nhà tài trợ & F&B',     '02838219437', 'partner@pepsico.vn',   N'Quận 1, TP. Hồ Chí Minh', N'Đang hợp tác');
GO

-- [Tầng 2 - Nghiệp vụ cấp 1]
INSERT INTO BO_PHAN (MaBP, TenBP, MoTa, MaCN) VALUES
('BP01', N'Ban Quản lý & Kế toán HN', N'Điều hành và quản trị tài chính cơ sở Hà Nội',   'CN01'),
('BP02', N'Vận hành Quầy vé & F&B HN',N'Bán vé, phục vụ bắp nước và soát vé Hà Nội',      'CN01'),
('BP03', N'Kỹ thuật Phòng chiếu HN',  N'Vận hành máy chiếu, âm thanh và bảo trì Hà Nội',  'CN01'),
('BP04', N'Vận hành & Bán hàng HCM',  N'Điều hành quầy vé và dịch vụ khách hàng TP.HCM',  'CN02'),
('BP05', N'Vận hành & Kỹ thuật HP',   N'Điều hành phòng chiếu và bán hàng Hải Phòng',     'CN03');

INSERT INTO NHAN_SU (MaNS, HoTen, GioiTinh, NgaySinh, SDT, ChucVu, LuongCoBan, MaBP, MaQuanLy) VALUES
('NS01', N'Nguyễn Hoàng Hải', N'Nam', '1991-03-15', '0901112233', N'Giám đốc chi nhánh',  22000000.00, 'BP01', NULL),
('NS02', N'Trần Thu Hà',      N'Nữ',  '1996-07-20', '0902223344', N'Kế toán trưởng',      12500000.00, 'BP01', 'NS01'),
('NS03', N'Lê Thị Bình',      N'Nữ',  '1999-09-03', '0903334455', N'Thu ngân quầy vé',    7800000.00,  'BP02', 'NS01'),
('NS04', N'Phạm Văn Cường',   N'Nam', '1994-01-25', '0904445566', N'Trưởng kỹ thuật',     13500000.00, 'BP03', 'NS01'),
('NS05', N'Ngô Văn Em',       N'Nam', '2001-06-08', '0905556677', N'Nhân viên bán F&B',   6500000.00,  'BP02', 'NS03'),
('NS06', N'Vũ Thị Hoa',       N'Nữ',  '1993-11-12', '0906667788', N'Quản lý cơ sở HCM',   18000000.00, 'BP04', NULL),
('NS07', N'Hoàng Minh Tuấn',  N'Nam', '2000-04-18', '0907778899', N'Nhân viên quầy HCM',  6800000.00,  'BP04', 'NS06'),
('NS08', N'Đặng Quốc Bảo',    N'Nam', '1995-08-30', '0908889900', N'Trưởng ca Hải Phòng', 11000000.00, 'BP05', NULL);

INSERT INTO KHACH_HANG (MaKH, HoTen, SDT, Email, NgaySinh, MaLoaiTV) VALUES
('KH01', N'Nguyễn Văn An',   '0911000001', 'an.nguyen@gmail.com',   '1995-02-14', 'LTV04'),
('KH02', N'Trần Thị Bích',   '0911000002', 'bich.tran@gmail.com',   '1998-07-22', 'LTV03'),
('KH03', N'Lê Hoàng Nam',    '0911000003', 'nam.le@gmail.com',      '2001-10-05', 'LTV02'),
('KH04', N'Phạm Minh Châu',  '0911000004', 'chau.pham@gmail.com',   '1999-12-19', 'LTV01'),
('KH05', N'Lý Quốc Khánh',   '0911000005', 'khanh.ly@gmail.com',    '1992-05-11', 'LTV04'),
('KH06', N'Đỗ Thu Trang',    '0911000006', 'trang.do@gmail.com',    '2002-08-27', 'LTV02'),
('KH07', N'Bùi Tuấn Kiệt',   '0911000007', 'kiet.bui@gmail.com',    '1997-03-09', 'LTV03'),
('KH08', N'Vũ Ngọc Ánh',     '0911000008', 'anh.vu@gmail.com',      '2003-11-02', 'LTV01');

-- 5 phòng chiếu (PC05 chưa phát sinh bảo trì để kiểm chứng LEFT JOIN ở Câu 13)
INSERT INTO PHONG_CHIEU (MaPhong, TenPhong, LoaiPhong, SucChua, TinhTrang, MaCN) VALUES
('PC01', N'Cinema 01 - Standard', N'2D Standard',  120, N'Hoạt động', 'CN01'),
('PC02', N'Cinema 02 - Dolby',    N'3D Dolby 7.1', 150, N'Hoạt động', 'CN01'),
('PC03', N'Cinema 03 - IMAX',     N'IMAX Laser',   220, N'Hoạt động', 'CN01'),
('PC04', N'Cinema 04 - GoldClass',N'Gold Class',   80,  N'Hoạt động', 'CN02'),
('PC05', N'Cinema 05 - Lạch Tray',N'2D Standard',  130, N'Hoạt động', 'CN03');

INSERT INTO GHE (MaGhe, SoGhe, HangGhe, TrangThaiGhe, MaPhong, MaLoaiGhe) VALUES
('G01', 'A01', 'A', N'Hoạt động', 'PC01', 'LG01'),
('G02', 'A02', 'A', N'Hoạt động', 'PC01', 'LG01'),
('G03', 'B05', 'B', N'Hoạt động', 'PC01', 'LG02'),
('G04', 'C08', 'C', N'Hoạt động', 'PC01', 'LG03'),
('G05', 'A01', 'A', N'Hoạt động', 'PC02', 'LG01'),
('G06', 'B02', 'B', N'Hoạt động', 'PC02', 'LG02'),
('G07', 'D05', 'D', N'Hoạt động', 'PC02', 'LG03'),
('G08', 'E01', 'E', N'Hoạt động', 'PC03', 'LG02'),
('G09', 'E02', 'E', N'Hoạt động', 'PC03', 'LG02'),
('G10', 'F06', 'F', N'Hoạt động', 'PC03', 'LG03'),
('G11', 'A03', 'A', N'Hoạt động', 'PC04', 'LG02'),
('G12', 'B04', 'B', N'Hoạt động', 'PC04', 'LG03'),
('G13', 'A01', 'A', N'Hoạt động', 'PC05', 'LG01'),
('G14', 'A02', 'A', N'Bảo trì',   'PC05', 'LG01');

INSERT INTO SU_KIEN (MaSK, TenSK, NgayToChuc, DiaDiem, ChiPhiDuKien, MaCD, MaPhim) VALUES
('SK01', N'Họp báo & Công chiếu Premiere phim Mai',   '2026-02-10', N'Sảnh lớn Rạp Thủy Lợi - Hà Nội',  38000000.00, 'CD03', 'P01'),
('SK02', N'Đêm trải nghiệm IMAX Dune: Hành Tinh Cát 2','2026-09-05', N'Phòng IMAX Cinema 03 - Hà Nội',   52000000.00, 'CD02', 'P03'),
('SK03', N'Giao lưu đoàn làm phim Lật Mặt 7',         '2026-05-10', N'Sảnh sự kiện Rạp Thủy Lợi TP.HCM',45000000.00, 'CD01', 'P04'),
('SK04', N'Suất chiếu tri ân lịch sử Đào, Phở và Piano','2026-02-20',N'Cinema 01 - Hà Nội',              22000000.00, 'CD03', 'P02');

-- Trung bình NganSach CHIEN_DICH = (150M + 220M + 75M + 120M)/4 = 141.25M -> CD01, CD02 vượt mức trung bình (phục vụ Câu 20)
INSERT INTO KHUYEN_MAI (MaKM, TenKM, LoaiKM, GiaTriGiam, NgayBatDau, NgayKetThuc, MaCD, MaKH) VALUES
('KM01', N'Ưu đãi Học sinh Sinh viên Hè',     N'Giảm trực tiếp', 20000.00, '2026-05-01', '2026-06-30', 'CD01', NULL),
('KM02', N'Voucher Bom Tấn IMAX Mùa Thu',     N'Phần trăm',      20.00,    '2026-09-01', '2026-10-31', 'CD02', 'KH01'),
('KM03', N'Tri ân VIP Tháng Phim Việt',       N'Giảm trực tiếp', 30000.00, '2026-02-05', '2026-03-05', 'CD03', 'KH05'),
('KM04', N'Combo Đôi Cuối Năm',               N'Phần trăm',      15.00,    '2026-11-15', '2026-12-31', 'CD04', NULL);

INSERT INTO HOP_DONG (MaHD, SoHopDong, NgayKy, NgayHieuLuc, NgayHetHan, GiaTriHopDong, MaDT) VALUES
('HDO01', 'HD-2026/01-CJHK',   '2026-01-10', '2026-01-15', '2026-08-31', 180000000.00, 'DT01'),
('HDO02', 'HD-2026/02-GALAXY', '2026-02-01', '2026-02-15', '2026-12-31', 260000000.00, 'DT02'),
('HDO03', 'HD-2026/03-HARMAN', '2026-01-20', '2026-02-01', '2027-02-01', 195000000.00, 'DT03'),
('HDO04', 'HD-2026/04-PEPSI',  '2026-03-01', '2026-03-05', '2027-03-05', 140000000.00, 'DT05');
GO

-- [Tầng 3 - Giao dịch, Lịch chiếu, Kỹ thuật & Bảng trung gian M-N]
-- Bao gồm ca đêm qua 00:00 ('CA04': 22:00 -> 02:00)
INSERT INTO CA_LAM_VIEC (MaCa, TenCa, GioBatDau, GioKetThuc, MaNS) VALUES
('CA01', N'Ca Sáng',  '08:00:00', '14:00:00', 'NS03'),
('CA02', N'Ca Chiều', '14:00:00', '20:00:00', 'NS05'),
('CA03', N'Ca Tối',   '18:00:00', '23:30:00', 'NS07'),
('CA04', N'Ca Đêm Kỹ Thuật', '22:00:00', '02:00:00', 'NS04');

-- Bao gồm suất chiếu khuya qua 00:00 ('SC06': 22:30 -> 01:16 sáng hôm sau)
INSERT INTO SUAT_CHIEU (MaSuatChieu, NgayChieu, GioBatDau, GioKetThuc, GiaVeCoBan, MaPhim, MaPhong) VALUES
('SC01', '2026-10-25', '18:00:00', '20:20:00', 90000.00,  'P01', 'PC01'),
('SC02', '2026-10-25', '20:30:00', '22:50:00', 105000.00, 'P01', 'PC02'),
('SC03', '2026-10-26', '17:30:00', '19:20:00', 80000.00,  'P02', 'PC01'),
('SC04', '2026-10-26', '19:45:00', '22:10:00', 95000.00,  'P04', 'PC04'),
('SC05', '2026-10-26', '19:00:00', '21:55:00', 130000.00, 'P03', 'PC03'),
('SC06', '2026-10-26', '22:30:00', '01:16:00', 135000.00, 'P03', 'PC03'),
('SC07', '2026-10-27', '18:30:00', '20:55:00', 85000.00,  'P04', 'PC05');

-- Hóa đơn đa dạng ca biên: HD01 & HD02 cùng KH01 (kiểm chứng chống lặp tiền vé), HD02 thanh toán 2 đợt, HD06 khách vãng lai (MaKH NULL), HD07 chưa thanh toán
INSERT INTO HOA_DON_TONG (MaHD, NgayLap, MaKH, MaNS, MaKM) VALUES
('HD01', '2026-10-25 17:35:00', 'KH01', 'NS03', 'KM02'),
('HD02', '2026-10-25 20:05:00', 'KH01', 'NS03', NULL),
('HD03', '2026-10-26 17:05:00', 'KH02', 'NS03', NULL),
('HD04', '2026-10-26 18:30:00', 'KH05', 'NS05', 'KM03'),
('HD05', '2026-10-26 19:20:00', 'KH03', 'NS07', 'KM01'),
('HD06', '2026-10-26 22:10:00', NULL,   'NS03', NULL),
('HD07', '2026-10-27 18:00:00', 'KH04', 'NS08', NULL);

INSERT INTO THANH_TOAN (MaThanhToan, PhuongThucThanhToan, NgayThanhToan, SoTien, TrangThaiTT, MaHD) VALUES
('TT01', N'Ví MoMo',      '2026-10-25 17:36:00', 325000.00, N'Thành công', 'HD01'),
('TT02', N'Chuyển khoản', '2026-10-25 20:06:00', 135000.00, N'Thành công', 'HD02'),
('TT03', N'Tiền mặt',     '2026-10-25 20:08:00', 120000.00, N'Thành công', 'HD02'),
('TT04', N'Thẻ ngân hàng','2026-10-26 17:06:00', 255000.00, N'Thành công', 'HD03'),
('TT05', N'VNPay QR',     '2026-10-26 18:31:00', 465000.00, N'Thành công', 'HD04'),
('TT06', N'Ví MoMo',      '2026-10-26 19:21:00', 210000.00, N'Thành công', 'HD05'),
('TT07', N'Tiền mặt',     '2026-10-26 22:12:00', 165000.00, N'Thành công', 'HD06'),
('TT08', N'Thẻ ngân hàng','2026-10-27 18:02:00', 85000.00,  N'Thất bại',   'HD07');

INSERT INTO VE (MaVe, NgayDat, GiaVe, TrangThaiVe, MaSuatChieu, MaGhe, MaKH, MaThanhToan) VALUES
('VE01', '2026-10-25 17:35:00', 90000.00,  N'Đã thanh toán', 'SC01', 'G01', 'KH01', 'TT01'),
('VE02', '2026-10-25 17:35:00', 90000.00,  N'Đã thanh toán', 'SC01', 'G02', 'KH01', 'TT01'),
('VE03', '2026-10-25 20:05:00', 135000.00, N'Đã thanh toán', 'SC02', 'G06', 'KH01', 'TT02'),
('VE04', '2026-10-26 17:05:00', 80000.00,  N'Đã thanh toán', 'SC03', 'G01', 'KH02', 'TT04'),
('VE05', '2026-10-26 17:05:00', 110000.00, N'Đã thanh toán', 'SC03', 'G03', 'KH02', 'TT04'),
('VE06', '2026-10-26 18:30:00', 160000.00, N'Đã thanh toán', 'SC05', 'G08', 'KH05', 'TT05'),
('VE07', '2026-10-26 18:30:00', 160000.00, N'Đã thanh toán', 'SC05', 'G09', 'KH05', 'TT05'),
('VE08', '2026-10-26 19:20:00', 125000.00, N'Đã thanh toán', 'SC04', 'G11', 'KH03', 'TT06'),
('VE09', '2026-10-26 22:10:00', 165000.00, N'Đã thanh toán', 'SC06', 'G08', NULL,   'TT07'),
('VE10', '2026-10-27 18:00:00', 85000.00,  N'Đã hủy',        'SC07', 'G13', 'KH04', NULL);

INSERT INTO CHI_TIET_BAN_SP (MaHD, MaSP, SoLuong, DonGiaBan) VALUES
('HD01', 'SP06', 1, 145000.00),
('HD02', 'SP01', 1, 60000.00),
('HD02', 'SP03', 2, 30000.00),
('HD03', 'SP02', 1, 65000.00),
('HD04', 'SP06', 1, 145000.00),
('HD05', 'SP05', 1, 85000.00);

INSERT INTO THIET_BI (MaTB, TenTB, HangSanXuat, NgayLapDat, GiaMua, TinhTrang, MaPhong, MaLoaiTB) VALUES
('TB01', N'Máy chiếu Laser Christie 4K',   N'Christie',    '2025-01-15', 950000000.00,  N'Hoạt động tốt', 'PC01', 'LTB01'),
('TB02', N'Dàn âm thanh JBL Cinema 7.1',   N'JBL Harman',  '2025-01-15', 280000000.00,  N'Hoạt động tốt', 'PC01', 'LTB02'),
('TB03', N'Máy chiếu Barco Smart Laser',   N'Barco',       '2025-03-10', 1100000000.00, N'Hoạt động tốt', 'PC02', 'LTB01'),
('TB04', N'Hệ thống xử lý Dolby Atmos CP950',N'Dolby',     '2025-03-10', 420000000.00,  N'Hoạt động tốt', 'PC02', 'LTB02'),
('TB05', N'Máy chiếu đôi IMAX GT Laser',   N'IMAX Corp',   '2025-05-20', 3200000000.00, N'Cần theo dõi',  'PC03', 'LTB01'),
('TB06', N'Điều hòa trung tâm Daikin VRV', N'Daikin',      '2025-05-20', 360000000.00,  N'Hoạt động tốt', 'PC04', 'LTB03'),
('TB07', N'Máy chiếu NEC Digital Cinema',  N'NEC',         '2025-08-01', 820000000.00,  N'Hoạt động tốt', 'PC05', 'LTB01');

-- TB05 có tổng chi phí bảo trì cao nhất (18.500.000 VNĐ) phục vụ Câu 15 (>= ALL); PC05 không có bảo trì phục vụ Câu 13
INSERT INTO BAO_TRI (MaBaoTri, MaTB, NgayBaoTri, LoaiBaoTri, ChiPhiBaoTri, DonViThucHien, KetQua) VALUES
('BT01', 'TB01', '2026-06-15', N'Định kỳ',  3500000.00,  N'Đội Kỹ thuật Nội bộ',        N'Đạt chuẩn độ sáng'),
('BT02', 'TB02', '2026-07-10', N'Định kỳ',  2200000.00,  N'JBL Harman Việt Nam',        N'Cân chỉnh âm thanh tốt'),
('BT03', 'TB03', '2026-08-20', N'Định kỳ',  4200000.00,  N'Barco Service Center',       N'Hoạt động ổn định'),
('BT04', 'TB05', '2026-09-12', N'Đột xuất', 11500000.00, N'Chuyên gia IMAX Khu vực',    N'Đã thay cụm tản nhiệt'),
('BT05', 'TB05', '2026-10-18', N'Định kỳ',  7000000.00,  N'Chuyên gia IMAX Khu vực',    N'Hiệu chuẩn quang học chuẩn'),
('BT06', 'TB06', '2026-10-05', N'Định kỳ',  1800000.00,  N'Daikin Vietnam Service',     N'Vệ sinh dàn lạnh hoàn tất');

INSERT INTO SU_CO (MaSuCo, MaTB, NgayPhatHien, MoTaSuCo, MucDoNghiemTrong, ChiPhiXuLy, TrangThaiXuLy) VALUES
('SCO01', 'TB02', '2026-07-08', N'Nhiễu tín hiệu loa vòm kênh trái',        N'Thấp',        800000.00,  N'Đã khắc phục'),
('SCO02', 'TB05', '2026-09-11', N'Cảnh báo nhiệt độ bóng Laser vượt ngưỡng',N'Nghiêm trọng',9500000.00, N'Đã khắc phục'),
('SCO03', 'TB04', '2026-10-24', N'Trễ đồng bộ âm thanh 40ms đầu suất chiếu',N'Trung bình',  1500000.00, N'Đang xử lý');

-- Doanh thu tổng hợp đợt chiếu (Mai = 142M > 100M; Dune 2 = 158M > 100M; Lật Mặt 7 = 96M; Đào Phở Piano = 48M -> Phục vụ Câu 12 & Câu 14)
INSERT INTO DOANH_THU (MaDoanhThu, MaSuatChieu, NgayGhiNhan, SoVeBan, DoanhThuVe, DoanhThuDichVu, TongDoanhThu) VALUES
('DTH01', 'SC01', '2026-10-25', 620, 55800000.00, 22200000.00, 78000000.00),
('DTH02', 'SC02', '2026-10-25', 440, 46200000.00, 17800000.00, 64000000.00),
('DTH03', 'SC03', '2026-10-26', 450, 36000000.00, 12000000.00, 48000000.00),
('DTH04', 'SC04', '2026-10-26', 420, 39900000.00, 16100000.00, 56000000.00),
('DTH05', 'SC05', '2026-10-26', 500, 65000000.00, 27000000.00, 92000000.00),
('DTH06', 'SC06', '2026-10-26', 360, 48600000.00, 17400000.00, 66000000.00),
('DTH07', 'SC07', '2026-10-27', 340, 28900000.00, 11100000.00, 40000000.00);

-- DT04 bảo trợ truyền thông GiaTriTaiTro = 0 để kiểm chứng HAVING SUM(GiaTriTaiTro) > 0 ở Câu 19
INSERT INTO DOI_TAC_SU_KIEN (MaSK, MaDT, VaiTro, GiaTriTaiTro) VALUES
('SK01', 'DT01', N'Đồng tổ chức & Mời nghệ sĩ', 25000000.00),
('SK01', 'DT04', N'Bảo trợ truyền thông độc quyền', 0.00),
('SK02', 'DT05', N'Nhà tài trợ Kim Cương F&B',  35000000.00),
('SK03', 'DT02', N'Nhà phát hành đồng tài trợ', 20000000.00),
('SK03', 'DT05', N'Nhà tài trợ Vàng đồ uống',   15000000.00);

INSERT INTO HOP_DONG_PHIM (MaHD, MaPhim, GiaBanQuyen, TyLeChiaDoanhThu) VALUES
('HDO01', 'P01', 95000000.00,  55.00),
('HDO01', 'P02', 45000000.00,  45.00),
('HDO02', 'P03', 150000000.00, 52.50),
('HDO02', 'P04', 85000000.00,  50.00),
('HDO02', 'P05', 90000000.00,  50.00);
GO

PRINT N'Khởi tạo thành công CSDL QL_RapChieuPhim_TongHop, 28 bảng 3NF, 18 Index, 3 View và dữ liệu mẫu toàn hệ thống!';
GO
