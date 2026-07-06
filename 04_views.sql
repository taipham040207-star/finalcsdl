-- =====================================================================
-- 04_views.sql
-- Views đóng gói logic JOIN/aggregation dùng lại nhiều nơi
-- Chạy sau 01_schema.sql, 02_seed_data.sql
-- =====================================================================
USE quanly_dangky_hocphan;

-- ---------------------------------------------------------------------
-- View 1: View_SiSoLop
-- Audience/use case : Giáo vụ / sinh viên xem lớp học phần còn chỗ trống
-- Base tables        : LopHocPhan, MonHoc, GiangVien, DangKyHoc
-- Có JOIN + aggregation (COUNT) => hợp lệ theo yêu cầu
-- Khả năng UPDATE    : View chỉ dùng cho reporting (có GROUP BY) => KHÔNG
--                      updatable; mọi thay đổi phải qua bảng gốc/qua procedure.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW View_SiSoLop AS
SELECT lhp.MaLop,
       mh.TenMon,
       gv.HoTen AS GiangVien,
       lhp.SiSoToiDa,
       COALESCE(SUM(CASE WHEN dk.TrangThaiDangKy = 'ENROLLED' THEN 1 ELSE 0 END), 0) AS SiSoHienTai,
       lhp.SiSoToiDa - COALESCE(SUM(CASE WHEN dk.TrangThaiDangKy = 'ENROLLED' THEN 1 ELSE 0 END), 0) AS ChoTrong
FROM LopHocPhan AS lhp
JOIN MonHoc AS mh ON mh.MaMon = lhp.MaMon
JOIN GiangVien AS gv ON gv.MaGV = lhp.MaGV
LEFT JOIN DangKyHoc AS dk ON dk.MaLop = lhp.MaLop
GROUP BY lhp.MaLop, mh.TenMon, gv.HoTen, lhp.SiSoToiDa;

-- Test:
SELECT * FROM View_SiSoLop ORDER BY ChoTrong DESC;

-- ---------------------------------------------------------------------
-- View 2: View_BangDiem
-- Audience/use case : Sinh viên/giảng viên tra cứu bảng điểm chi tiết
-- Base tables        : DangKyHoc, SinhVien, LopHocPhan, MonHoc
-- Có JOIN + derived calculation (điểm tổng kết trọng số) => hợp lệ
-- Khả năng UPDATE    : Có derived column (DiemTongKet) và JOIN nhiều bảng
--                      => KHÔNG updatable; chỉ dùng để đọc (reporting).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW View_BangDiem AS
SELECT sv.MaSV, sv.HoTen, mh.TenMon, mh.SoTinChi,
       dk.TrangThaiDangKy,
       dk.DiemGiuaKy, dk.DiemCuoiKy,
       ROUND(dk.DiemGiuaKy * 0.3 + dk.DiemCuoiKy * 0.7, 2) AS DiemTongKet
FROM DangKyHoc AS dk
JOIN SinhVien   AS sv  ON sv.MaSV  = dk.MaSV
JOIN LopHocPhan AS lhp ON lhp.MaLop = dk.MaLop
JOIN MonHoc     AS mh  ON mh.MaMon  = lhp.MaMon;

-- Test:
SELECT * FROM View_BangDiem WHERE MaSV = 'SV01';

-- Hết 04_views.sql
