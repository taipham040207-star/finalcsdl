-- =====================================================================
-- 05_routines.sql
-- Stored procedures & function - có transaction, row lock, error handling
-- Chạy sau 01_schema.sql, 02_seed_data.sql
-- =====================================================================
USE quanly_dangky_hocphan;

-- ---------------------------------------------------------------------
-- FUNCTION: fn_SoChoConLai
-- Trả về số chỗ trống hiện tại của 1 lớp học phần (scalar, dùng lại
-- được trong SELECT/ORDER BY như Q08 ở 03_queries.sql).
-- NULL behavior: MaLop không tồn tại -> trả về NULL.
-- ---------------------------------------------------------------------
DROP FUNCTION IF EXISTS fn_SoChoConLai;
DELIMITER //
CREATE FUNCTION fn_SoChoConLai(p_MaLop VARCHAR(10))
RETURNS INT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_SiSoToiDa INT;
    DECLARE v_SoDangKy  INT;

    SELECT SiSoToiDa INTO v_SiSoToiDa
    FROM LopHocPhan WHERE MaLop = p_MaLop;

    IF v_SiSoToiDa IS NULL THEN
        RETURN NULL;               -- lớp không tồn tại
    END IF;

    SELECT COUNT(*) INTO v_SoDangKy
    FROM DangKyHoc
    WHERE MaLop = p_MaLop AND TrangThaiDangKy = 'ENROLLED';

    RETURN v_SiSoToiDa - v_SoDangKy;
END //
DELIMITER ;

-- Test:
SELECT fn_SoChoConLai('LHP01') AS ChoTrong_LHP01;   -- kỳ vọng 0 (đã đầy: 3/3)
SELECT fn_SoChoConLai('LHP02') AS ChoTrong_LHP02;   -- kỳ vọng 59
SELECT fn_SoChoConLai('LOP_KHONG_TON_TAI') AS KetQua; -- kỳ vọng NULL

-- ---------------------------------------------------------------------
-- PROCEDURE 1: sp_DangKyHoc
-- Nhu cầu nghiệp vụ: chỉ cho đăng ký khi SV & lớp tồn tại, chưa đăng ký
-- trùng (ở trạng thái ENROLLED), và lớp còn chỗ. Dùng SELECT ... FOR UPDATE
-- để khóa row LopHocPhan, tránh race condition khi nhiều phiên đăng ký
-- đồng thời (concurrency) - CHECK constraint không đủ để đảm bảo điều này.
-- => Ứng dụng PHẢI gọi procedure này, không tự INSERT trực tiếp vào
--    DangKyHoc nếu muốn capacity rule được áp dụng nhất quán.
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_DangKyHoc;
DELIMITER //
CREATE PROCEDURE sp_DangKyHoc(
    IN p_MaSV  VARCHAR(10),
    IN p_MaLop VARCHAR(10)
)
BEGIN
    DECLARE v_SiSoToiDa   INT;
    DECLARE v_SoDangKy    INT;
    DECLARE v_SVTonTai    INT;
    DECLARE v_DaDangKy    INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_SVTonTai FROM SinhVien WHERE MaSV = p_MaSV;
    IF v_SVTonTai = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sinh vien khong ton tai';
    END IF;

    -- Khoá row lớp học phần để tránh 2 giao dịch cùng đọc capacity cũ
    SELECT SiSoToiDa INTO v_SiSoToiDa
    FROM LopHocPhan
    WHERE MaLop = p_MaLop
    FOR UPDATE;

    IF v_SiSoToiDa IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lop hoc phan khong ton tai';
    END IF;

    SELECT COUNT(*) INTO v_DaDangKy
    FROM DangKyHoc
    WHERE MaSV = p_MaSV AND MaLop = p_MaLop AND TrangThaiDangKy = 'ENROLLED';
    IF v_DaDangKy > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sinh vien da dang ky lop nay';
    END IF;

    SELECT COUNT(*) INTO v_SoDangKy
    FROM DangKyHoc
    WHERE MaLop = p_MaLop AND TrangThaiDangKy = 'ENROLLED';

    IF v_SoDangKy >= v_SiSoToiDa THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lop hoc phan da day (capacity reached)';
    END IF;

    INSERT INTO DangKyHoc (MaSV, MaLop, TrangThaiDangKy)
    VALUES (p_MaSV, p_MaLop, 'ENROLLED');

    COMMIT;
END //
DELIMITER ;

-- Test thành công:
-- CALL sp_DangKyHoc('SV05', 'LHP02');
-- Test thất bại (lớp LHP01 đã đầy 3/3 theo seed data):
-- CALL sp_DangKyHoc('SV06', 'LHP01');
-- Test thất bại (sinh viên không tồn tại):
-- CALL sp_DangKyHoc('SV_KHONG_TON_TAI', 'LHP02');

-- ---------------------------------------------------------------------
-- PROCEDURE 2: sp_HuyDangKy
-- Nhu cầu nghiệp vụ: hủy đăng ký hợp lệ (chuyển trạng thái CANCELLED)
-- thay vì DELETE để giữ lịch sử cho audit trigger (06_triggers_events.sql).
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_HuyDangKy;
DELIMITER //
CREATE PROCEDURE sp_HuyDangKy(
    IN p_MaSV  VARCHAR(10),
    IN p_MaLop VARCHAR(10)
)
BEGIN
    DECLARE v_TonTai INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_TonTai
    FROM DangKyHoc
    WHERE MaSV = p_MaSV AND MaLop = p_MaLop AND TrangThaiDangKy = 'ENROLLED';

    IF v_TonTai = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Khong tim thay dang ky dang ENROLLED de huy';
    END IF;

    UPDATE DangKyHoc
    SET TrangThaiDangKy = 'CANCELLED'
    WHERE MaSV = p_MaSV AND MaLop = p_MaLop;

    COMMIT;
END //
DELIMITER ;

-- Test thành công:
-- CALL sp_HuyDangKy('SV02', 'LHP01');
-- Test thất bại (đã hủy trước đó, gọi lại lần 2):
-- CALL sp_HuyDangKy('SV02', 'LHP01');

-- Hết 05_routines.sql
