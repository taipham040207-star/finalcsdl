-- =====================================================================
-- 03_queries.sql
-- Query pack Q01-Q08 - mỗi query trả lời 1 câu hỏi nghiệp vụ cụ thể
-- Chạy sau 01_schema.sql, 02_seed_data.sql (và 04_views.sql/05_routines.sql
-- nếu muốn chạy Q08)
-- =====================================================================
USE quanly_dangky_hocphan;

-- ---------------------------------------------------------------------
-- Q01 | Filter + ORDER trên 1 bảng
-- Business question : Các môn học có từ 3 tín chỉ trở lên, sắp theo mã môn?
-- Input/parameter    : SoTinChi >= 3 (hằng số, có thể tham số hóa)
-- SQL technique      : WHERE + ORDER BY
-- Expected result    : Danh sách MaMon, TenMon, SoTinChi tăng dần theo MaMon
-- Performance note   : Bảng nhỏ, PK MaMon đã là index; không cần thêm index
-- ---------------------------------------------------------------------
SELECT MaMon, TenMon, SoTinChi
FROM MonHoc
WHERE SoTinChi >= 3
ORDER BY MaMon;

-- ---------------------------------------------------------------------
-- Q02 | INNER JOIN >= 3 bảng
-- Business question : Danh sách sinh viên - lớp - môn học đang ENROLLED?
-- Input/parameter    : TrangThaiDangKy = 'ENROLLED'
-- SQL technique      : INNER JOIN 4 bảng (DangKyHoc, SinhVien, LopHocPhan, MonHoc)
-- Expected result    : Họ tên SV, mã môn, tên môn, học kỳ/năm học, trạng thái
-- Performance note   : Nên có index (TrangThaiDangKy) hoặc composite
--                      (MaLop, TrangThaiDangKy) nếu bảng lớn (xem 07_indexes_explain.sql)
-- ---------------------------------------------------------------------
SELECT sv.HoTen,
       mh.MaMon,
       mh.TenMon,
       lhp.HocKy,
       lhp.NamHoc,
       dk.TrangThaiDangKy
FROM DangKyHoc AS dk
JOIN SinhVien     AS sv  ON sv.MaSV  = dk.MaSV
JOIN LopHocPhan   AS lhp ON lhp.MaLop = dk.MaLop
JOIN MonHoc       AS mh  ON mh.MaMon  = lhp.MaMon
WHERE dk.TrangThaiDangKy = 'ENROLLED'
ORDER BY sv.HoTen, mh.MaMon;

-- ---------------------------------------------------------------------
-- Q03 | LEFT JOIN / tìm dữ liệu thiếu
-- Business question : Những lớp học phần chưa có sinh viên đăng ký (active)?
-- Input/parameter    : không
-- SQL technique      : LEFT JOIN + IS NULL
-- Expected result    : Các MaLop không xuất hiện trong DangKyHoc (ENROLLED)
-- Performance note   : LEFT JOIN trên FK đã có index tự động (InnoDB)
-- ---------------------------------------------------------------------
SELECT lhp.MaLop, mh.TenMon, lhp.SiSoToiDa
FROM LopHocPhan AS lhp
JOIN MonHoc AS mh ON mh.MaMon = lhp.MaMon
LEFT JOIN DangKyHoc AS dk
       ON dk.MaLop = lhp.MaLop AND dk.TrangThaiDangKy = 'ENROLLED'
WHERE dk.MaSV IS NULL;

-- ---------------------------------------------------------------------
-- Q04 | GROUP BY + HAVING
-- Business question : Các môn học có số lượt đăng ký (ENROLLED) >= 2?
-- Input/parameter    : ngưỡng = 2
-- SQL technique      : GROUP BY + HAVING COUNT
-- Expected result    : MaMon, TenMon, SoLuotDangKy >= 2
-- Performance note   : Cần GROUP theo MaMon sau JOIN; index trên LopHocPhan.MaMon
--                      và DangKyHoc.MaLop hỗ trợ join/group hiệu quả hơn
-- ---------------------------------------------------------------------
SELECT mh.MaMon, mh.TenMon, COUNT(*) AS SoLuotDangKy
FROM DangKyHoc AS dk
JOIN LopHocPhan AS lhp ON lhp.MaLop = dk.MaLop
JOIN MonHoc AS mh ON mh.MaMon = lhp.MaMon
WHERE dk.TrangThaiDangKy = 'ENROLLED'
GROUP BY mh.MaMon, mh.TenMon
HAVING COUNT(*) >= 2
ORDER BY SoLuotDangKy DESC;

-- ---------------------------------------------------------------------
-- Q05 | Subquery / NOT EXISTS
-- Business question : Sinh viên nào chưa đăng ký lớp nào trong học kỳ 1/2025?
-- Input/parameter    : HocKy = 1, NamHoc = 2025
-- SQL technique      : NOT EXISTS (correlated subquery)
-- Expected result    : Danh sách SV chưa có bản ghi ENROLLED khớp học kỳ này
-- Performance note   : NOT EXISTS thường tối ưu hơn NOT IN với NULL;
--                      cần index (MaSV) trên DangKyHoc (đã có do là 1 phần PK)
-- ---------------------------------------------------------------------
SELECT sv.MaSV, sv.HoTen
FROM SinhVien AS sv
WHERE NOT EXISTS (
    SELECT 1
    FROM DangKyHoc AS dk
    JOIN LopHocPhan AS lhp ON lhp.MaLop = dk.MaLop
    WHERE dk.MaSV = sv.MaSV
      AND dk.TrangThaiDangKy = 'ENROLLED'
      AND lhp.HocKy = 1 AND lhp.NamHoc = 2025
);

-- ---------------------------------------------------------------------
-- Q06 | CTE / derived table
-- Business question : Những lớp học phần nào còn chỗ trống?
-- Input/parameter    : không
-- SQL technique      : CTE (WITH ...) tính số đăng ký active theo lớp
-- Expected result    : MaLop, SiSoToiDa, SiSoHienTai, ChoTrong > 0
-- Performance note   : CTE chỉ quét DangKyHoc 1 lần; nên có index
--                      (MaLop, TrangThaiDangKy) để tăng tốc phần đếm
-- ---------------------------------------------------------------------
WITH SiSoHienTai AS (
    SELECT MaLop, COUNT(*) AS SoDangKy
    FROM DangKyHoc
    WHERE TrangThaiDangKy = 'ENROLLED'
    GROUP BY MaLop
)
SELECT lhp.MaLop, mh.TenMon, lhp.SiSoToiDa,
       COALESCE(s.SoDangKy, 0) AS SiSoHienTai,
       lhp.SiSoToiDa - COALESCE(s.SoDangKy, 0) AS ChoTrong
FROM LopHocPhan AS lhp
JOIN MonHoc AS mh ON mh.MaMon = lhp.MaMon
LEFT JOIN SiSoHienTai AS s ON s.MaLop = lhp.MaLop
HAVING ChoTrong > 0
ORDER BY ChoTrong DESC;

-- ---------------------------------------------------------------------
-- Q07 | Report theo thời gian / date functions
-- Business question : Số lượt đăng ký học phần theo từng ngày?
-- Input/parameter    : không (có thể thêm khoảng ngày)
-- SQL technique      : DATE(), GROUP BY theo ngày
-- Expected result    : Ngay, SoLuotDangKy
-- Performance note   : Nếu bảng lớn, nên có index trên ThoiGianDangKy
--                      hoặc cột sinh (generated column) DATE(ThoiGianDangKy)
-- ---------------------------------------------------------------------
SELECT DATE(ThoiGianDangKy) AS Ngay, COUNT(*) AS SoLuotDangKy
FROM DangKyHoc
GROUP BY DATE(ThoiGianDangKy)
ORDER BY Ngay;

-- ---------------------------------------------------------------------
-- Q08 | Query dùng VIEW hoặc FUNCTION (xem 04_views.sql, 05_routines.sql)
-- Business question : Các lớp học phần nào đang còn chỗ trống, sắp theo
--                      số chỗ trống giảm dần? (dùng lại View_SiSoLop)
-- Input/parameter    : không
-- SQL technique      : SELECT từ VIEW đã đóng gói logic tính chỗ trống
-- Expected result    : giống Q06 nhưng không cần viết lại CTE mỗi lần dùng
-- Performance note   : View không tự có index riêng; hiệu năng phụ thuộc
--                      index của bảng gốc (DangKyHoc, LopHocPhan)
-- ---------------------------------------------------------------------
SELECT *
FROM View_SiSoLop
WHERE ChoTrong > 0
ORDER BY ChoTrong DESC;

-- Cách khác dùng FUNCTION:
SELECT MaLop, fn_SoChoConLai(MaLop) AS ChoTrong
FROM LopHocPhan
ORDER BY ChoTrong DESC;

-- Hết 03_queries.sql
