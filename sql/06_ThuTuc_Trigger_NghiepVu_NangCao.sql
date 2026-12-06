-- ===============================================================================
-- BÀI TẬP LỚN MÔN CƠ SỞ DỮ LIỆU - NHÓM 11 (LỚP 67KTPM2)
-- FILE 06 (NÂNG CẤP NGHIỆP VỤ): TRIGGERS SET-BASED & STORED PROCEDURES GIAO DỊCH ACID
-- Chạy sau file 00_Master_Script_Tao_CSDL_Va_28Bang_TongHop.sql
-- Tương thích: Microsoft SQL Server 2012+ (100% Set-based, hỗ trợ suất chiếu qua 00:00)
-- ===============================================================================

USE QL_RapChieuPhim_TongHop;
GO

-- ===============================================================================
-- 1. TRIGGER CHỐNG TRÙNG LỊCH CHIẾU CÙNG PHÒNG (XỬ LÝ CẢ SUẤT KHUYA QUA 00:00 & MULTI-ROW)
-- ===============================================================================
IF OBJECT_ID(N'dbo.TRG_SUAT_CHIEU_ChongTrungLichPhong', N'TR') IS NOT NULL
    DROP TRIGGER dbo.TRG_SUAT_CHIEU_ChongTrungLichPhong;
GO

CREATE TRIGGER dbo.TRG_SUAT_CHIEU_ChongTrungLichPhong
ON dbo.SUAT_CHIEU
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Quy đổi toàn bộ lịch chiếu về khoảng [StartDT, EndDT) kiểu DATETIME2 (cộng 1 ngày nếu GioKetThuc <= GioBatDau)
    ;WITH LichToanBo AS (
        SELECT
            sc.MaSuatChieu,
            sc.MaPhong,
            DATEADD(SECOND, DATEDIFF(SECOND, CAST('00:00:00' AS TIME), sc.GioBatDau), CAST(sc.NgayChieu AS DATETIME2)) AS StartDT,
            CASE
                WHEN sc.GioKetThuc <= sc.GioBatDau
                    THEN DATEADD(DAY, 1, DATEADD(SECOND, DATEDIFF(SECOND, CAST('00:00:00' AS TIME), sc.GioKetThuc), CAST(sc.NgayChieu AS DATETIME2)))
                ELSE DATEADD(SECOND, DATEDIFF(SECOND, CAST('00:00:00' AS TIME), sc.GioKetThuc), CAST(sc.NgayChieu AS DATETIME2))
            END AS EndDT
        FROM dbo.SUAT_CHIEU sc
    ),
    LichMoi AS (
        SELECT l.*
        FROM LichToanBo l
        INNER JOIN inserted i ON l.MaSuatChieu = i.MaSuatChieu
    )
    SELECT TOP 1 1 AS BiTrung
    INTO #CheckTrungLich
    FROM LichMoi m
    INNER JOIN LichToanBo t
        ON m.MaPhong = t.MaPhong
       AND m.MaSuatChieu <> t.MaSuatChieu
       AND m.StartDT < t.EndDT
       AND t.StartDT < m.EndDT;

    IF EXISTS (SELECT 1 FROM #CheckTrungLich)
    BEGIN
        RAISERROR (N'Lỗi nghiệp vụ: Khung giờ suất chiếu bị chồng chéo với một suất chiếu khác trong cùng phòng chiếu!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END
END;
GO

-- ===============================================================================
-- 2. TRIGGER KIỂM TRA GHẾ THUỘC ĐÚNG PHÒNG CHIẾU CỦA SUẤT CHIẾU & KHÔNG ĐANG BẢO TRÌ
-- ===============================================================================
IF OBJECT_ID(N'dbo.TRG_VE_KiemTraGheThuocPhong', N'TR') IS NOT NULL
    DROP TRIGGER dbo.TRG_VE_KiemTraGheThuocPhong;
GO

CREATE TRIGGER dbo.TRG_VE_KiemTraGheThuocPhong
ON dbo.VE
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.SUAT_CHIEU sc ON i.MaSuatChieu = sc.MaSuatChieu
        INNER JOIN dbo.GHE g ON i.MaGhe = g.MaGhe
        WHERE g.MaPhong <> sc.MaPhong
    )
    BEGIN
        RAISERROR (N'Lỗi toàn vẹn nghiệp vụ: Mã ghế được chọn không thuộc phòng chiếu của suất chiếu này!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.GHE g ON i.MaGhe = g.MaGhe
        WHERE i.TrangThaiVe <> N'Đã hủy'
          AND g.TrangThaiGhe = N'Bảo trì'
    )
    BEGIN
        RAISERROR (N'Lỗi vận hành: Không thể xuất vé cho ghế đang trong trạng thái Bảo trì!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END
END;
GO

-- ===============================================================================
-- 3. TRIGGER TỰ ĐỘNG KIỂM TRA & TRỪ TỒN KHO BẮP NƯỚC (SET-BASED MULTI-ROW SAFE)
-- ===============================================================================
IF OBJECT_ID(N'dbo.TRG_CHI_TIET_BAN_SP_CapNhatTonKho', N'TR') IS NOT NULL
    DROP TRIGGER dbo.TRG_CHI_TIET_BAN_SP_CapNhatTonKho;
GO

CREATE TRIGGER dbo.TRG_CHI_TIET_BAN_SP_CapNhatTonKho
ON dbo.CHI_TIET_BAN_SP
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Gom tổng số lượng mua theo từng MaSP trong toàn bộ batch inserted
    IF EXISTS (
        SELECT 1
        FROM (
            SELECT MaSP, SUM(SoLuong) AS TongSoLuongMua
            FROM inserted
            GROUP BY MaSP
        ) req
        INNER JOIN dbo.SAN_PHAM_KHO sp ON req.MaSP = sp.MaSP
        WHERE sp.SoLuongTon < req.TongSoLuongMua
    )
    BEGIN
        RAISERROR (N'Lỗi tồn kho: Số lượng sản phẩm F&B trong kho không đủ để xuất bán!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END

    UPDATE sp
    SET sp.SoLuongTon = sp.SoLuongTon - req.TongSoLuongMua
    FROM dbo.SAN_PHAM_KHO sp
    INNER JOIN (
        SELECT MaSP, SUM(SoLuong) AS TongSoLuongMua
        FROM inserted
        GROUP BY MaSP
    ) req ON sp.MaSP = req.MaSP;
END;
GO

-- ===============================================================================
-- 4. STORED PROCEDURE ĐẶT VÉ GIAO DỊCH AN TOÀN (ACID TRANSACTION)
-- Tự động tính GiaVe = (GiaVeCoBan + PhuThu ghế) * (1 - ChietKhau hạng thẻ)
-- ===============================================================================
IF OBJECT_ID(N'dbo.USP_DatVeXemPhim', N'P') IS NOT NULL
    DROP PROCEDURE dbo.USP_DatVeXemPhim;
GO

CREATE PROCEDURE dbo.USP_DatVeXemPhim
    @MaVe VARCHAR(10),
    @MaHD VARCHAR(10),
    @MaThanhToan VARCHAR(10),
    @MaSuatChieu VARCHAR(10),
    @MaGhe VARCHAR(10),
    @MaKH VARCHAR(10) = NULL,
    @MaNS VARCHAR(10),
    @PhuongThucTT NVARCHAR(50) = N'Ví MoMo'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @GiaVeCoBan DECIMAL(12,2);
    DECLARE @PhuThuGhe DECIMAL(12,2);
    DECLARE @ChietKhau DECIMAL(5,2) = 0;
    DECLARE @GiaVeThucTe DECIMAL(12,2);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @GiaVeCoBan = sc.GiaVeCoBan
        FROM dbo.SUAT_CHIEU sc
        WHERE sc.MaSuatChieu = @MaSuatChieu;

        IF @GiaVeCoBan IS NULL
        BEGIN
            RAISERROR (N'Mã suất chiếu không tồn tại!', 16, 1);
        END

        SELECT @PhuThuGhe = lg.PhuThu
        FROM dbo.GHE g
        INNER JOIN dbo.LOAI_GHE lg ON g.MaLoaiGhe = lg.MaLoaiGhe
        WHERE g.MaGhe = @MaGhe;

        IF @PhuThuGhe IS NULL
        BEGIN
            RAISERROR (N'Mã ghế không tồn tại!', 16, 1);
        END

        IF @MaKH IS NOT NULL
        BEGIN
            SELECT @ChietKhau = ltv.ChietKhau
            FROM dbo.KHACH_HANG kh
            INNER JOIN dbo.LOAI_THANH_VIEN ltv ON kh.MaLoaiTV = ltv.MaLoaiTV
            WHERE kh.MaKH = @MaKH;
        END

        SET @GiaVeThucTe = ROUND((@GiaVeCoBan + @PhuThuGhe) * (100.0 - ISNULL(@ChietKhau, 0)) / 100.0, 0);

        IF NOT EXISTS (SELECT 1 FROM dbo.HOA_DON_TONG WHERE MaHD = @MaHD)
        BEGIN
            INSERT INTO dbo.HOA_DON_TONG (MaHD, NgayLap, MaKH, MaNS, MaKM)
            VALUES (@MaHD, GETDATE(), @MaKH, @MaNS, NULL);
        END

        INSERT INTO dbo.THANH_TOAN (MaThanhToan, PhuongThucThanhToan, NgayThanhToan, SoTien, TrangThaiTT, MaHD)
        VALUES (@MaThanhToan, @PhuongThucTT, GETDATE(), @GiaVeThucTe, N'Thành công', @MaHD);

        INSERT INTO dbo.VE (MaVe, NgayDat, GiaVe, TrangThaiVe, MaSuatChieu, MaGhe, MaKH, MaThanhToan)
        VALUES (@MaVe, GETDATE(), @GiaVeThucTe, N'Đã thanh toán', @MaSuatChieu, @MaGhe, @MaKH, @MaThanhToan);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        DECLARE @ErrMsg NVARCHAR(4000) = ERROR_MESSAGE();
        DECLARE @ErrSeverity INT = ERROR_SEVERITY();
        DECLARE @ErrState INT = ERROR_STATE();
        RAISERROR (@ErrMsg, @ErrSeverity, @ErrState);
    END CATCH
END;
GO

-- ===============================================================================
-- 5. STORED PROCEDURE BÁO CÁO HIỆU QUẢ TÀI CHÍNH & VẬN HÀNH THEO CHI NHÁNH
-- ===============================================================================
IF OBJECT_ID(N'dbo.USP_BaoCaoTaiChinhChiNhanh', N'P') IS NOT NULL
    DROP PROCEDURE dbo.USP_BaoCaoTaiChinhChiNhanh;
GO

CREATE PROCEDURE dbo.USP_BaoCaoTaiChinhChiNhanh
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        cn.MaCN,
        cn.TenCN,
        ISNULL(dt_cn.TongVeBan, 0) AS TongSoVeBan,
        ISNULL(dt_cn.DoanhThuVe, 0) AS TongDoanhThuVe,
        ISNULL(dt_cn.DoanhThuDichVu, 0) AS TongDoanhThuFnB,
        ISNULL(dt_cn.TongDoanhThu, 0) AS TongDoanhThuGop,
        ISNULL(cp_bt.ChiPhiBaoTri, 0) + ISNULL(cp_sc.ChiPhiSuCo, 0) AS TongChiPhiKyThuat,
        ISNULL(dt_cn.TongDoanhThu, 0) - (ISNULL(cp_bt.ChiPhiBaoTri, 0) + ISNULL(cp_sc.ChiPhiSuCo, 0)) AS LoiNhuanVanHanhRong
    FROM dbo.CHI_NHANH cn
    LEFT JOIN (
        SELECT
            pc.MaCN,
            SUM(dt.SoVeBan) AS TongVeBan,
            SUM(dt.DoanhThuVe) AS DoanhThuVe,
            SUM(dt.DoanhThuDichVu) AS DoanhThuDichVu,
            SUM(dt.TongDoanhThu) AS TongDoanhThu
        FROM dbo.PHONG_CHIEU pc
        INNER JOIN dbo.SUAT_CHIEU sc ON pc.MaPhong = sc.MaPhong
        INNER JOIN dbo.DOANH_THU dt ON sc.MaSuatChieu = dt.MaSuatChieu
        GROUP BY pc.MaCN
    ) dt_cn ON cn.MaCN = dt_cn.MaCN
    LEFT JOIN (
        SELECT pc.MaCN, SUM(bt.ChiPhiBaoTri) AS ChiPhiBaoTri
        FROM dbo.PHONG_CHIEU pc
        INNER JOIN dbo.THIET_BI tb ON pc.MaPhong = tb.MaPhong
        INNER JOIN dbo.BAO_TRI bt ON tb.MaTB = bt.MaTB
        GROUP BY pc.MaCN
    ) cp_bt ON cn.MaCN = cp_bt.MaCN
    LEFT JOIN (
        SELECT pc.MaCN, SUM(s.ChiPhiXuLy) AS ChiPhiSuCo
        FROM dbo.PHONG_CHIEU pc
        INNER JOIN dbo.THIET_BI tb ON pc.MaPhong = tb.MaPhong
        INNER JOIN dbo.SU_CO s ON tb.MaTB = s.MaTB
        GROUP BY pc.MaCN
    ) cp_sc ON cn.MaCN = cp_sc.MaCN
    ORDER BY LoiNhuanVanHanhRong DESC;
END;
GO
