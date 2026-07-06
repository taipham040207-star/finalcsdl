-- =====================================================================
-- 01_schema.sql
-- Hệ thống Quản lý Đăng ký Học phần (Course Registration System)
-- MySQL 8+ | InnoDB | utf8mb4
-- Chạy từ database rỗng: mysql -u root -p < 01_schema.sql
-- =====================================================================

DROP DATABASE IF EXISTS quanly_dangky_hocphan;
CREATE DATABASE quanly_dangky_hocphan
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE quanly_dangky_hocphan;

-- ---------------------------------------------------------------------
-- 1. Khoa (Department)
-- ---------------------------------------------------------------------
CREATE TABLE Khoa (
    MaKhoa      VARCHAR(10)  NOT NULL,
    TenKhoa     VARCHAR(100) NOT NULL,
    PRIMARY KEY (MaKhoa)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 2. GiangVien (Teacher)
-- ---------------------------------------------------------------------
CREATE TABLE GiangVien (
    MaGV        VARCHAR(10)  NOT NULL,
    HoTen       VARCHAR(100) NOT NULL,
    MaKhoa      VARCHAR(10)  NOT NULL,
    PRIMARY KEY (MaGV),
    CONSTRAINT fk_giangvien_khoa FOREIGN KEY (MaKhoa)
        REFERENCES Khoa(MaKhoa)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 3. SinhVien (Student)
--    CH-note: Email UNIQUE bổ sung cuối kỳ để làm khóa dự tuyển (AK)
--    và phục vụ test constraint (Q.10 checklist).
-- ---------------------------------------------------------------------
CREATE TABLE SinhVien (
    MaSV        VARCHAR(10)  NOT NULL,
    HoTen       VARCHAR(100) NOT NULL,
    NgaySinh    DATE         NULL,
    GioiTinh    ENUM('Nam','Nu') NOT NULL DEFAULT 'Nam',
    Email       VARCHAR(120) NOT NULL,
    MaKhoa      VARCHAR(10)  NOT NULL,
    PRIMARY KEY (MaSV),
    UNIQUE KEY uq_sinhvien_email (Email),
    CONSTRAINT fk_sinhvien_khoa FOREIGN KEY (MaKhoa)
        REFERENCES Khoa(MaKhoa)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 4. MonHoc (Course)
-- ---------------------------------------------------------------------
CREATE TABLE MonHoc (
    MaMon       VARCHAR(10)  NOT NULL,
    TenMon      VARCHAR(100) NOT NULL,
    SoTinChi    INT          NOT NULL,
    PRIMARY KEY (MaMon),
    CONSTRAINT chk_monhoc_tinchi CHECK (SoTinChi > 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 5. LopHocPhan (Section)
-- ---------------------------------------------------------------------
CREATE TABLE LopHocPhan (
    MaLop       VARCHAR(10) NOT NULL,
    MaMon       VARCHAR(10) NOT NULL,
    MaGV        VARCHAR(10) NOT NULL,
    HocKy       TINYINT     NOT NULL,
    NamHoc      YEAR        NOT NULL,
    SiSoToiDa   INT         NOT NULL DEFAULT 60,
    PRIMARY KEY (MaLop),
    CONSTRAINT fk_lophocphan_monhoc FOREIGN KEY (MaMon)
        REFERENCES MonHoc(MaMon) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_lophocphan_giangvien FOREIGN KEY (MaGV)
        REFERENCES GiangVien(MaGV) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_lophocphan_siso CHECK (SiSoToiDa > 0),
    CONSTRAINT chk_lophocphan_hocky CHECK (HocKy BETWEEN 1 AND 3)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 6. DangKyHoc (Enrollment)
--    CH01: bổ sung TrangThaiDangKy để phân biệt ENROLLED/CANCELLED/COMPLETED
--    CH04: bổ sung CHECK điểm 0-10
-- ---------------------------------------------------------------------
CREATE TABLE DangKyHoc (
    MaSV             VARCHAR(10) NOT NULL,
    MaLop            VARCHAR(10) NOT NULL,
    TrangThaiDangKy  ENUM('ENROLLED','CANCELLED','COMPLETED')
                     NOT NULL DEFAULT 'ENROLLED',
    ThoiGianDangKy   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    DiemGiuaKy       DECIMAL(4,2) NULL,
    DiemCuoiKy       DECIMAL(4,2) NULL,
    PRIMARY KEY (MaSV, MaLop),
    CONSTRAINT fk_dangkyhoc_sinhvien FOREIGN KEY (MaSV)
        REFERENCES SinhVien(MaSV) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_dangkyhoc_lophocphan FOREIGN KEY (MaLop)
        REFERENCES LopHocPhan(MaLop) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_dangkyhoc_diemgk CHECK (DiemGiuaKy IS NULL OR DiemGiuaKy BETWEEN 0 AND 10),
    CONSTRAINT chk_dangkyhoc_diemck CHECK (DiemCuoiKy IS NULL OR DiemCuoiKy BETWEEN 0 AND 10)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 7. DangKyHoc_NhatKy (Enrollment audit log)
--    CH02: bảng mới phục vụ trigger audit (mục 6 báo cáo)
-- ---------------------------------------------------------------------
CREATE TABLE DangKyHoc_NhatKy (
    MaNhatKy        BIGINT AUTO_INCREMENT NOT NULL,
    MaSV            VARCHAR(10) NOT NULL,
    MaLop           VARCHAR(10) NOT NULL,
    TrangThaiCu     VARCHAR(20) NULL,
    TrangThaiMoi    VARCHAR(20) NULL,
    DiemCuoiKyCu    DECIMAL(4,2) NULL,
    DiemCuoiKyMoi   DECIMAL(4,2) NULL,
    NguoiThayDoi    VARCHAR(100) NULL,
    ThoiGianThayDoi DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (MaNhatKy)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 8. HocBong (Scholarship) & CT_HocBong (Scholarship detail)
-- ---------------------------------------------------------------------
CREATE TABLE HocBong (
    MaHB        VARCHAR(10)  NOT NULL,
    TenHB       VARCHAR(100) NOT NULL,
    GiaTri      DECIMAL(12,0) NOT NULL,
    DieuKienDiemToiThieu DECIMAL(4,2) NOT NULL,
    PRIMARY KEY (MaHB)
) ENGINE=InnoDB;

CREATE TABLE CT_HocBong (
    MaSV        VARCHAR(10) NOT NULL,
    MaHB        VARCHAR(10) NOT NULL,
    NamHoc      YEAR NOT NULL,
    HocKy       TINYINT NOT NULL,
    PRIMARY KEY (MaSV, MaHB, NamHoc, HocKy),
    CONSTRAINT fk_cthocbong_sinhvien FOREIGN KEY (MaSV) REFERENCES SinhVien(MaSV),
    CONSTRAINT fk_cthocbong_hocbong FOREIGN KEY (MaHB) REFERENCES HocBong(MaHB)
) ENGINE=InnoDB;

-- Hết 01_schema.sql
