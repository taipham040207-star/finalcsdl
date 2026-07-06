# 08_admin_backup.md
## Administration, phân quyền và Backup/Restore (local/lab only)

> Toàn bộ thao tác dưới đây chỉ thực hiện trên MySQL local/lab. Không dùng
> root account cho application demo, không tạo `'user'@'%'` nếu không có
> lý do và network controls, không commit mật khẩu thật lên Git/report.

## 1. Least privilege — Role & User cho reporting

Ứng dụng/báo cáo chỉ cần **đọc** dữ liệu (SELECT), không cần quyền
DDL/DML trực tiếp — mọi ghi dữ liệu nghiệp vụ đi qua stored procedure.

```sql
CREATE ROLE IF NOT EXISTS 'role_baocao_dangky';

GRANT SELECT
    ON quanly_dangky_hocphan.*
    TO 'role_baocao_dangky';

CREATE USER IF NOT EXISTS 'baocao_dangky'@'localhost'
    IDENTIFIED BY 'ChangeThisLocalLabPassword!';

GRANT 'role_baocao_dangky' TO 'baocao_dangky'@'localhost';
SET DEFAULT ROLE 'role_baocao_dangky' TO 'baocao_dangky'@'localhost';

-- Ứng dụng đăng ký học phần (chỉ được EXECUTE 2 procedure nghiệp vụ,
-- không được ghi trực tiếp vào bảng DangKyHoc):
CREATE USER IF NOT EXISTS 'app_dangky'@'localhost'
    IDENTIFIED BY 'ChangeThisLocalLabPassword2!';

GRANT EXECUTE ON PROCEDURE quanly_dangky_hocphan.sp_DangKyHoc TO 'app_dangky'@'localhost';
GRANT EXECUTE ON PROCEDURE quanly_dangky_hocphan.sp_HuyDangKy TO 'app_dangky'@'localhost';
GRANT SELECT ON quanly_dangky_hocphan.View_SiSoLop TO 'app_dangky'@'localhost';
GRANT SELECT ON quanly_dangky_hocphan.View_BangDiem TO 'app_dangky'@'localhost';
```

## 2. Evidence — kiểm tra quyền đã cấp

```sql
SHOW GRANTS FOR 'baocao_dangky'@'localhost';
SHOW GRANTS FOR 'app_dangky'@'localhost';
SHOW CREATE USER 'app_dangky'@'localhost';
SHOW TABLES FROM quanly_dangky_hocphan;
SHOW CREATE TABLE quanly_dangky_hocphan.DangKyHoc;
SHOW INDEX FROM quanly_dangky_hocphan.DangKyHoc;
```

**Test giới hạn quyền (evidence bằng phản ví dụ)**

```sql
-- Đăng nhập bằng app_dangky rồi thử:
INSERT INTO DangKyHoc (MaSV, MaLop) VALUES ('SV05', 'LHP02');
-- Kỳ vọng: ERROR 1142 (42000): INSERT command denied — vì app_dangky
-- chỉ có EXECUTE trên 2 procedure, không có INSERT trực tiếp trên bảng.
```

## 3. Backup

```bash
# Chạy trong terminal; mật khẩu được hỏi tương tác, KHÔNG hard-code
mysqldump -u root -p \
  --routines --triggers --events \
  quanly_dangky_hocphan > quanly_dangky_hocphan_20260704.sql
```

- Tên file bao gồm ngày sao lưu (YYYYMMDD) để dễ quản lý version.
- Phạm vi backup: toàn bộ schema + routines + triggers + events (đã DISABLE).
- File dump có thể chứa dữ liệu nghiệp vụ thật → lưu ở nơi có kiểm soát
  truy cập, không đẩy lên repository công khai.

## 4. Restore (vào schema test riêng, không đè lên schema gốc)

```bash
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS quanly_dangky_hocphan_restore_test
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

mysql -u root -p quanly_dangky_hocphan_restore_test < quanly_dangky_hocphan_20260704.sql
```

**Kiểm tra sau khi restore**

```sql
SELECT TABLE_NAME, TABLE_ROWS
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'quanly_dangky_hocphan_restore_test';
-- So sánh số bảng và số dòng ước lượng với schema gốc.
```

## 5. Security notes

- Không commit mật khẩu thật vào Git hoặc report; các mật khẩu trong tài
  liệu này chỉ là placeholder cho môi trường lab.
- Không bật `EVENT SCHEDULER` toàn cục chỉ để demo `ev_xoa_nhatky_cu`;
  event được tạo ở trạng thái `DISABLE` theo mặc định.
- Không dùng `root` cho ứng dụng; mỗi vai trò chỉ có quyền tối thiểu cần
  thiết (xem mục 1).
