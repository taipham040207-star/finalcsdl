-- =====================================================================
-- 07_indexes_explain.sql
-- Index candidates xuất phát từ query workload ở 03_queries.sql/05_routines.sql
-- Chạy sau 01_schema.sql, 02_seed_data.sql (dữ liệu càng nhiều thì EXPLAIN
-- càng phản ánh đúng optimizer; với data mẫu nhỏ, MySQL có thể chọn table scan)
-- =====================================================================
USE quanly_dangky_hocphan;

-- ---------------------------------------------------------------------
-- INDEX 1: idx_dangkyhoc_malop_trangthai
-- Xuất phát từ  : Q02, Q04, Q06, fn_SoChoConLai, sp_DangKyHoc - tất cả đều
--                 lọc/đếm DangKyHoc theo (MaLop, TrangThaiDangKy).
-- Cột & thứ tự  : MaLop (equality trong JOIN/WHERE) truoc, TrangThaiDangKy
--                 (equality filter) sau -> hỗ trợ cả JOIN và COUNT filter.
-- ---------------------------------------------------------------------
CREATE INDEX idx_dangkyhoc_malop_trangthai
    ON DangKyHoc (MaLop, TrangThaiDangKy);

-- ---------------------------------------------------------------------
-- INDEX 2: idx_dangkyhoc_masv_trangthai_thoigian
-- Xuất phát từ  : Q05 (lọc theo MaSV + trạng thái), và các báo cáo lịch sử
--                 đăng ký của 1 sinh viên sắp theo thời gian (ThoiGianDangKy).
-- Cột & thứ tự  : MaSV (equality) -> TrangThaiDangKy (equality) ->
--                 ThoiGianDangKy (range/order) - đúng nguyên tắc
--                 "equality columns trước, range/order column sau".
-- ---------------------------------------------------------------------
CREATE INDEX idx_dangkyhoc_masv_trangthai_thoigian
    ON DangKyHoc (MaSV, TrangThaiDangKy, ThoiGianDangKy);

-- Metadata:
SHOW INDEX FROM DangKyHoc;
-- Tương đương:
-- SELECT * FROM INFORMATION_SCHEMA.STATISTICS
-- WHERE TABLE_SCHEMA='quanly_dangky_hocphan' AND TABLE_NAME='DangKyHoc';

-- ---------------------------------------------------------------------
-- EXPLAIN cho Q02 (JOIN theo TrangThaiDangKy) - kỳ vọng dùng
-- idx_dangkyhoc_malop_trangthai hoặc PK khi optimizer thấy có lợi.
-- ---------------------------------------------------------------------
EXPLAIN
SELECT sv.HoTen, mh.MaMon
FROM DangKyHoc AS dk
JOIN SinhVien   AS sv  ON sv.MaSV  = dk.MaSV
JOIN LopHocPhan AS lhp ON lhp.MaLop = dk.MaLop
JOIN MonHoc     AS mh  ON mh.MaMon  = lhp.MaMon
WHERE dk.TrangThaiDangKy = 'ENROLLED';

-- ---------------------------------------------------------------------
-- EXPLAIN cho Q05 (NOT EXISTS lọc theo MaSV + TrangThaiDangKy) - kỳ vọng
-- dùng idx_dangkyhoc_masv_trangthai_thoigian cho subquery tương quan.
-- ---------------------------------------------------------------------
EXPLAIN
SELECT sv.MaSV
FROM SinhVien AS sv
WHERE NOT EXISTS (
    SELECT 1 FROM DangKyHoc AS dk
    WHERE dk.MaSV = sv.MaSV AND dk.TrangThaiDangKy = 'ENROLLED'
);

-- ---------------------------------------------------------------------
-- Đọc kết quả EXPLAIN (ghi trong báo cáo, chương 7):
--  - possible_keys : các index optimizer cân nhắc (kỳ vọng thấy 2 index mới)
--  - key           : index thực tế được chọn; với data mẫu ít dòng,
--                     optimizer có thể chọn NULL (table scan) vì scan
--                     bảng nhỏ rẻ hơn dùng index - đây KHÔNG phải lỗi.
--  - rows          : số dòng ước lượng cần đọc.
--  - Extra         : "Using where", "Using index" là dấu hiệu tốt.
-- Trade-off        : 2 index trên làm tăng chi phí ghi (INSERT/UPDATE vào
--                     DangKyHoc phải cập nhật thêm 2 B-tree) nhưng bảng
--                     này đọc nhiều hơn ghi (nhiều báo cáo/tra cứu) nên
--                     đánh đổi này hợp lý. Không tạo thêm index cho mọi cột.
-- ---------------------------------------------------------------------

-- Hết 07_indexes_explain.sql
