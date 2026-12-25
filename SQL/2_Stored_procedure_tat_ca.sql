/* =====================================================================
   STORED PROCEDURE CHO TOÀN BỘ NGHIỆP VỤ - QUẢN LÝ PHÁT HÀNH BÁO CHÍ
   Chạy file này trên CSDL QL_BaoChi_TapChi đã có bảng + dữ liệu mẫu.
   Dùng CREATE OR ALTER nên chạy lại bao nhiêu lần cũng được, KHÔNG xoá dữ liệu.

   Quy ước:
     - SP thêm/sửa/xoá trả về 1 dòng (loi, ma):
         loi = ''  -> thành công, ma = mã bản ghi
         loi <> '' -> vi phạm nghiệp vụ, dữ liệu không đổi (API trả 400)
     - SP search: bảng tạm + ROW_NUMBER, trả thêm cột RecordCount (như mẫu)
     - Thứ tự khoá bảng thống nhất để không bị deadlock:
         dang_ky -> hoa_don -> thanh_toan -> so_bao -> lenh_in/phieu_giao -> tac_vu_nen -> nhat_ky_he_thong -> lich_su_phien_ban
     - @nguoi_thuc_hien: mã người đang đăng nhập, dùng để ghi nhat_ky_he_thong
   ===================================================================== */
USE QL_BaoChi_TapChi
GO
-- bắt buộc ON vì CSDL có cột tính toán và chỉ mục lọc
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* ===================== 0. DÙNG CHUNG ===================== */

-- 0.1 Ghép tiền tố + số thành mã: ('TC', 7) -> TC007 ; ('TC', 1234) -> TC1234
CREATE OR ALTER FUNCTION [dbo].[fn_tao_ma](@tien_to VARCHAR(10), @so INT)
RETURNS VARCHAR(50)
AS
BEGIN
    RETURN @tien_to + CASE WHEN @so < 1000 THEN RIGHT('000' + CAST(@so AS VARCHAR(10)), 3)
                           ELSE CAST(@so AS VARCHAR(10)) END;
END;
GO

-- 0.2 Ghi nhật ký hệ thống (audit log) - chỉ được gọi từ SP khác
CREATE OR ALTER PROCEDURE [dbo].[sp_nhat_ky_ghi]
(
    @ma_nguoi_dung VARCHAR(50),
    @hanh_dong     NVARCHAR(50),
    @ten_bang      NVARCHAR(100),
    @ma_ban_ghi    VARCHAR(50),
    @du_lieu_cu    NVARCHAR(MAX) = NULL,
    @du_lieu_moi   NVARCHAR(MAX) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n INT;
    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_nhat_ky, 3, 20) AS INT)), 0) + 1
    FROM nhat_ky_he_thong WITH (UPDLOCK, HOLDLOCK) WHERE ma_nhat_ky LIKE 'NK%';

    INSERT INTO nhat_ky_he_thong (ma_nhat_ky, ma_nguoi_dung, hanh_dong, ten_bang, ma_ban_ghi, du_lieu_cu, du_lieu_moi)
    VALUES (dbo.fn_tao_ma('NK', @n), @ma_nguoi_dung, @hanh_dong, @ten_bang, @ma_ban_ghi, @du_lieu_cu, @du_lieu_moi);
END;
GO

-- 0.3 Lưu phiên bản (versioning) cho goi_dang_ky / dang_ky / hoa_don - chỉ được gọi từ SP khác
CREATE OR ALTER PROCEDURE [dbo].[sp_phien_ban_ghi]
(
    @ten_bang       NVARCHAR(100),
    @ma_ban_ghi     VARCHAR(50),
    @nguoi_thay_doi VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n INT, @phien_ban INT, @json NVARCHAR(MAX);

    IF @ten_bang = N'goi_dang_ky'
        SET @json = (SELECT ten_goi, so_thang, gia_goc, phan_tram_chiet_khau, trang_thai, da_xoa
                     FROM goi_dang_ky WHERE ma_goi = @ma_ban_ghi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    IF @ten_bang = N'dang_ky'
        SET @json = (SELECT ma_goi, so_thang, gia_tien, ngay_bat_dau, ngay_ket_thuc, trang_thai, ly_do_huy
                     FROM dang_ky WHERE ma_dang_ky = @ma_ban_ghi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    IF @ten_bang = N'hoa_don'
        SET @json = (SELECT tong_tien, giam_gia, trang_thai, han_thanh_toan, ngay_thanh_toan
                     FROM hoa_don WHERE ma_hoa_don = @ma_ban_ghi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_phien_ban, 3, 20) AS INT)), 0) + 1
    FROM lich_su_phien_ban WITH (UPDLOCK, HOLDLOCK) WHERE ma_phien_ban LIKE 'PB%';
    SELECT @phien_ban = ISNULL(MAX(so_phien_ban), 0) + 1
    FROM lich_su_phien_ban WHERE ten_bang = @ten_bang AND ma_ban_ghi = @ma_ban_ghi;

    INSERT INTO lich_su_phien_ban (ma_phien_ban, ten_bang, ma_ban_ghi, so_phien_ban, du_lieu, nguoi_thay_doi)
    VALUES (dbo.fn_tao_ma('PB', @n), @ten_bang, @ma_ban_ghi, @phien_ban, @json, @nguoi_thay_doi);
END;
GO

-- 0.4 Đưa một tác vụ vào hàng đợi (tac_vu_nen) - chỉ được gọi từ SP khác
CREATE OR ALTER PROCEDURE [dbo].[sp_tac_vu_nen_them]
(
    @loai_tac_vu NVARCHAR(50),
    @du_lieu     NVARCHAR(MAX),
    @nguoi_tao   VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n INT;
    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_tac_vu, 3, 20) AS INT)), 0) + 1
    FROM tac_vu_nen WITH (UPDLOCK, HOLDLOCK) WHERE ma_tac_vu LIKE 'TV%';

    INSERT INTO tac_vu_nen (ma_tac_vu, loai_tac_vu, du_lieu, nguoi_tao)
    VALUES (dbo.fn_tao_ma('TV', @n), @loai_tac_vu, @du_lieu, @nguoi_tao);
END;
GO

/* ===================== 1. NGƯỜI DÙNG + TOKEN ===================== */
DROP PROCEDURE IF EXISTS [dbo].[sp_nguoi_dung_get_next_id]
GO

-- 1.1 Đăng nhập: mật khẩu đã băm SHA-256 HEX in hoa ở C#
CREATE OR ALTER PROCEDURE [dbo].[sp_nguoi_dung_dang_nhap]
(
    @tai_khoan VARCHAR(50),
    @mat_khau  VARCHAR(255)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ma VARCHAR(50), @trang_thai NVARCHAR(20);

    SELECT @ma = ma_nguoi_dung, @trang_thai = trang_thai
    FROM nguoi_dung
    WHERE tai_khoan = @tai_khoan AND mat_khau = @mat_khau AND da_xoa = 0;

    IF @ma IS NOT NULL AND @trang_thai = N'HoatDong'
    BEGIN
        BEGIN TRAN;
        UPDATE nguoi_dung SET lan_dang_nhap_cuoi = GETDATE() WHERE ma_nguoi_dung = @ma;
        EXEC sp_nhat_ky_ghi @ma, N'DangNhap', N'nguoi_dung', @ma;
        COMMIT;
    END;

    -- trả cả trạng thái để tầng Business báo "tài khoản bị khoá"
    SELECT ma_nguoi_dung, tai_khoan, email, ho_ten, so_dien_thoai, vai_tro,
           trang_thai, lan_dang_nhap_cuoi, ngay_tao, ngay_cap_nhat
    FROM nguoi_dung
    WHERE ma_nguoi_dung = @ma;
END;
GO

-- 1.2 Admin thêm người dùng (mã NDxxx do SP tự sinh)
CREATE OR ALTER PROCEDURE [dbo].[sp_nguoi_dung_create]
(
    @tai_khoan       VARCHAR(50),
    @mat_khau        VARCHAR(255),
    @email           VARCHAR(150),
    @ho_ten          NVARCHAR(100),
    @so_dien_thoai   VARCHAR(15),
    @vai_tro         VARCHAR(30),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n INT, @ma VARCHAR(50), @moi NVARCHAR(MAX);

    IF EXISTS (SELECT 1 FROM nguoi_dung WHERE tai_khoan = @tai_khoan)
    BEGIN SELECT N'Tài khoản đã tồn tại' AS loi, '' AS ma; RETURN; END;
    IF EXISTS (SELECT 1 FROM nguoi_dung WHERE email = @email)
    BEGIN SELECT N'Email đã được sử dụng' AS loi, '' AS ma; RETURN; END;
    IF @vai_tro NOT IN ('Admin', 'BienTapVien', 'DocGia')
    BEGIN SELECT N'Vai trò không hợp lệ (Admin / BienTapVien / DocGia)' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_nguoi_dung, 3, 20) AS INT)), 0) + 1
    FROM nguoi_dung WITH (UPDLOCK, HOLDLOCK) WHERE ma_nguoi_dung LIKE 'ND%';
    SET @ma = dbo.fn_tao_ma('ND', @n);

    INSERT INTO nguoi_dung (ma_nguoi_dung, tai_khoan, mat_khau, email, ho_ten, so_dien_thoai, vai_tro)
    VALUES (@ma, @tai_khoan, @mat_khau, @email, @ho_ten, @so_dien_thoai, @vai_tro);

    SET @moi = (SELECT tai_khoan, email, ho_ten, vai_tro FROM nguoi_dung WHERE ma_nguoi_dung = @ma FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Them', N'nguoi_dung', @ma, NULL, @moi;
    COMMIT;

    SELECT N'' AS loi, @ma AS ma;
END;
GO

-- 1.3 Độc giả tự đăng ký tài khoản: tạo nguoi_dung (vai trò DocGia) + doc_gia trong 1 transaction
CREATE OR ALTER PROCEDURE [dbo].[sp_nguoi_dung_dang_ky]
(
    @tai_khoan     VARCHAR(50),
    @mat_khau      VARCHAR(255),
    @email         VARCHAR(150),
    @ho_ten        NVARCHAR(100),
    @so_dien_thoai VARCHAR(15),
    @dia_chi       NVARCHAR(255)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n INT, @ma VARCHAR(50), @ma_doc_gia VARCHAR(50), @moi NVARCHAR(MAX);

    IF EXISTS (SELECT 1 FROM nguoi_dung WHERE tai_khoan = @tai_khoan)
    BEGIN SELECT N'Tài khoản đã tồn tại' AS loi, '' AS ma; RETURN; END;
    IF EXISTS (SELECT 1 FROM nguoi_dung WHERE email = @email)
    BEGIN SELECT N'Email đã được sử dụng' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_nguoi_dung, 3, 20) AS INT)), 0) + 1
    FROM nguoi_dung WITH (UPDLOCK, HOLDLOCK) WHERE ma_nguoi_dung LIKE 'ND%';
    SET @ma = dbo.fn_tao_ma('ND', @n);
    INSERT INTO nguoi_dung (ma_nguoi_dung, tai_khoan, mat_khau, email, ho_ten, so_dien_thoai, vai_tro)
    VALUES (@ma, @tai_khoan, @mat_khau, @email, @ho_ten, @so_dien_thoai, 'DocGia');

    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_doc_gia, 3, 20) AS INT)), 0) + 1
    FROM doc_gia WITH (UPDLOCK, HOLDLOCK) WHERE ma_doc_gia LIKE 'DG%';
    SET @ma_doc_gia = dbo.fn_tao_ma('DG', @n);
    INSERT INTO doc_gia (ma_doc_gia, ma_nguoi_dung, ho_ten, email, so_dien_thoai, dia_chi)
    VALUES (@ma_doc_gia, @ma, @ho_ten, @email, @so_dien_thoai, @dia_chi);

    SET @moi = (SELECT tai_khoan, email, ho_ten, vai_tro FROM nguoi_dung WHERE ma_nguoi_dung = @ma FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @ma, N'DangKyTaiKhoan', N'nguoi_dung', @ma, NULL, @moi;
    COMMIT;

    SELECT N'' AS loi, @ma AS ma;
END;
GO

-- 1.4 Sửa người dùng (không đổi tài khoản, mật khẩu ở đây)
CREATE OR ALTER PROCEDURE [dbo].[sp_nguoi_dung_update]
(
    @ma_nguoi_dung   VARCHAR(50),
    @email           VARCHAR(150),
    @ho_ten          NVARCHAR(100),
    @so_dien_thoai   VARCHAR(15),
    @vai_tro         VARCHAR(30),
    @trang_thai      NVARCHAR(20),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cu NVARCHAR(MAX), @moi NVARCHAR(MAX);

    IF NOT EXISTS (SELECT 1 FROM nguoi_dung WHERE ma_nguoi_dung = @ma_nguoi_dung AND da_xoa = 0)
    BEGIN SELECT N'Không tìm thấy người dùng' AS loi, '' AS ma; RETURN; END;
    IF EXISTS (SELECT 1 FROM nguoi_dung WHERE email = @email AND ma_nguoi_dung <> @ma_nguoi_dung)
    BEGIN SELECT N'Email đã được sử dụng' AS loi, '' AS ma; RETURN; END;
    IF @vai_tro NOT IN ('Admin', 'BienTapVien', 'DocGia')
    BEGIN SELECT N'Vai trò không hợp lệ (Admin / BienTapVien / DocGia)' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai NOT IN (N'HoatDong', N'Khoa')
    BEGIN SELECT N'Trạng thái không hợp lệ (HoatDong / Khoa)' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    SET @cu = (SELECT email, ho_ten, so_dien_thoai, vai_tro, trang_thai FROM nguoi_dung WHERE ma_nguoi_dung = @ma_nguoi_dung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    UPDATE nguoi_dung
    SET email = @email, ho_ten = @ho_ten, so_dien_thoai = @so_dien_thoai,
        vai_tro = @vai_tro, trang_thai = @trang_thai, ngay_cap_nhat = GETDATE()
    WHERE ma_nguoi_dung = @ma_nguoi_dung;
    SET @moi = (SELECT email, ho_ten, so_dien_thoai, vai_tro, trang_thai FROM nguoi_dung WHERE ma_nguoi_dung = @ma_nguoi_dung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    -- khoá tài khoản thì thu hồi luôn các refresh token đang dùng
    IF @trang_thai = N'Khoa'
        UPDATE token_lam_moi SET thu_hoi_luc = GETDATE()
        WHERE ma_nguoi_dung = @ma_nguoi_dung AND thu_hoi_luc IS NULL;

    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Sua', N'nguoi_dung', @ma_nguoi_dung, @cu, @moi;
    COMMIT;
    SELECT N'' AS loi, @ma_nguoi_dung AS ma;
END;
GO

-- 1.5 Xoá mềm người dùng
CREATE OR ALTER PROCEDURE [dbo].[sp_nguoi_dung_delete]
(
    @ma_nguoi_dung   VARCHAR(50),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM nguoi_dung WHERE ma_nguoi_dung = @ma_nguoi_dung AND da_xoa = 0)
    BEGIN SELECT N'Không tìm thấy người dùng' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    UPDATE nguoi_dung SET da_xoa = 1, ngay_cap_nhat = GETDATE() WHERE ma_nguoi_dung = @ma_nguoi_dung;
    UPDATE token_lam_moi SET thu_hoi_luc = GETDATE() WHERE ma_nguoi_dung = @ma_nguoi_dung AND thu_hoi_luc IS NULL;
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Xoa', N'nguoi_dung', @ma_nguoi_dung;
    COMMIT;
    SELECT N'' AS loi, @ma_nguoi_dung AS ma;
END;
GO

-- 1.6 Lấy theo mã (không trả mật khẩu, bỏ qua bản ghi đã xoá mềm)
CREATE OR ALTER PROCEDURE [dbo].[sp_nguoi_dung_get_by_id]
(
    @ma_nguoi_dung VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ma_nguoi_dung, tai_khoan, email, ho_ten, so_dien_thoai, vai_tro,
           trang_thai, lan_dang_nhap_cuoi, ngay_tao, ngay_cap_nhat
    FROM nguoi_dung
    WHERE ma_nguoi_dung = @ma_nguoi_dung AND da_xoa = 0;
END;
GO

-- 1.7 Tìm kiếm + lọc + sắp xếp + phân trang (@page_size = 0: lấy tất cả)
CREATE OR ALTER PROCEDURE [dbo].[sp_nguoi_dung_search]
(
    @page_index INT,
    @page_size  INT,
    @tu_khoa    NVARCHAR(100),
    @vai_tro    VARCHAR(30),
    @trang_thai NVARCHAR(20),
    @sap_xep    VARCHAR(30)
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SELECT @tu_khoa = ISNULL(@tu_khoa, N''), @vai_tro = ISNULL(@vai_tro, ''),
           @trang_thai = ISNULL(@trang_thai, N''), @sap_xep = ISNULL(@sap_xep, '');

    SELECT (ROW_NUMBER() OVER (ORDER BY
                CASE WHEN @sap_xep = 'ho_ten_asc'    THEN n.ho_ten   END ASC,
                CASE WHEN @sap_xep = 'ho_ten_desc'   THEN n.ho_ten   END DESC,
                CASE WHEN @sap_xep = 'ngay_tao_asc'  THEN n.ngay_tao END ASC,
                CASE WHEN @sap_xep = 'ngay_tao_desc' THEN n.ngay_tao END DESC,
                n.ma_nguoi_dung ASC)) AS RowNumber,
           n.ma_nguoi_dung, n.tai_khoan, n.email, n.ho_ten, n.so_dien_thoai,
           n.vai_tro, n.trang_thai, n.lan_dang_nhap_cuoi, n.ngay_tao, n.ngay_cap_nhat
    INTO #Results
    FROM nguoi_dung AS n
    WHERE n.da_xoa = 0
      AND (@tu_khoa = N'' OR n.ho_ten LIKE N'%' + @tu_khoa + N'%'
                          OR n.tai_khoan LIKE N'%' + @tu_khoa + N'%'
                          OR n.email LIKE N'%' + @tu_khoa + N'%')
      AND (@vai_tro = '' OR n.vai_tro = @vai_tro)
      AND (@trang_thai = N'' OR n.trang_thai = @trang_thai);

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

-- 1.8 Đổi mật khẩu (người dùng tự đổi, phải đúng mật khẩu cũ)
CREATE OR ALTER PROCEDURE [dbo].[sp_nguoi_dung_doi_mat_khau]
(
    @ma_nguoi_dung VARCHAR(50),
    @mat_khau_cu   VARCHAR(255),
    @mat_khau_moi  VARCHAR(255)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM nguoi_dung WHERE ma_nguoi_dung = @ma_nguoi_dung AND mat_khau = @mat_khau_cu AND da_xoa = 0)
    BEGIN SELECT N'Mật khẩu cũ không đúng' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    UPDATE nguoi_dung SET mat_khau = @mat_khau_moi, ngay_cap_nhat = GETDATE() WHERE ma_nguoi_dung = @ma_nguoi_dung;
    -- đổi mật khẩu thì các thiết bị khác phải đăng nhập lại
    UPDATE token_lam_moi SET thu_hoi_luc = GETDATE() WHERE ma_nguoi_dung = @ma_nguoi_dung AND thu_hoi_luc IS NULL;
    EXEC sp_nhat_ky_ghi @ma_nguoi_dung, N'DoiMatKhau', N'nguoi_dung', @ma_nguoi_dung;
    COMMIT;
    SELECT N'' AS loi, @ma_nguoi_dung AS ma;
END;
GO

-- 1.9 Quên mật khẩu: tạo token đặt lại (CSDL chỉ lưu bản băm). Email không tồn tại -> trả 0 dòng
CREATE OR ALTER PROCEDURE [dbo].[sp_token_dat_lai_mat_khau_create]
(
    @email       VARCHAR(150),
    @token       VARCHAR(255),
    @het_han_luc DATETIME
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ma_nguoi_dung VARCHAR(50), @n INT;
    SELECT @ma_nguoi_dung = ma_nguoi_dung FROM nguoi_dung
    WHERE email = @email AND da_xoa = 0 AND trang_thai = N'HoatDong';

    IF @ma_nguoi_dung IS NOT NULL
    BEGIN
        BEGIN TRAN;
        -- yêu cầu mới làm các liên kết cũ hết hiệu lực
        UPDATE token_dat_lai_mat_khau SET da_su_dung = 1 WHERE ma_nguoi_dung = @ma_nguoi_dung AND da_su_dung = 0;
        SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_token, 3, 20) AS INT)), 0) + 1
        FROM token_dat_lai_mat_khau WITH (UPDLOCK, HOLDLOCK) WHERE ma_token LIKE 'TK%';
        INSERT INTO token_dat_lai_mat_khau (ma_token, ma_nguoi_dung, token, het_han_luc)
        VALUES (dbo.fn_tao_ma('TK', @n), @ma_nguoi_dung, @token, @het_han_luc);
        COMMIT;
    END;

    SELECT n.ma_nguoi_dung, n.tai_khoan, n.email, n.ho_ten
    FROM nguoi_dung AS n WHERE n.ma_nguoi_dung = @ma_nguoi_dung;
END;
GO

-- 1.10 Đặt lại mật khẩu bằng token nhận qua email (dùng 1 lần, có hạn)
CREATE OR ALTER PROCEDURE [dbo].[sp_nguoi_dung_dat_lai_mat_khau]
(
    @token        VARCHAR(255),
    @mat_khau_moi VARCHAR(255)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ma_nguoi_dung VARCHAR(50);

    BEGIN TRAN;
    SELECT @ma_nguoi_dung = ma_nguoi_dung
    FROM token_dat_lai_mat_khau WITH (UPDLOCK, HOLDLOCK)
    WHERE token = @token AND da_su_dung = 0 AND het_han_luc > GETDATE();

    IF @ma_nguoi_dung IS NULL
    BEGIN
        ROLLBACK;
        SELECT N'Liên kết đặt lại mật khẩu không hợp lệ hoặc đã hết hạn' AS loi, '' AS ma; RETURN;
    END;

    UPDATE token_dat_lai_mat_khau SET da_su_dung = 1 WHERE token = @token;
    UPDATE nguoi_dung SET mat_khau = @mat_khau_moi, ngay_cap_nhat = GETDATE() WHERE ma_nguoi_dung = @ma_nguoi_dung;
    UPDATE token_lam_moi SET thu_hoi_luc = GETDATE() WHERE ma_nguoi_dung = @ma_nguoi_dung AND thu_hoi_luc IS NULL;
    EXEC sp_nhat_ky_ghi @ma_nguoi_dung, N'DatLaiMatKhau', N'nguoi_dung', @ma_nguoi_dung;
    COMMIT;
    SELECT N'' AS loi, @ma_nguoi_dung AS ma;
END;
GO

-- 1.11 Lưu refresh token mới khi đăng nhập (cột token lưu bản băm SHA-256)
CREATE OR ALTER PROCEDURE [dbo].[sp_token_lam_moi_create]
(
    @ma_nguoi_dung VARCHAR(50),
    @token         VARCHAR(255),
    @het_han_luc   DATETIME
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n INT, @ma VARCHAR(50);
    BEGIN TRAN;
    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_token, 3, 20) AS INT)), 0) + 1
    FROM token_lam_moi WITH (UPDLOCK, HOLDLOCK) WHERE ma_token LIKE 'RT%';
    SET @ma = dbo.fn_tao_ma('RT', @n);
    INSERT INTO token_lam_moi (ma_token, ma_nguoi_dung, token, het_han_luc)
    VALUES (@ma, @ma_nguoi_dung, @token, @het_han_luc);
    COMMIT;
    SELECT N'' AS loi, @ma AS ma;
END;
GO

-- 1.12 Tra refresh token kèm thông tin người dùng (để cấp JWT mới)
CREATE OR ALTER PROCEDURE [dbo].[sp_token_lam_moi_get_by_token]
(
    @token VARCHAR(255)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT t.ma_token, t.ma_nguoi_dung, t.het_han_luc, t.thu_hoi_luc, t.ngay_tao,
           n.tai_khoan, n.ho_ten, n.vai_tro, n.trang_thai, n.da_xoa
    FROM token_lam_moi AS t
    JOIN nguoi_dung AS n ON n.ma_nguoi_dung = t.ma_nguoi_dung
    WHERE t.token = @token;
END;
GO

-- 1.13 Đổi refresh token (xoay vòng): thu hồi token cũ + lưu token mới
CREATE OR ALTER PROCEDURE [dbo].[sp_token_lam_moi_doi]
(
    @token_cu    VARCHAR(255),
    @token_moi   VARCHAR(255),
    @het_han_luc DATETIME
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ma_nguoi_dung VARCHAR(50), @n INT, @ma VARCHAR(50);

    BEGIN TRAN;
    SELECT @ma_nguoi_dung = ma_nguoi_dung
    FROM token_lam_moi WITH (UPDLOCK, HOLDLOCK)
    WHERE token = @token_cu AND thu_hoi_luc IS NULL AND het_han_luc > GETDATE();
    IF @ma_nguoi_dung IS NULL
    BEGIN
        ROLLBACK;
        SELECT N'Refresh token không hợp lệ, đã hết hạn hoặc đã bị thu hồi' AS loi, '' AS ma; RETURN;
    END;

    UPDATE token_lam_moi SET thu_hoi_luc = GETDATE() WHERE token = @token_cu;
    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_token, 3, 20) AS INT)), 0) + 1
    FROM token_lam_moi WITH (UPDLOCK, HOLDLOCK) WHERE ma_token LIKE 'RT%';
    SET @ma = dbo.fn_tao_ma('RT', @n);
    INSERT INTO token_lam_moi (ma_token, ma_nguoi_dung, token, het_han_luc)
    VALUES (@ma, @ma_nguoi_dung, @token_moi, @het_han_luc);
    COMMIT;
    SELECT N'' AS loi, @ma AS ma;
END;
GO

-- 1.14 Thu hồi refresh token (đăng xuất) - chỉ thu hồi token của chính người đó
CREATE OR ALTER PROCEDURE [dbo].[sp_token_lam_moi_thu_hoi]
(
    @token         VARCHAR(255),
    @ma_nguoi_dung VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @so_dong INT;
    UPDATE token_lam_moi SET thu_hoi_luc = GETDATE()
    WHERE token = @token AND ma_nguoi_dung = @ma_nguoi_dung AND thu_hoi_luc IS NULL;
    SET @so_dong = @@ROWCOUNT;

    IF @so_dong = 0 SELECT N'Refresh token không hợp lệ hoặc đã bị thu hồi' AS loi, '' AS ma;
    ELSE            SELECT N'' AS loi, @ma_nguoi_dung AS ma;
END;
GO

/* ===================== 2. TẠP CHÍ ===================== */

CREATE OR ALTER PROCEDURE [dbo].[sp_tap_chi_create]
(
    @ten_tap_chi      NVARCHAR(200),
    @mo_ta            NVARCHAR(1000),
    @chu_ky_phat_hanh NVARCHAR(20),
    @gia_ban_le       DECIMAL(18, 0),
    @anh_bia          VARCHAR(300),
    @nguoi_thuc_hien  VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n INT, @ma VARCHAR(50), @moi NVARCHAR(MAX);

    IF @chu_ky_phat_hanh NOT IN (N'Tuan', N'NuaThang', N'Thang', N'Quy')
    BEGIN SELECT N'Chu kỳ phát hành không hợp lệ (Tuan / NuaThang / Thang / Quy)' AS loi, '' AS ma; RETURN; END;
    IF @gia_ban_le < 0
    BEGIN SELECT N'Giá bán lẻ không được âm' AS loi, '' AS ma; RETURN; END;
    IF EXISTS (SELECT 1 FROM tap_chi WHERE ten_tap_chi = @ten_tap_chi AND da_xoa = 0)
    BEGIN SELECT N'Tên tạp chí đã tồn tại' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_tap_chi, 3, 20) AS INT)), 0) + 1
    FROM tap_chi WITH (UPDLOCK, HOLDLOCK) WHERE ma_tap_chi LIKE 'TC%';
    SET @ma = dbo.fn_tao_ma('TC', @n);
    INSERT INTO tap_chi (ma_tap_chi, ten_tap_chi, mo_ta, chu_ky_phat_hanh, gia_ban_le, anh_bia)
    VALUES (@ma, @ten_tap_chi, @mo_ta, @chu_ky_phat_hanh, @gia_ban_le, @anh_bia);
    SET @moi = (SELECT ten_tap_chi, chu_ky_phat_hanh, gia_ban_le, trang_thai FROM tap_chi WHERE ma_tap_chi = @ma FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Them', N'tap_chi', @ma, NULL, @moi;
    COMMIT;
    SELECT N'' AS loi, @ma AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_tap_chi_update]
(
    @ma_tap_chi       VARCHAR(50),
    @ten_tap_chi      NVARCHAR(200),
    @mo_ta            NVARCHAR(1000),
    @chu_ky_phat_hanh NVARCHAR(20),
    @gia_ban_le       DECIMAL(18, 0),
    @anh_bia          VARCHAR(300),
    @trang_thai       NVARCHAR(20),
    @nguoi_thuc_hien  VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cu NVARCHAR(MAX), @moi NVARCHAR(MAX);

    IF NOT EXISTS (SELECT 1 FROM tap_chi WHERE ma_tap_chi = @ma_tap_chi AND da_xoa = 0)
    BEGIN SELECT N'Không tìm thấy tạp chí' AS loi, '' AS ma; RETURN; END;
    IF @chu_ky_phat_hanh NOT IN (N'Tuan', N'NuaThang', N'Thang', N'Quy')
    BEGIN SELECT N'Chu kỳ phát hành không hợp lệ (Tuan / NuaThang / Thang / Quy)' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai NOT IN (N'DangPhatHanh', N'NgungPhatHanh')
    BEGIN SELECT N'Trạng thái không hợp lệ (DangPhatHanh / NgungPhatHanh)' AS loi, '' AS ma; RETURN; END;
    IF @gia_ban_le < 0
    BEGIN SELECT N'Giá bán lẻ không được âm' AS loi, '' AS ma; RETURN; END;
    IF EXISTS (SELECT 1 FROM tap_chi WHERE ten_tap_chi = @ten_tap_chi AND ma_tap_chi <> @ma_tap_chi AND da_xoa = 0)
    BEGIN SELECT N'Tên tạp chí đã tồn tại' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    SET @cu = (SELECT ten_tap_chi, chu_ky_phat_hanh, gia_ban_le, trang_thai FROM tap_chi WHERE ma_tap_chi = @ma_tap_chi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    UPDATE tap_chi
    SET ten_tap_chi = @ten_tap_chi, mo_ta = @mo_ta, chu_ky_phat_hanh = @chu_ky_phat_hanh,
        gia_ban_le = @gia_ban_le, anh_bia = @anh_bia, trang_thai = @trang_thai, ngay_cap_nhat = GETDATE()
    WHERE ma_tap_chi = @ma_tap_chi;
    SET @moi = (SELECT ten_tap_chi, chu_ky_phat_hanh, gia_ban_le, trang_thai FROM tap_chi WHERE ma_tap_chi = @ma_tap_chi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Sua', N'tap_chi', @ma_tap_chi, @cu, @moi;
    COMMIT;
    SELECT N'' AS loi, @ma_tap_chi AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_tap_chi_delete]
(
    @ma_tap_chi      VARCHAR(50),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM tap_chi WHERE ma_tap_chi = @ma_tap_chi AND da_xoa = 0)
    BEGIN SELECT N'Không tìm thấy tạp chí' AS loi, '' AS ma; RETURN; END;
    IF EXISTS (SELECT 1 FROM dang_ky WHERE ma_tap_chi = @ma_tap_chi AND da_xoa = 0 AND trang_thai IN (N'ChoThanhToan', N'DangHieuLuc'))
    BEGIN SELECT N'Tạp chí còn đăng ký đang hiệu lực, không thể xoá. Hãy chuyển sang NgungPhatHanh' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    UPDATE tap_chi SET da_xoa = 1, ngay_cap_nhat = GETDATE() WHERE ma_tap_chi = @ma_tap_chi;
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Xoa', N'tap_chi', @ma_tap_chi;
    COMMIT;
    SELECT N'' AS loi, @ma_tap_chi AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_tap_chi_get_by_id]
(
    @ma_tap_chi VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT t.ma_tap_chi, t.ten_tap_chi, t.mo_ta, t.chu_ky_phat_hanh, t.gia_ban_le, t.anh_bia,
           t.trang_thai, t.ngay_tao, t.ngay_cap_nhat,
           (SELECT COUNT(*) FROM so_bao s WHERE s.ma_tap_chi = t.ma_tap_chi AND s.da_xoa = 0) AS tong_so_bao,
           (SELECT COUNT(*) FROM goi_dang_ky g WHERE g.ma_tap_chi = t.ma_tap_chi AND g.da_xoa = 0) AS tong_goi
    FROM tap_chi AS t
    WHERE t.ma_tap_chi = @ma_tap_chi AND t.da_xoa = 0;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_tap_chi_search]
(
    @page_index       INT,
    @page_size        INT,
    @tu_khoa          NVARCHAR(100),
    @chu_ky_phat_hanh NVARCHAR(20),
    @trang_thai       NVARCHAR(20),
    @sap_xep          VARCHAR(30)      -- ten_asc | ten_desc | gia_asc | gia_desc
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SELECT @tu_khoa = ISNULL(@tu_khoa, N''), @chu_ky_phat_hanh = ISNULL(@chu_ky_phat_hanh, N''),
           @trang_thai = ISNULL(@trang_thai, N''), @sap_xep = ISNULL(@sap_xep, '');

    SELECT (ROW_NUMBER() OVER (ORDER BY
                CASE WHEN @sap_xep = 'ten_asc'  THEN t.ten_tap_chi END ASC,
                CASE WHEN @sap_xep = 'ten_desc' THEN t.ten_tap_chi END DESC,
                CASE WHEN @sap_xep = 'gia_asc'  THEN t.gia_ban_le  END ASC,
                CASE WHEN @sap_xep = 'gia_desc' THEN t.gia_ban_le  END DESC,
                t.ma_tap_chi ASC)) AS RowNumber,
           t.ma_tap_chi, t.ten_tap_chi, t.mo_ta, t.chu_ky_phat_hanh, t.gia_ban_le, t.anh_bia,
           t.trang_thai, t.ngay_tao, t.ngay_cap_nhat
    INTO #Results
    FROM tap_chi AS t
    WHERE t.da_xoa = 0
      AND (@tu_khoa = N'' OR t.ten_tap_chi LIKE N'%' + @tu_khoa + N'%' OR t.ma_tap_chi LIKE N'%' + @tu_khoa + N'%')
      AND (@chu_ky_phat_hanh = N'' OR t.chu_ky_phat_hanh = @chu_ky_phat_hanh)
      AND (@trang_thai = N'' OR t.trang_thai = @trang_thai);

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

/* ===================== 3. SỐ BÁO =====================
   Nhap -> DaPhatHanh -> DaChotDanhSach -> DaIn -> HoanThanh */

CREATE OR ALTER PROCEDURE [dbo].[sp_so_bao_create]
(
    @ma_tap_chi      VARCHAR(50),
    @ten_so_bao      NVARCHAR(100),    -- bỏ trống: tự đặt "Số <so_ky>/<năm>"
    @so_ky           INT,
    @ngay_phat_hanh  DATE,
    @mo_ta           NVARCHAR(1000),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n INT, @ma VARCHAR(50), @moi NVARCHAR(MAX);

    IF NOT EXISTS (SELECT 1 FROM tap_chi WHERE ma_tap_chi = @ma_tap_chi AND da_xoa = 0 AND trang_thai = N'DangPhatHanh')
    BEGIN SELECT N'Tạp chí không tồn tại hoặc đã ngừng phát hành' AS loi, '' AS ma; RETURN; END;
    IF @so_ky <= 0
    BEGIN SELECT N'Số kỳ phải lớn hơn 0' AS loi, '' AS ma; RETURN; END;
    IF ISNULL(@ten_so_bao, N'') = N''
        SET @ten_so_bao = N'Số ' + CAST(@so_ky AS NVARCHAR(10)) + N'/' + CAST(YEAR(@ngay_phat_hanh) AS NVARCHAR(4));
    IF EXISTS (SELECT 1 FROM so_bao WHERE ma_tap_chi = @ma_tap_chi AND ten_so_bao = @ten_so_bao)
    BEGIN SELECT N'Tạp chí này đã có ' + @ten_so_bao AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_so_bao, 3, 20) AS INT)), 0) + 1
    FROM so_bao WITH (UPDLOCK, HOLDLOCK) WHERE ma_so_bao LIKE 'SB%';
    SET @ma = dbo.fn_tao_ma('SB', @n);
    INSERT INTO so_bao (ma_so_bao, ma_tap_chi, ten_so_bao, so_ky, ngay_phat_hanh, mo_ta)
    VALUES (@ma, @ma_tap_chi, @ten_so_bao, @so_ky, @ngay_phat_hanh, @mo_ta);
    SET @moi = (SELECT ma_tap_chi, ten_so_bao, so_ky, ngay_phat_hanh, trang_thai FROM so_bao WHERE ma_so_bao = @ma FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Them', N'so_bao', @ma, NULL, @moi;
    COMMIT;
    SELECT N'' AS loi, @ma AS ma;
END;
GO

-- Chỉ sửa được khi còn là bản nháp
CREATE OR ALTER PROCEDURE [dbo].[sp_so_bao_update]
(
    @ma_so_bao       VARCHAR(50),
    @ten_so_bao      NVARCHAR(100),
    @so_ky           INT,
    @ngay_phat_hanh  DATE,
    @mo_ta           NVARCHAR(1000),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ma_tap_chi VARCHAR(50), @trang_thai NVARCHAR(20), @cu NVARCHAR(MAX), @moi NVARCHAR(MAX);
    SELECT @ma_tap_chi = ma_tap_chi, @trang_thai = trang_thai FROM so_bao WHERE ma_so_bao = @ma_so_bao AND da_xoa = 0;

    IF @ma_tap_chi IS NULL
    BEGIN SELECT N'Không tìm thấy số báo' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai <> N'Nhap'
    BEGIN SELECT N'Chỉ sửa được số báo ở trạng thái Nháp' AS loi, '' AS ma; RETURN; END;
    IF @so_ky <= 0
    BEGIN SELECT N'Số kỳ phải lớn hơn 0' AS loi, '' AS ma; RETURN; END;
    IF EXISTS (SELECT 1 FROM so_bao WHERE ma_tap_chi = @ma_tap_chi AND ten_so_bao = @ten_so_bao AND ma_so_bao <> @ma_so_bao)
    BEGIN SELECT N'Tạp chí này đã có ' + @ten_so_bao AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    SET @cu = (SELECT ten_so_bao, so_ky, ngay_phat_hanh, mo_ta FROM so_bao WHERE ma_so_bao = @ma_so_bao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    UPDATE so_bao SET ten_so_bao = @ten_so_bao, so_ky = @so_ky, ngay_phat_hanh = @ngay_phat_hanh, mo_ta = @mo_ta, ngay_cap_nhat = GETDATE()
    WHERE ma_so_bao = @ma_so_bao;
    SET @moi = (SELECT ten_so_bao, so_ky, ngay_phat_hanh, mo_ta FROM so_bao WHERE ma_so_bao = @ma_so_bao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Sua', N'so_bao', @ma_so_bao, @cu, @moi;
    COMMIT;
    SELECT N'' AS loi, @ma_so_bao AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_so_bao_delete]
(
    @ma_so_bao       VARCHAR(50),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @trang_thai NVARCHAR(20);
    SELECT @trang_thai = trang_thai FROM so_bao WHERE ma_so_bao = @ma_so_bao AND da_xoa = 0;
    IF @trang_thai IS NULL
    BEGIN SELECT N'Không tìm thấy số báo' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai <> N'Nhap'
    BEGIN SELECT N'Chỉ xoá được số báo ở trạng thái Nháp' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    UPDATE so_bao SET da_xoa = 1, ngay_cap_nhat = GETDATE() WHERE ma_so_bao = @ma_so_bao;
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Xoa', N'so_bao', @ma_so_bao;
    COMMIT;
    SELECT N'' AS loi, @ma_so_bao AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_so_bao_get_by_id]
(
    @ma_so_bao VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.ma_so_bao, s.ma_tap_chi, t.ten_tap_chi, s.ten_so_bao, s.so_ky, s.ngay_phat_hanh, s.mo_ta,
           s.trang_thai, s.phat_hanh_luc, s.nguoi_phat_hanh, s.ngay_tao, s.ngay_cap_nhat,
           (SELECT COUNT(*) FROM phieu_giao p WHERE p.ma_so_bao = s.ma_so_bao) AS so_phieu_giao
    FROM so_bao AS s JOIN tap_chi AS t ON t.ma_tap_chi = s.ma_tap_chi
    WHERE s.ma_so_bao = @ma_so_bao AND s.da_xoa = 0;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_so_bao_search]
(
    @page_index      INT,
    @page_size       INT,
    @tu_khoa         NVARCHAR(100),
    @ma_tap_chi      VARCHAR(50),
    @trang_thai      NVARCHAR(20),
    @tu_ngay         DATE,
    @den_ngay        DATE,
    @chi_da_phat_hanh BIT,             -- 1: ẩn bản nháp (dùng cho phía độc giả)
    @sap_xep         VARCHAR(30)       -- ngay_asc | ngay_desc (mặc định)
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SELECT @tu_khoa = ISNULL(@tu_khoa, N''), @ma_tap_chi = ISNULL(@ma_tap_chi, ''),
           @trang_thai = ISNULL(@trang_thai, N''), @sap_xep = ISNULL(@sap_xep, ''), @chi_da_phat_hanh = ISNULL(@chi_da_phat_hanh, 0);

    SELECT (ROW_NUMBER() OVER (ORDER BY
                CASE WHEN @sap_xep = 'ngay_asc' THEN s.ngay_phat_hanh END ASC,
                s.ngay_phat_hanh DESC, s.ma_so_bao DESC)) AS RowNumber,
           s.ma_so_bao, s.ma_tap_chi, t.ten_tap_chi, s.ten_so_bao, s.so_ky, s.ngay_phat_hanh, s.mo_ta,
           s.trang_thai, s.phat_hanh_luc, s.nguoi_phat_hanh, s.ngay_tao, s.ngay_cap_nhat
    INTO #Results
    FROM so_bao AS s JOIN tap_chi AS t ON t.ma_tap_chi = s.ma_tap_chi
    WHERE s.da_xoa = 0
      AND (@tu_khoa = N'' OR s.ten_so_bao LIKE N'%' + @tu_khoa + N'%' OR t.ten_tap_chi LIKE N'%' + @tu_khoa + N'%' OR s.mo_ta LIKE N'%' + @tu_khoa + N'%')
      AND (@ma_tap_chi = '' OR s.ma_tap_chi = @ma_tap_chi)
      AND (@trang_thai = N'' OR s.trang_thai = @trang_thai)
      AND (@tu_ngay IS NULL OR s.ngay_phat_hanh >= @tu_ngay)
      AND (@den_ngay IS NULL OR s.ngay_phat_hanh <= @den_ngay)
      AND (@chi_da_phat_hanh = 0 OR s.trang_thai <> N'Nhap');

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

-- Nút "Phát hành": Nhap -> DaPhatHanh + đưa việc gửi email báo số mới vào hàng đợi
CREATE OR ALTER PROCEDURE [dbo].[sp_so_bao_phat_hanh]
(
    @ma_so_bao       VARCHAR(50),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @trang_thai NVARCHAR(20), @du_lieu NVARCHAR(MAX);

    BEGIN TRAN;
    SELECT @trang_thai = trang_thai FROM so_bao WITH (UPDLOCK, HOLDLOCK) WHERE ma_so_bao = @ma_so_bao AND da_xoa = 0;
    IF @trang_thai IS NULL
    BEGIN ROLLBACK; SELECT N'Không tìm thấy số báo' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai <> N'Nhap'
    BEGIN ROLLBACK; SELECT N'Số báo này đã được phát hành trước đó' AS loi, '' AS ma; RETURN; END;

    UPDATE so_bao SET trang_thai = N'DaPhatHanh', phat_hanh_luc = GETDATE(), nguoi_phat_hanh = @nguoi_thuc_hien, ngay_cap_nhat = GETDATE()
    WHERE ma_so_bao = @ma_so_bao;
    SET @du_lieu = N'{"loai":"SoBaoMoi","ma_so_bao":"' + @ma_so_bao + N'"}';
    EXEC sp_tac_vu_nen_them N'GuiEmail', @du_lieu, @nguoi_thuc_hien;
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'PhatHanh', N'so_bao', @ma_so_bao, N'{"trang_thai":"Nhap"}', N'{"trang_thai":"DaPhatHanh"}';
    COMMIT;
    SELECT N'' AS loi, @ma_so_bao AS ma;
END;
GO

/* ===================== 4. ĐỘC GIẢ ===================== */

CREATE OR ALTER PROCEDURE [dbo].[sp_doc_gia_create]
(
    @ma_nguoi_dung   VARCHAR(50),      -- NULL: độc giả chưa có tài khoản
    @ho_ten          NVARCHAR(100),
    @email           VARCHAR(150),
    @so_dien_thoai   VARCHAR(15),
    @dia_chi         NVARCHAR(255),
    @ghi_chu         NVARCHAR(500),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n INT, @ma VARCHAR(50), @moi NVARCHAR(MAX);
    IF @ma_nguoi_dung = '' SET @ma_nguoi_dung = NULL;

    IF @ma_nguoi_dung IS NOT NULL AND NOT EXISTS (SELECT 1 FROM nguoi_dung WHERE ma_nguoi_dung = @ma_nguoi_dung AND vai_tro = 'DocGia' AND da_xoa = 0)
    BEGIN SELECT N'Tài khoản liên kết không tồn tại hoặc không phải vai trò DocGia' AS loi, '' AS ma; RETURN; END;
    IF @ma_nguoi_dung IS NOT NULL AND EXISTS (SELECT 1 FROM doc_gia WHERE ma_nguoi_dung = @ma_nguoi_dung)
    BEGIN SELECT N'Tài khoản này đã có hồ sơ độc giả' AS loi, '' AS ma; RETURN; END;
    IF EXISTS (SELECT 1 FROM doc_gia WHERE email = @email AND da_xoa = 0)
    BEGIN SELECT N'Email này đã có hồ sơ độc giả' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_doc_gia, 3, 20) AS INT)), 0) + 1
    FROM doc_gia WITH (UPDLOCK, HOLDLOCK) WHERE ma_doc_gia LIKE 'DG%';
    SET @ma = dbo.fn_tao_ma('DG', @n);
    INSERT INTO doc_gia (ma_doc_gia, ma_nguoi_dung, ho_ten, email, so_dien_thoai, dia_chi, ghi_chu)
    VALUES (@ma, @ma_nguoi_dung, @ho_ten, @email, @so_dien_thoai, @dia_chi, @ghi_chu);
    SET @moi = (SELECT ma_nguoi_dung, ho_ten, email, so_dien_thoai, dia_chi FROM doc_gia WHERE ma_doc_gia = @ma FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Them', N'doc_gia', @ma, NULL, @moi;
    COMMIT;
    SELECT N'' AS loi, @ma AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_doc_gia_update]
(
    @ma_doc_gia      VARCHAR(50),
    @ho_ten          NVARCHAR(100),
    @email           VARCHAR(150),
    @so_dien_thoai   VARCHAR(15),
    @dia_chi         NVARCHAR(255),
    @ghi_chu         NVARCHAR(500),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cu NVARCHAR(MAX), @moi NVARCHAR(MAX);
    IF NOT EXISTS (SELECT 1 FROM doc_gia WHERE ma_doc_gia = @ma_doc_gia AND da_xoa = 0)
    BEGIN SELECT N'Không tìm thấy độc giả' AS loi, '' AS ma; RETURN; END;
    IF EXISTS (SELECT 1 FROM doc_gia WHERE email = @email AND ma_doc_gia <> @ma_doc_gia AND da_xoa = 0)
    BEGIN SELECT N'Email này đã có hồ sơ độc giả' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    SET @cu = (SELECT ho_ten, email, so_dien_thoai, dia_chi, ghi_chu FROM doc_gia WHERE ma_doc_gia = @ma_doc_gia FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    UPDATE doc_gia SET ho_ten = @ho_ten, email = @email, so_dien_thoai = @so_dien_thoai, dia_chi = @dia_chi, ghi_chu = @ghi_chu, ngay_cap_nhat = GETDATE()
    WHERE ma_doc_gia = @ma_doc_gia;
    SET @moi = (SELECT ho_ten, email, so_dien_thoai, dia_chi, ghi_chu FROM doc_gia WHERE ma_doc_gia = @ma_doc_gia FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Sua', N'doc_gia', @ma_doc_gia, @cu, @moi;
    COMMIT;
    SELECT N'' AS loi, @ma_doc_gia AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_doc_gia_delete]
(
    @ma_doc_gia      VARCHAR(50),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM doc_gia WHERE ma_doc_gia = @ma_doc_gia AND da_xoa = 0)
    BEGIN SELECT N'Không tìm thấy độc giả' AS loi, '' AS ma; RETURN; END;
    IF EXISTS (SELECT 1 FROM dang_ky WHERE ma_doc_gia = @ma_doc_gia AND da_xoa = 0 AND trang_thai IN (N'ChoThanhToan', N'DangHieuLuc'))
    BEGIN SELECT N'Độc giả còn đăng ký đang hiệu lực hoặc chờ thanh toán, không thể xoá' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    -- gỡ liên kết tài khoản để tài khoản có thể tạo hồ sơ mới
    UPDATE doc_gia SET da_xoa = 1, ma_nguoi_dung = NULL, ngay_cap_nhat = GETDATE() WHERE ma_doc_gia = @ma_doc_gia;
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Xoa', N'doc_gia', @ma_doc_gia;
    COMMIT;
    SELECT N'' AS loi, @ma_doc_gia AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_doc_gia_get_by_id]
(
    @ma_doc_gia VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT d.ma_doc_gia, d.ma_nguoi_dung, n.tai_khoan, d.ho_ten, d.email, d.so_dien_thoai, d.dia_chi, d.ghi_chu, d.ngay_tao, d.ngay_cap_nhat,
           (SELECT COUNT(*) FROM dang_ky k WHERE k.ma_doc_gia = d.ma_doc_gia AND k.da_xoa = 0 AND k.trang_thai = N'DangHieuLuc') AS so_dang_ky_hieu_luc
    FROM doc_gia AS d LEFT JOIN nguoi_dung AS n ON n.ma_nguoi_dung = d.ma_nguoi_dung
    WHERE d.ma_doc_gia = @ma_doc_gia AND d.da_xoa = 0;
END;
GO

-- Hồ sơ độc giả của tài khoản đang đăng nhập
CREATE OR ALTER PROCEDURE [dbo].[sp_doc_gia_get_by_nguoi_dung]
(
    @ma_nguoi_dung VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ma_doc_gia, ma_nguoi_dung, ho_ten, email, so_dien_thoai, dia_chi, ghi_chu, ngay_tao, ngay_cap_nhat
    FROM doc_gia WHERE ma_nguoi_dung = @ma_nguoi_dung AND da_xoa = 0;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_doc_gia_search]
(
    @page_index INT,
    @page_size  INT,
    @tu_khoa    NVARCHAR(100),
    @co_tai_khoan BIT,                 -- NULL: tất cả, 1: đã có tài khoản, 0: chưa có
    @sap_xep    VARCHAR(30)            -- ho_ten_asc | ho_ten_desc | ngay_tao_desc
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SELECT @tu_khoa = ISNULL(@tu_khoa, N''), @sap_xep = ISNULL(@sap_xep, '');

    SELECT (ROW_NUMBER() OVER (ORDER BY
                CASE WHEN @sap_xep = 'ho_ten_asc'    THEN d.ho_ten   END ASC,
                CASE WHEN @sap_xep = 'ho_ten_desc'   THEN d.ho_ten   END DESC,
                CASE WHEN @sap_xep = 'ngay_tao_desc' THEN d.ngay_tao END DESC,
                d.ma_doc_gia ASC)) AS RowNumber,
           d.ma_doc_gia, d.ma_nguoi_dung, n.tai_khoan, d.ho_ten, d.email, d.so_dien_thoai, d.dia_chi, d.ghi_chu, d.ngay_tao, d.ngay_cap_nhat
    INTO #Results
    FROM doc_gia AS d LEFT JOIN nguoi_dung AS n ON n.ma_nguoi_dung = d.ma_nguoi_dung
    WHERE d.da_xoa = 0
      AND (@tu_khoa = N'' OR d.ho_ten LIKE N'%' + @tu_khoa + N'%' OR d.email LIKE N'%' + @tu_khoa + N'%'
                          OR d.so_dien_thoai LIKE N'%' + @tu_khoa + N'%' OR d.dia_chi LIKE N'%' + @tu_khoa + N'%')
      AND (@co_tai_khoan IS NULL OR (@co_tai_khoan = 1 AND d.ma_nguoi_dung IS NOT NULL) OR (@co_tai_khoan = 0 AND d.ma_nguoi_dung IS NULL));

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

/* ===================== 5. GÓI ĐĂNG KÝ (template subscription) ===================== */

CREATE OR ALTER PROCEDURE [dbo].[sp_goi_dang_ky_create]
(
    @ma_tap_chi           VARCHAR(50),
    @ten_goi              NVARCHAR(100),
    @so_thang             INT,
    @gia_goc              DECIMAL(18, 0),
    @phan_tram_chiet_khau DECIMAL(5, 2),
    @mo_ta                NVARCHAR(500),
    @nguoi_thuc_hien      VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n INT, @ma VARCHAR(50), @moi NVARCHAR(MAX);

    IF NOT EXISTS (SELECT 1 FROM tap_chi WHERE ma_tap_chi = @ma_tap_chi AND da_xoa = 0)
    BEGIN SELECT N'Không tìm thấy tạp chí' AS loi, '' AS ma; RETURN; END;
    IF @so_thang NOT IN (1, 3, 6, 12)
    BEGIN SELECT N'Kỳ hạn chỉ nhận 1, 3, 6 hoặc 12 tháng' AS loi, '' AS ma; RETURN; END;
    IF @gia_goc < 0 OR @phan_tram_chiet_khau NOT BETWEEN 0 AND 100
    BEGIN SELECT N'Giá gốc phải >= 0 và chiết khấu từ 0 đến 100%' AS loi, '' AS ma; RETURN; END;
    IF EXISTS (SELECT 1 FROM goi_dang_ky WHERE ma_tap_chi = @ma_tap_chi AND so_thang = @so_thang AND da_xoa = 0)
    BEGIN SELECT N'Tạp chí này đã có gói ' + CAST(@so_thang AS NVARCHAR(5)) + N' tháng' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    -- Gói cùng kỳ hạn từng bị xoá mềm: dùng lại bản ghi đó (ràng buộc UNIQUE tạp chí + số tháng)
    SELECT @ma = ma_goi FROM goi_dang_ky WHERE ma_tap_chi = @ma_tap_chi AND so_thang = @so_thang AND da_xoa = 1;
    IF @ma IS NOT NULL
        UPDATE goi_dang_ky SET ten_goi = @ten_goi, gia_goc = @gia_goc, phan_tram_chiet_khau = @phan_tram_chiet_khau,
               mo_ta = @mo_ta, trang_thai = N'HienThi', da_xoa = 0, ngay_cap_nhat = GETDATE()
        WHERE ma_goi = @ma;
    ELSE
    BEGIN
        SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_goi, 4, 20) AS INT)), 0) + 1
        FROM goi_dang_ky WITH (UPDLOCK, HOLDLOCK) WHERE ma_goi LIKE 'GOI%';
        SET @ma = dbo.fn_tao_ma('GOI', @n);
        INSERT INTO goi_dang_ky (ma_goi, ma_tap_chi, ten_goi, so_thang, gia_goc, phan_tram_chiet_khau, mo_ta)
        VALUES (@ma, @ma_tap_chi, @ten_goi, @so_thang, @gia_goc, @phan_tram_chiet_khau, @mo_ta);
    END;
    SET @moi = (SELECT ten_goi, so_thang, gia_goc, phan_tram_chiet_khau FROM goi_dang_ky WHERE ma_goi = @ma FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Them', N'goi_dang_ky', @ma, NULL, @moi;
    EXEC sp_phien_ban_ghi N'goi_dang_ky', @ma, @nguoi_thuc_hien;
    COMMIT;
    SELECT N'' AS loi, @ma AS ma;
END;
GO

-- Không đổi tạp chí, kỳ hạn. Đổi giá không ảnh hưởng đăng ký đã đặt (giá đã chốt trong dang_ky)
CREATE OR ALTER PROCEDURE [dbo].[sp_goi_dang_ky_update]
(
    @ma_goi               VARCHAR(50),
    @ten_goi              NVARCHAR(100),
    @gia_goc              DECIMAL(18, 0),
    @phan_tram_chiet_khau DECIMAL(5, 2),
    @mo_ta                NVARCHAR(500),
    @trang_thai           NVARCHAR(20),
    @nguoi_thuc_hien      VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cu NVARCHAR(MAX), @moi NVARCHAR(MAX);
    IF NOT EXISTS (SELECT 1 FROM goi_dang_ky WHERE ma_goi = @ma_goi AND da_xoa = 0)
    BEGIN SELECT N'Không tìm thấy gói đăng ký' AS loi, '' AS ma; RETURN; END;
    IF @gia_goc < 0 OR @phan_tram_chiet_khau NOT BETWEEN 0 AND 100
    BEGIN SELECT N'Giá gốc phải >= 0 và chiết khấu từ 0 đến 100%' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai NOT IN (N'HienThi', N'An')
    BEGIN SELECT N'Trạng thái không hợp lệ (HienThi / An)' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    SET @cu = (SELECT ten_goi, gia_goc, phan_tram_chiet_khau, trang_thai FROM goi_dang_ky WHERE ma_goi = @ma_goi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    UPDATE goi_dang_ky SET ten_goi = @ten_goi, gia_goc = @gia_goc, phan_tram_chiet_khau = @phan_tram_chiet_khau,
           mo_ta = @mo_ta, trang_thai = @trang_thai, ngay_cap_nhat = GETDATE()
    WHERE ma_goi = @ma_goi;
    SET @moi = (SELECT ten_goi, gia_goc, phan_tram_chiet_khau, trang_thai FROM goi_dang_ky WHERE ma_goi = @ma_goi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Sua', N'goi_dang_ky', @ma_goi, @cu, @moi;
    EXEC sp_phien_ban_ghi N'goi_dang_ky', @ma_goi, @nguoi_thuc_hien;
    COMMIT;
    SELECT N'' AS loi, @ma_goi AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_goi_dang_ky_delete]
(
    @ma_goi          VARCHAR(50),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM goi_dang_ky WHERE ma_goi = @ma_goi AND da_xoa = 0)
    BEGIN SELECT N'Không tìm thấy gói đăng ký' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    UPDATE goi_dang_ky SET da_xoa = 1, ngay_cap_nhat = GETDATE() WHERE ma_goi = @ma_goi;
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Xoa', N'goi_dang_ky', @ma_goi;
    EXEC sp_phien_ban_ghi N'goi_dang_ky', @ma_goi, @nguoi_thuc_hien;
    COMMIT;
    SELECT N'' AS loi, @ma_goi AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_goi_dang_ky_get_by_id]
(
    @ma_goi VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT g.ma_goi, g.ma_tap_chi, t.ten_tap_chi, g.ten_goi, g.so_thang, g.gia_goc, g.phan_tram_chiet_khau, g.gia_sau_chiet_khau,
           g.mo_ta, g.trang_thai, g.ngay_tao, g.ngay_cap_nhat
    FROM goi_dang_ky AS g JOIN tap_chi AS t ON t.ma_tap_chi = g.ma_tap_chi
    WHERE g.ma_goi = @ma_goi AND g.da_xoa = 0;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_goi_dang_ky_search]
(
    @page_index INT,
    @page_size  INT,
    @tu_khoa    NVARCHAR(100),
    @ma_tap_chi VARCHAR(50),
    @trang_thai NVARCHAR(20),
    @sap_xep    VARCHAR(30)            -- gia_asc | gia_desc
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SELECT @tu_khoa = ISNULL(@tu_khoa, N''), @ma_tap_chi = ISNULL(@ma_tap_chi, ''),
           @trang_thai = ISNULL(@trang_thai, N''), @sap_xep = ISNULL(@sap_xep, '');

    SELECT (ROW_NUMBER() OVER (ORDER BY
                CASE WHEN @sap_xep = 'gia_asc'  THEN g.gia_sau_chiet_khau END ASC,
                CASE WHEN @sap_xep = 'gia_desc' THEN g.gia_sau_chiet_khau END DESC,
                g.ma_tap_chi ASC, g.so_thang ASC)) AS RowNumber,
           g.ma_goi, g.ma_tap_chi, t.ten_tap_chi, g.ten_goi, g.so_thang, g.gia_goc, g.phan_tram_chiet_khau, g.gia_sau_chiet_khau,
           g.mo_ta, g.trang_thai, g.ngay_tao, g.ngay_cap_nhat
    INTO #Results
    FROM goi_dang_ky AS g JOIN tap_chi AS t ON t.ma_tap_chi = g.ma_tap_chi AND t.da_xoa = 0
    WHERE g.da_xoa = 0
      AND (@tu_khoa = N'' OR g.ten_goi LIKE N'%' + @tu_khoa + N'%' OR t.ten_tap_chi LIKE N'%' + @tu_khoa + N'%')
      AND (@ma_tap_chi = '' OR g.ma_tap_chi = @ma_tap_chi)
      AND (@trang_thai = N'' OR g.trang_thai = @trang_thai);

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

/* ===================== 6. ĐĂNG KÝ ĐẶT BÁO =====================
   ChoThanhToan -> DangHieuLuc -> HetHan ; huỷ -> DaHuy */

-- 6.0 Dùng nội bộ: thêm dang_ky + hoa_don + email xác nhận (nằm trong transaction của SP gọi nó)
CREATE OR ALTER PROCEDURE [dbo].[sp_dang_ky_luu]
(
    @ma_doc_gia       VARCHAR(50),
    @ma_goi           VARCHAR(50),
    @ngay_bat_dau     DATE,
    @ma_dang_ky_truoc VARCHAR(50),
    @nguoi_thuc_hien  VARCHAR(50),
    @ma_dang_ky       VARCHAR(50) OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n INT, @ma_hoa_don VARCHAR(50), @ma_tap_chi VARCHAR(50), @so_thang INT, @gia DECIMAL(18, 0),
            @ngay_ket_thuc DATE, @du_lieu NVARCHAR(MAX), @moi NVARCHAR(MAX), @hanh_dong NVARCHAR(50), @han DATETIME;

    SELECT @ma_tap_chi = ma_tap_chi, @so_thang = so_thang, @gia = gia_sau_chiet_khau FROM goi_dang_ky WHERE ma_goi = @ma_goi;
    SET @ngay_ket_thuc = DATEADD(DAY, -1, DATEADD(MONTH, @so_thang, @ngay_bat_dau));

    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_dang_ky, 3, 20) AS INT)), 0) + 1
    FROM dang_ky WITH (UPDLOCK, HOLDLOCK) WHERE ma_dang_ky LIKE 'DK%';
    SET @ma_dang_ky = dbo.fn_tao_ma('DK', @n);
    INSERT INTO dang_ky (ma_dang_ky, ma_doc_gia, ma_goi, ma_tap_chi, so_thang, gia_tien, ngay_bat_dau, ngay_ket_thuc, ma_dang_ky_truoc, nguoi_tao)
    VALUES (@ma_dang_ky, @ma_doc_gia, @ma_goi, @ma_tap_chi, @so_thang, @gia, @ngay_bat_dau, @ngay_ket_thuc, @ma_dang_ky_truoc, @nguoi_thuc_hien);

    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_hoa_don, 3, 20) AS INT)), 0) + 1
    FROM hoa_don WITH (UPDLOCK, HOLDLOCK) WHERE ma_hoa_don LIKE 'HD%';
    SET @ma_hoa_don = dbo.fn_tao_ma('HD', @n);
    -- hạn thanh toán: hết ngày thứ 7 kể từ hôm nay
    SET @han = DATEADD(MINUTE, -1, CAST(DATEADD(DAY, 8, CAST(GETDATE() AS DATE)) AS DATETIME));
    INSERT INTO hoa_don (ma_hoa_don, ma_dang_ky, ma_doc_gia, tong_tien, han_thanh_toan)
    VALUES (@ma_hoa_don, @ma_dang_ky, @ma_doc_gia, @gia, @han);

    SET @du_lieu = N'{"loai":"XacNhanDangKy","ma_hoa_don":"' + @ma_hoa_don + N'"}';
    EXEC sp_tac_vu_nen_them N'GuiEmail', @du_lieu, @nguoi_thuc_hien;

    SET @hanh_dong = CASE WHEN @ma_dang_ky_truoc IS NULL THEN N'Them' ELSE N'GiaHan' END;
    SET @moi = (SELECT ma_doc_gia, ma_goi, gia_tien, ngay_bat_dau, ngay_ket_thuc, trang_thai FROM dang_ky WHERE ma_dang_ky = @ma_dang_ky FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, @hanh_dong, N'dang_ky', @ma_dang_ky, NULL, @moi;
    EXEC sp_phien_ban_ghi N'dang_ky', @ma_dang_ky, @nguoi_thuc_hien;
    EXEC sp_phien_ban_ghi N'hoa_don', @ma_hoa_don, @nguoi_thuc_hien;
END;
GO

-- 6.1 Đặt báo: tạo đăng ký + hoá đơn trong 1 transaction
CREATE OR ALTER PROCEDURE [dbo].[sp_dang_ky_create]
(
    @ma_doc_gia      VARCHAR(50),
    @ma_goi          VARCHAR(50),
    @ngay_bat_dau    DATE,             -- NULL: bắt đầu từ hôm nay
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ma VARCHAR(50), @ma_tap_chi VARCHAR(50), @so_thang INT, @ket_thuc DATE, @trung VARCHAR(50), @hom_nay DATE;
    SET @hom_nay = CAST(GETDATE() AS DATE);
    SET @ngay_bat_dau = ISNULL(@ngay_bat_dau, @hom_nay);

    IF NOT EXISTS (SELECT 1 FROM doc_gia WHERE ma_doc_gia = @ma_doc_gia AND da_xoa = 0)
    BEGIN SELECT N'Không tìm thấy độc giả' AS loi, '' AS ma; RETURN; END;
    SELECT @ma_tap_chi = g.ma_tap_chi, @so_thang = g.so_thang
    FROM goi_dang_ky AS g JOIN tap_chi AS t ON t.ma_tap_chi = g.ma_tap_chi
    WHERE g.ma_goi = @ma_goi AND g.da_xoa = 0 AND g.trang_thai = N'HienThi' AND t.da_xoa = 0 AND t.trang_thai = N'DangPhatHanh';
    IF @ma_tap_chi IS NULL
    BEGIN SELECT N'Gói đăng ký không tồn tại, đang ẩn hoặc tạp chí đã ngừng phát hành' AS loi, '' AS ma; RETURN; END;
    IF @ngay_bat_dau < @hom_nay
    BEGIN SELECT N'Ngày bắt đầu không được ở quá khứ' AS loi, '' AS ma; RETURN; END;
    SET @ket_thuc = DATEADD(DAY, -1, DATEADD(MONTH, @so_thang, @ngay_bat_dau));

    BEGIN TRAN;
    SELECT TOP 1 @trung = ma_dang_ky FROM dang_ky WITH (UPDLOCK, HOLDLOCK)
    WHERE ma_doc_gia = @ma_doc_gia AND ma_tap_chi = @ma_tap_chi AND da_xoa = 0
      AND trang_thai IN (N'ChoThanhToan', N'DangHieuLuc')
      AND ngay_ket_thuc >= @ngay_bat_dau AND ngay_bat_dau <= @ket_thuc;
    IF @trung IS NOT NULL
    BEGIN
        ROLLBACK;
        SELECT N'Độc giả đã có đăng ký ' + @trung + N' cho tạp chí này trong cùng thời gian. Hãy dùng chức năng gia hạn' AS loi, '' AS ma; RETURN;
    END;
    EXEC sp_dang_ky_luu @ma_doc_gia, @ma_goi, @ngay_bat_dau, NULL, @nguoi_thuc_hien, @ma OUTPUT;
    COMMIT;
    SELECT N'' AS loi, @ma AS ma;
END;
GO

-- 6.2 Gia hạn: tạo đăng ký mới nối tiếp đăng ký cũ
CREATE OR ALTER PROCEDURE [dbo].[sp_dang_ky_gia_han]
(
    @ma_dang_ky      VARCHAR(50),
    @ma_goi          VARCHAR(50),      -- NULL: giữ gói cũ
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ma VARCHAR(50), @ma_doc_gia VARCHAR(50), @ma_tap_chi VARCHAR(50), @goi_cu VARCHAR(50),
            @trang_thai NVARCHAR(20), @ket_thuc DATE, @bat_dau DATE, @so_thang INT, @trung VARCHAR(50), @hom_nay DATE;
    SET @hom_nay = CAST(GETDATE() AS DATE);

    BEGIN TRAN;
    SELECT @ma_doc_gia = ma_doc_gia, @ma_tap_chi = ma_tap_chi, @goi_cu = ma_goi, @trang_thai = trang_thai, @ket_thuc = ngay_ket_thuc
    FROM dang_ky WITH (UPDLOCK, HOLDLOCK) WHERE ma_dang_ky = @ma_dang_ky AND da_xoa = 0;
    IF @ma_doc_gia IS NULL
    BEGIN ROLLBACK; SELECT N'Không tìm thấy đăng ký' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai NOT IN (N'DangHieuLuc', N'HetHan')
    BEGIN ROLLBACK; SELECT N'Chỉ gia hạn được đăng ký đang hiệu lực hoặc đã hết hạn' AS loi, '' AS ma; RETURN; END;
    IF ISNULL(@ma_goi, '') = '' SET @ma_goi = @goi_cu;

    SELECT @so_thang = g.so_thang FROM goi_dang_ky AS g JOIN tap_chi AS t ON t.ma_tap_chi = g.ma_tap_chi
    WHERE g.ma_goi = @ma_goi AND g.ma_tap_chi = @ma_tap_chi AND g.da_xoa = 0 AND g.trang_thai = N'HienThi'
      AND t.da_xoa = 0 AND t.trang_thai = N'DangPhatHanh';
    IF @so_thang IS NULL
    BEGIN ROLLBACK; SELECT N'Gói gia hạn không còn bán hoặc không thuộc cùng tạp chí' AS loi, '' AS ma; RETURN; END;

    -- còn hạn: nối tiếp ngày kết thúc cũ; đã hết hạn: tính từ hôm nay
    SET @bat_dau = DATEADD(DAY, 1, @ket_thuc);
    IF @bat_dau < @hom_nay SET @bat_dau = @hom_nay;

    SELECT TOP 1 @trung = ma_dang_ky FROM dang_ky
    WHERE ma_doc_gia = @ma_doc_gia AND ma_tap_chi = @ma_tap_chi AND da_xoa = 0 AND ma_dang_ky <> @ma_dang_ky
      AND trang_thai IN (N'ChoThanhToan', N'DangHieuLuc')
      AND ngay_ket_thuc >= @bat_dau AND ngay_bat_dau <= DATEADD(DAY, -1, DATEADD(MONTH, @so_thang, @bat_dau));
    IF @trung IS NOT NULL
    BEGIN ROLLBACK; SELECT N'Đăng ký này đã được gia hạn bằng ' + @trung AS loi, '' AS ma; RETURN; END;

    EXEC sp_dang_ky_luu @ma_doc_gia, @ma_goi, @bat_dau, @ma_dang_ky, @nguoi_thuc_hien, @ma OUTPUT;
    COMMIT;
    SELECT N'' AS loi, @ma AS ma;
END;
GO

-- 6.3 Huỷ đăng ký (không xử lý hoàn tiền)
CREATE OR ALTER PROCEDURE [dbo].[sp_dang_ky_huy]
(
    @ma_dang_ky      VARCHAR(50),
    @ly_do_huy       NVARCHAR(255),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @trang_thai NVARCHAR(20), @ma_hoa_don VARCHAR(50), @cu NVARCHAR(MAX), @moi NVARCHAR(MAX);

    BEGIN TRAN;
    SELECT @trang_thai = trang_thai FROM dang_ky WITH (UPDLOCK, HOLDLOCK) WHERE ma_dang_ky = @ma_dang_ky AND da_xoa = 0;
    IF @trang_thai IS NULL
    BEGIN ROLLBACK; SELECT N'Không tìm thấy đăng ký' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai NOT IN (N'ChoThanhToan', N'DangHieuLuc')
    BEGIN ROLLBACK; SELECT N'Đăng ký đã hết hạn hoặc đã huỷ, không thể huỷ' AS loi, '' AS ma; RETURN; END;

    SET @cu = (SELECT trang_thai FROM dang_ky WHERE ma_dang_ky = @ma_dang_ky FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    UPDATE dang_ky SET trang_thai = N'DaHuy', ngay_huy = GETDATE(), ly_do_huy = @ly_do_huy, ngay_cap_nhat = GETDATE() WHERE ma_dang_ky = @ma_dang_ky;
    SET @moi = (SELECT trang_thai, ly_do_huy FROM dang_ky WHERE ma_dang_ky = @ma_dang_ky FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    -- hoá đơn chưa trả thì huỷ theo; đã trả thì giữ nguyên để báo cáo doanh thu đúng
    SELECT @ma_hoa_don = ma_hoa_don FROM hoa_don WHERE ma_dang_ky = @ma_dang_ky AND trang_thai = N'ChuaThanhToan' AND da_xoa = 0;
    IF @ma_hoa_don IS NOT NULL
        UPDATE hoa_don SET trang_thai = N'DaHuy', ngay_cap_nhat = GETDATE() WHERE ma_hoa_don = @ma_hoa_don;
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'Huy', N'dang_ky', @ma_dang_ky, @cu, @moi;
    EXEC sp_phien_ban_ghi N'dang_ky', @ma_dang_ky, @nguoi_thuc_hien;
    IF @ma_hoa_don IS NOT NULL EXEC sp_phien_ban_ghi N'hoa_don', @ma_hoa_don, @nguoi_thuc_hien;
    COMMIT;
    SELECT N'' AS loi, @ma_dang_ky AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_dang_ky_get_by_id]
(
    @ma_dang_ky VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT k.ma_dang_ky, k.ma_doc_gia, d.ho_ten, d.email, k.ma_goi, g.ten_goi, k.ma_tap_chi, t.ten_tap_chi,
           k.so_thang, k.gia_tien, k.ngay_bat_dau, k.ngay_ket_thuc, k.trang_thai, k.ma_dang_ky_truoc,
           k.ngay_huy, k.ly_do_huy, k.nguoi_tao, k.ngay_tao, k.ngay_cap_nhat,
           h.ma_hoa_don, h.trang_thai AS trang_thai_hoa_don
    FROM dang_ky AS k
    JOIN doc_gia AS d ON d.ma_doc_gia = k.ma_doc_gia
    JOIN goi_dang_ky AS g ON g.ma_goi = k.ma_goi
    JOIN tap_chi AS t ON t.ma_tap_chi = k.ma_tap_chi
    LEFT JOIN hoa_don AS h ON h.ma_dang_ky = k.ma_dang_ky AND h.da_xoa = 0
    WHERE k.ma_dang_ky = @ma_dang_ky AND k.da_xoa = 0;
END;
GO

-- @ma_doc_gia có giá trị: "Đăng ký của tôi" / tra cứu đăng ký của 1 độc giả
CREATE OR ALTER PROCEDURE [dbo].[sp_dang_ky_search]
(
    @page_index INT,
    @page_size  INT,
    @tu_khoa    NVARCHAR(100),
    @ma_doc_gia VARCHAR(50),
    @ma_tap_chi VARCHAR(50),
    @trang_thai NVARCHAR(20),
    @tu_ngay    DATE,                  -- lọc theo ngày bắt đầu
    @den_ngay   DATE,
    @sap_xep    VARCHAR(30)            -- ngay_tao_asc | ngay_tao_desc (mặc định) | ket_thuc_asc
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SELECT @tu_khoa = ISNULL(@tu_khoa, N''), @ma_doc_gia = ISNULL(@ma_doc_gia, ''), @ma_tap_chi = ISNULL(@ma_tap_chi, ''),
           @trang_thai = ISNULL(@trang_thai, N''), @sap_xep = ISNULL(@sap_xep, '');

    SELECT (ROW_NUMBER() OVER (ORDER BY
                CASE WHEN @sap_xep = 'ngay_tao_asc' THEN k.ngay_tao END ASC,
                CASE WHEN @sap_xep = 'ket_thuc_asc' THEN k.ngay_ket_thuc END ASC,
                k.ngay_tao DESC, k.ma_dang_ky DESC)) AS RowNumber,
           k.ma_dang_ky, k.ma_doc_gia, d.ho_ten, d.email, k.ma_goi, g.ten_goi, k.ma_tap_chi, t.ten_tap_chi,
           k.so_thang, k.gia_tien, k.ngay_bat_dau, k.ngay_ket_thuc, k.trang_thai, k.ma_dang_ky_truoc,
           k.ngay_huy, k.ly_do_huy, k.nguoi_tao, k.ngay_tao, k.ngay_cap_nhat,
           h.ma_hoa_don, h.trang_thai AS trang_thai_hoa_don
    INTO #Results
    FROM dang_ky AS k
    JOIN doc_gia AS d ON d.ma_doc_gia = k.ma_doc_gia
    JOIN goi_dang_ky AS g ON g.ma_goi = k.ma_goi
    JOIN tap_chi AS t ON t.ma_tap_chi = k.ma_tap_chi
    LEFT JOIN hoa_don AS h ON h.ma_dang_ky = k.ma_dang_ky AND h.da_xoa = 0
    WHERE k.da_xoa = 0
      AND (@tu_khoa = N'' OR d.ho_ten LIKE N'%' + @tu_khoa + N'%' OR t.ten_tap_chi LIKE N'%' + @tu_khoa + N'%' OR k.ma_dang_ky LIKE N'%' + @tu_khoa + N'%')
      AND (@ma_doc_gia = '' OR k.ma_doc_gia = @ma_doc_gia)
      AND (@ma_tap_chi = '' OR k.ma_tap_chi = @ma_tap_chi)
      AND (@trang_thai = N'' OR k.trang_thai = @trang_thai)
      AND (@tu_ngay IS NULL OR k.ngay_bat_dau >= @tu_ngay)
      AND (@den_ngay IS NULL OR k.ngay_bat_dau <= @den_ngay);

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

-- 6.4 Job nền: đăng ký quá ngày kết thúc -> HetHan. Trả về số đăng ký vừa chuyển
CREATE OR ALTER PROCEDURE [dbo].[sp_dang_ky_quet_het_han]
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n INT, @so_luong INT;

    BEGIN TRAN;
    SELECT ma_dang_ky, ROW_NUMBER() OVER (ORDER BY ma_dang_ky) AS stt
    INTO #HetHan
    FROM dang_ky WITH (UPDLOCK, HOLDLOCK)
    WHERE trang_thai = N'DangHieuLuc' AND da_xoa = 0 AND ngay_ket_thuc < CAST(GETDATE() AS DATE);
    SELECT @so_luong = COUNT(*) FROM #HetHan;

    IF @so_luong > 0
    BEGIN
        UPDATE dang_ky SET trang_thai = N'HetHan', ngay_cap_nhat = GETDATE()
        WHERE ma_dang_ky IN (SELECT ma_dang_ky FROM #HetHan);

        SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_nhat_ky, 3, 20) AS INT)), 0)
        FROM nhat_ky_he_thong WITH (UPDLOCK, HOLDLOCK) WHERE ma_nhat_ky LIKE 'NK%';
        INSERT INTO nhat_ky_he_thong (ma_nhat_ky, ma_nguoi_dung, hanh_dong, ten_bang, ma_ban_ghi, du_lieu_cu, du_lieu_moi)
        SELECT dbo.fn_tao_ma('NK', @n + CAST(stt AS INT)), NULL, N'HetHan', N'dang_ky', ma_dang_ky, N'{"trang_thai":"DangHieuLuc"}', N'{"trang_thai":"HetHan"}'
        FROM #HetHan;
    END;
    COMMIT;
    SELECT N'' AS loi, CAST(@so_luong AS VARCHAR(20)) AS ma;
END;
GO

/* ===================== 7. HOÁ ĐƠN + THANH TOÁN ===================== */

CREATE OR ALTER PROCEDURE [dbo].[sp_hoa_don_get_by_id]
(
    @ma_hoa_don VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT h.ma_hoa_don, h.ma_dang_ky, h.ma_doc_gia, d.ho_ten, d.email, d.so_dien_thoai, d.dia_chi,
           t.ten_tap_chi, g.ten_goi, k.so_thang, k.ngay_bat_dau, k.ngay_ket_thuc,
           h.tong_tien, h.giam_gia, h.thanh_tien, h.trang_thai, h.ngay_lap, h.han_thanh_toan, h.ngay_thanh_toan, h.ghi_chu
    FROM hoa_don AS h
    JOIN dang_ky AS k ON k.ma_dang_ky = h.ma_dang_ky
    JOIN doc_gia AS d ON d.ma_doc_gia = h.ma_doc_gia
    JOIN goi_dang_ky AS g ON g.ma_goi = k.ma_goi
    JOIN tap_chi AS t ON t.ma_tap_chi = k.ma_tap_chi
    WHERE h.ma_hoa_don = @ma_hoa_don AND h.da_xoa = 0;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_hoa_don_search]
(
    @page_index INT,
    @page_size  INT,
    @tu_khoa    NVARCHAR(100),
    @ma_doc_gia VARCHAR(50),
    @trang_thai NVARCHAR(20),
    @tu_ngay    DATE,                  -- lọc theo ngày lập
    @den_ngay   DATE,
    @sap_xep    VARCHAR(30)            -- ngay_lap_asc | ngay_lap_desc (mặc định) | tien_desc
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SELECT @tu_khoa = ISNULL(@tu_khoa, N''), @ma_doc_gia = ISNULL(@ma_doc_gia, ''),
           @trang_thai = ISNULL(@trang_thai, N''), @sap_xep = ISNULL(@sap_xep, '');

    SELECT (ROW_NUMBER() OVER (ORDER BY
                CASE WHEN @sap_xep = 'ngay_lap_asc' THEN h.ngay_lap END ASC,
                CASE WHEN @sap_xep = 'tien_desc' THEN h.thanh_tien END DESC,
                h.ngay_lap DESC, h.ma_hoa_don DESC)) AS RowNumber,
           h.ma_hoa_don, h.ma_dang_ky, h.ma_doc_gia, d.ho_ten, d.email, t.ten_tap_chi, g.ten_goi, k.so_thang, k.ngay_bat_dau, k.ngay_ket_thuc,
           h.tong_tien, h.giam_gia, h.thanh_tien, h.trang_thai, h.ngay_lap, h.han_thanh_toan, h.ngay_thanh_toan, h.ghi_chu
    INTO #Results
    FROM hoa_don AS h
    JOIN dang_ky AS k ON k.ma_dang_ky = h.ma_dang_ky
    JOIN doc_gia AS d ON d.ma_doc_gia = h.ma_doc_gia
    JOIN goi_dang_ky AS g ON g.ma_goi = k.ma_goi
    JOIN tap_chi AS t ON t.ma_tap_chi = k.ma_tap_chi
    WHERE h.da_xoa = 0
      AND (@tu_khoa = N'' OR d.ho_ten LIKE N'%' + @tu_khoa + N'%' OR h.ma_hoa_don LIKE N'%' + @tu_khoa + N'%' OR t.ten_tap_chi LIKE N'%' + @tu_khoa + N'%')
      AND (@ma_doc_gia = '' OR h.ma_doc_gia = @ma_doc_gia)
      AND (@trang_thai = N'' OR h.trang_thai = @trang_thai)
      AND (@tu_ngay IS NULL OR h.ngay_lap >= @tu_ngay)
      AND (@den_ngay IS NULL OR h.ngay_lap < DATEADD(DAY, 1, @den_ngay));

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

-- Các lần thanh toán của 1 hoá đơn
CREATE OR ALTER PROCEDURE [dbo].[sp_thanh_toan_get_by_hoa_don]
(
    @ma_hoa_don VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ma_thanh_toan, ma_hoa_don, so_tien, phuong_thuc, ma_giao_dich, trang_thai, ngay_thanh_toan, nguoi_ghi_nhan, ghi_chu
    FROM thanh_toan WHERE ma_hoa_don = @ma_hoa_don ORDER BY ngay_thanh_toan, ma_thanh_toan;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_thanh_toan_search]
(
    @page_index  INT,
    @page_size   INT,
    @tu_khoa     NVARCHAR(100),
    @phuong_thuc NVARCHAR(20),
    @trang_thai  NVARCHAR(20),
    @tu_ngay     DATE,
    @den_ngay    DATE
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SELECT @tu_khoa = ISNULL(@tu_khoa, N''), @phuong_thuc = ISNULL(@phuong_thuc, N''), @trang_thai = ISNULL(@trang_thai, N'');

    SELECT (ROW_NUMBER() OVER (ORDER BY p.ngay_thanh_toan DESC, p.ma_thanh_toan DESC)) AS RowNumber,
           p.ma_thanh_toan, p.ma_hoa_don, d.ho_ten, p.so_tien, p.phuong_thuc, p.ma_giao_dich, p.trang_thai, p.ngay_thanh_toan, p.nguoi_ghi_nhan, p.ghi_chu
    INTO #Results
    FROM thanh_toan AS p
    JOIN hoa_don AS h ON h.ma_hoa_don = p.ma_hoa_don
    JOIN doc_gia AS d ON d.ma_doc_gia = h.ma_doc_gia
    WHERE (@tu_khoa = N'' OR d.ho_ten LIKE N'%' + @tu_khoa + N'%' OR p.ma_hoa_don LIKE N'%' + @tu_khoa + N'%' OR p.ma_giao_dich LIKE N'%' + @tu_khoa + N'%')
      AND (@phuong_thuc = N'' OR p.phuong_thuc = @phuong_thuc)
      AND (@trang_thai = N'' OR p.trang_thai = @trang_thai)
      AND (@tu_ngay IS NULL OR p.ngay_thanh_toan >= @tu_ngay)
      AND (@den_ngay IS NULL OR p.ngay_thanh_toan < DATEADD(DAY, 1, @den_ngay));

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

-- 7.1 Ghi nhận thanh toán, dùng cho cả 2 trường hợp:
--   Admin nhập TienMat / ChuyenKhoan (@nguoi_ghi_nhan = Admin)
--   Độc giả thanh toán TrucTuyen mô phỏng (@nguoi_ghi_nhan = NULL, @thanh_cong = 0 để giả lập giao dịch lỗi)
-- Thành công: hoá đơn DaThanhToan + kích hoạt đăng ký + email xác nhận, tất cả trong 1 transaction
CREATE OR ALTER PROCEDURE [dbo].[sp_thanh_toan_create]
(
    @ma_hoa_don      VARCHAR(50),
    @so_tien         DECIMAL(18, 0),   -- NULL: lấy đúng số tiền của hoá đơn
    @phuong_thuc     NVARCHAR(20),
    @ma_giao_dich    VARCHAR(50),
    @thanh_cong      BIT,
    @ghi_chu         NVARCHAR(500),
    @nguoi_ghi_nhan  VARCHAR(50),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n INT, @ma VARCHAR(50), @trang_thai NVARCHAR(20), @thanh_tien DECIMAL(18, 0), @ma_dang_ky VARCHAR(50),
            @bat_dau DATE, @so_thang INT, @hom_nay DATE, @du_lieu NVARCHAR(MAX), @moi NVARCHAR(MAX);
    SET @hom_nay = CAST(GETDATE() AS DATE);
    IF @ma_giao_dich = '' SET @ma_giao_dich = NULL;

    IF @phuong_thuc NOT IN (N'TienMat', N'ChuyenKhoan', N'TrucTuyen')
    BEGIN SELECT N'Phương thức không hợp lệ (TienMat / ChuyenKhoan / TrucTuyen)' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    -- khoá đăng ký trước, hoá đơn sau (cùng thứ tự với đặt báo / huỷ)
    SELECT @ma_dang_ky = ma_dang_ky FROM hoa_don WHERE ma_hoa_don = @ma_hoa_don;
    SELECT @bat_dau = ngay_bat_dau, @so_thang = so_thang FROM dang_ky WITH (UPDLOCK, HOLDLOCK) WHERE ma_dang_ky = @ma_dang_ky;
    SELECT @trang_thai = trang_thai, @thanh_tien = thanh_tien
    FROM hoa_don WITH (UPDLOCK, HOLDLOCK) WHERE ma_hoa_don = @ma_hoa_don AND da_xoa = 0;
    IF @trang_thai IS NULL
    BEGIN ROLLBACK; SELECT N'Không tìm thấy hoá đơn' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai = N'DaThanhToan'
    BEGIN ROLLBACK; SELECT N'Hoá đơn này đã được thanh toán' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai = N'DaHuy'
    BEGIN ROLLBACK; SELECT N'Hoá đơn này đã bị huỷ' AS loi, '' AS ma; RETURN; END;
    SET @so_tien = ISNULL(@so_tien, @thanh_tien);
    IF @so_tien <> @thanh_tien
    BEGIN ROLLBACK; SELECT N'Số tiền phải đúng bằng số tiền hoá đơn: ' + CAST(@thanh_tien AS NVARCHAR(20)) AS loi, '' AS ma; RETURN; END;
    IF @ma_giao_dich IS NOT NULL AND EXISTS (SELECT 1 FROM thanh_toan WHERE ma_giao_dich = @ma_giao_dich)
    BEGIN ROLLBACK; SELECT N'Mã giao dịch đã được ghi nhận trước đó' AS loi, '' AS ma; RETURN; END;

    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_thanh_toan, 3, 20) AS INT)), 0) + 1
    FROM thanh_toan WITH (UPDLOCK, HOLDLOCK) WHERE ma_thanh_toan LIKE 'TT%';
    SET @ma = dbo.fn_tao_ma('TT', @n);
    IF @phuong_thuc = N'TrucTuyen' SET @ma_giao_dich = 'MOCK' + CONVERT(VARCHAR(8), GETDATE(), 112) + @ma;

    -- hoá đơn 0 đồng (gói giảm 100%) không cần bản ghi thanh_toan
    IF @so_tien > 0
        INSERT INTO thanh_toan (ma_thanh_toan, ma_hoa_don, so_tien, phuong_thuc, ma_giao_dich, trang_thai, nguoi_ghi_nhan, ghi_chu)
        VALUES (@ma, @ma_hoa_don, @so_tien, @phuong_thuc, @ma_giao_dich,
                CASE WHEN @thanh_cong = 1 THEN N'ThanhCong' ELSE N'ThatBai' END, @nguoi_ghi_nhan, @ghi_chu);

    IF @thanh_cong = 1
    BEGIN
        UPDATE hoa_don SET trang_thai = N'DaThanhToan', ngay_thanh_toan = GETDATE(), ngay_cap_nhat = GETDATE() WHERE ma_hoa_don = @ma_hoa_don;

        -- trả tiền muộn hơn ngày bắt đầu: dời kỳ hạn sang hôm nay để độc giả không mất ngày
        IF @bat_dau < @hom_nay SET @bat_dau = @hom_nay;
        UPDATE dang_ky SET trang_thai = N'DangHieuLuc', ngay_bat_dau = @bat_dau,
               ngay_ket_thuc = DATEADD(DAY, -1, DATEADD(MONTH, @so_thang, @bat_dau)), ngay_cap_nhat = GETDATE()
        WHERE ma_dang_ky = @ma_dang_ky AND trang_thai = N'ChoThanhToan';

        SET @du_lieu = N'{"loai":"XacNhanDangKy","ma_hoa_don":"' + @ma_hoa_don + N'"}';
        EXEC sp_tac_vu_nen_them N'GuiEmail', @du_lieu, @nguoi_thuc_hien;
    END;

    SET @moi = (SELECT @ma_hoa_don AS ma_hoa_don, @so_tien AS so_tien, @phuong_thuc AS phuong_thuc, @thanh_cong AS thanh_cong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'ThanhToan', N'thanh_toan', @ma, NULL, @moi;
    IF @thanh_cong = 1
    BEGIN
        EXEC sp_phien_ban_ghi N'dang_ky', @ma_dang_ky, @nguoi_thuc_hien;
        EXEC sp_phien_ban_ghi N'hoa_don', @ma_hoa_don, @nguoi_thuc_hien;
    END;
    COMMIT;
    SELECT N'' AS loi, @ma AS ma;
END;
GO

/* ===================== 8. CHỐT DANH SÁCH + LỆNH IN ===================== */

-- 8.1 Chốt danh sách (cut-off): sinh phiếu giao cho mọi đăng ký còn hiệu lực vào ngày phát hành
CREATE OR ALTER PROCEDURE [dbo].[sp_so_bao_chot_danh_sach]
(
    @ma_so_bao       VARCHAR(50),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n INT, @trang_thai NVARCHAR(20), @ma_tap_chi VARCHAR(50), @ngay DATE, @so_luong INT, @moi NVARCHAR(MAX);

    BEGIN TRAN;
    SELECT @trang_thai = trang_thai, @ma_tap_chi = ma_tap_chi, @ngay = ngay_phat_hanh
    FROM so_bao WITH (UPDLOCK, HOLDLOCK) WHERE ma_so_bao = @ma_so_bao AND da_xoa = 0;
    IF @trang_thai IS NULL
    BEGIN ROLLBACK; SELECT N'Không tìm thấy số báo' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai = N'Nhap'
    BEGIN ROLLBACK; SELECT N'Số báo còn là bản nháp, hãy bấm Phát hành trước' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai <> N'DaPhatHanh'
    BEGIN ROLLBACK; SELECT N'Số báo này đã chốt danh sách rồi' AS loi, '' AS ma; RETURN; END;

    SELECT @so_luong = COUNT(*) FROM dang_ky
    WHERE ma_tap_chi = @ma_tap_chi AND trang_thai = N'DangHieuLuc' AND da_xoa = 0 AND @ngay BETWEEN ngay_bat_dau AND ngay_ket_thuc;
    IF @so_luong = 0
    BEGIN ROLLBACK; SELECT N'Chưa có đăng ký nào còn hiệu lực vào ngày phát hành, không có gì để chốt' AS loi, '' AS ma; RETURN; END;

    SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_phieu_giao, 3, 20) AS INT)), 0)
    FROM phieu_giao WITH (UPDLOCK, HOLDLOCK) WHERE ma_phieu_giao LIKE 'PG%';
    INSERT INTO phieu_giao (ma_phieu_giao, ma_so_bao, ma_dang_ky, ma_doc_gia, dia_chi_giao, nguoi_cap_nhat)
    SELECT dbo.fn_tao_ma('PG', @n + CAST(ROW_NUMBER() OVER (ORDER BY k.ma_dang_ky) AS INT)),
           @ma_so_bao, k.ma_dang_ky, k.ma_doc_gia, d.dia_chi, @nguoi_thuc_hien
    FROM dang_ky AS k JOIN doc_gia AS d ON d.ma_doc_gia = k.ma_doc_gia
    WHERE k.ma_tap_chi = @ma_tap_chi AND k.trang_thai = N'DangHieuLuc' AND k.da_xoa = 0 AND @ngay BETWEEN k.ngay_bat_dau AND k.ngay_ket_thuc;

    UPDATE so_bao SET trang_thai = N'DaChotDanhSach', ngay_cap_nhat = GETDATE() WHERE ma_so_bao = @ma_so_bao;
    SET @moi = N'{"trang_thai":"DaChotDanhSach","so_phieu_giao":' + CAST(@so_luong AS NVARCHAR(10)) + N'}';
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'ChotDanhSach', N'so_bao', @ma_so_bao, N'{"trang_thai":"DaPhatHanh"}', @moi;
    COMMIT;
    SELECT N'' AS loi, @ma_so_bao AS ma;
END;
GO

-- 8.2 Lập lệnh in: số đề xuất = số đăng ký * (1 + % dự phòng), làm tròn lên. Lệnh bị từ chối thì lập lại trên cùng mã
CREATE OR ALTER PROCEDURE [dbo].[sp_lenh_in_create]
(
    @ma_so_bao          VARCHAR(50),
    @phan_tram_du_phong DECIMAL(5, 2), -- NULL: 10%
    @nguong_toi_da      INT,           -- NULL: gấp 1.5 lần số đề xuất
    @ghi_chu            NVARCHAR(500),
    @nguoi_thuc_hien    VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n INT, @ma VARCHAR(50), @tt_so_bao NVARCHAR(20), @tt_lenh NVARCHAR(20), @so_dk INT, @de_xuat INT, @moi NVARCHAR(MAX);
    SET @phan_tram_du_phong = ISNULL(@phan_tram_du_phong, 10);
    IF @phan_tram_du_phong NOT BETWEEN 0 AND 100
    BEGIN SELECT N'Phần trăm dự phòng phải từ 0 đến 100' AS loi, '' AS ma; RETURN; END;

    BEGIN TRAN;
    SELECT @tt_so_bao = trang_thai FROM so_bao WITH (UPDLOCK, HOLDLOCK) WHERE ma_so_bao = @ma_so_bao AND da_xoa = 0;
    IF @tt_so_bao IS NULL
    BEGIN ROLLBACK; SELECT N'Không tìm thấy số báo' AS loi, '' AS ma; RETURN; END;
    IF @tt_so_bao <> N'DaChotDanhSach'
    BEGIN ROLLBACK; SELECT N'Chỉ lập lệnh in cho số báo đã chốt danh sách và chưa in' AS loi, '' AS ma; RETURN; END;
    SELECT @ma = ma_lenh_in, @tt_lenh = trang_thai FROM lenh_in WHERE ma_so_bao = @ma_so_bao;
    IF @ma IS NOT NULL AND @tt_lenh <> N'TuChoi'
    BEGIN ROLLBACK; SELECT N'Số báo này đã có lệnh in ' + @ma AS loi, '' AS ma; RETURN; END;

    SELECT @so_dk = COUNT(*) FROM phieu_giao WHERE ma_so_bao = @ma_so_bao;
    SET @de_xuat = CEILING(@so_dk * (100 + @phan_tram_du_phong) / 100.0);
    SET @nguong_toi_da = ISNULL(@nguong_toi_da, CEILING(@de_xuat * 1.5));
    IF @de_xuat > @nguong_toi_da
    BEGIN
        ROLLBACK;
        SELECT N'Số lượng đề xuất ' + CAST(@de_xuat AS NVARCHAR(10)) + N' vượt ngưỡng tối đa ' + CAST(@nguong_toi_da AS NVARCHAR(10)) AS loi, '' AS ma; RETURN;
    END;

    IF @ma IS NOT NULL
        UPDATE lenh_in SET so_luong_dang_ky = @so_dk, phan_tram_du_phong = @phan_tram_du_phong, so_luong_de_xuat = @de_xuat, nguong_toi_da = @nguong_toi_da,
               so_luong_duyet = NULL, trang_thai = N'ChoDuyet', nguoi_lap = @nguoi_thuc_hien, nguoi_duyet = NULL, ngay_duyet = NULL, ghi_chu = @ghi_chu
        WHERE ma_lenh_in = @ma;
    ELSE
    BEGIN
        SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_lenh_in, 3, 20) AS INT)), 0) + 1
        FROM lenh_in WITH (UPDLOCK, HOLDLOCK) WHERE ma_lenh_in LIKE 'LI%';
        SET @ma = dbo.fn_tao_ma('LI', @n);
        INSERT INTO lenh_in (ma_lenh_in, ma_so_bao, so_luong_dang_ky, phan_tram_du_phong, so_luong_de_xuat, nguong_toi_da, nguoi_lap, ghi_chu)
        VALUES (@ma, @ma_so_bao, @so_dk, @phan_tram_du_phong, @de_xuat, @nguong_toi_da, @nguoi_thuc_hien, @ghi_chu);
    END;
    SET @moi = (SELECT ma_so_bao, so_luong_dang_ky, so_luong_de_xuat, nguong_toi_da FROM lenh_in WHERE ma_lenh_in = @ma FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'LapLenhIn', N'lenh_in', @ma, NULL, @moi;
    COMMIT;
    SELECT N'' AS loi, @ma AS ma;
END;
GO

-- 8.3 Admin duyệt và khoá số lượng, hoặc từ chối
CREATE OR ALTER PROCEDURE [dbo].[sp_lenh_in_duyet]
(
    @ma_lenh_in      VARCHAR(50),
    @dong_y          BIT,
    @so_luong_duyet  INT,              -- NULL: duyệt đúng số đề xuất
    @ghi_chu         NVARCHAR(500),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @trang_thai NVARCHAR(20), @so_dk INT, @de_xuat INT, @nguong INT, @moi NVARCHAR(MAX), @hanh_dong NVARCHAR(50);

    BEGIN TRAN;
    SELECT @trang_thai = trang_thai, @so_dk = so_luong_dang_ky, @de_xuat = so_luong_de_xuat, @nguong = nguong_toi_da
    FROM lenh_in WITH (UPDLOCK, HOLDLOCK) WHERE ma_lenh_in = @ma_lenh_in;
    IF @trang_thai IS NULL
    BEGIN ROLLBACK; SELECT N'Không tìm thấy lệnh in' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai <> N'ChoDuyet'
    BEGIN ROLLBACK; SELECT N'Lệnh in không ở trạng thái chờ duyệt (số lượng đã khoá hoặc đã từ chối)' AS loi, '' AS ma; RETURN; END;

    IF @dong_y = 1
    BEGIN
        SET @so_luong_duyet = ISNULL(@so_luong_duyet, @de_xuat);
        IF @so_luong_duyet > @nguong
        BEGIN ROLLBACK; SELECT N'Số lượng duyệt vượt ngưỡng tối đa ' + CAST(@nguong AS NVARCHAR(10)) AS loi, '' AS ma; RETURN; END;
        IF @so_luong_duyet < @so_dk
        BEGIN ROLLBACK; SELECT N'Số lượng duyệt phải đủ cho ' + CAST(@so_dk AS NVARCHAR(10)) + N' đăng ký' AS loi, '' AS ma; RETURN; END;
        UPDATE lenh_in SET trang_thai = N'DaKhoa', so_luong_duyet = @so_luong_duyet, nguoi_duyet = @nguoi_thuc_hien, ngay_duyet = GETDATE(), ghi_chu = ISNULL(@ghi_chu, ghi_chu)
        WHERE ma_lenh_in = @ma_lenh_in;
        SET @hanh_dong = N'DuyetIn';
    END
    ELSE
    BEGIN
        UPDATE lenh_in SET trang_thai = N'TuChoi', nguoi_duyet = @nguoi_thuc_hien, ngay_duyet = GETDATE(), ghi_chu = ISNULL(@ghi_chu, ghi_chu)
        WHERE ma_lenh_in = @ma_lenh_in;
        SET @hanh_dong = N'TuChoiIn';
    END;
    SET @moi = (SELECT trang_thai, so_luong_duyet, ghi_chu FROM lenh_in WHERE ma_lenh_in = @ma_lenh_in FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, @hanh_dong, N'lenh_in', @ma_lenh_in, N'{"trang_thai":"ChoDuyet"}', @moi;
    COMMIT;
    SELECT N'' AS loi, @ma_lenh_in AS ma;
END;
GO

-- 8.4 Xác nhận in xong: số in thực tế <= số đã duyệt, chuyển số báo sang giai đoạn giao
CREATE OR ALTER PROCEDURE [dbo].[sp_lenh_in_xac_nhan_in]
(
    @ma_lenh_in          VARCHAR(50),
    @so_luong_in_thuc_te INT,
    @ghi_chu             NVARCHAR(500),
    @nguoi_thuc_hien     VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @trang_thai NVARCHAR(20), @duyet INT, @so_dk INT, @ma_so_bao VARCHAR(50), @moi NVARCHAR(MAX);

    BEGIN TRAN;
    SELECT @trang_thai = trang_thai, @duyet = so_luong_duyet, @so_dk = so_luong_dang_ky, @ma_so_bao = ma_so_bao
    FROM lenh_in WITH (UPDLOCK, HOLDLOCK) WHERE ma_lenh_in = @ma_lenh_in;
    IF @trang_thai IS NULL
    BEGIN ROLLBACK; SELECT N'Không tìm thấy lệnh in' AS loi, '' AS ma; RETURN; END;
    IF @trang_thai <> N'DaKhoa'
    BEGIN ROLLBACK; SELECT N'Lệnh in chưa được Admin duyệt hoặc đã in xong' AS loi, '' AS ma; RETURN; END;
    IF @so_luong_in_thuc_te > @duyet
    BEGIN ROLLBACK; SELECT N'Số in thực tế vượt số đã duyệt (' + CAST(@duyet AS NVARCHAR(10)) + N')' AS loi, '' AS ma; RETURN; END;
    IF @so_luong_in_thuc_te < @so_dk
    BEGIN ROLLBACK; SELECT N'Số in thực tế không đủ giao cho ' + CAST(@so_dk AS NVARCHAR(10)) + N' đăng ký' AS loi, '' AS ma; RETURN; END;

    UPDATE lenh_in SET trang_thai = N'DaIn', so_luong_in_thuc_te = @so_luong_in_thuc_te, ngay_hoan_thanh_in = GETDATE(), ghi_chu = ISNULL(@ghi_chu, ghi_chu)
    WHERE ma_lenh_in = @ma_lenh_in;
    UPDATE so_bao SET trang_thai = N'DaIn', ngay_cap_nhat = GETDATE() WHERE ma_so_bao = @ma_so_bao;
    SET @moi = (SELECT trang_thai, so_luong_in_thuc_te FROM lenh_in WHERE ma_lenh_in = @ma_lenh_in FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'XacNhanIn', N'lenh_in', @ma_lenh_in, N'{"trang_thai":"DaKhoa"}', @moi;
    COMMIT;
    SELECT N'' AS loi, @ma_lenh_in AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_lenh_in_get_by_id]
(
    @ma_lenh_in VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT l.ma_lenh_in, l.ma_so_bao, s.ten_so_bao, t.ten_tap_chi, l.so_luong_dang_ky, l.phan_tram_du_phong, l.so_luong_de_xuat, l.nguong_toi_da,
           l.so_luong_duyet, l.so_luong_in_thuc_te, l.trang_thai, l.nguoi_lap, l.nguoi_duyet, l.ngay_duyet, l.ngay_hoan_thanh_in, l.ghi_chu, l.ngay_tao
    FROM lenh_in AS l JOIN so_bao AS s ON s.ma_so_bao = l.ma_so_bao JOIN tap_chi AS t ON t.ma_tap_chi = s.ma_tap_chi
    WHERE l.ma_lenh_in = @ma_lenh_in;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_lenh_in_search]
(
    @page_index INT,
    @page_size  INT,
    @tu_khoa    NVARCHAR(100),
    @ma_so_bao  VARCHAR(50),
    @trang_thai NVARCHAR(20)
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SELECT @tu_khoa = ISNULL(@tu_khoa, N''), @ma_so_bao = ISNULL(@ma_so_bao, ''), @trang_thai = ISNULL(@trang_thai, N'');

    SELECT (ROW_NUMBER() OVER (ORDER BY l.ngay_tao DESC, l.ma_lenh_in DESC)) AS RowNumber,
           l.ma_lenh_in, l.ma_so_bao, s.ten_so_bao, t.ten_tap_chi, l.so_luong_dang_ky, l.phan_tram_du_phong, l.so_luong_de_xuat, l.nguong_toi_da,
           l.so_luong_duyet, l.so_luong_in_thuc_te, l.trang_thai, l.nguoi_lap, l.nguoi_duyet, l.ngay_duyet, l.ngay_hoan_thanh_in, l.ghi_chu, l.ngay_tao
    INTO #Results
    FROM lenh_in AS l JOIN so_bao AS s ON s.ma_so_bao = l.ma_so_bao JOIN tap_chi AS t ON t.ma_tap_chi = s.ma_tap_chi
    WHERE (@tu_khoa = N'' OR t.ten_tap_chi LIKE N'%' + @tu_khoa + N'%' OR s.ten_so_bao LIKE N'%' + @tu_khoa + N'%')
      AND (@ma_so_bao = '' OR l.ma_so_bao = @ma_so_bao)
      AND (@trang_thai = N'' OR l.trang_thai = @trang_thai);

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

/* ===================== 9. PHIẾU GIAO =====================
   ChoGiao -> DangGiao -> DaGiao / GiaoThatBai ; GiaoThatBai -> DangGiao (giao lại) */

CREATE OR ALTER PROCEDURE [dbo].[sp_phieu_giao_cap_nhat]
(
    @ma_phieu_giao   VARCHAR(50),
    @trang_thai      NVARCHAR(20),
    @ghi_chu         NVARCHAR(500),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @hien_tai NVARCHAR(20), @ma_so_bao VARCHAR(50), @tt_so_bao NVARCHAR(20), @cu NVARCHAR(MAX), @moi NVARCHAR(MAX);

    BEGIN TRAN;
    SELECT @hien_tai = trang_thai, @ma_so_bao = ma_so_bao FROM phieu_giao WITH (UPDLOCK, HOLDLOCK) WHERE ma_phieu_giao = @ma_phieu_giao;
    IF @hien_tai IS NULL
    BEGIN ROLLBACK; SELECT N'Không tìm thấy phiếu giao' AS loi, '' AS ma; RETURN; END;
    SELECT @tt_so_bao = trang_thai FROM so_bao WITH (UPDLOCK, HOLDLOCK) WHERE ma_so_bao = @ma_so_bao;
    IF @tt_so_bao <> N'DaIn'
    BEGIN ROLLBACK; SELECT N'Số báo chưa in xong hoặc đã giao hoàn tất' AS loi, '' AS ma; RETURN; END;
    IF NOT ((@hien_tai = N'ChoGiao' AND @trang_thai = N'DangGiao')
         OR (@hien_tai = N'DangGiao' AND @trang_thai IN (N'DaGiao', N'GiaoThatBai'))
         OR (@hien_tai = N'GiaoThatBai' AND @trang_thai = N'DangGiao'))
    BEGIN ROLLBACK; SELECT N'Không thể chuyển phiếu giao từ ' + @hien_tai + N' sang ' + @trang_thai AS loi, '' AS ma; RETURN; END;

    UPDATE phieu_giao SET trang_thai = @trang_thai, nguoi_cap_nhat = @nguoi_thuc_hien, ngay_cap_nhat = GETDATE(), ghi_chu = ISNULL(@ghi_chu, ghi_chu),
           ngay_giao = CASE WHEN @trang_thai IN (N'DaGiao', N'GiaoThatBai') THEN GETDATE() ELSE NULL END
    WHERE ma_phieu_giao = @ma_phieu_giao;
    SET @cu = N'{"trang_thai":"' + @hien_tai + N'"}';
    SET @moi = N'{"trang_thai":"' + @trang_thai + N'"}';
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'CapNhatGiao', N'phieu_giao', @ma_phieu_giao, @cu, @moi;

    -- mọi phiếu đã giao xong thì số báo hoàn thành
    IF NOT EXISTS (SELECT 1 FROM phieu_giao WHERE ma_so_bao = @ma_so_bao AND trang_thai <> N'DaGiao')
    BEGIN
        UPDATE so_bao SET trang_thai = N'HoanThanh', ngay_cap_nhat = GETDATE() WHERE ma_so_bao = @ma_so_bao;
        EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'HoanThanh', N'so_bao', @ma_so_bao, N'{"trang_thai":"DaIn"}', N'{"trang_thai":"HoanThanh"}';
    END;
    COMMIT;
    SELECT N'' AS loi, @ma_phieu_giao AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_phieu_giao_get_by_id]
(
    @ma_phieu_giao VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.ma_phieu_giao, p.ma_so_bao, s.ten_so_bao, t.ten_tap_chi, p.ma_dang_ky, p.ma_doc_gia, d.ho_ten, d.so_dien_thoai,
           p.dia_chi_giao, p.trang_thai, p.ngay_giao, p.nguoi_cap_nhat, p.ghi_chu, p.ngay_tao, p.ngay_cap_nhat
    FROM phieu_giao AS p
    JOIN so_bao AS s ON s.ma_so_bao = p.ma_so_bao JOIN tap_chi AS t ON t.ma_tap_chi = s.ma_tap_chi
    JOIN doc_gia AS d ON d.ma_doc_gia = p.ma_doc_gia
    WHERE p.ma_phieu_giao = @ma_phieu_giao;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_phieu_giao_search]
(
    @page_index INT,
    @page_size  INT,
    @tu_khoa    NVARCHAR(100),
    @ma_so_bao  VARCHAR(50),
    @ma_doc_gia VARCHAR(50),
    @trang_thai NVARCHAR(20)
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SELECT @tu_khoa = ISNULL(@tu_khoa, N''), @ma_so_bao = ISNULL(@ma_so_bao, ''), @ma_doc_gia = ISNULL(@ma_doc_gia, ''), @trang_thai = ISNULL(@trang_thai, N'');

    SELECT (ROW_NUMBER() OVER (ORDER BY s.ngay_phat_hanh DESC, p.ma_phieu_giao ASC)) AS RowNumber,
           p.ma_phieu_giao, p.ma_so_bao, s.ten_so_bao, t.ten_tap_chi, p.ma_dang_ky, p.ma_doc_gia, d.ho_ten, d.so_dien_thoai,
           p.dia_chi_giao, p.trang_thai, p.ngay_giao, p.nguoi_cap_nhat, p.ghi_chu, p.ngay_tao, p.ngay_cap_nhat
    INTO #Results
    FROM phieu_giao AS p
    JOIN so_bao AS s ON s.ma_so_bao = p.ma_so_bao JOIN tap_chi AS t ON t.ma_tap_chi = s.ma_tap_chi
    JOIN doc_gia AS d ON d.ma_doc_gia = p.ma_doc_gia
    WHERE (@tu_khoa = N'' OR d.ho_ten LIKE N'%' + @tu_khoa + N'%' OR p.dia_chi_giao LIKE N'%' + @tu_khoa + N'%')
      AND (@ma_so_bao = '' OR p.ma_so_bao = @ma_so_bao)
      AND (@ma_doc_gia = '' OR p.ma_doc_gia = @ma_doc_gia)
      AND (@trang_thai = N'' OR p.trang_thai = @trang_thai);

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

/* ===================== 10. HÀNG ĐỢI TÁC VỤ + EMAIL ===================== */

-- 10.1 Worker lấy việc: chuyển ChoXuLy -> DangXuLy rồi trả về. Việc bị treo quá 10 phút (tắt máy giữa chừng) được lấy lại
CREATE OR ALTER PROCEDURE [dbo].[sp_tac_vu_nen_lay]
(
    @so_luong INT
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRAN;
    SELECT TOP (@so_luong) ma_tac_vu
    INTO #Viec
    FROM tac_vu_nen WITH (UPDLOCK, HOLDLOCK)
    WHERE (trang_thai = N'ChoXuLy' AND chay_luc <= GETDATE())
       OR (trang_thai = N'DangXuLy' AND bat_dau_luc < DATEADD(MINUTE, -10, GETDATE()))
    ORDER BY chay_luc, ma_tac_vu;
    UPDATE tac_vu_nen SET trang_thai = N'DangXuLy', bat_dau_luc = GETDATE(), so_lan_thu = so_lan_thu + 1
    WHERE ma_tac_vu IN (SELECT ma_tac_vu FROM #Viec);
    COMMIT;
    SELECT ma_tac_vu, loai_tac_vu, du_lieu, trang_thai, so_lan_thu, so_lan_thu_toi_da, nguoi_tao, ngay_tao
    FROM tac_vu_nen WHERE ma_tac_vu IN (SELECT ma_tac_vu FROM #Viec) ORDER BY ngay_tao;
    DROP TABLE #Viec;
END;
GO

-- 10.2 Worker báo kết quả. Lỗi mà chưa hết số lần thử thì hẹn chạy lại sau 1 phút * số lần đã thử
CREATE OR ALTER PROCEDURE [dbo].[sp_tac_vu_nen_ket_thuc]
(
    @ma_tac_vu  VARCHAR(50),
    @thanh_cong BIT,
    @loi        NVARCHAR(1000),
    @ket_qua    NVARCHAR(500)
)
AS
BEGIN
    SET NOCOUNT ON;
    IF @thanh_cong = 1
        UPDATE tac_vu_nen SET trang_thai = N'HoanThanh', ket_thuc_luc = GETDATE(), ket_qua = @ket_qua, loi_gan_nhat = NULL WHERE ma_tac_vu = @ma_tac_vu;
    ELSE
        UPDATE tac_vu_nen SET loi_gan_nhat = @loi, ket_thuc_luc = GETDATE(),
               trang_thai = CASE WHEN so_lan_thu >= so_lan_thu_toi_da THEN N'ThatBai' ELSE N'ChoXuLy' END,
               chay_luc = DATEADD(MINUTE, so_lan_thu, GETDATE())
        WHERE ma_tac_vu = @ma_tac_vu;
    SELECT N'' AS loi, @ma_tac_vu AS ma;
END;
GO

-- 10.3 Admin cho chạy lại tác vụ thất bại
CREATE OR ALTER PROCEDURE [dbo].[sp_tac_vu_nen_chay_lai]
(
    @ma_tac_vu       VARCHAR(50),
    @nguoi_thuc_hien VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM tac_vu_nen WHERE ma_tac_vu = @ma_tac_vu AND trang_thai = N'ThatBai')
    BEGIN SELECT N'Chỉ chạy lại được tác vụ đang ở trạng thái Thất bại' AS loi, '' AS ma; RETURN; END;
    BEGIN TRAN;
    UPDATE tac_vu_nen SET trang_thai = N'ChoXuLy', so_lan_thu = 0, chay_luc = GETDATE() WHERE ma_tac_vu = @ma_tac_vu;
    EXEC sp_nhat_ky_ghi @nguoi_thuc_hien, N'ChayLai', N'tac_vu_nen', @ma_tac_vu;
    COMMIT;
    SELECT N'' AS loi, @ma_tac_vu AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_tac_vu_nen_search]
(
    @page_index INT,
    @page_size  INT,
    @trang_thai NVARCHAR(20)
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SET @trang_thai = ISNULL(@trang_thai, N'');
    SELECT (ROW_NUMBER() OVER (ORDER BY ngay_tao DESC, ma_tac_vu DESC)) AS RowNumber,
           ma_tac_vu, loai_tac_vu, du_lieu, trang_thai, so_lan_thu, so_lan_thu_toi_da, loi_gan_nhat, ket_qua, chay_luc, bat_dau_luc, ket_thuc_luc, nguoi_tao, ngay_tao
    INTO #Results
    FROM tac_vu_nen WHERE (@trang_thai = N'' OR trang_thai = @trang_thai);

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

-- 10.4 Người nhận email "số báo mới": độc giả có đăng ký còn hiệu lực vào ngày phát hành
CREATE OR ALTER PROCEDURE [dbo].[sp_so_bao_nguoi_nhan_email]
(
    @ma_so_bao VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT DISTINCT d.ma_doc_gia, d.ho_ten, d.email
    FROM so_bao AS s
    JOIN dang_ky AS k ON k.ma_tap_chi = s.ma_tap_chi AND k.trang_thai = N'DangHieuLuc' AND k.da_xoa = 0
                     AND s.ngay_phat_hanh BETWEEN k.ngay_bat_dau AND k.ngay_ket_thuc
    JOIN doc_gia AS d ON d.ma_doc_gia = k.ma_doc_gia AND d.da_xoa = 0
    WHERE s.ma_so_bao = @ma_so_bao;
END;
GO

-- 10.5 Tạo dòng nhật ký email trước khi gửi. Cùng tác vụ + cùng người nhận đã gửi rồi thì trả ma = '' (để không gửi trùng khi chạy lại)
CREATE OR ALTER PROCEDURE [dbo].[sp_nhat_ky_email_create]
(
    @loai_email NVARCHAR(30),
    @email_nhan VARCHAR(150),
    @ma_doc_gia VARCHAR(50),
    @ma_so_bao  VARCHAR(50),
    @ma_hoa_don VARCHAR(50),
    @ma_tac_vu  VARCHAR(50),
    @tieu_de    NVARCHAR(255),
    @noi_dung   NVARCHAR(MAX)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n INT, @ma VARCHAR(50), @trang_thai NVARCHAR(20);
    BEGIN TRAN;
    IF @ma_tac_vu IS NOT NULL
        SELECT @ma = ma_email, @trang_thai = trang_thai FROM nhat_ky_email WITH (UPDLOCK, HOLDLOCK) WHERE ma_tac_vu = @ma_tac_vu AND email_nhan = @email_nhan;
    IF @trang_thai = N'DaGui'
    BEGIN COMMIT; SELECT N'' AS loi, '' AS ma; RETURN; END;
    IF @ma IS NULL
    BEGIN
        SELECT @n = ISNULL(MAX(TRY_CAST(SUBSTRING(ma_email, 3, 20) AS INT)), 0) + 1
        FROM nhat_ky_email WITH (UPDLOCK, HOLDLOCK) WHERE ma_email LIKE 'EM%';
        SET @ma = dbo.fn_tao_ma('EM', @n);
        INSERT INTO nhat_ky_email (ma_email, loai_email, email_nhan, ma_doc_gia, ma_so_bao, ma_hoa_don, ma_tac_vu, tieu_de, noi_dung)
        VALUES (@ma, @loai_email, @email_nhan, @ma_doc_gia, @ma_so_bao, @ma_hoa_don, @ma_tac_vu, @tieu_de, @noi_dung);
    END;
    COMMIT;
    SELECT N'' AS loi, @ma AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_nhat_ky_email_cap_nhat]
(
    @ma_email   VARCHAR(50),
    @thanh_cong BIT,
    @loi        NVARCHAR(1000)
)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE nhat_ky_email
    SET trang_thai = CASE WHEN @thanh_cong = 1 THEN N'DaGui' ELSE N'ThatBai' END,
        ngay_gui = CASE WHEN @thanh_cong = 1 THEN GETDATE() ELSE NULL END,
        so_lan_thu = so_lan_thu + 1, loi_gan_nhat = @loi
    WHERE ma_email = @ma_email;
    SELECT N'' AS loi, @ma_email AS ma;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_nhat_ky_email_search]
(
    @page_index INT,
    @page_size  INT,
    @tu_khoa    NVARCHAR(100),
    @loai_email NVARCHAR(30),
    @trang_thai NVARCHAR(20),
    @ma_so_bao  VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SELECT @tu_khoa = ISNULL(@tu_khoa, N''), @loai_email = ISNULL(@loai_email, N''), @trang_thai = ISNULL(@trang_thai, N''), @ma_so_bao = ISNULL(@ma_so_bao, '');
    SELECT (ROW_NUMBER() OVER (ORDER BY ngay_tao DESC, ma_email DESC)) AS RowNumber,
           ma_email, loai_email, email_nhan, ma_doc_gia, ma_so_bao, ma_hoa_don, ma_tac_vu, tieu_de, trang_thai, so_lan_thu, loi_gan_nhat, ngay_tao, ngay_gui
    INTO #Results
    FROM nhat_ky_email
    WHERE (@tu_khoa = N'' OR email_nhan LIKE N'%' + @tu_khoa + N'%' OR tieu_de LIKE N'%' + @tu_khoa + N'%')
      AND (@loai_email = N'' OR loai_email = @loai_email)
      AND (@trang_thai = N'' OR trang_thai = @trang_thai)
      AND (@ma_so_bao = '' OR ma_so_bao = @ma_so_bao);

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

/* ===================== 11. BÁO CÁO ===================== */

-- 11.1 Số lượng phát hành. @nhom_theo: so_bao (mặc định) | tap_chi | thang
CREATE OR ALTER PROCEDURE [dbo].[sp_bao_cao_so_luong_phat_hanh]
(
    @tu_ngay    DATE,
    @den_ngay   DATE,
    @ma_tap_chi VARCHAR(50),
    @nhom_theo  VARCHAR(20)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT @ma_tap_chi = ISNULL(@ma_tap_chi, ''), @nhom_theo = ISNULL(@nhom_theo, '');

    SELECT s.ma_so_bao, s.ma_tap_chi, t.ten_tap_chi, s.ten_so_bao, s.ngay_phat_hanh,
           CONVERT(VARCHAR(7), s.ngay_phat_hanh, 120) AS thang,
           ISNULL(l.so_luong_dang_ky, 0) AS so_luong_dang_ky, ISNULL(l.so_luong_duyet, 0) AS so_luong_duyet, ISNULL(l.so_luong_in_thuc_te, 0) AS so_luong_in,
           (SELECT COUNT(*) FROM phieu_giao p WHERE p.ma_so_bao = s.ma_so_bao AND p.trang_thai = N'DaGiao') AS so_da_giao,
           (SELECT COUNT(*) FROM phieu_giao p WHERE p.ma_so_bao = s.ma_so_bao AND p.trang_thai = N'GiaoThatBai') AS so_that_bai
    INTO #Goc
    FROM so_bao AS s JOIN tap_chi AS t ON t.ma_tap_chi = s.ma_tap_chi
    LEFT JOIN lenh_in AS l ON l.ma_so_bao = s.ma_so_bao
    WHERE s.da_xoa = 0 AND s.trang_thai <> N'Nhap'
      AND (@tu_ngay IS NULL OR s.ngay_phat_hanh >= @tu_ngay)
      AND (@den_ngay IS NULL OR s.ngay_phat_hanh <= @den_ngay)
      AND (@ma_tap_chi = '' OR s.ma_tap_chi = @ma_tap_chi);

    IF @nhom_theo = 'tap_chi'
        SELECT ma_tap_chi AS ma, ten_tap_chi AS ten, COUNT(*) AS so_ky_phat_hanh, SUM(so_luong_dang_ky) AS so_luong_dang_ky, SUM(so_luong_duyet) AS so_luong_duyet,
               SUM(so_luong_in) AS so_luong_in, SUM(so_da_giao) AS so_da_giao, SUM(so_that_bai) AS so_that_bai
        FROM #Goc GROUP BY ma_tap_chi, ten_tap_chi ORDER BY ma_tap_chi;
    ELSE IF @nhom_theo = 'thang'
        SELECT thang AS ma, thang AS ten, COUNT(*) AS so_ky_phat_hanh, SUM(so_luong_dang_ky) AS so_luong_dang_ky, SUM(so_luong_duyet) AS so_luong_duyet,
               SUM(so_luong_in) AS so_luong_in, SUM(so_da_giao) AS so_da_giao, SUM(so_that_bai) AS so_that_bai
        FROM #Goc GROUP BY thang ORDER BY thang;
    ELSE
        SELECT ma_so_bao AS ma, ten_tap_chi + N' - ' + ten_so_bao AS ten, 1 AS so_ky_phat_hanh, so_luong_dang_ky, so_luong_duyet, so_luong_in, so_da_giao, so_that_bai
        FROM #Goc ORDER BY ngay_phat_hanh, ma_so_bao;
    DROP TABLE #Goc;
END;
GO

-- 11.2 Doanh thu = các lần thanh toán thành công. @nhom_theo: thang (mặc định) | tap_chi | phuong_thuc | ngay
CREATE OR ALTER PROCEDURE [dbo].[sp_bao_cao_doanh_thu]
(
    @tu_ngay    DATE,
    @den_ngay   DATE,
    @ma_tap_chi VARCHAR(50),
    @nhom_theo  VARCHAR(20)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT @ma_tap_chi = ISNULL(@ma_tap_chi, ''), @nhom_theo = ISNULL(@nhom_theo, '');

    SELECT p.so_tien,
           CASE WHEN @nhom_theo = 'tap_chi'     THEN CAST(k.ma_tap_chi AS NVARCHAR(50))
                WHEN @nhom_theo = 'phuong_thuc' THEN p.phuong_thuc
                WHEN @nhom_theo = 'ngay'        THEN CONVERT(NVARCHAR(10), p.ngay_thanh_toan, 120)
                ELSE CONVERT(NVARCHAR(7), p.ngay_thanh_toan, 120) END AS ma,
           CASE WHEN @nhom_theo = 'tap_chi'     THEN t.ten_tap_chi
                WHEN @nhom_theo = 'phuong_thuc' THEN p.phuong_thuc
                WHEN @nhom_theo = 'ngay'        THEN CONVERT(NVARCHAR(10), p.ngay_thanh_toan, 120)
                ELSE CONVERT(NVARCHAR(7), p.ngay_thanh_toan, 120) END AS ten
    INTO #Goc
    FROM thanh_toan AS p
    JOIN hoa_don AS h ON h.ma_hoa_don = p.ma_hoa_don
    JOIN dang_ky AS k ON k.ma_dang_ky = h.ma_dang_ky
    JOIN tap_chi AS t ON t.ma_tap_chi = k.ma_tap_chi
    WHERE p.trang_thai = N'ThanhCong'
      AND (@tu_ngay IS NULL OR p.ngay_thanh_toan >= @tu_ngay)
      AND (@den_ngay IS NULL OR p.ngay_thanh_toan < DATEADD(DAY, 1, @den_ngay))
      AND (@ma_tap_chi = '' OR k.ma_tap_chi = @ma_tap_chi);

    SELECT ma, ten, COUNT(*) AS so_giao_dich, SUM(so_tien) AS doanh_thu FROM #Goc GROUP BY ma, ten ORDER BY ma;
    DROP TABLE #Goc;
END;
GO

-- 11.3 Các thẻ KPI cho dashboard
CREATE OR ALTER PROCEDURE [dbo].[sp_bao_cao_tong_quan]
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @dau_thang DATE, @hom_nay DATE;
    SET @hom_nay = CAST(GETDATE() AS DATE);
    SET @dau_thang = DATEADD(DAY, 1 - DAY(@hom_nay), @hom_nay);

    SELECT
        (SELECT ISNULL(SUM(so_tien), 0) FROM thanh_toan WHERE trang_thai = N'ThanhCong') AS tong_doanh_thu,
        (SELECT ISNULL(SUM(so_tien), 0) FROM thanh_toan WHERE trang_thai = N'ThanhCong' AND ngay_thanh_toan >= @dau_thang) AS doanh_thu_thang_nay,
        (SELECT ISNULL(SUM(so_tien), 0) FROM thanh_toan WHERE trang_thai = N'ThanhCong' AND ngay_thanh_toan >= DATEADD(MONTH, -1, @dau_thang) AND ngay_thanh_toan < @dau_thang) AS doanh_thu_thang_truoc,
        (SELECT ISNULL(SUM(thanh_tien), 0) FROM hoa_don WHERE trang_thai = N'ChuaThanhToan' AND da_xoa = 0) AS tien_cho_thu,
        (SELECT COUNT(*) FROM dang_ky WHERE trang_thai = N'DangHieuLuc' AND da_xoa = 0) AS dang_ky_hieu_luc,
        (SELECT COUNT(*) FROM dang_ky WHERE trang_thai = N'ChoThanhToan' AND da_xoa = 0) AS dang_ky_cho_thanh_toan,
        (SELECT COUNT(*) FROM dang_ky WHERE trang_thai = N'DangHieuLuc' AND da_xoa = 0 AND ngay_ket_thuc <= DATEADD(DAY, 30, @hom_nay)) AS dang_ky_sap_het_han,
        (SELECT COUNT(*) FROM doc_gia WHERE da_xoa = 0) AS tong_doc_gia,
        (SELECT COUNT(*) FROM tap_chi WHERE da_xoa = 0 AND trang_thai = N'DangPhatHanh') AS tap_chi_dang_phat_hanh,
        (SELECT COUNT(*) FROM so_bao WHERE da_xoa = 0 AND trang_thai <> N'Nhap' AND ngay_phat_hanh >= @dau_thang AND ngay_phat_hanh < DATEADD(MONTH, 1, @dau_thang)) AS so_bao_thang_nay,
        (SELECT COUNT(*) FROM lenh_in WHERE trang_thai = N'ChoDuyet') AS lenh_in_cho_duyet,
        (SELECT COUNT(*) FROM nhat_ky_email WHERE trang_thai = N'ThatBai') AS email_that_bai;
END;
GO

/* ===================== 12. NHẬT KÝ HỆ THỐNG + PHIÊN BẢN ===================== */

CREATE OR ALTER PROCEDURE [dbo].[sp_nhat_ky_he_thong_search]
(
    @page_index    INT,
    @page_size     INT,
    @ma_nguoi_dung VARCHAR(50),
    @hanh_dong     NVARCHAR(50),
    @ten_bang      NVARCHAR(100),
    @tu_ngay       DATE,
    @den_ngay      DATE
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RecordCount BIGINT;
    SELECT @ma_nguoi_dung = ISNULL(@ma_nguoi_dung, ''), @hanh_dong = ISNULL(@hanh_dong, N''), @ten_bang = ISNULL(@ten_bang, N'');
    SELECT (ROW_NUMBER() OVER (ORDER BY k.thoi_gian DESC, k.ma_nhat_ky DESC)) AS RowNumber,
           k.ma_nhat_ky, k.ma_nguoi_dung, n.ho_ten, k.hanh_dong, k.ten_bang, k.ma_ban_ghi, k.du_lieu_cu, k.du_lieu_moi, k.thoi_gian
    INTO #Results
    FROM nhat_ky_he_thong AS k LEFT JOIN nguoi_dung AS n ON n.ma_nguoi_dung = k.ma_nguoi_dung
    WHERE (@ma_nguoi_dung = '' OR k.ma_nguoi_dung = @ma_nguoi_dung)
      AND (@hanh_dong = N'' OR k.hanh_dong = @hanh_dong)
      AND (@ten_bang = N'' OR k.ten_bang = @ten_bang)
      AND (@tu_ngay IS NULL OR k.thoi_gian >= @tu_ngay)
      AND (@den_ngay IS NULL OR k.thoi_gian < DATEADD(DAY, 1, @den_ngay));

    SELECT @RecordCount = COUNT(*) FROM #Results;
    SELECT *, @RecordCount AS RecordCount FROM #Results
    WHERE @page_size = 0 OR RowNumber BETWEEN (@page_index - 1) * @page_size + 1 AND @page_index * @page_size
    ORDER BY RowNumber;
    DROP TABLE #Results;
END;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_lich_su_phien_ban_get]
(
    @ten_bang   NVARCHAR(100),
    @ma_ban_ghi VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ma_phien_ban, ten_bang, ma_ban_ghi, so_phien_ban, du_lieu, nguoi_thay_doi, thoi_gian
    FROM lich_su_phien_ban WHERE ten_bang = @ten_bang AND ma_ban_ghi = @ma_ban_ghi ORDER BY so_phien_ban;
END;
GO
