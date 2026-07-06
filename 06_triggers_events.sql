-- =====================================================================
-- 06_triggers_events.sql
-- Trigger audit + Event cleanup (tạo ở trạng thái DISABLE cho lab an toàn)
-- Chạy sau 01_schema.sql, 02_seed_data.sql
-- =====================================================================
USE quanly_dangky_hocphan;

-- ---------------------------------------------------------------------
-- TRIGGER: trg_au_dangkyhoc_audit
-- Timing/event : AFTER UPDATE trên DangKyHoc
-- Use case     : Audit khi TrangThaiDangKy hoặc DiemCuoiKy thay đổi
-- OLD/NEW      : so sánh OLD.* với NEW.* bằng <=> (an toàn với NULL)
-- Side effect  : chỉ INSERT thêm 1 dòng vào DangKyHoc_NhatKy, không
--                rollback nghiệp vụ chính; không sửa bảng DangKyHoc.
-- ---------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_au_dangkyhoc_audit;
DELIMITER //
CREATE TRIGGER trg_au_dangkyhoc_audit
AFTER UPDATE ON DangKyHoc
FOR EACH ROW
BEGIN
    IF NOT (OLD.TrangThaiDangKy <=> NEW.TrangThaiDangKy)
       OR NOT (OLD.DiemCuoiKy <=> NEW.DiemCuoiKy) THEN
        INSERT INTO DangKyHoc_NhatKy (
            MaSV, MaLop, TrangThaiCu, TrangThaiMoi,
            DiemCuoiKyCu, DiemCuoiKyMoi, NguoiThayDoi
        )
        VALUES (
            NEW.MaSV, NEW.MaLop, OLD.TrangThaiDangKy, NEW.TrangThaiDangKy,
            OLD.DiemCuoiKy, NEW.DiemCuoiKy, CURRENT_USER()
        );
    END IF;
END //
DELIMITER ;

-- Test: cập nhật điểm cuối kỳ rồi kiểm tra bảng audit có dòng mới
-- UPDATE DangKyHoc SET DiemCuoiKy = 9.0 WHERE MaSV='SV03' AND MaLop='LHP01';
-- SELECT * FROM DangKyHoc_NhatKy ORDER BY MaNhatKy DESC LIMIT 5;
-- Test no-op: UPDATE cùng giá trị cũ -> KHÔNG sinh thêm dòng audit
-- UPDATE DangKyHoc SET DiemCuoiKy = 9.0 WHERE MaSV='SV03' AND MaLop='LHP01';

-- ---------------------------------------------------------------------
-- EVENT: ev_xoa_nhatky_cu
-- Use case  : Dọn log audit cũ hơn 180 ngày để giảm dung lượng theo thời gian
-- An toàn   : Tạo với DISABLE để không tự chạy trên môi trường lab/chung;
--             chỉ ENABLE khi có nhu cầu thật và Event Scheduler được duyệt.
-- ---------------------------------------------------------------------
DROP EVENT IF EXISTS ev_xoa_nhatky_cu;
CREATE EVENT ev_xoa_nhatky_cu
ON SCHEDULE EVERY 1 DAY
STARTS CURRENT_TIMESTAMP + INTERVAL 1 DAY
ON COMPLETION PRESERVE
DISABLE
DO
    DELETE FROM DangKyHoc_NhatKy
    WHERE ThoiGianThayDoi < CURRENT_TIMESTAMP - INTERVAL 180 DAY;

-- Kiểm tra trạng thái event (phải là DISABLED theo mặc định):
-- SHOW EVENTS FROM quanly_dangky_hocphan;

-- Hết 06_triggers_events.sql
