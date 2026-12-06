-- ===============================================================================
-- PHÂN HỆ 2: QUẢN LÝ KHÁCH HÀNG VÀ NHÂN SỰ
-- Thành viên thực hiện: Nguyễn Văn Đức (MSSV: 2551170879)
-- Hệ thống quản lý rạp chiếu phim - Lược đồ 3NF (đã chuẩn hóa ở YC4)
-- Chạy trên SQL Server Management Studio (SSMS) hoặc sqlcmd (SQL Server 2012+)
-- ===============================================================================

USE master;
GO
IF DB_ID(N'RAP_CHIEU_PHIM') IS NOT NULL
BEGIN
    ALTER DATABASE RAP_CHIEU_PHIM SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE RAP_CHIEU_PHIM;
END
GO

CREATE DATABASE RAP_CHIEU_PHIM;
GO
USE RAP_CHIEU_PHIM;
GO

-- ===============================================================================
-- PHẦN 1: TẠO CÁC BẢNG (THEO THỨ TỰ ĐẢM BẢO KHÓA NGOẠI - ĐỦ 13 BẢNG CHUẨN 3NF)
-- ===============================================================================

-- Bảng 1: CHI_NHANH (thực thể mạnh, không phụ thuộc bảng khác)
CREATE TABLE CHI_NHANH (
    MA_CN   VARCHAR(10)   NOT NULL,
    TEN_CN  NVARCHAR(100) NOT NULL,
    DIA_CHI NVARCHAR(200),
    SDT     VARCHAR(15),
    CONSTRAINT PK_CHI_NHANH PRIMARY KEY (MA_CN)
);

-- Bảng 2: BO_PHAN (FK MA_CN -> CHI_NHANH, cho phép NULL = bộ phận văn phòng)
CREATE TABLE BO_PHAN (
    MA_BP  VARCHAR(10)   NOT NULL,
    TEN_BP NVARCHAR(100) NOT NULL,
    MO_TA  NVARCHAR(500),
    MA_CN  VARCHAR(10),
    CONSTRAINT PK_BO_PHAN PRIMARY KEY (MA_BP),
    CONSTRAINT FK_BP_CN FOREIGN KEY (MA_CN) REFERENCES CHI_NHANH(MA_CN)
);

-- Bảng 3: NHAN_SU (đã bỏ MA_CN ở YC4 để đạt 3NF - suy ra qua BO_PHAN)
CREATE TABLE NHAN_SU (
    MA_NS     VARCHAR(10)   NOT NULL,
    HO_TEN    NVARCHAR(100) NOT NULL,
    NGAY_SINH DATE,
    GIOI_TINH NVARCHAR(10),
    SDT       VARCHAR(15),
    EMAIL     VARCHAR(100),
    DIA_CHI   NVARCHAR(200),
    CHUC_VU   NVARCHAR(50),
    LUONG     DECIMAL(12,2) CHECK (LUONG >= 0),
    MA_BP     VARCHAR(10)   NOT NULL,
    CONSTRAINT PK_NHAN_SU PRIMARY KEY (MA_NS),
    CONSTRAINT FK_NS_BP FOREIGN KEY (MA_BP) REFERENCES BO_PHAN(MA_BP)
);

-- Bảng 4: KHACH_HANG (đã bỏ DIEM_TICH_LUY ở YC4 - suy ra qua VIEW)
CREATE TABLE KHACH_HANG (
    MA_KH     VARCHAR(10)   NOT NULL,
    HO_TEN    NVARCHAR(100) NOT NULL,
    NGAY_SINH DATE,
    GIOI_TINH NVARCHAR(10),
    SDT       VARCHAR(15),
    EMAIL     VARCHAR(100),
    DIA_CHI   NVARCHAR(200),
    LOAI_KH   NVARCHAR(10) DEFAULT N'Thường'
              CHECK (LOAI_KH IN (N'Thường', N'VIP')),
    CONSTRAINT PK_KHACH_HANG PRIMARY KEY (MA_KH)
);

-- Bảng 5: DIEM_TICH_LUY (lịch sử cộng/trừ điểm từng khách)
CREATE TABLE DIEM_TICH_LUY (
    MA_DIEM   VARCHAR(10) NOT NULL,
    MA_KH     VARCHAR(10) NOT NULL,
    SO_DIEM   INT CHECK (SO_DIEM > 0),
    THOI_GIAN DATETIME DEFAULT GETDATE(),
    LOAI_GD   NVARCHAR(20)
              CHECK (LOAI_GD IN (N'Tích lũy', N'Sử dụng')),
    CONSTRAINT PK_DIEM_TICH_LUY PRIMARY KEY (MA_DIEM),
    CONSTRAINT FK_DTL_KH FOREIGN KEY (MA_KH) REFERENCES KHACH_HANG(MA_KH)
);

-- Bảng 6: SAN_PHAM (mặt hàng bán kèm)
CREATE TABLE SAN_PHAM (
    MA_SP   VARCHAR(10)   NOT NULL,
    TEN_SP  NVARCHAR(100) NOT NULL,
    LOAI_SP NVARCHAR(50),
    GIA_BAN DECIMAL(12,2) CHECK (GIA_BAN >= 0),
    CONSTRAINT PK_SAN_PHAM PRIMARY KEY (MA_SP)
);

-- Bảng 7: KHO_CHI_NHANH (bảng trung gian ánh xạ quan hệ M:N, khóa tổ hợp)
CREATE TABLE KHO_CHI_NHANH (
    MA_CN        VARCHAR(10) NOT NULL,
    MA_SP        VARCHAR(10) NOT NULL,
    SO_LUONG_TON INT DEFAULT 0 CHECK (SO_LUONG_TON >= 0),
    CONSTRAINT PK_KHO PRIMARY KEY (MA_CN, MA_SP),
    CONSTRAINT FK_KHO_CN FOREIGN KEY (MA_CN) REFERENCES CHI_NHANH(MA_CN),
    CONSTRAINT FK_KHO_SP FOREIGN KEY (MA_SP) REFERENCES SAN_PHAM(MA_SP)
);

-- Bảng 8: HOA_DON_TONG (đã bỏ TONG_TIEN ở YC4 - suy ra qua VIEW)
CREATE TABLE HOA_DON_TONG (
    MA_HD         VARCHAR(10) NOT NULL,
    MA_KH         VARCHAR(10) NOT NULL,
    MA_NS         VARCHAR(10),
    THOI_GIAN     DATETIME DEFAULT GETDATE(),
    TRANG_THAI_TT NVARCHAR(20)
                  CHECK (TRANG_THAI_TT IN (N'Chưa thanh toán', N'Đã thanh toán', N'Một phần')),
    CONSTRAINT PK_HOA_DON PRIMARY KEY (MA_HD),
    CONSTRAINT FK_HD_KH FOREIGN KEY (MA_KH) REFERENCES KHACH_HANG(MA_KH),
    CONSTRAINT FK_HD_NS FOREIGN KEY (MA_NS) REFERENCES NHAN_SU(MA_NS)
);

-- Bảng 9: THANH_TOAN (một hóa đơn có thể nhiều lần thanh toán)
CREATE TABLE THANH_TOAN (
    MA_TT       VARCHAR(10) NOT NULL,
    MA_HD       VARCHAR(10) NOT NULL,
    PHUONG_THUC NVARCHAR(20)
                CHECK (PHUONG_THUC IN (N'Tiền mặt', N'Chuyển khoản', N'MOMO', N'VNPAY')),
    SO_TIEN     DECIMAL(12,2) CHECK (SO_TIEN > 0),
    THOI_GIAN   DATETIME DEFAULT GETDATE(),
    CONSTRAINT PK_THANH_TOAN PRIMARY KEY (MA_TT),
    CONSTRAINT FK_TT_HD FOREIGN KEY (MA_HD) REFERENCES HOA_DON_TONG(MA_HD)
);

-- Bảng 10: CT_HD_SAN_PHAM (chi tiết sản phẩm, đã bỏ THANH_TIEN ở YC4)
CREATE TABLE CT_HD_SAN_PHAM (
    MA_HD    VARCHAR(10) NOT NULL,
    MA_SP    VARCHAR(10) NOT NULL,
    SO_LUONG INT CHECK (SO_LUONG > 0),
    CONSTRAINT PK_CT_HD_SP PRIMARY KEY (MA_HD, MA_SP),
    CONSTRAINT FK_CT_SP FOREIGN KEY (MA_SP) REFERENCES SAN_PHAM(MA_SP),
    CONSTRAINT FK_CT_HD FOREIGN KEY (MA_HD) REFERENCES HOA_DON_TONG(MA_HD)
);

-- Bảng 11: LOAI_GHE (phục vụ khóa ngoại của VE)
CREATE TABLE LOAI_GHE (
    MA_LOAI_GHE VARCHAR(10)  NOT NULL,
    TEN_LOAI    NVARCHAR(50) NOT NULL,
    GIA_PHU     DECIMAL(12,2) DEFAULT 0 CHECK (GIA_PHU >= 0),
    CONSTRAINT PK_LOAI_GHE PRIMARY KEY (MA_LOAI_GHE)
);

-- Bảng 12: SUAT_CHIEU (phục vụ khóa ngoại của VE)
CREATE TABLE SUAT_CHIEU (
    MA_SUAT   VARCHAR(10)   NOT NULL,
    MA_CN     VARCHAR(10)   NOT NULL,
    TEN_PHIM  NVARCHAR(200) NOT NULL,
    GIO_CHIEU DATETIME,
    GIA_VE    DECIMAL(12,2) CHECK (GIA_VE >= 0),
    CONSTRAINT PK_SUAT_CHIEU PRIMARY KEY (MA_SUAT),
    CONSTRAINT FK_SC_CN FOREIGN KEY (MA_CN) REFERENCES CHI_NHANH(MA_CN)
);

-- Bảng 13: VE (MA_HD nullable - vé có thể chưa gộp vào hóa đơn, N:0..1)
CREATE TABLE VE (
    MA_VE       VARCHAR(10) NOT NULL,
    MA_SUAT     VARCHAR(10) NOT NULL,
    MA_LOAI_GHE VARCHAR(10) NOT NULL,
    MA_KH       VARCHAR(10) NOT NULL,
    SO_GHE      NVARCHAR(10),
    TRANG_THAI  NVARCHAR(20)
                CHECK (TRANG_THAI IN (N'Đã đặt', N'Đã in', N'Đã hủy')),
    MA_HD       VARCHAR(10),
    CONSTRAINT PK_VE PRIMARY KEY (MA_VE),
    CONSTRAINT FK_VE_SC FOREIGN KEY (MA_SUAT) REFERENCES SUAT_CHIEU(MA_SUAT),
    CONSTRAINT FK_VE_LG FOREIGN KEY (MA_LOAI_GHE) REFERENCES LOAI_GHE(MA_LOAI_GHE),
    CONSTRAINT FK_VE_KH FOREIGN KEY (MA_KH) REFERENCES KHACH_HANG(MA_KH),
    CONSTRAINT FK_VE_HD FOREIGN KEY (MA_HD) REFERENCES HOA_DON_TONG(MA_HD),
    CONSTRAINT UQ_VE_SUAT_GHE UNIQUE (MA_SUAT, SO_GHE)
);
GO

-- ===============================================================================
-- PHẦN 2: VIEW PHỤC HỒI CÁC THUỘC TÍNH DẪN XUẤT ĐÃ LOẠI BỎ KHI CHUẨN HÓA 3NF
-- ===============================================================================

-- View 1: Điểm khả dụng của từng khách (thay cho KHACH_HANG.DIEM_TICH_LUY)
CREATE VIEW V_DIEM_KHACH_HANG AS
SELECT MA_KH,
       SUM(CASE WHEN LOAI_GD = N'Tích lũy' THEN SO_DIEM
                ELSE -SO_DIEM END) AS DIEM_KHA_DUNG
FROM DIEM_TICH_LUY
GROUP BY MA_KH;
GO

-- View 2: Thành tiền chi tiết hóa đơn (thay cho CT_HD_SAN_PHAM.THANH_TIEN)
CREATE VIEW V_CT_HD_SAN_PHAM AS
SELECT CT.MA_HD, CT.MA_SP, CT.SO_LUONG,
       SP.TEN_SP,
       CT.SO_LUONG * SP.GIA_BAN AS THANH_TIEN
FROM CT_HD_SAN_PHAM CT
JOIN SAN_PHAM SP ON CT.MA_SP = SP.MA_SP;
GO

-- View 3: Tổng tiền của từng hóa đơn (thay cho HOA_DON_TONG.TONG_TIEN)
CREATE VIEW V_TONG_HOA_DON AS
SELECT HD.MA_HD, HD.MA_KH, HD.THOI_GIAN, HD.TRANG_THAI_TT,
       ISNULL(SP.TIEN_SP, 0) + ISNULL(V.TIEN_VE, 0) AS TONG_TIEN
FROM HOA_DON_TONG HD
LEFT JOIN (
    SELECT MA_HD, SUM(SO_LUONG * GIA_BAN) AS TIEN_SP
    FROM CT_HD_SAN_PHAM
    JOIN SAN_PHAM ON CT_HD_SAN_PHAM.MA_SP = SAN_PHAM.MA_SP
    GROUP BY MA_HD
) SP ON SP.MA_HD = HD.MA_HD
LEFT JOIN (
    SELECT VE.MA_HD,
           SUM(SC.GIA_VE + LG.GIA_PHU) AS TIEN_VE
    FROM VE
    JOIN SUAT_CHIEU SC ON VE.MA_SUAT = SC.MA_SUAT
    JOIN LOAI_GHE LG ON VE.MA_LOAI_GHE = LG.MA_LOAI_GHE
    WHERE VE.TRANG_THAI <> N'Đã hủy'
    GROUP BY VE.MA_HD
) V ON V.MA_HD = HD.MA_HD;
GO

-- ===============================================================================
-- PHẦN 3: NHẬP DỮ LIỆU MẪU CHO CSDL RAP_CHIEU_PHIM (YC5)
-- ===============================================================================

-- 1. CHI NHÁNH: 2 cơ sở
INSERT INTO CHI_NHANH VALUES
(N'CN01', N'Rạp Sao Vàng – Hà Nội',    N'25 Minh Khai, Hai Bà Trưng, Hà Nội', N'0243123456'),
(N'CN02', N'Rạp Sao Vàng – Hải Phòng', N'1 Lạch Tray, Ngô Quyền, Hải Phòng',  N'0225123456');

-- 2. BỘ PHẬN: 4 bộ phận (BP04 thuộc văn phòng, chưa gắn chi nhánh -> MA_CN NULL)
INSERT INTO BO_PHAN VALUES
(N'BP01', N'Kế toán',  N'Quản lý thu chi, hóa đơn',    N'CN01'),
(N'BP02', N'Ca chiếu', N'Vận hành phòng chiếu, in vé', N'CN01'),
(N'BP03', N'Bán hàng', N'Quầy F&B và quầy vé',         N'CN02'),
(N'BP04', N'Quản trị', N'Văn phòng tổng công ty',      NULL);

-- 3. NHÂN SỰ: 6 nhân viên (không còn MA_CN — đạt 3NF, chi nhánh suy ra qua bộ phận)
INSERT INTO NHAN_SU VALUES
(N'NS01', N'Trần Văn An',    '1995-04-12', N'Nam', N'0901111111', 'an.tv@saovang.vn',    N'Hà Nội',    N'Kế toán viên',       9000000,  N'BP01'),
(N'NS02', N'Lê Thị Bình',    '1998-09-03', N'Nữ',  N'0902222222', 'binh.lt@saovang.vn',  N'Hà Nội',    N'Thu ngân',           7500000,  N'BP02'),
(N'NS03', N'Phạm Văn Cường', '1993-01-25', N'Nam', N'0903333333', 'cuong.pv@saovang.vn', N'Hải Phòng', N'Trưởng ca chiếu',    11000000, N'BP02'),
(N'NS04', N'Hoàng Thị Dung', '1999-11-17', N'Nữ',  N'0904444444', 'dung.ht@saovang.vn',  N'Hải Phòng', N'Nhân viên bán hàng', 7000000,  N'BP03'),
(N'NS05', N'Ngô Văn Em',     '1996-06-08', N'Nam', N'0905555555', 'em.nv@saovang.vn',    N'Hà Nội',    N'Nhân viên bán hàng', 7000000,  N'BP03'),
(N'NS06', N'Vũ Thị Hoa',     '1990-03-30', N'Nữ',  N'0906666666', 'hoa.vt@saovang.vn',   N'Hà Nội',    N'Giám đốc',           20000000, N'BP04');

-- 4. KHÁCH HÀNG: 6 khách (KH01, KH02, KH05 là VIP; KH06 chưa mua vé để phục vụ truy vấn)
INSERT INTO KHACH_HANG VALUES
(N'KH01', N'Đặng Văn Nhất',  '1994-02-14', N'Nam', N'0911111111', 'nhat.dv@gmail.com', N'Hà Nội',    N'VIP'),
(N'KH02', N'Bùi Thị Nhị',    '1997-07-22', N'Nữ',  N'0922222222', 'nhi.bt@gmail.com',  N'Hà Nội',    N'VIP'),
(N'KH03', N'Đỗ Văn Ba',      '2000-10-05', N'Nam', N'0933333333', 'ba.dv@gmail.com',   N'Hải Phòng', N'Thường'),
(N'KH04', N'Nguyen Thi Bon', '1999-12-19', N'Nữ',  N'0944444444', 'bon.nt@gmail.com',  N'Hải Phòng', N'Thường'),
(N'KH05', N'Lý Văn Năm',     '1992-05-11', N'Nam', N'0955555555', 'nam.lv@gmail.com',  N'Hà Nội',    N'VIP'),
(N'KH06', N'Trần Thị Sáu',   '2001-08-27', N'Nữ',  N'0966666666', 'sau.tt@gmail.com',  N'Hà Nội',    N'Thường');

-- 5. ĐIỂM TÍCH LŨY: lịch sử cộng/trừ điểm (KH06 không có bản ghi nào)
INSERT INTO DIEM_TICH_LUY VALUES
(N'DI01', N'KH01', 300, '2026-09-01 20:10', N'Tích lũy'),
(N'DI02', N'KH01', 100, '2026-09-20 19:05', N'Sử dụng'),
(N'DI03', N'KH01', 250, '2026-10-02 20:00', N'Tích lũy'),
(N'DI04', N'KH02', 400, '2026-09-05 18:40', N'Tích lũy'),
(N'DI05', N'KH02', 150, '2026-09-28 21:10', N'Sử dụng'),
(N'DI06', N'KH03', 120, '2026-10-05 17:30', N'Tích lũy'),
(N'DI07', N'KH05', 500, '2026-09-12 20:30', N'Tích lũy'),
(N'DI08', N'KH05', 200, '2026-10-08 19:20', N'Sử dụng');

-- 6. SẢN PHẨM: 6 mặt hàng (bắp, nước, lưu niệm)
INSERT INTO SAN_PHAM VALUES
(N'SP01', N'Bắp lớn',         N'Bắp',      60000),
(N'SP02', N'Bắp nhỏ caramel', N'Bắp',      40000),
(N'SP03', N'Pepsi 500ml',     N'Nước',     25000),
(N'SP04', N'Soda caramel',    N'Nước',     30000),
(N'SP05', N'Gấu bông logo',   N'Lưu niệm', 90000),
(N'SP06', N'Ly giữ nhiệt',    N'Lưu niệm', 120000);

-- 7. KHO CHI NHÁNH: tồn kho theo từng cặp (chi nhánh, sản phẩm)
INSERT INTO KHO_CHI_NHANH VALUES
(N'CN01', N'SP01', 100), (N'CN01', N'SP02', 80),  (N'CN01', N'SP03', 200),
(N'CN01', N'SP04', 50),  (N'CN01', N'SP05', 10),  (N'CN01', N'SP06', 5),
(N'CN02', N'SP01', 60),  (N'CN02', N'SP03', 120), (N'CN02', N'SP04', 40),
(N'CN02', N'SP05', 8),   (N'CN02', N'SP06', 3);

-- 8. LOẠI GHẾ: 3 loại
INSERT INTO LOAI_GHE VALUES
(N'LG01', N'Ghế thường', 0),
(N'LG02', N'Ghế VIP',    30000),
(N'LG03', N'Ghế đôi',    50000);

-- 9. SUẤT CHIẾU: 6 suất tại 2 chi nhánh
INSERT INTO SUAT_CHIEU VALUES
(N'SC01', N'CN01', N'Mưa Sao Băng',    '2026-10-02 20:00', 90000),
(N'SC02', N'CN01', N'Hành Tinh X',     '2026-10-03 18:30', 110000),
(N'SC03', N'CN01', N'Cơm Tấm Ơi',      '2026-10-02 21:00', 90000),
(N'SC04', N'CN02', N'Mưa Sao Băng',    '2026-10-04 19:00', 80000),
(N'SC05', N'CN02', N'Điệp Vụ Màn Đêm', '2026-10-04 20:30', 100000),
(N'SC06', N'CN02', N'Cơm Tấm Ơi',      '2026-10-05 17:00', 80000);

-- 10. HÓA ĐƠN TỔNG: 8 hóa đơn (HD08 chưa thanh toán, không có chi tiết; MA_NS NULL với đơn online)
INSERT INTO HOA_DON_TONG VALUES
(N'HD01', N'KH01', N'NS02', '2026-10-02 19:45', N'Đã thanh toán'),
(N'HD02', N'KH01', N'NS02', '2026-10-04 18:50', N'Một phần'),
(N'HD03', N'KH02', N'NS03', '2026-10-03 18:00', N'Đã thanh toán'),
(N'HD04', N'KH03', N'NS01', '2026-10-05 16:40', N'Đã thanh toán'),
(N'HD05', N'KH05', N'NS02', '2026-10-04 20:10', N'Đã thanh toán'),
(N'HD06', N'KH02', N'NS04', '2026-10-02 20:45', N'Một phần'),
(N'HD07', N'KH04', NULL,    '2026-10-03 17:55', N'Đã thanh toán'),
(N'HD08', N'KH06', NULL,    '2026-10-06 10:00', N'Chưa thanh toán');

-- 11. THANH TOÁN: 8 giao dịch (HD02 trả làm 2 lần -> minh họa 1:N với hóa đơn)
INSERT INTO THANH_TOAN VALUES
(N'TT01', N'HD01', N'Tiền mặt',     230000, '2026-10-02 19:46'),
(N'TT02', N'HD02', N'MOMO',         90000,  '2026-10-04 18:52'),
(N'TT03', N'HD02', N'VNPAY',        120000, '2026-10-04 19:10'),
(N'TT04', N'HD03', N'Chuyển khoản', 150000, '2026-10-03 18:05'),
(N'TT05', N'HD04', N'MOMO',         100000, '2026-10-05 16:42'),
(N'TT06', N'HD05', N'VNPAY',        340000, '2026-10-04 20:12'),
(N'TT07', N'HD06', N'Tiền mặt',     60000,  '2026-10-02 20:47'),
(N'TT08', N'HD07', N'VNPAY',        140000, '2026-10-03 17:58');

-- 12. CHI TIẾT HÓA ĐƠN SẢN PHẨM (THANH_TIEN không lưu — suy ra qua VIEW)
INSERT INTO CT_HD_SAN_PHAM VALUES
(N'HD01', N'SP01', 2), (N'HD01', N'SP03', 3),
(N'HD02', N'SP02', 1), (N'HD02', N'SP05', 1),
(N'HD03', N'SP01', 1), (N'HD03', N'SP04', 2),
(N'HD04', N'SP03', 4),
(N'HD05', N'SP06', 1), (N'HD05', N'SP01', 2),
(N'HD06', N'SP02', 3),
(N'HD07', N'SP04', 2);

-- 13. VÉ: 10 vé (VE04, VE10 đã hủy chưa gộp hóa đơn; KH06 không có vé)
INSERT INTO VE VALUES
(N'VE01', N'SC01', N'LG01', N'KH01', N'A1',  N'Đã in',  N'HD01'),
(N'VE02', N'SC01', N'LG02', N'KH01', N'B1',  N'Đã in',  N'HD01'),
(N'VE03', N'SC02', N'LG01', N'KH02', N'A5',  N'Đã đặt', N'HD03'),
(N'VE04', N'SC04', N'LG01', N'KH03', N'A7',  N'Đã hủy', NULL),
(N'VE05', N'SC05', N'LG02', N'KH05', N'C3',  N'Đã in',  N'HD05'),
(N'VE06', N'SC05', N'LG03', N'KH05', N'D1',  N'Đã in',  N'HD05'),
(N'VE07', N'SC03', N'LG01', N'KH02', N'A9',  N'Đã đặt', N'HD06'),
(N'VE08', N'SC02', N'LG02', N'KH04', N'B7',  N'Đã đặt', N'HD07'),
(N'VE09', N'SC04', N'LG01', N'KH01', N'A2',  N'Đã in',  N'HD02'),
(N'VE10', N'SC06', N'LG01', N'KH03', N'A10', N'Đã hủy', NULL);
GO

-- KIỂM TRA NHANH SỐ DÒNG MỖI BẢNG VÀ 3 VIEW
SELECT 'CHI_NHANH' AS BANG, COUNT(*) AS SO_DONG FROM CHI_NHANH
UNION ALL SELECT 'BO_PHAN', COUNT(*) FROM BO_PHAN
UNION ALL SELECT 'NHAN_SU', COUNT(*) FROM NHAN_SU
UNION ALL SELECT 'KHACH_HANG', COUNT(*) FROM KHACH_HANG
UNION ALL SELECT 'DIEM_TICH_LUY', COUNT(*) FROM DIEM_TICH_LUY
UNION ALL SELECT 'SAN_PHAM', COUNT(*) FROM SAN_PHAM
UNION ALL SELECT 'KHO_CHI_NHANH', COUNT(*) FROM KHO_CHI_NHANH
UNION ALL SELECT 'HOA_DON_TONG', COUNT(*) FROM HOA_DON_TONG
UNION ALL SELECT 'THANH_TOAN', COUNT(*) FROM THANH_TOAN
UNION ALL SELECT 'CT_HD_SAN_PHAM', COUNT(*) FROM CT_HD_SAN_PHAM
UNION ALL SELECT 'LOAI_GHE', COUNT(*) FROM LOAI_GHE
UNION ALL SELECT 'SUAT_CHIEU', COUNT(*) FROM SUAT_CHIEU
UNION ALL SELECT 'VE', COUNT(*) FROM VE;

SELECT * FROM V_DIEM_KHACH_HANG ORDER BY MA_KH;
SELECT * FROM V_CT_HD_SAN_PHAM ORDER BY MA_HD, MA_SP;
SELECT * FROM V_TONG_HOA_DON ORDER BY MA_HD;
GO

-- ===============================================================================
-- PHẦN 4: YÊU CẦU 6 - BỘ 5 CÂU HỎI TRUY VẤN (ĐSQH & SQL SERVER)
-- Kí hiệu ĐSQH: π phép chiếu, σ phép chọn, ⋈ phép kết nối tự nhiên, − phép hiệu, Γ nhóm & gộp
-- ===============================================================================

-- [TV1.1] Câu 1 (Truy vấn có điều kiện trên 1 bảng):
-- Đề bài: Cho biết mã, họ tên, số điện thoại của những khách hàng là thành viên VIP.
-- ĐSQH: π MA_KH, HO_TEN, SDT ( σ LOAI_KH = 'VIP' (KHACH_HANG) )
SELECT MA_KH, HO_TEN, SDT
FROM KHACH_HANG
WHERE LOAI_KH = N'VIP';
GO

-- [TV1.2] Câu 2 (Truy vấn trên nhiều bảng - 1):
-- Đề bài: Liệt kê họ tên nhân viên và tên bộ phận mà họ đang làm việc.
-- ĐSQH: π HO_TEN, TEN_BP ( NHAN_SU ⋈ BO_PHAN )
SELECT NS.HO_TEN, BP.TEN_BP
FROM NHAN_SU NS
JOIN BO_PHAN BP ON NS.MA_BP = BP.MA_BP;
GO

-- [TV1.3] Câu 3 (Truy vấn trên nhiều bảng - 2):
-- Đề bài: Cho biết mã vé, tên chi nhánh và tên phim của các vé đã in (in tại chi nhánh nào, xem phim gì).
-- ĐSQH: π MA_VE, TEN_CN, TEN_PHIM ( σ TRANG_THAI = 'Đã in' ( VE ⋈ SUAT_CHIEU ⋈ CHI_NHANH ) )
SELECT VE.MA_VE, CN.TEN_CN, SC.TEN_PHIM
FROM VE
JOIN SUAT_CHIEU SC ON VE.MA_SUAT = SC.MA_SUAT
JOIN CHI_NHANH  CN ON SC.MA_CN   = CN.MA_CN
WHERE VE.TRANG_THAI = N'Đã in';
GO

-- [TV1.4] Câu 4 (Truy vấn tính tổng / kết tập):
-- Đề bài: Mỗi khách hàng đã mua bao nhiêu vé? Cho biết mã KH, họ tên và số vé.
-- ĐSQH: Γ MA_KH, HO_TEN; COUNT(MA_VE) -> SO_VE ( KHACH_HANG ⋈ VE )
SELECT KH.MA_KH, KH.HO_TEN, COUNT(VE.MA_VE) AS SO_VE
FROM KHACH_HANG KH
JOIN VE ON VE.MA_KH = KH.MA_KH
GROUP BY KH.MA_KH, KH.HO_TEN;
GO

-- [TV1.5] Câu 5 (Truy vấn lồng 2 lớp):
-- Đề bài: Tìm những khách hàng đã từng thanh toán hóa đơn bằng ví MOMO.
-- ĐSQH: π MA_KH, HO_TEN ( KHACH_HANG ⋈ π MA_KH ( HOA_DON_TONG ⋈ σ PHUONG_THUC = 'MOMO' (THANH_TOAN) ) )
SELECT MA_KH, HO_TEN
FROM KHACH_HANG
WHERE MA_KH IN (
    SELECT MA_KH
    FROM HOA_DON_TONG
    WHERE MA_HD IN (
        SELECT MA_HD
        FROM THANH_TOAN
        WHERE PHUONG_THUC = N'MOMO'
    )
);
GO