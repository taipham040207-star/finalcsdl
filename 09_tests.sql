-- =====================================================================
-- 09_tests.sql
-- Positive/negative tests - mỗi test nêu expected result bằng comment
-- Chạy sau toàn bộ 01->07. Một số câu cố ý gây lỗi để chứng minh ràng
-- buộc hoạt động đúng (sẽ dừng nếu chạy bằng "source" ở chế độ mặc định
-- -> nên chạy từng test riêng lẻ hoặc dùng client bỏ qua lỗi để xem hết).
-- =====================================================================
USE quanly_dangky_hocphan;

-- =====================================================================
-- NHÓM 1: SCHEMA CONSTRAINTS
-- =====================================================================

-- TEST 1.1 (negative) UNIQUE violation trên Email
-- Setup   : SV01 đã có email 'an.vo@example.edu.vn' (xem 02_seed_data.sql)
-- Expected: ERROR 1062 Duplicate entry ... for key 'uq_sinhvien_email'
INSERT INTO SinhVien (MaSV, HoTen, Email, MaKhoa)
VALUES ('SV99', 'Trung Lap Email', 'an.vo@example.edu.vn', 'K01');

-- TEST 1.2 (negative) CHECK violation: SoTinChi = 0
-- Expected: ERROR 3819 Check constraint 'chk_monhoc_tinchi' is violated
INSERT INTO MonHoc (MaMon, TenMon, SoTinChi) VALUES ('MH99', 'Mon khong hop le', 0);

-- TEST 1.3 (negative) CHECK violation: điểm > 10
-- Expected: ERROR 3819 Check constraint 'chk_dangkyhoc_diemck' is violated
INSERT INTO DangKyHoc (MaSV, MaLop, DiemCuoiKy) VALUES ('SV04', 'LHP04', 11);
-- (SV04 đã đăng ký LHP04 nên nếu muốn test độc lập, đổi sang cặp SV/Lop khác)

-- TEST 1.4 (negative) FK orphan: MaKhoa không tồn tại
-- Expected: ERROR 1452 Cannot add or update a child row (foreign key constraint fails)
INSERT INTO SinhVien (MaSV, HoTen, Email, MaKhoa)
VALUES ('SV98', 'Khoa khong ton tai', 'khoa.la@example.edu.vn', 'K99');

-- =====================================================================
-- NHÓM 2: QUERIES (xem 03_queries.sql) - test tình huống rỗng
-- =====================================================================

-- TEST 2.1 (positive) Q01 phải trả về đúng các môn >= 3 tín chỉ
-- Expected: MH01(3), MH02(4), MH03(3), MH04(3) — không có môn nào < 3TC
SELECT MaMon, SoTinChi FROM MonHoc WHERE SoTinChi < 3;   -- kỳ vọng: rỗng

-- TEST 2.2 (positive) Q03 không có lớp nào "chưa ai đăng ký" theo seed data
-- vì mỗi lớp trong seed đều có ít nhất 1 dòng DangKyHoc (kể cả CANCELLED)
-- => nếu seed thay đổi, kết quả Q03 phải thay đổi theo, đây là test "không rỗng bất thường"

-- =====================================================================
-- NHÓM 3: VIEWS
-- =====================================================================

-- TEST 3.1 (positive) View_SiSoLop phải phản ánh đúng seed: LHP01 đầy (0 chỗ trống)
SELECT ChoTrong FROM View_SiSoLop WHERE MaLop = 'LHP01';   -- kỳ vọng: 0

-- =====================================================================
-- NHÓM 4: FUNCTION
-- =====================================================================

-- TEST 4.1 (positive)
SELECT fn_SoChoConLai('LHP01') AS KetQua;                  -- kỳ vọng: 0
-- TEST 4.2 (positive) NULL behavior khi section không tồn tại
SELECT fn_SoChoConLai('KHONG_TON_TAI') AS KetQua;          -- kỳ vọng: NULL

-- =====================================================================
-- NHÓM 5: PROCEDURE sp_DangKyHoc
-- =====================================================================

-- TEST 5.1 (positive) Đăng ký hợp lệ vào lớp còn chỗ
CALL sp_DangKyHoc('SV05', 'LHP02');
SELECT * FROM DangKyHoc WHERE MaSV = 'SV05' AND MaLop = 'LHP02';  -- kỳ vọng: 1 dòng ENROLLED

-- TEST 5.2 (negative) Đăng ký trùng (SV05 vừa đăng ký LHP02 ở trên)
-- Expected: SIGNAL 'Sinh vien da dang ky lop nay'
CALL sp_DangKyHoc('SV05', 'LHP02');

-- TEST 5.3 (negative) Lớp đã đầy (LHP01 = 3/3 theo seed)
-- Expected: SIGNAL 'Lop hoc phan da day (capacity reached)'
CALL sp_DangKyHoc('SV06', 'LHP01');

-- TEST 5.4 (negative) Sinh viên không tồn tại
-- Expected: SIGNAL 'Sinh vien khong ton tai'
CALL sp_DangKyHoc('SV_KHONG_TON_TAI', 'LHP02');

-- TEST 5.5 (negative) Lớp không tồn tại
-- Expected: SIGNAL 'Lop hoc phan khong ton tai'
CALL sp_DangKyHoc('SV05', 'LOP_KHONG_TON_TAI');

-- Kiểm tra rollback không để lại dữ liệu rác sau các test negative:
SELECT COUNT(*) AS SoDongDangKy_LHP01 FROM DangKyHoc WHERE MaLop = 'LHP01';
-- kỳ vọng: vẫn = 3 (không tăng do TEST 5.3 bị SIGNAL và ROLLBACK)

-- =====================================================================
-- NHÓM 6: PROCEDURE sp_HuyDangKy
-- =====================================================================

-- TEST 6.1 (positive) Hủy đăng ký hợp lệ
CALL sp_HuyDangKy('SV05', 'LHP02');
SELECT TrangThaiDangKy FROM DangKyHoc WHERE MaSV='SV05' AND MaLop='LHP02'; -- kỳ vọng: CANCELLED

-- TEST 6.2 (negative) Hủy lần 2 (đã CANCELLED ở trên)
-- Expected: SIGNAL 'Khong tim thay dang ky dang ENROLLED de huy'
CALL sp_HuyDangKy('SV05', 'LHP02');

-- =====================================================================
-- NHÓM 7: TRIGGER trg_au_dangkyhoc_audit
-- =====================================================================

-- TEST 7.1 (positive) UPDATE điểm -> phải sinh 1 dòng audit
SELECT COUNT(*) AS TruocKhiSua FROM DangKyHoc_NhatKy;
UPDATE DangKyHoc SET DiemCuoiKy = 9.25 WHERE MaSV='SV03' AND MaLop='LHP01';
SELECT COUNT(*) AS SauKhiSua FROM DangKyHoc_NhatKy;   -- kỳ vọng: TruocKhiSua + 1

-- TEST 7.2 (negative/no-op) UPDATE cùng giá trị cũ -> KHÔNG sinh thêm audit
UPDATE DangKyHoc SET DiemCuoiKy = 9.25 WHERE MaSV='SV03' AND MaLop='LHP01';
SELECT COUNT(*) AS SauKhiSuaLan2 FROM DangKyHoc_NhatKy;  -- kỳ vọng: bằng SauKhiSua ở TEST 7.1

-- =====================================================================
-- NHÓM 8: ADMINISTRATION (chạy bằng session đăng nhập app_dangky)
-- =====================================================================
-- Expected: ERROR 1142 (42000) INSERT command denied to user 'app_dangky'@'localhost'
-- INSERT INTO DangKyHoc (MaSV, MaLop) VALUES ('SV05', 'LHP02');

-- =====================================================================
-- CLEANUP (tùy chọn, dùng khi cần chạy lại bộ test nhiều lần)
-- =====================================================================
-- DELETE FROM DangKyHoc WHERE MaSV IN ('SV05') AND MaLop IN ('LHP02');
-- DELETE FROM DangKyHoc_NhatKy WHERE MaSV = 'SV03' AND MaLop = 'LHP01';
-- UPDATE DangKyHoc SET DiemCuoiKy = NULL WHERE MaSV='SV03' AND MaLop='LHP01';

-- Hết 09_tests.sql
