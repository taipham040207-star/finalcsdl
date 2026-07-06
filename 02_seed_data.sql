-- =====================================================================
-- 02_seed_data.sql
-- Dữ liệu mẫu đủ để kiểm thử query/view/routine/trigger/index
-- Chạy sau 01_schema.sql
-- =====================================================================
USE quanly_dangky_hocphan;

INSERT INTO Khoa (MaKhoa, TenKhoa) VALUES
('K01', 'Công nghệ thông tin'),
('K02', 'Kinh tế'),
('K03', 'Ngoại ngữ');

INSERT INTO GiangVien (MaGV, HoTen, MaKhoa) VALUES
('GV01', 'Nguyen Van A', 'K01'),
('GV02', 'Tran Thi B',  'K01'),
('GV03', 'Le Van C',    'K02'),
('GV04', 'Pham Thi D',  'K03');

INSERT INTO SinhVien (MaSV, HoTen, NgaySinh, GioiTinh, Email, MaKhoa) VALUES
('SV01', 'Vo Van An',    '2004-03-12', 'Nam', 'an.vo@example.edu.vn', 'K01'),
('SV02', 'Nguyen Thi Binh','2004-07-01','Nu',  'binh.nguyen@example.edu.vn', 'K01'),
('SV03', 'Tran Van Chinh','2003-11-23','Nam', 'chinh.tran@example.edu.vn', 'K01'),
('SV04', 'Le Thi Dung',  '2004-01-15', 'Nu',  'dung.le@example.edu.vn', 'K02'),
('SV05', 'Pham Van Em',  '2004-05-09', 'Nam', 'em.pham@example.edu.vn', 'K02'),
('SV06', 'Hoang Thi Phuong','2004-09-30','Nu', 'phuong.hoang@example.edu.vn', 'K03');

INSERT INTO MonHoc (MaMon, TenMon, SoTinChi) VALUES
('MH01', 'Co so du lieu', 3),
('MH02', 'Lap trinh Java', 4),
('MH03', 'Mang may tinh', 3),
('MH04', 'Kinh te vi mo', 3);

INSERT INTO LopHocPhan (MaLop, MaMon, MaGV, HocKy, NamHoc, SiSoToiDa) VALUES
('LHP01', 'MH01', 'GV01', 1, 2025, 3),   -- si so nho de test capacity full
('LHP02', 'MH02', 'GV02', 1, 2025, 60),
('LHP03', 'MH03', 'GV01', 1, 2025, 60),
('LHP04', 'MH04', 'GV03', 1, 2025, 60);

-- Đăng ký học phần (đủ trạng thái ENROLLED/CANCELLED/COMPLETED để test)
INSERT INTO DangKyHoc (MaSV, MaLop, TrangThaiDangKy, ThoiGianDangKy, DiemGiuaKy, DiemCuoiKy) VALUES
('SV01', 'LHP01', 'ENROLLED',  '2025-08-01 08:00:00', 8.0, 8.5),
('SV02', 'LHP01', 'ENROLLED',  '2025-08-01 09:00:00', 6.0, 4.0),
('SV03', 'LHP01', 'ENROLLED',  '2025-08-02 10:00:00', NULL, NULL),
('SV01', 'LHP02', 'COMPLETED', '2025-08-01 08:10:00', 9.0, 9.5),
('SV02', 'LHP03', 'CANCELLED', '2025-08-03 11:00:00', NULL, NULL),
('SV04', 'LHP04', 'ENROLLED',  '2025-08-04 08:30:00', 7.0, 7.5);

INSERT INTO HocBong (MaHB, TenHB, GiaTri, DieuKienDiemToiThieu) VALUES
('HB01', 'Hoc bong Xuat sac', 5000000, 8.5),
('HB02', 'Hoc bong Kinh khich hoc tap', 2000000, 7.0);

-- Hết 02_seed_data.sql
