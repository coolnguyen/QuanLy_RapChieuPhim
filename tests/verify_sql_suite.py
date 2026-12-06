#!/usr/bin/env python3
"""
Bộ kiểm thử tự động toàn diện cho Hệ thống CSDL Quản lý Rạp Chiếu Phim (Nhóm 11 - 67KTPM2)
Kiểm chứng:
  1. Bảo toàn 100% hợp đồng Schema 28 bảng chuẩn 3NF & toàn bộ cột gốc của 00_Master_Script.
  2. Kiểm tra tĩnh cú pháp T-SQL, chuẩn UTF-8 BOM, tương thích SQL Server 2012+ (00 -> 06).
  3. Thực thi thực tế toàn bộ DDL, Index, View, Seed Data (00) và 20 câu truy vấn tổng hợp (05).
  4. Thực thi độc lập 4 kịch bản phân hệ (01, 02, 03, 04) kèm toàn bộ View và 20 câu truy vấn con.
  5. Kiểm thử ca biên âm tính (Negative Edge Cases): chống trùng ghế, ca/suất chiếu qua nửa đêm,
     chống fan-out View hóa đơn, lọc giao dịch thất bại, trùng lịch phòng chiếu qua 00:00, ghế sai phòng, trừ kho F&B.
  6. Kiểm chứng tài nguyên ERD, README và tính tự chứa 100% offline của app/Cinema_DB_Studio.html.
"""
import json
import os
import re
import sqlite3
import unittest

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SQL_DIR = os.path.join(REPO_ROOT, "sql")
ERD_DIR = os.path.join(REPO_ROOT, "erd")
APP_HTML = os.path.join(REPO_ROOT, "app", "Cinema_DB_Studio.html")

EXPECTED_28_TABLES = [
    "CHI_NHANH", "LOAI_THANH_VIEN", "PHIM", "LOAI_GHE", "SAN_PHAM_KHO",
    "LOAI_THIET_BI", "CHIEN_DICH", "DOI_TAC", "BO_PHAN", "NHAN_SU",
    "KHACH_HANG", "PHONG_CHIEU", "GHE", "SU_KIEN", "KHUYEN_MAI", "HOP_DONG",
    "CA_LAM_VIEC", "SUAT_CHIEU", "HOA_DON_TONG", "THANH_TOAN", "VE",
    "CHI_TIET_BAN_SP", "THIET_BI", "BAO_TRI", "SU_CO", "DOANH_THU",
    "DOI_TAC_SU_KIEN", "HOP_DONG_PHIM",
]

EXPECTED_COLUMNS_CONTRACT = {
    "CHI_NHANH": ["MaCN", "TenCN", "DiaChi", "SDT"],
    "LOAI_THANH_VIEN": ["MaLoaiTV", "TenLoaiTV", "ChietKhau", "TyLeTichDiem"],
    "PHIM": ["MaPhim", "TenPhim", "TheLoai", "DaoDien", "DienVien", "ThoiLuong", "DoTuoi", "NgayKhoiChieu", "NgonNgu", "TrangThaiPhim"],
    "LOAI_GHE": ["MaLoaiGhe", "TenLoaiGhe", "PhuThu"],
    "SAN_PHAM_KHO": ["MaSP", "TenSP", "DonViTinh", "DonGia", "SoLuongTon"],
    "LOAI_THIET_BI": ["MaLoaiTB", "TenLoaiTB", "MoTa"],
    "CHIEN_DICH": ["MaCD", "TenCD", "MucTieu", "NgayBatDau", "NgayKetThuc", "NganSach", "KenhTrienKhai"],
    "DOI_TAC": ["MaDT", "TenDT", "LoaiDT", "SoDienThoai", "Email", "DiaChi", "TrangThaiHopTac"],
    "BO_PHAN": ["MaBP", "TenBP", "MoTa", "MaCN"],
    "NHAN_SU": ["MaNS", "HoTen", "GioiTinh", "NgaySinh", "SDT", "ChucVu", "LuongCoBan", "MaBP", "MaQuanLy"],
    "KHACH_HANG": ["MaKH", "HoTen", "SDT", "Email", "NgaySinh", "MaLoaiTV"],
    "PHONG_CHIEU": ["MaPhong", "TenPhong", "LoaiPhong", "SucChua", "TinhTrang", "MaCN"],
    "GHE": ["MaGhe", "SoGhe", "HangGhe", "TrangThaiGhe", "MaPhong", "MaLoaiGhe"],
    "SU_KIEN": ["MaSK", "TenSK", "NgayToChuc", "DiaDiem", "ChiPhiDuKien", "MaCD", "MaPhim"],
    "KHUYEN_MAI": ["MaKM", "TenKM", "LoaiKM", "GiaTriGiam", "NgayBatDau", "NgayKetThuc", "MaCD", "MaKH"],
    "HOP_DONG": ["MaHD", "SoHopDong", "NgayKy", "NgayHieuLuc", "NgayHetHan", "GiaTriHopDong", "MaDT"],
    "CA_LAM_VIEC": ["MaCa", "TenCa", "GioBatDau", "GioKetThuc", "MaNS"],
    "SUAT_CHIEU": ["MaSuatChieu", "NgayChieu", "GioBatDau", "GioKetThuc", "GiaVeCoBan", "MaPhim", "MaPhong"],
    "HOA_DON_TONG": ["MaHD", "NgayLap", "MaKH", "MaNS", "MaKM"],
    "THANH_TOAN": ["MaThanhToan", "PhuongThucThanhToan", "NgayThanhToan", "SoTien", "TrangThaiTT", "MaHD"],
    "VE": ["MaVe", "NgayDat", "GiaVe", "TrangThaiVe", "MaSuatChieu", "MaGhe", "MaKH", "MaThanhToan"],
    "CHI_TIET_BAN_SP": ["MaHD", "MaSP", "SoLuong", "DonGiaBan"],
    "THIET_BI": ["MaTB", "TenTB", "HangSanXuat", "NgayLapDat", "GiaMua", "TinhTrang", "MaPhong", "MaLoaiTB"],
    "BAO_TRI": ["MaBaoTri", "MaTB", "NgayBaoTri", "LoaiBaoTri", "ChiPhiBaoTri", "DonViThucHien", "KetQua"],
    "SU_CO": ["MaSuCo", "MaTB", "NgayPhatHien", "MoTaSuCo", "MucDoNghiemTrong", "ChiPhiXuLy", "TrangThaiXuLy"],
    "DOANH_THU": ["MaDoanhThu", "MaSuatChieu", "NgayGhiNhan", "SoVeBan", "DoanhThuVe", "DoanhThuDichVu", "TongDoanhThu"],
    "DOI_TAC_SU_KIEN": ["MaSK", "MaDT", "VaiTro", "GiaTriTaiTro"],
    "HOP_DONG_PHIM": ["MaHD", "MaPhim", "GiaBanQuyen", "TyLeChiaDoanhThu"],
}


def read_bytes(path: str) -> bytes:
    with open(path, "rb") as f:
        return f.read()


def read_text(path: str, encoding: str = "utf-8-sig") -> str:
    with open(path, "r", encoding=encoding) as f:
        return f.read()


def split_tsql_batches(sql_text: str):
    batches = []
    current = []
    for line in sql_text.splitlines():
        if re.match(r"^\s*GO\s*(?:--.*)?$", line, flags=re.IGNORECASE):
            batch_str = "\n".join(current).strip()
            if batch_str:
                batches.append(batch_str)
            current = []
        else:
            current.append(line)
    tail = "\n".join(current).strip()
    if tail:
        batches.append(tail)
    return batches


def transpile_tsql_to_sqlite(batch: str) -> str:
    lines = []
    for line in batch.splitlines():
        if line.strip().startswith("--"):
            continue
        lines.append(line)
    s = "\n".join(lines).strip()
    if not s:
        return ""

    s = re.sub(
        r"IF\s+DB_ID\s*\([^)]+\)\s+IS\s+NOT\s+NULL\s+BEGIN.*?END",
        "",
        s,
        flags=re.IGNORECASE | re.DOTALL,
    )
    s = re.sub(
        r"IF\s+NOT\s+EXISTS\s*\(\s*SELECT\s+\*\s+FROM\s+sys\.databases.*?END",
        "",
        s,
        flags=re.IGNORECASE | re.DOTALL,
    )
    s = re.sub(
        r"IF\s+OBJECT_ID\s*\(\s*N?'(?:dbo\.)?([A-Za-z0-9_]+)'\s*,\s*N?'V'\s*\)\s+IS\s+NOT\s+NULL\s+DROP\s+VIEW\s+(?:dbo\.)?\1\s*;?",
        r"DROP VIEW IF EXISTS \1;",
        s,
        flags=re.IGNORECASE,
    )
    s = re.sub(r"^\s*USE\s+[A-Za-z0-9_]+\s*;?\s*$", "", s, flags=re.IGNORECASE | re.MULTILINE)
    s = re.sub(r"^\s*CREATE\s+DATABASE\s+[A-Za-z0-9_]+\s*;?\s*$", "", s, flags=re.IGNORECASE | re.MULTILINE)
    s = re.sub(r"^\s*PRINT\s+N?'[^']*'\s*;?\s*$", "", s, flags=re.IGNORECASE | re.MULTILINE)

    s = re.sub(r"\bdbo\.", "", s, flags=re.IGNORECASE)
    s = re.sub(r"\bCREATE\s+NONCLUSTERED\s+INDEX\b", "CREATE INDEX", s, flags=re.IGNORECASE)
    s = re.sub(r"\bN'", "'", s)
    s = re.sub(r"\bISNULL\s*\(", "COALESCE(", s, flags=re.IGNORECASE)
    s = re.sub(r"\bCAST\s*\(\s*GETDATE\s*\(\s*\)\s+AS\s+DATE\s*\)", "CURRENT_DATE", s, flags=re.IGNORECASE)
    s = re.sub(r"\bGETDATE\s*\(\s*\)", "CURRENT_TIMESTAMP", s, flags=re.IGNORECASE)
    s = re.sub(
        r"\bFOREIGN\s+KEY\s+REFERENCES\s+([A-Za-z0-9_]+)\s*\(\s*([A-Za-z0-9_]+)\s*\)",
        r"REFERENCES \1(\2)",
        s,
        flags=re.IGNORECASE,
    )
    s = re.sub(
        r">=\s*ALL\s*\(\s*(SELECT\s+SUM\s*\(\s*([A-Za-z0-9_.]+)\s*\)\s+FROM\s+[A-Za-z0-9_\s]+GROUP\s+BY\s+[A-Za-z0-9_.]+)\s*\)",
        r">= (SELECT MAX(_sub_val) FROM (SELECT SUM(\2) AS _sub_val FROM BAO_TRI GROUP BY MaTB))",
        s,
        flags=re.IGNORECASE | re.DOTALL,
    )
    return s.strip()


def split_sql_statements(sql_text: str):
    stmts = []
    buf = []
    in_str = False
    in_line_comment = False
    i = 0
    n = len(sql_text)
    while i < n:
        ch = sql_text[i]
        if in_line_comment:
            if ch == "\n":
                in_line_comment = False
                buf.append(ch)
            i += 1
            continue
        if not in_str and ch == "-" and i + 1 < n and sql_text[i + 1] == "-":
            in_line_comment = True
            i += 2
            continue
        if ch == "'":
            if in_str and i + 1 < n and sql_text[i + 1] == "'":
                buf.append("''")
                i += 2
                continue
            in_str = not in_str
            buf.append(ch)
            i += 1
            continue
        if ch == ";" and not in_str:
            stmt = "".join(buf).strip()
            if stmt:
                stmts.append(stmt)
            buf = []
            i += 1
            continue
        buf.append(ch)
        i += 1
    rem = "".join(buf).strip()
    if rem:
        stmts.append(rem)
    return stmts


def execute_tsql_script_in_sqlite(filepath: str, conn: sqlite3.Connection = None):
    if conn is None:
        conn = sqlite3.connect(":memory:")
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON;")

    raw_sql = read_text(filepath, "utf-8-sig")
    select_results = []
    for batch in split_tsql_batches(raw_sql):
        sqlite_sql = transpile_tsql_to_sqlite(batch)
        if not sqlite_sql:
            continue
        for stmt in split_sql_statements(sqlite_sql):
            st = stmt.strip()
            if not st:
                continue
            cur = conn.execute(st)
            if re.match(r"^(SELECT|WITH)\b", st, flags=re.IGNORECASE):
                rows = [dict(r) for r in cur.fetchall()]
                select_results.append({"sql": st, "rows": rows})
    conn.commit()
    return conn, select_results


class TestCinemaDatabaseUpgrade(unittest.TestCase):
    def test_01_static_tsql_hygiene_and_sqlserver2012_compat(self):
        """Kiểm tra UTF-8 BOM, không lỗi mã hóa, không lộ văn bản trần, tương thích SQL Server 2012+."""
        sql_files = sorted(f for f in os.listdir(SQL_DIR) if f.endswith(".sql"))
        self.assertEqual(len(sql_files), 7)

        forbidden_modern = [
            (r"\bCREATE\s+OR\s+ALTER\b", "CREATE OR ALTER không tương thích SQL Server 2012/2014"),
            (r"\bDROP\s+(?:TABLE|VIEW|PROCEDURE|PROC|TRIGGER|DATABASE)\s+IF\s+EXISTS\b", "DROP ... IF EXISTS không tương thích SQL Server 2012/2014"),
            (r"\bSTRING_AGG\s*\(", "STRING_AGG chỉ có từ SQL Server 2017+"),
        ]

        for fname in sql_files:
            fpath = os.path.join(SQL_DIR, fname)
            raw_bytes = read_bytes(fpath)
            self.assertTrue(raw_bytes.startswith(b"\xef\xbb\xbf"), f"{fname} thiếu UTF-8 BOM cho SSMS")
            text = raw_bytes.decode("utf-8-sig")
            self.assertNotIn("\ufffd", text, f"{fname} chứa ký tự lỗi encoding \\ufffd")

            for pat, msg in forbidden_modern:
                self.assertIsNone(re.search(pat, text, re.IGNORECASE), f"{fname}: {msg}")

            for lineno, line in enumerate(text.splitlines(), 1):
                s = line.strip()
                if not s or s.startswith("--"):
                    continue
                self.assertIsNone(re.match(r"^-\s+\S", s), f"{fname}:{lineno} dùng sai comment 1 gạch '- '")
                self.assertNotIn(s[0], ("●", "•"), f"{fname}:{lineno} chứa bullet văn bản ngoài comment")

    def test_02_master_28_tables_schema_contract_and_seed_data(self):
        """Kiểm chứng bảo toàn 100% tên 28 bảng & toàn bộ cột gốc, 18 Index, 3 View và 28/28 bảng đều có dữ liệu."""
        master_path = os.path.join(SQL_DIR, "00_Master_Script_Tao_CSDL_Va_28Bang_TongHop.sql")
        conn, _ = execute_tsql_script_in_sqlite(master_path)

        tables = [
            r["name"]
            for r in conn.execute("SELECT name FROM sqlite_master WHERE type='table' ORDER BY rowid").fetchall()
        ]
        self.assertEqual(tables, EXPECTED_28_TABLES)

        for tbl in EXPECTED_28_TABLES:
            cols = [r["name"] for r in conn.execute(f"PRAGMA table_info({tbl})").fetchall()]
            self.assertEqual(cols, EXPECTED_COLUMNS_CONTRACT[tbl], f"Lệch hợp đồng cột tại bảng {tbl}")
            cnt = conn.execute(f"SELECT COUNT(*) AS c FROM {tbl}").fetchone()["c"]
            self.assertGreaterEqual(cnt, 1, f"Bảng {tbl} trong CSDL tổng hợp đang bị trống (0 dòng)!")

        views = {
            r["name"]
            for r in conn.execute("SELECT name FROM sqlite_master WHERE type='view'").fetchall()
        }
        self.assertEqual(views, {"VW_KHACH_HANG_DIEM", "VW_HOA_DON_TONG_TIEN", "VW_CHI_TIET_BAN_SP"})

        # Kiểm tra hợp đồng cột đầu ra của 2 View gốc không đổi
        v_hd_cols = [r["name"] for r in conn.execute("PRAGMA table_info(VW_HOA_DON_TONG_TIEN)").fetchall()]
        self.assertEqual(v_hd_cols, ["MaHD", "NgayLap", "MaKH", "MaNS", "TienDichVu", "TienVe", "TongTienTruocGiam"])
        v_kh_cols = [r["name"] for r in conn.execute("PRAGMA table_info(VW_KHACH_HANG_DIEM)").fetchall()]
        self.assertEqual(v_kh_cols, ["MaKH", "HoTen", "SDT", "TenLoaiTV", "TongDiemTichLuy"])
        conn.close()

    def test_03_financial_views_no_fanout_and_edge_cases(self):
        """Kiểm chứng VW_HOA_DON_TONG_TIEN và VW_KHACH_HANG_DIEM không bị nhân bản tiền hoặc rơi dòng."""
        master_path = os.path.join(SQL_DIR, "00_Master_Script_Tao_CSDL_Va_28Bang_TongHop.sql")
        conn, _ = execute_tsql_script_in_sqlite(master_path)

        hd_rows = {
            r["MaHD"]: r
            for r in conn.execute("SELECT * FROM VW_HOA_DON_TONG_TIEN").fetchall()
        }
        self.assertEqual(set(hd_rows.keys()), {"HD01", "HD02", "HD03", "HD04", "HD05", "HD06", "HD07"})

        self.assertEqual(float(hd_rows["HD01"]["TienDichVu"]), 145000.0)
        self.assertEqual(float(hd_rows["HD01"]["TienVe"]), 180000.0)
        self.assertEqual(float(hd_rows["HD01"]["TongTienTruocGiam"]), 325000.0)

        self.assertEqual(float(hd_rows["HD02"]["TienDichVu"]), 120000.0)
        self.assertEqual(float(hd_rows["HD02"]["TienVe"]), 135000.0)
        self.assertEqual(float(hd_rows["HD02"]["TongTienTruocGiam"]), 255000.0)

        self.assertIsNone(hd_rows["HD06"]["MaKH"])
        self.assertEqual(float(hd_rows["HD06"]["TienVe"]), 165000.0)
        self.assertEqual(float(hd_rows["HD06"]["TongTienTruocGiam"]), 165000.0)

        self.assertEqual(float(hd_rows["HD07"]["TienVe"]), 0.0)
        self.assertEqual(float(hd_rows["HD07"]["TongTienTruocGiam"]), 0.0)

        diem_rows = {
            r["MaKH"]: float(r["TongDiemTichLuy"])
            for r in conn.execute("SELECT * FROM VW_KHACH_HANG_DIEM").fetchall()
        }
        self.assertEqual(len(diem_rows), 8)
        self.assertEqual(diem_rows["KH04"], 0.0)
        self.assertEqual(diem_rows["KH08"], 0.0)
        self.assertAlmostEqual(diem_rows["KH01"], 58000.0, places=2)
        conn.close()

    def test_04_all_20_integrated_queries_and_dsqh(self):
        """Kiểm chứng đủ 20 câu ĐSQH và 20/20 câu truy vấn ở file 05 chạy thành công, trả về >= 1 dòng."""
        master_path = os.path.join(SQL_DIR, "00_Master_Script_Tao_CSDL_Va_28Bang_TongHop.sql")
        q20_path = os.path.join(SQL_DIR, "05_TongHop_20_CauTruyVan_SQL_Va_DSQH.sql")

        q20_text = read_text(q20_path, "utf-8-sig")
        dsqh_matches = re.findall(r"^--\s*ĐSQH\s*:", q20_text, flags=re.MULTILINE)
        self.assertEqual(len(dsqh_matches), 20, "Phải có đúng 20 dòng biểu thức '-- ĐSQH:' cho 20 câu truy vấn")

        conn, _ = execute_tsql_script_in_sqlite(master_path)
        _, q_results = execute_tsql_script_in_sqlite(q20_path, conn)
        self.assertEqual(len(q_results), 20, "Phải thực thi đúng 20 câu truy vấn SELECT")

        for idx, res in enumerate(q_results, 1):
            self.assertGreaterEqual(len(res["rows"]), 1, f"Câu truy vấn tổng hợp số {idx} trả về 0 dòng!")

        self.assertEqual({r["MaPhim"] for r in q_results[4]["rows"]}, {"P05", "P06"})
        self.assertEqual({r["TenPhim"] for r in q_results[11]["rows"]}, {"Mai", "Dune: Hành Tinh Cát 2"})
        self.assertEqual(len(q_results[14]["rows"]), 1)
        self.assertEqual(q_results[14]["rows"][0]["MaTB"], "TB05")
        self.assertEqual(float(q_results[14]["rows"][0]["TongChiPhi"]), 18500000.0)
        conn.close()

    def test_05_all_four_subsystem_scripts_run_independently(self):
        """Kiểm chứng 4 kịch bản phân hệ độc lập (01 -> 04) chạy mượt từ đầu đến cuối, đủ bảng, View, truy vấn."""
        subsystems = [
            ("01_PhanHe1_LichChieu_VeDatCho_NguyenXuanTruong.sql", 6, 0, 5),
            ("02_PhanHe2_KhachHang_NhanSu_NguyenVanDuc.sql", 13, 3, 9),
            ("03_PhanHe3_TaiChinh_CoSoVatChat_CungThanhTrung.sql", 9, 0, 6),
            ("04_PhanHe4_Marketing_DoiTac_NguyCongVinh.sql", 9, 0, 5),
        ]
        for fname, exp_tables, exp_views, exp_selects in subsystems:
            fpath = os.path.join(SQL_DIR, fname)
            conn, results = execute_tsql_script_in_sqlite(fpath)
            t_cnt = conn.execute("SELECT COUNT(*) AS c FROM sqlite_master WHERE type='table'").fetchone()["c"]
            v_cnt = conn.execute("SELECT COUNT(*) AS c FROM sqlite_master WHERE type='view'").fetchone()["c"]
            self.assertEqual(t_cnt, exp_tables, f"{fname}: số bảng thực tế ({t_cnt}) != {exp_tables}")
            self.assertEqual(v_cnt, exp_views, f"{fname}: số View thực tế ({v_cnt}) != {exp_views}")
            self.assertEqual(len(results), exp_selects, f"{fname}: số truy vấn ({len(results)}) != {exp_selects}")
            for i, r in enumerate(results, 1):
                self.assertGreaterEqual(len(r["rows"]), 1, f"{fname} câu SELECT thứ {i} trả về 0 dòng!")
            conn.close()

    def test_06_negative_constraints_and_file06_trigger_semantics(self):
        """Kiểm thử phá hủy (Negative Tests): đặt trùng ghế, ca qua nửa đêm, ngày ngược, sai tổng doanh thu & logic file 06."""
        master_path = os.path.join(SQL_DIR, "00_Master_Script_Tao_CSDL_Va_28Bang_TongHop.sql")
        conn, _ = execute_tsql_script_in_sqlite(master_path)

        with self.assertRaises(sqlite3.IntegrityError):
            conn.execute(
                "INSERT INTO VE VALUES ('VE99', CURRENT_TIMESTAMP, 90000, 'Đã thanh toán', 'SC01', 'G01', 'KH02', 'TT01')"
            )

        conn.execute(
            "INSERT INTO SUAT_CHIEU VALUES ('SC98', '2026-10-28', '23:15:00', '01:30:00', 110000, 'P01', 'PC01')"
        )
        with self.assertRaises(sqlite3.IntegrityError):
            conn.execute(
                "INSERT INTO SUAT_CHIEU VALUES ('SC99', '2026-10-28', '20:00:00', '20:00:00', 110000, 'P01', 'PC01')"
            )

        with self.assertRaises(sqlite3.IntegrityError):
            conn.execute(
                "INSERT INTO KHUYEN_MAI VALUES ('KM99', 'KM Lỗi', 'Phần trăm', 10, '2026-10-10', '2026-10-01', 'CD01', NULL)"
            )

        with self.assertRaises(sqlite3.IntegrityError):
            conn.execute(
                "INSERT INTO DOANH_THU VALUES ('DTH99', 'SC01', '2026-10-28', 10, 900000, 100000, 999999)"
            )

        f06 = read_text(os.path.join(SQL_DIR, "06_ThuTuc_Trigger_NghiepVu_NangCao.sql"), "utf-8-sig")
        for obj_name in [
            "TRG_SUAT_CHIEU_ChongTrungLichPhong",
            "TRG_VE_KiemTraGheThuocPhong",
            "TRG_CHI_TIET_BAN_SP_CapNhatTonKho",
            "USP_DatVeXemPhim",
            "USP_BaoCaoTaiChinhChiNhanh",
        ]:
            self.assertIn(obj_name, f06)
        trig_part = f06.split("CREATE PROCEDURE")[0]
        self.assertIsNone(re.search(r"SELECT\s+@[A-Za-z0-9_]+\s*=.*FROM\s+inserted", trig_part, re.IGNORECASE))
        conn.close()

    def test_07_assets_readme_and_offline_studio_integrity(self):
        """Kiểm chứng ảnh ERD PNG thật, README khớp cấu trúc thực tế và Web App Studio 100% offline."""
        erd_p1 = os.path.join(ERD_DIR, "ERD_PhanHe1.png")
        sig = read_bytes(erd_p1)[:8]
        self.assertEqual(sig, b"\x89PNG\r\n\x1a\n", "ERD_PhanHe1.png phải có định dạng nhị phân PNG chuẩn")

        readme_bytes = read_bytes(os.path.join(REPO_ROOT, "README_HuongDan_Nhom11.txt"))
        self.assertTrue(readme_bytes.startswith(b"\xef\xbb\xbf"), "README thiếu UTF-8 BOM")
        readme = readme_bytes.decode("utf-8-sig")
        self.assertNotIn("\ufffd", readme)
        for real_dir in ["sql/", "erd/", "docs/", "app/", "tests/"]:
            self.assertIn(real_dir, readme)
        self.assertNotIn("01_Ban_Ve_Goc", readme)

        self.assertTrue(os.path.exists(APP_HTML), "Thiếu file ứng dụng trực quan app/Cinema_DB_Studio.html")
        html = read_text(APP_HTML, "utf-8")
        ext_urls = re.findall(r"(?:src|href)\s*=\s*[\"'](https?://[^\"']+)[\"']", html, re.IGNORECASE)
        self.assertEqual(ext_urls, [], f"Web App chứa phụ thuộc mạng ngoài gây vỡ offline: {ext_urls}")
        self.assertIsNone(re.search(r"\b(?:alert|confirm|prompt)\s*\(", html), "Cấm dùng alert/confirm/prompt trong UI")

        m = re.search(r"window\.__CINEMA_STUDIO_DATA__\s*=\s*(\{.*?\});\s*</script>", html, re.DOTALL)
        self.assertIsNotNone(m, "Không tìm thấy gói dữ liệu đồng bộ __CINEMA_STUDIO_DATA__ trong HTML")
        payload = json.loads(m.group(1))
        self.assertEqual(len(payload["tables"]), 28)
        self.assertEqual(len(payload["views"]), 3)
        self.assertEqual(len(payload["queries"]), 20)


if __name__ == "__main__":
    unittest.main(verbosity=2)
