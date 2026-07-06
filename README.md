# Hệ thống Quản lý Đăng ký Học phần — README

## 1. Yêu cầu môi trường

- MySQL 8.0+ (dùng CTE, CHECK constraint, ROLE — cần MySQL 8)
- Storage engine: InnoDB, charset utf8mb4
- Chỉ chạy trên môi trường **local/lab**, không dùng trên server dùng chung

## 2. Thứ tự chạy script (bắt buộc theo đúng thứ tự)

```bash
mysql -u root -p < 01_schema.sql
mysql -u root -p < 02_seed_data.sql
mysql -u root -p < 04_views.sql
mysql -u root -p < 05_routines.sql
mysql -u root -p < 06_triggers_events.sql
mysql -u root -p < 07_indexes_explain.sql
mysql -u root -p < 03_queries.sql
mysql -u root -p < 09_tests.sql
```

Lý do thứ tự: `04_views.sql` cần bảng đã có dữ liệu để test SELECT có ý
nghĩa; `03_queries.sql` (Q08) gọi `View_SiSoLop` và `fn_SoChoConLai` nên
phải chạy **sau** `04_views.sql` và `05_routines.sql`.

Phần phân quyền/backup trong `08_admin_backup.md` chạy tay theo từng
bước (không phải file .sql tự động) — xem hướng dẫn chi tiết trong file.

## 3. Credentials demo (chỉ dùng cho local lab)

| User | Mật khẩu (placeholder) | Quyền |
|---|---|---|
| `baocao_dangky`@`localhost` | `ChangeThisLocalLabPassword!` | SELECT toàn schema (reporting) |
| `app_dangky`@`localhost` | `ChangeThisLocalLabPassword2!` | EXECUTE 2 procedure + SELECT 2 view |

**Không dùng các mật khẩu này ở môi trường thật.** Đổi ngay khi triển khai
ngoài lab.

## 4. Kiểm thử nhanh sau khi cài đặt

```sql
USE quanly_dangky_hocphan;
SELECT * FROM View_SiSoLop;
CALL sp_DangKyHoc('SV05', 'LHP02');
SELECT fn_SoChoConLai('LHP01');
```

Xem đầy đủ các test case (positive/negative) trong `09_tests.sql`.

## 5. Dọn dẹp / reset môi trường

```sql
DROP DATABASE IF EXISTS quanly_dangky_hocphan;
DROP USER IF EXISTS 'baocao_dangky'@'localhost';
DROP USER IF EXISTS 'app_dangky'@'localhost';
DROP ROLE IF EXISTS 'role_baocao_dangky';
```

Sau đó chạy lại từ bước 2 để có môi trường sạch.

## 6. Danh sách file trong gói nộp

| File | Nội dung |
|---|---|
| `README.md` | File này |
| `report.docx` | Báo cáo đầy đủ theo cấu trúc 9 chương |
| `erd.png` | Sơ đồ ERD bản final |
| `01_schema.sql` | CREATE DATABASE/TABLE, constraints, base indexes |
| `02_seed_data.sql` | Dữ liệu mẫu |
| `03_queries.sql` | 8 truy vấn nghiệp vụ Q01–Q08 |
| `04_views.sql` | 2 view + test SELECT |
| `05_routines.sql` | 2 procedure + 1 function + test CALL |
| `06_triggers_events.sql` | Trigger audit + event (disabled) |
| `07_indexes_explain.sql` | Index + SHOW INDEX + EXPLAIN |
| `08_admin_backup.md` | Phân quyền, backup/restore runbook |
| `09_tests.sql` | Positive/negative test cases |
