create database QL_BaoChi_TapChi
use QL_BaoChi_TapChi

/* =====================================================================
   PHẦN 1. TẠO BẢNG
   ===================================================================== */

/* ---------- 1. nguoi_dung: tài khoản đăng nhập ---------- */
CREATE TABLE [dbo].[nguoi_dung](
    [ma_nguoi_dung]   [varchar](50)   NOT NULL,
    [tai_khoan]       [varchar](50)   NOT NULL,
    [mat_khau]        [varchar](255)  NOT NULL,     -- SHA-256 HEX
    [email]           [varchar](150)  NOT NULL,
    [ho_ten]          [nvarchar](100) NOT NULL,
    [so_dien_thoai]   [varchar](15)   NULL,
    [vai_tro]         [varchar](30)   NOT NULL,     -- Admin / BienTapVien / DocGia
    [trang_thai]      [nvarchar](20)  NOT NULL CONSTRAINT [DF_nguoi_dung_trang_thai] DEFAULT N'HoatDong',
    [lan_dang_nhap_cuoi] [datetime]   NULL,
    [ngay_tao]        [datetime]      NOT NULL CONSTRAINT [DF_nguoi_dung_ngay_tao] DEFAULT GETDATE(),
    [ngay_cap_nhat]   [datetime]      NULL,
    [da_xoa]          [bit]           NOT NULL CONSTRAINT [DF_nguoi_dung_da_xoa] DEFAULT 0,
    CONSTRAINT [PK_nguoi_dung] PRIMARY KEY CLUSTERED ([ma_nguoi_dung] ASC),
    CONSTRAINT [UQ_nguoi_dung_tai_khoan] UNIQUE ([tai_khoan]),
    CONSTRAINT [UQ_nguoi_dung_email] UNIQUE ([email]),
    CONSTRAINT [CK_nguoi_dung_vai_tro] CHECK ([vai_tro] IN ('Admin', 'BienTapVien', 'DocGia')),
    CONSTRAINT [CK_nguoi_dung_trang_thai] CHECK ([trang_thai] IN (N'HoatDong', N'Khoa'))
)
GO

/* ---------- 2. token_dat_lai_mat_khau: quên mật khẩu ---------- */
CREATE TABLE [dbo].[token_dat_lai_mat_khau](
    [ma_token]        [varchar](50)   NOT NULL,
    [ma_nguoi_dung]   [varchar](50)   NOT NULL,
    [token]           [varchar](255)  NOT NULL,
    [het_han_luc]     [datetime]      NOT NULL,
    [da_su_dung]      [bit]           NOT NULL CONSTRAINT [DF_token_dlmk_da_su_dung] DEFAULT 0,
    [ngay_tao]        [datetime]      NOT NULL CONSTRAINT [DF_token_dlmk_ngay_tao] DEFAULT GETDATE(),
    CONSTRAINT [PK_token_dat_lai_mat_khau] PRIMARY KEY CLUSTERED ([ma_token] ASC),
    CONSTRAINT [FK_token_dlmk_nguoi_dung] FOREIGN KEY ([ma_nguoi_dung]) REFERENCES [dbo].[nguoi_dung]([ma_nguoi_dung])
)
GO

/* ---------- 3. token_lam_moi: refresh token cho JWT ---------- */
CREATE TABLE [dbo].[token_lam_moi](
    [ma_token]        [varchar](50)   NOT NULL,
    [ma_nguoi_dung]   [varchar](50)   NOT NULL,
    [token]           [varchar](255)  NOT NULL,
    [het_han_luc]     [datetime]      NOT NULL,
    [thu_hoi_luc]     [datetime]      NULL,
    [ngay_tao]        [datetime]      NOT NULL CONSTRAINT [DF_token_lam_moi_ngay_tao] DEFAULT GETDATE(),
    CONSTRAINT [PK_token_lam_moi] PRIMARY KEY CLUSTERED ([ma_token] ASC),
    CONSTRAINT [FK_token_lam_moi_nguoi_dung] FOREIGN KEY ([ma_nguoi_dung]) REFERENCES [dbo].[nguoi_dung]([ma_nguoi_dung])
)
GO

/* ---------- 4. doc_gia: hồ sơ nhận báo (readers) ----------
   ma_nguoi_dung NULL = độc giả do Admin tạo, chưa có tài khoản */
CREATE TABLE [dbo].[doc_gia](
    [ma_doc_gia]      [varchar](50)   NOT NULL,
    [ma_nguoi_dung]   [varchar](50)   NULL,
    [ho_ten]          [nvarchar](100) NOT NULL,
    [email]           [varchar](150)  NOT NULL,
    [so_dien_thoai]   [varchar](15)   NULL,
    [dia_chi]         [nvarchar](255) NOT NULL,     -- địa chỉ nhận báo
    [ghi_chu]         [nvarchar](500) NULL,
    [ngay_tao]        [datetime]      NOT NULL CONSTRAINT [DF_doc_gia_ngay_tao] DEFAULT GETDATE(),
    [ngay_cap_nhat]   [datetime]      NULL,
    [da_xoa]          [bit]           NOT NULL CONSTRAINT [DF_doc_gia_da_xoa] DEFAULT 0,
    CONSTRAINT [PK_doc_gia] PRIMARY KEY CLUSTERED ([ma_doc_gia] ASC),
    CONSTRAINT [FK_doc_gia_nguoi_dung] FOREIGN KEY ([ma_nguoi_dung]) REFERENCES [dbo].[nguoi_dung]([ma_nguoi_dung])
)
GO
CREATE UNIQUE INDEX [UX_doc_gia_ma_nguoi_dung] ON [dbo].[doc_gia]([ma_nguoi_dung]) WHERE [ma_nguoi_dung] IS NOT NULL
GO

/* ---------- 5. tap_chi: ấn phẩm (publications) ---------- */
CREATE TABLE [dbo].[tap_chi](
    [ma_tap_chi]      [varchar](50)    NOT NULL,
    [ten_tap_chi]     [nvarchar](200)  NOT NULL,
    [mo_ta]           [nvarchar](1000) NULL,
    [chu_ky_phat_hanh] [nvarchar](20)  NOT NULL,    -- Tuan / NuaThang / Thang / Quy
    [gia_ban_le]      [decimal](18, 0) NOT NULL,
    [anh_bia]         [varchar](300)   NULL,
    [trang_thai]      [nvarchar](20)   NOT NULL CONSTRAINT [DF_tap_chi_trang_thai] DEFAULT N'DangPhatHanh',
    [ngay_tao]        [datetime]       NOT NULL CONSTRAINT [DF_tap_chi_ngay_tao] DEFAULT GETDATE(),
    [ngay_cap_nhat]   [datetime]       NULL,
    [da_xoa]          [bit]            NOT NULL CONSTRAINT [DF_tap_chi_da_xoa] DEFAULT 0,
    CONSTRAINT [PK_tap_chi] PRIMARY KEY CLUSTERED ([ma_tap_chi] ASC),
    CONSTRAINT [CK_tap_chi_chu_ky] CHECK ([chu_ky_phat_hanh] IN (N'Tuan', N'NuaThang', N'Thang', N'Quy')),
    CONSTRAINT [CK_tap_chi_gia] CHECK ([gia_ban_le] >= 0),
    CONSTRAINT [CK_tap_chi_trang_thai] CHECK ([trang_thai] IN (N'DangPhatHanh', N'NgungPhatHanh'))
)
GO

/* ---------- 6. so_bao: từng kỳ của tạp chí (issues) ----------
   Trạng thái: Nhap -> DaPhatHanh -> DaChotDanhSach -> DaIn -> HoanThanh */
CREATE TABLE [dbo].[so_bao](
    [ma_so_bao]       [varchar](50)    NOT NULL,
    [ma_tap_chi]      [varchar](50)    NOT NULL,
    [ten_so_bao]      [nvarchar](100)  NOT NULL,    -- VD: Số 12/2026
    [so_ky]           [int]            NOT NULL,
    [ngay_phat_hanh]  [date]           NOT NULL,
    [mo_ta]           [nvarchar](1000) NULL,
    [trang_thai]      [nvarchar](20)   NOT NULL CONSTRAINT [DF_so_bao_trang_thai] DEFAULT N'Nhap',
    [phat_hanh_luc]   [datetime]       NULL,        -- lúc bấm "Phát hành"
    [nguoi_phat_hanh] [varchar](50)    NULL,
    [ngay_tao]        [datetime]       NOT NULL CONSTRAINT [DF_so_bao_ngay_tao] DEFAULT GETDATE(),
    [ngay_cap_nhat]   [datetime]       NULL,
    [da_xoa]          [bit]            NOT NULL CONSTRAINT [DF_so_bao_da_xoa] DEFAULT 0,
    CONSTRAINT [PK_so_bao] PRIMARY KEY CLUSTERED ([ma_so_bao] ASC),
    CONSTRAINT [FK_so_bao_tap_chi] FOREIGN KEY ([ma_tap_chi]) REFERENCES [dbo].[tap_chi]([ma_tap_chi]),
    CONSTRAINT [FK_so_bao_nguoi_phat_hanh] FOREIGN KEY ([nguoi_phat_hanh]) REFERENCES [dbo].[nguoi_dung]([ma_nguoi_dung]),
    CONSTRAINT [UQ_so_bao_tap_chi_ten] UNIQUE ([ma_tap_chi], [ten_so_bao]),
    CONSTRAINT [CK_so_bao_so_ky] CHECK ([so_ky] > 0),
    CONSTRAINT [CK_so_bao_trang_thai] CHECK ([trang_thai] IN (N'Nhap', N'DaPhatHanh', N'DaChotDanhSach', N'DaIn', N'HoanThanh'))
)
GO

/* ---------- 7. goi_dang_ky: template subscription ---------- */
CREATE TABLE [dbo].[goi_dang_ky](
    [ma_goi]          [varchar](50)    NOT NULL,
    [ma_tap_chi]      [varchar](50)    NOT NULL,
    [ten_goi]         [nvarchar](100)  NOT NULL,
    [so_thang]        [int]            NOT NULL,
    [gia_goc]         [decimal](18, 0) NOT NULL,
    [phan_tram_chiet_khau] [decimal](5, 2) NOT NULL CONSTRAINT [DF_goi_dang_ky_ck] DEFAULT 0,
    [gia_sau_chiet_khau] AS (CAST([gia_goc] * (100 - [phan_tram_chiet_khau]) / 100 AS DECIMAL(18, 0))) PERSISTED,
    [mo_ta]           [nvarchar](500)  NULL,
    [trang_thai]      [nvarchar](20)   NOT NULL CONSTRAINT [DF_goi_dang_ky_trang_thai] DEFAULT N'HienThi',
    [ngay_tao]        [datetime]       NOT NULL CONSTRAINT [DF_goi_dang_ky_ngay_tao] DEFAULT GETDATE(),
    [ngay_cap_nhat]   [datetime]       NULL,
    [da_xoa]          [bit]            NOT NULL CONSTRAINT [DF_goi_dang_ky_da_xoa] DEFAULT 0,
    CONSTRAINT [PK_goi_dang_ky] PRIMARY KEY CLUSTERED ([ma_goi] ASC),
    CONSTRAINT [FK_goi_dang_ky_tap_chi] FOREIGN KEY ([ma_tap_chi]) REFERENCES [dbo].[tap_chi]([ma_tap_chi]),
    CONSTRAINT [UQ_goi_dang_ky_tap_chi_so_thang] UNIQUE ([ma_tap_chi], [so_thang]),
    CONSTRAINT [CK_goi_dang_ky_so_thang] CHECK ([so_thang] IN (1, 3, 6, 12)),
    CONSTRAINT [CK_goi_dang_ky_gia] CHECK ([gia_goc] >= 0),
    CONSTRAINT [CK_goi_dang_ky_ck] CHECK ([phan_tram_chiet_khau] BETWEEN 0 AND 100),
    CONSTRAINT [CK_goi_dang_ky_trang_thai] CHECK ([trang_thai] IN (N'HienThi', N'An'))
)
GO

/* ---------- 8. dang_ky: đặt báo định kỳ (subscriptions) ----------
   so_thang, gia_tien được chốt lúc đặt (đổi giá gói sau không ảnh hưởng) */
CREATE TABLE [dbo].[dang_ky](
    [ma_dang_ky]      [varchar](50)    NOT NULL,
    [ma_doc_gia]      [varchar](50)    NOT NULL,
    [ma_goi]          [varchar](50)    NOT NULL,
    [ma_tap_chi]      [varchar](50)    NOT NULL,
    [so_thang]        [int]            NOT NULL,
    [gia_tien]        [decimal](18, 0) NOT NULL,
    [ngay_bat_dau]    [date]           NOT NULL,
    [ngay_ket_thuc]   [date]           NOT NULL,
    [trang_thai]      [nvarchar](20)   NOT NULL CONSTRAINT [DF_dang_ky_trang_thai] DEFAULT N'ChoThanhToan',
    [ma_dang_ky_truoc] [varchar](50)   NULL,        -- gia hạn từ đăng ký nào
    [ngay_huy]        [datetime]       NULL,
    [ly_do_huy]       [nvarchar](255)  NULL,
    [nguoi_tao]       [varchar](50)    NULL,
    [ngay_tao]        [datetime]       NOT NULL CONSTRAINT [DF_dang_ky_ngay_tao] DEFAULT GETDATE(),
    [ngay_cap_nhat]   [datetime]       NULL,
    [da_xoa]          [bit]            NOT NULL CONSTRAINT [DF_dang_ky_da_xoa] DEFAULT 0,
    CONSTRAINT [PK_dang_ky] PRIMARY KEY CLUSTERED ([ma_dang_ky] ASC),
    CONSTRAINT [FK_dang_ky_doc_gia] FOREIGN KEY ([ma_doc_gia]) REFERENCES [dbo].[doc_gia]([ma_doc_gia]),
    CONSTRAINT [FK_dang_ky_goi_dang_ky] FOREIGN KEY ([ma_goi]) REFERENCES [dbo].[goi_dang_ky]([ma_goi]),
    CONSTRAINT [FK_dang_ky_tap_chi] FOREIGN KEY ([ma_tap_chi]) REFERENCES [dbo].[tap_chi]([ma_tap_chi]),
    CONSTRAINT [FK_dang_ky_dang_ky_truoc] FOREIGN KEY ([ma_dang_ky_truoc]) REFERENCES [dbo].[dang_ky]([ma_dang_ky]),
    CONSTRAINT [FK_dang_ky_nguoi_tao] FOREIGN KEY ([nguoi_tao]) REFERENCES [dbo].[nguoi_dung]([ma_nguoi_dung]),
    CONSTRAINT [CK_dang_ky_ngay] CHECK ([ngay_ket_thuc] > [ngay_bat_dau]),
    CONSTRAINT [CK_dang_ky_gia] CHECK ([gia_tien] >= 0),
    CONSTRAINT [CK_dang_ky_trang_thai] CHECK ([trang_thai] IN (N'ChoThanhToan', N'DangHieuLuc', N'HetHan', N'DaHuy'))
)
GO
CREATE INDEX [IX_dang_ky_hieu_luc] ON [dbo].[dang_ky]([ma_tap_chi], [trang_thai], [ngay_bat_dau], [ngay_ket_thuc])
GO

/* ---------- 9. hoa_don: hoá đơn (invoices) ---------- */
CREATE TABLE [dbo].[hoa_don](
    [ma_hoa_don]      [varchar](50)    NOT NULL,
    [ma_dang_ky]      [varchar](50)    NOT NULL,
    [ma_doc_gia]      [varchar](50)    NOT NULL,
    [tong_tien]       [decimal](18, 0) NOT NULL,
    [giam_gia]        [decimal](18, 0) NOT NULL CONSTRAINT [DF_hoa_don_giam_gia] DEFAULT 0,
    [thanh_tien]      AS ([tong_tien] - [giam_gia]) PERSISTED,
    [trang_thai]      [nvarchar](20)   NOT NULL CONSTRAINT [DF_hoa_don_trang_thai] DEFAULT N'ChuaThanhToan',
    [ngay_lap]        [datetime]       NOT NULL CONSTRAINT [DF_hoa_don_ngay_lap] DEFAULT GETDATE(),
    [han_thanh_toan]  [datetime]       NOT NULL,
    [ngay_thanh_toan] [datetime]       NULL,
    [ghi_chu]         [nvarchar](500)  NULL,
    [ngay_cap_nhat]   [datetime]       NULL,
    [da_xoa]          [bit]            NOT NULL CONSTRAINT [DF_hoa_don_da_xoa] DEFAULT 0,
    CONSTRAINT [PK_hoa_don] PRIMARY KEY CLUSTERED ([ma_hoa_don] ASC),
    CONSTRAINT [FK_hoa_don_dang_ky] FOREIGN KEY ([ma_dang_ky]) REFERENCES [dbo].[dang_ky]([ma_dang_ky]),
    CONSTRAINT [FK_hoa_don_doc_gia] FOREIGN KEY ([ma_doc_gia]) REFERENCES [dbo].[doc_gia]([ma_doc_gia]),
    CONSTRAINT [CK_hoa_don_tien] CHECK ([tong_tien] >= 0 AND [giam_gia] >= 0 AND [giam_gia] <= [tong_tien]),
    CONSTRAINT [CK_hoa_don_trang_thai] CHECK ([trang_thai] IN (N'ChuaThanhToan', N'DaThanhToan', N'DaHuy'))
)
GO

/* ---------- 10. thanh_toan: các lần thanh toán (payments) ----------
   nguoi_ghi_nhan = Admin ghi nhận tiền mặt/chuyển khoản; NULL nếu độc giả tự thanh toán */
CREATE TABLE [dbo].[thanh_toan](
    [ma_thanh_toan]   [varchar](50)    NOT NULL,
    [ma_hoa_don]      [varchar](50)    NOT NULL,
    [so_tien]         [decimal](18, 0) NOT NULL,
    [phuong_thuc]     [nvarchar](20)   NOT NULL,    -- TienMat / ChuyenKhoan / TrucTuyen
    [ma_giao_dich]    [varchar](50)    NULL,
    [trang_thai]      [nvarchar](20)   NOT NULL CONSTRAINT [DF_thanh_toan_trang_thai] DEFAULT N'ThanhCong',
    [ngay_thanh_toan] [datetime]       NOT NULL CONSTRAINT [DF_thanh_toan_ngay] DEFAULT GETDATE(),
    [nguoi_ghi_nhan]  [varchar](50)    NULL,
    [ghi_chu]         [nvarchar](500)  NULL,
    CONSTRAINT [PK_thanh_toan] PRIMARY KEY CLUSTERED ([ma_thanh_toan] ASC),
    CONSTRAINT [FK_thanh_toan_hoa_don] FOREIGN KEY ([ma_hoa_don]) REFERENCES [dbo].[hoa_don]([ma_hoa_don]),
    CONSTRAINT [FK_thanh_toan_nguoi_ghi_nhan] FOREIGN KEY ([nguoi_ghi_nhan]) REFERENCES [dbo].[nguoi_dung]([ma_nguoi_dung]),
    CONSTRAINT [CK_thanh_toan_so_tien] CHECK ([so_tien] > 0),
    CONSTRAINT [CK_thanh_toan_phuong_thuc] CHECK ([phuong_thuc] IN (N'TienMat', N'ChuyenKhoan', N'TrucTuyen')),
    CONSTRAINT [CK_thanh_toan_trang_thai] CHECK ([trang_thai] IN (N'ThanhCong', N'ThatBai'))
)
GO
CREATE UNIQUE INDEX [UX_thanh_toan_ma_giao_dich] ON [dbo].[thanh_toan]([ma_giao_dich]) WHERE [ma_giao_dich] IS NOT NULL
GO

/* ---------- 11. lenh_in: kiểm soát số lượng in ----------
   so_luong_de_xuat = so_luong_dang_ky * (1 + phan_tram_du_phong/100) (hệ thống tính)
   Admin duyệt + khoá; số in thực tế không được vượt số đã duyệt */
CREATE TABLE [dbo].[lenh_in](
    [ma_lenh_in]          [varchar](50)  NOT NULL,
    [ma_so_bao]           [varchar](50)  NOT NULL,
    [so_luong_dang_ky]    [int]          NOT NULL,
    [phan_tram_du_phong]  [decimal](5, 2) NOT NULL CONSTRAINT [DF_lenh_in_du_phong] DEFAULT 10,
    [so_luong_de_xuat]    [int]          NOT NULL,
    [nguong_toi_da]       [int]          NOT NULL,
    [so_luong_duyet]      [int]          NULL,
    [so_luong_in_thuc_te] [int]          NULL,
    [trang_thai]          [nvarchar](20) NOT NULL CONSTRAINT [DF_lenh_in_trang_thai] DEFAULT N'ChoDuyet',
    [nguoi_lap]           [varchar](50)  NOT NULL,
    [nguoi_duyet]         [varchar](50)  NULL,
    [ngay_duyet]          [datetime]     NULL,
    [ngay_hoan_thanh_in]  [datetime]     NULL,
    [ghi_chu]             [nvarchar](500) NULL,
    [ngay_tao]            [datetime]     NOT NULL CONSTRAINT [DF_lenh_in_ngay_tao] DEFAULT GETDATE(),
    CONSTRAINT [PK_lenh_in] PRIMARY KEY CLUSTERED ([ma_lenh_in] ASC),
    CONSTRAINT [UQ_lenh_in_so_bao] UNIQUE ([ma_so_bao]),
    CONSTRAINT [FK_lenh_in_so_bao] FOREIGN KEY ([ma_so_bao]) REFERENCES [dbo].[so_bao]([ma_so_bao]),
    CONSTRAINT [FK_lenh_in_nguoi_lap] FOREIGN KEY ([nguoi_lap]) REFERENCES [dbo].[nguoi_dung]([ma_nguoi_dung]),
    CONSTRAINT [FK_lenh_in_nguoi_duyet] FOREIGN KEY ([nguoi_duyet]) REFERENCES [dbo].[nguoi_dung]([ma_nguoi_dung]),
    CONSTRAINT [CK_lenh_in_so_luong] CHECK ([so_luong_dang_ky] >= 0 AND [so_luong_de_xuat] >= 0 AND [nguong_toi_da] > 0
                                           AND ([so_luong_duyet] IS NULL OR [so_luong_duyet] >= 0)
                                           AND ([so_luong_in_thuc_te] IS NULL OR [so_luong_in_thuc_te] >= 0)),
    CONSTRAINT [CK_lenh_in_du_phong] CHECK ([phan_tram_du_phong] BETWEEN 0 AND 100),
    CONSTRAINT [CK_lenh_in_khong_vuot_duyet] CHECK ([so_luong_in_thuc_te] IS NULL OR [so_luong_duyet] IS NULL OR [so_luong_in_thuc_te] <= [so_luong_duyet]),
    CONSTRAINT [CK_lenh_in_trang_thai] CHECK ([trang_thai] IN (N'ChoDuyet', N'DaKhoa', N'TuChoi', N'DaIn'))
)
GO

/* ---------- 12. phieu_giao: danh sách nhận + phiếu giao ---------- */
CREATE TABLE [dbo].[phieu_giao](
    [ma_phieu_giao]   [varchar](50)   NOT NULL,
    [ma_so_bao]       [varchar](50)   NOT NULL,
    [ma_dang_ky]      [varchar](50)   NOT NULL,
    [ma_doc_gia]      [varchar](50)   NOT NULL,
    [dia_chi_giao]    [nvarchar](255) NOT NULL,     -- chốt địa chỉ lúc lập phiếu
    [trang_thai]      [nvarchar](20)  NOT NULL CONSTRAINT [DF_phieu_giao_trang_thai] DEFAULT N'ChoGiao',
    [ngay_giao]       [datetime]      NULL,
    [nguoi_cap_nhat]  [varchar](50)   NULL,
    [ghi_chu]         [nvarchar](500) NULL,
    [ngay_tao]        [datetime]      NOT NULL CONSTRAINT [DF_phieu_giao_ngay_tao] DEFAULT GETDATE(),
    [ngay_cap_nhat]   [datetime]      NULL,
    CONSTRAINT [PK_phieu_giao] PRIMARY KEY CLUSTERED ([ma_phieu_giao] ASC),
    CONSTRAINT [UQ_phieu_giao_so_bao_dang_ky] UNIQUE ([ma_so_bao], [ma_dang_ky]),
    CONSTRAINT [FK_phieu_giao_so_bao] FOREIGN KEY ([ma_so_bao]) REFERENCES [dbo].[so_bao]([ma_so_bao]),
    CONSTRAINT [FK_phieu_giao_dang_ky] FOREIGN KEY ([ma_dang_ky]) REFERENCES [dbo].[dang_ky]([ma_dang_ky]),
    CONSTRAINT [FK_phieu_giao_doc_gia] FOREIGN KEY ([ma_doc_gia]) REFERENCES [dbo].[doc_gia]([ma_doc_gia]),
    CONSTRAINT [FK_phieu_giao_nguoi_cap_nhat] FOREIGN KEY ([nguoi_cap_nhat]) REFERENCES [dbo].[nguoi_dung]([ma_nguoi_dung]),
    CONSTRAINT [CK_phieu_giao_trang_thai] CHECK ([trang_thai] IN (N'ChoGiao', N'DangGiao', N'DaGiao', N'GiaoThatBai'))
)
GO

/* ---------- 13. tac_vu_nen: hàng đợi tác vụ (job) ---------- */
CREATE TABLE [dbo].[tac_vu_nen](
    [ma_tac_vu]       [varchar](50)    NOT NULL,
    [loai_tac_vu]     [nvarchar](50)   NOT NULL,    -- GuiEmail / XuatBaoCao
    [du_lieu]         [nvarchar](max)  NULL,        -- tham số JSON
    [trang_thai]      [nvarchar](20)   NOT NULL CONSTRAINT [DF_tac_vu_nen_trang_thai] DEFAULT N'ChoXuLy',
    [so_lan_thu]      [int]            NOT NULL CONSTRAINT [DF_tac_vu_nen_so_lan_thu] DEFAULT 0,
    [so_lan_thu_toi_da] [int]          NOT NULL CONSTRAINT [DF_tac_vu_nen_toi_da] DEFAULT 3,
    [loi_gan_nhat]    [nvarchar](1000) NULL,
    [ket_qua]         [nvarchar](500)  NULL,        -- VD: đường dẫn file báo cáo
    [chay_luc]        [datetime]       NOT NULL CONSTRAINT [DF_tac_vu_nen_chay_luc] DEFAULT GETDATE(),
    [bat_dau_luc]     [datetime]       NULL,
    [ket_thuc_luc]    [datetime]       NULL,
    [nguoi_tao]       [varchar](50)    NULL,
    [ngay_tao]        [datetime]       NOT NULL CONSTRAINT [DF_tac_vu_nen_ngay_tao] DEFAULT GETDATE(),
    CONSTRAINT [PK_tac_vu_nen] PRIMARY KEY CLUSTERED ([ma_tac_vu] ASC),
    CONSTRAINT [FK_tac_vu_nen_nguoi_tao] FOREIGN KEY ([nguoi_tao]) REFERENCES [dbo].[nguoi_dung]([ma_nguoi_dung]),
    CONSTRAINT [CK_tac_vu_nen_trang_thai] CHECK ([trang_thai] IN (N'ChoXuLy', N'DangXuLy', N'HoanThanh', N'ThatBai'))
)
GO
CREATE INDEX [IX_tac_vu_nen_hang_doi] ON [dbo].[tac_vu_nen]([trang_thai], [chay_luc])
GO

/* ---------- 14. nhat_ky_email: lịch sử gửi email ---------- */
CREATE TABLE [dbo].[nhat_ky_email](
    [ma_email]        [varchar](50)    NOT NULL,
    [loai_email]      [nvarchar](30)   NOT NULL,    -- SoBaoMoi / XacNhanDangKy / DatLaiMatKhau
    [email_nhan]      [varchar](150)   NOT NULL,
    [ma_doc_gia]      [varchar](50)    NULL,
    [ma_so_bao]       [varchar](50)    NULL,
    [ma_hoa_don]      [varchar](50)    NULL,
    [ma_tac_vu]       [varchar](50)    NULL,
    [tieu_de]         [nvarchar](255)  NOT NULL,
    [noi_dung]        [nvarchar](max)  NULL,
    [trang_thai]      [nvarchar](20)   NOT NULL CONSTRAINT [DF_nhat_ky_email_trang_thai] DEFAULT N'ChoGui',
    [so_lan_thu]      [int]            NOT NULL CONSTRAINT [DF_nhat_ky_email_so_lan_thu] DEFAULT 0,
    [loi_gan_nhat]    [nvarchar](1000) NULL,
    [ngay_tao]        [datetime]       NOT NULL CONSTRAINT [DF_nhat_ky_email_ngay_tao] DEFAULT GETDATE(),
    [ngay_gui]        [datetime]       NULL,
    CONSTRAINT [PK_nhat_ky_email] PRIMARY KEY CLUSTERED ([ma_email] ASC),
    CONSTRAINT [FK_nhat_ky_email_doc_gia] FOREIGN KEY ([ma_doc_gia]) REFERENCES [dbo].[doc_gia]([ma_doc_gia]),
    CONSTRAINT [FK_nhat_ky_email_so_bao] FOREIGN KEY ([ma_so_bao]) REFERENCES [dbo].[so_bao]([ma_so_bao]),
    CONSTRAINT [FK_nhat_ky_email_hoa_don] FOREIGN KEY ([ma_hoa_don]) REFERENCES [dbo].[hoa_don]([ma_hoa_don]),
    CONSTRAINT [FK_nhat_ky_email_tac_vu] FOREIGN KEY ([ma_tac_vu]) REFERENCES [dbo].[tac_vu_nen]([ma_tac_vu]),
    CONSTRAINT [CK_nhat_ky_email_loai] CHECK ([loai_email] IN (N'SoBaoMoi', N'XacNhanDangKy', N'DatLaiMatKhau')),
    CONSTRAINT [CK_nhat_ky_email_trang_thai] CHECK ([trang_thai] IN (N'ChoGui', N'DaGui', N'ThatBai'))
)
GO

/* ---------- 15. nhat_ky_he_thong: audit log (ai làm gì, lúc nào) ---------- */
CREATE TABLE [dbo].[nhat_ky_he_thong](
    [ma_nhat_ky]      [varchar](50)   NOT NULL,
    [ma_nguoi_dung]   [varchar](50)   NULL,         -- NULL = hệ thống tự làm
    [hanh_dong]       [nvarchar](50)  NOT NULL,     -- Them / Sua / Xoa / DangNhap / PhatHanh / DuyetIn ...
    [ten_bang]        [nvarchar](100) NULL,
    [ma_ban_ghi]      [varchar](50)   NULL,
    [du_lieu_cu]      [nvarchar](max) NULL,         -- JSON trước khi đổi
    [du_lieu_moi]     [nvarchar](max) NULL,         -- JSON sau khi đổi
    [dia_chi_ip]      [varchar](45)   NULL,
    [thoi_gian]       [datetime]      NOT NULL CONSTRAINT [DF_nhat_ky_he_thong_thoi_gian] DEFAULT GETDATE(),
    CONSTRAINT [PK_nhat_ky_he_thong] PRIMARY KEY CLUSTERED ([ma_nhat_ky] ASC),
    CONSTRAINT [FK_nhat_ky_he_thong_nguoi_dung] FOREIGN KEY ([ma_nguoi_dung]) REFERENCES [dbo].[nguoi_dung]([ma_nguoi_dung])
)
GO
CREATE INDEX [IX_nhat_ky_he_thong_thoi_gian] ON [dbo].[nhat_ky_he_thong]([thoi_gian] DESC)
GO

/* ---------- 16. lich_su_phien_ban: versioning bản ghi nhạy cảm ---------- */
CREATE TABLE [dbo].[lich_su_phien_ban](
    [ma_phien_ban]    [varchar](50)   NOT NULL,
    [ten_bang]        [nvarchar](100) NOT NULL,     -- goi_dang_ky / hoa_don / dang_ky
    [ma_ban_ghi]      [varchar](50)   NOT NULL,
    [so_phien_ban]    [int]           NOT NULL,
    [du_lieu]         [nvarchar](max) NOT NULL,     -- toàn bộ bản ghi dạng JSON
    [nguoi_thay_doi]  [varchar](50)   NULL,
    [thoi_gian]       [datetime]      NOT NULL CONSTRAINT [DF_lich_su_phien_ban_thoi_gian] DEFAULT GETDATE(),
    CONSTRAINT [PK_lich_su_phien_ban] PRIMARY KEY CLUSTERED ([ma_phien_ban] ASC),
    CONSTRAINT [UQ_lich_su_phien_ban] UNIQUE ([ten_bang], [ma_ban_ghi], [so_phien_ban]),
    CONSTRAINT [FK_lich_su_phien_ban_nguoi_dung] FOREIGN KEY ([nguoi_thay_doi]) REFERENCES [dbo].[nguoi_dung]([ma_nguoi_dung]),
    CONSTRAINT [CK_lich_su_phien_ban_bang] CHECK ([ten_bang] IN (N'goi_dang_ky', N'hoa_don', N'dang_ky'))
)
GO

/* =====================================================================
   PHẦN 2. DỮ LIỆU MẪU (5 bản ghi / bảng)
   Mật khẩu mọi tài khoản mẫu: 123456 (lưu dạng SHA-256 HEX)
   ===================================================================== */

-- 1. nguoi_dung
INSERT [dbo].[nguoi_dung] ([ma_nguoi_dung], [tai_khoan], [mat_khau], [email], [ho_ten], [so_dien_thoai], [vai_tro], [trang_thai], [ngay_tao]) VALUES
 ('ND001', 'admin',    CONVERT(varchar(64), HASHBYTES('SHA2_256', '123456'), 2), 'admin@baochi.vn',         N'Nguyễn Quản Trị', '0901000001', 'Admin',       N'HoatDong', '2026-09-01 08:00'),
 ('ND002', 'btv01',    CONVERT(varchar(64), HASHBYTES('SHA2_256', '123456'), 2), 'btv01@baochi.vn',         N'Trần Biên Tập',   '0901000002', 'BienTapVien', N'HoatDong', '2026-09-01 08:30'),
 ('ND003', 'docgia01', CONVERT(varchar(64), HASHBYTES('SHA2_256', '123456'), 2), 'nguyenvanan@gmail.com',   N'Nguyễn Văn An',   '0912345671', 'DocGia',      N'HoatDong', '2026-09-20 10:15'),
 ('ND004', 'docgia02', CONVERT(varchar(64), HASHBYTES('SHA2_256', '123456'), 2), 'tranthibinh@gmail.com',   N'Trần Thị Bình',   '0912345672', 'DocGia',      N'HoatDong', '2026-10-05 14:20'),
 ('ND005', 'docgia03', CONVERT(varchar(64), HASHBYTES('SHA2_256', '123456'), 2), 'leminhchau@gmail.com',    N'Lê Minh Châu',    '0912345673', 'DocGia',      N'HoatDong', '2026-11-10 09:00');
GO

-- 2. token_dat_lai_mat_khau
INSERT [dbo].[token_dat_lai_mat_khau] ([ma_token], [ma_nguoi_dung], [token], [het_han_luc], [da_su_dung], [ngay_tao]) VALUES
 ('TK001', 'ND003', 'a1f3c9e2-reset-0001', '2026-10-01 10:30', 1, '2026-10-01 10:00'),
 ('TK002', 'ND004', 'b7d2e4f1-reset-0002', '2026-11-12 21:30', 1, '2026-11-12 21:00'),
 ('TK003', 'ND005', 'c3a9b8d7-reset-0003', '2026-11-20 08:30', 0, '2026-11-20 08:00'),
 ('TK004', 'ND002', 'd5e6f7a8-reset-0004', '2026-12-02 16:30', 1, '2026-12-02 16:00'),
 ('TK005', 'ND003', 'e9f0a1b2-reset-0005', '2026-12-10 09:30', 0, '2026-12-10 09:00');
GO

-- 3. token_lam_moi
INSERT [dbo].[token_lam_moi] ([ma_token], [ma_nguoi_dung], [token], [het_han_luc], [thu_hoi_luc], [ngay_tao]) VALUES
 ('RT001', 'ND001', 'rt-admin-20261210-01', '2026-12-17 08:00', NULL,               '2026-12-10 08:00'),
 ('RT002', 'ND002', 'rt-btv01-20261210-01', '2026-12-17 08:10', NULL,               '2026-12-10 08:10'),
 ('RT003', 'ND003', 'rt-dg01-20261201-01',  '2026-12-08 19:00', NULL,               '2026-12-01 19:00'),
 ('RT004', 'ND004', 'rt-dg02-20261205-01',  '2026-12-12 20:00', '2026-12-06 07:00', '2026-12-05 20:00'),
 ('RT005', 'ND005', 'rt-dg03-20261209-01',  '2026-12-16 21:00', NULL,               '2026-12-09 21:00');
GO

-- 4. doc_gia (DG004, DG005 do Admin tạo, chưa có tài khoản)
INSERT [dbo].[doc_gia] ([ma_doc_gia], [ma_nguoi_dung], [ho_ten], [email], [so_dien_thoai], [dia_chi], [ghi_chu], [ngay_tao]) VALUES
 ('DG001', 'ND003', N'Nguyễn Văn An',   'nguyenvanan@gmail.com', '0912345671', N'12 Trần Duy Hưng, Cầu Giấy, Hà Nội',        NULL,                       '2026-09-20 10:20'),
 ('DG002', 'ND004', N'Trần Thị Bình',   'tranthibinh@gmail.com', '0912345672', N'45 Nguyễn Trãi, Thanh Xuân, Hà Nội',        N'Giao giờ hành chính',     '2026-10-05 14:25'),
 ('DG003', 'ND005', N'Lê Minh Châu',    'leminhchau@gmail.com',  '0912345673', N'8 Lê Lợi, Quận 1, TP. Hồ Chí Minh',         NULL,                       '2026-11-10 09:05'),
 ('DG004', NULL,    N'Phạm Quốc Dũng',  'phamquocdung@gmail.com','0912345674', N'102 Hùng Vương, Hải Châu, Đà Nẵng',         N'Đặt qua điện thoại',      '2026-12-09 15:00'),
 ('DG005', NULL,    N'Hoàng Thu Hà',    'hoangthuha@gmail.com',  '0912345675', N'27 Lạch Tray, Ngô Quyền, Hải Phòng',        N'Khách cũ',                '2026-05-25 11:00');
GO

-- 5. tap_chi
INSERT [dbo].[tap_chi] ([ma_tap_chi], [ten_tap_chi], [mo_ta], [chu_ky_phat_hanh], [gia_ban_le], [anh_bia], [trang_thai], [ngay_tao]) VALUES
 ('TC001', N'Tạp chí Khoa học & Công nghệ', N'Tin tức, nghiên cứu khoa học và công nghệ mới', N'Thang',    35000, 'upload/tc001.jpg', N'DangPhatHanh',  '2026-01-05 08:00'),
 ('TC002', N'Tạp chí Giáo dục Ngày nay',    N'Chuyên đề giáo dục, phương pháp dạy và học',    N'Thang',    30000, 'upload/tc002.jpg', N'DangPhatHanh',  '2026-01-05 08:10'),
 ('TC003', N'Báo Kinh tế Tuần',             N'Tổng hợp tin kinh tế, tài chính trong tuần',    N'Tuan',     15000, 'upload/tc003.jpg', N'DangPhatHanh',  '2026-01-06 09:00'),
 ('TC004', N'Tạp chí Du lịch Việt',         N'Điểm đến, văn hoá và ẩm thực các vùng miền',    N'Quy',      50000, 'upload/tc004.jpg', N'DangPhatHanh',  '2026-02-01 10:00'),
 ('TC005', N'Tạp chí Văn học Trẻ',          N'Truyện ngắn, thơ và tản văn của cây bút trẻ',   N'NuaThang', 25000, 'upload/tc005.jpg', N'NgungPhatHanh', '2026-02-15 10:00');
GO

-- 6. so_bao
INSERT [dbo].[so_bao] ([ma_so_bao], [ma_tap_chi], [ten_so_bao], [so_ky], [ngay_phat_hanh], [mo_ta], [trang_thai], [phat_hanh_luc], [nguoi_phat_hanh], [ngay_tao]) VALUES
 ('SB001', 'TC001', N'Số 11/2026', 11, '2026-11-01', N'Chuyên đề trí tuệ nhân tạo',  N'HoanThanh',      '2026-10-25 09:00', 'ND002', '2026-10-15 08:00'),
 ('SB002', 'TC001', N'Số 12/2026', 12, '2026-12-01', N'Chuyên đề năng lượng xanh',    N'DaIn',           '2026-11-25 09:00', 'ND002', '2026-11-15 08:00'),
 ('SB003', 'TC002', N'Số 11/2026', 11, '2026-11-05', N'Chuyển đổi số trong trường học', N'HoanThanh',    '2026-10-28 10:00', 'ND002', '2026-10-18 08:00'),
 ('SB004', 'TC002', N'Số 12/2026', 12, '2026-12-05', N'Kỹ năng mềm cho học sinh',     N'DaChotDanhSach', '2026-11-28 10:00', 'ND002', '2026-11-18 08:00'),
 ('SB005', 'TC003', N'Số 50/2026', 50, '2026-12-14', N'Tổng kết kinh tế năm 2026',    N'DaChotDanhSach', '2026-12-09 15:00', 'ND001', '2026-12-05 08:00');
GO

-- 7. goi_dang_ky
INSERT [dbo].[goi_dang_ky] ([ma_goi], [ma_tap_chi], [ten_goi], [so_thang], [gia_goc], [phan_tram_chiet_khau], [mo_ta], [trang_thai], [ngay_tao]) VALUES
 ('GOI001', 'TC001', N'KH&CN - 3 tháng',  3,  105000,  0, N'3 số liên tiếp',            N'HienThi', '2026-01-10 08:00'),
 ('GOI002', 'TC001', N'KH&CN - 6 tháng',  6,  210000,  5, N'6 số, giảm 5%',             N'HienThi', '2026-01-10 08:05'),
 ('GOI003', 'TC001', N'KH&CN - 12 tháng', 12, 420000, 10, N'Trọn năm, giảm 10%',        N'HienThi', '2026-01-10 08:10'),
 ('GOI004', 'TC002', N'Giáo dục - 6 tháng', 6, 180000, 5, N'6 số, giảm 5%',             N'HienThi', '2026-01-10 08:15'),
 ('GOI005', 'TC003', N'Kinh tế Tuần - 3 tháng', 3, 195000, 0, N'Khoảng 13 số',          N'HienThi', '2026-01-10 08:20');
GO

-- 8. dang_ky (gia_tien = giá sau chiết khấu tại thời điểm đặt)
INSERT [dbo].[dang_ky] ([ma_dang_ky], [ma_doc_gia], [ma_goi], [ma_tap_chi], [so_thang], [gia_tien], [ngay_bat_dau], [ngay_ket_thuc], [trang_thai], [ma_dang_ky_truoc], [nguoi_tao], [ngay_tao]) VALUES
 ('DK001', 'DG001', 'GOI002', 'TC001', 6,  199500, '2026-10-01', '2027-03-31', N'DangHieuLuc',  NULL, 'ND003', '2026-09-28 20:00'),
 ('DK002', 'DG002', 'GOI003', 'TC001', 12, 378000, '2026-11-01', '2027-10-31', N'DangHieuLuc',  NULL, 'ND004', '2026-10-20 19:30'),
 ('DK003', 'DG003', 'GOI004', 'TC002', 6,  171000, '2026-12-01', '2027-05-31', N'DangHieuLuc',  NULL, 'ND005', '2026-11-15 21:00'),
 ('DK004', 'DG004', 'GOI001', 'TC001', 3,  105000, '2027-01-01', '2027-03-31', N'ChoThanhToan', NULL, 'ND001', '2026-12-09 15:10'),
 ('DK005', 'DG005', 'GOI005', 'TC003', 3,  195000, '2026-06-01', '2026-08-31', N'HetHan',       NULL, 'ND001', '2026-05-25 11:10');
GO

-- 9. hoa_don
INSERT [dbo].[hoa_don] ([ma_hoa_don], [ma_dang_ky], [ma_doc_gia], [tong_tien], [giam_gia], [trang_thai], [ngay_lap], [han_thanh_toan], [ngay_thanh_toan], [ghi_chu]) VALUES
 ('HD001', 'DK001', 'DG001', 199500, 0, N'DaThanhToan',   '2026-09-28 20:00', '2026-10-05 23:59', '2026-09-28 20:05', NULL),
 ('HD002', 'DK002', 'DG002', 378000, 0, N'DaThanhToan',   '2026-10-20 19:30', '2026-10-27 23:59', '2026-10-22 09:00', N'Trả tiền mặt tại toà soạn'),
 ('HD003', 'DK003', 'DG003', 171000, 0, N'DaThanhToan',   '2026-11-15 21:00', '2026-11-22 23:59', '2026-11-16 10:30', NULL),
 ('HD004', 'DK004', 'DG004', 105000, 0, N'ChuaThanhToan', '2026-12-09 15:10', '2026-12-16 23:59', NULL,               N'Lần thanh toán trực tuyến đầu bị lỗi'),
 ('HD005', 'DK005', 'DG005', 195000, 0, N'DaThanhToan',   '2026-05-25 11:10', '2026-06-01 23:59', '2026-05-25 11:15', NULL);
GO

-- 10. thanh_toan
INSERT [dbo].[thanh_toan] ([ma_thanh_toan], [ma_hoa_don], [so_tien], [phuong_thuc], [ma_giao_dich], [trang_thai], [ngay_thanh_toan], [nguoi_ghi_nhan], [ghi_chu]) VALUES
 ('TT001', 'HD001', 199500, N'TrucTuyen',   'MOCK20260928001', N'ThanhCong', '2026-09-28 20:05', NULL,    N'Thanh toán mô phỏng'),
 ('TT002', 'HD002', 378000, N'TienMat',     NULL,              N'ThanhCong', '2026-10-22 09:00', 'ND001', NULL),
 ('TT003', 'HD003', 171000, N'ChuyenKhoan', 'CK20261116003',   N'ThanhCong', '2026-11-16 10:30', 'ND001', N'Đã đối chiếu sao kê'),
 ('TT004', 'HD004', 105000, N'TrucTuyen',   'MOCK20261209004', N'ThatBai',   '2026-12-09 15:20', NULL,    N'Mô phỏng giao dịch lỗi'),
 ('TT005', 'HD005', 195000, N'TienMat',     NULL,              N'ThanhCong', '2026-05-25 11:15', 'ND001', NULL);
GO

-- 11. lenh_in (số lượng minh hoạ cho quy mô thật, không chỉ 5 độc giả mẫu)
INSERT [dbo].[lenh_in] ([ma_lenh_in], [ma_so_bao], [so_luong_dang_ky], [phan_tram_du_phong], [so_luong_de_xuat], [nguong_toi_da], [so_luong_duyet], [so_luong_in_thuc_te], [trang_thai], [nguoi_lap], [nguoi_duyet], [ngay_duyet], [ngay_hoan_thanh_in], [ghi_chu]) VALUES
 ('LI001', 'SB001', 120, 10, 132, 200, 132,  132,  N'DaIn',     'ND002', 'ND001', '2026-10-26 10:00', '2026-10-29 17:00', NULL),
 ('LI002', 'SB002', 125, 10, 138, 200, 138,  135,  N'DaIn',     'ND002', 'ND001', '2026-11-26 10:00', '2026-11-28 16:00', N'Nhà in thiếu giấy, in 135 bản'),
 ('LI003', 'SB003',  75, 10,  83, 150,  83,   83,  N'DaIn',     'ND002', 'ND001', '2026-10-29 09:00', '2026-11-02 15:00', NULL),
 ('LI004', 'SB004',  80, 10,  88, 150,  90,  NULL, N'DaKhoa',   'ND002', 'ND001', '2026-11-29 09:30', NULL,               N'Admin tăng thêm 2 bản lưu trữ'),
 ('LI005', 'SB005',  60, 10,  66, 100, NULL, NULL, N'ChoDuyet', 'ND002', NULL,    NULL,               NULL,               NULL);
GO

-- 12. phieu_giao (chỉ các đăng ký còn hiệu lực tại ngày phát hành)
INSERT [dbo].[phieu_giao] ([ma_phieu_giao], [ma_so_bao], [ma_dang_ky], [ma_doc_gia], [dia_chi_giao], [trang_thai], [ngay_giao], [nguoi_cap_nhat], [ghi_chu]) VALUES
 ('PG001', 'SB001', 'DK001', 'DG001', N'12 Trần Duy Hưng, Cầu Giấy, Hà Nội', N'DaGiao',      '2026-11-02 10:00', 'ND002', NULL),
 ('PG002', 'SB001', 'DK002', 'DG002', N'45 Nguyễn Trãi, Thanh Xuân, Hà Nội', N'DaGiao',      '2026-11-02 14:30', 'ND002', NULL),
 ('PG003', 'SB002', 'DK001', 'DG001', N'12 Trần Duy Hưng, Cầu Giấy, Hà Nội', N'DangGiao',    NULL,               'ND002', NULL),
 ('PG004', 'SB002', 'DK002', 'DG002', N'45 Nguyễn Trãi, Thanh Xuân, Hà Nội', N'GiaoThatBai', '2026-12-02 11:00', 'ND002', N'Không có người nhận, hẹn giao lại'),
 ('PG005', 'SB004', 'DK003', 'DG003', N'8 Lê Lợi, Quận 1, TP. Hồ Chí Minh',  N'ChoGiao',     NULL,               NULL,    NULL);
GO

-- 13. tac_vu_nen
INSERT [dbo].[tac_vu_nen] ([ma_tac_vu], [loai_tac_vu], [du_lieu], [trang_thai], [so_lan_thu], [so_lan_thu_toi_da], [loi_gan_nhat], [ket_qua], [chay_luc], [bat_dau_luc], [ket_thuc_luc], [nguoi_tao], [ngay_tao]) VALUES
 ('TV001', N'GuiEmail',   N'{"loai":"SoBaoMoi","ma_so_bao":"SB001"}',        N'HoanThanh', 1, 3, NULL, NULL, '2026-10-25 09:00', '2026-10-25 09:00', '2026-10-25 09:02', 'ND002', '2026-10-25 09:00'),
 ('TV002', N'GuiEmail',   N'{"loai":"SoBaoMoi","ma_so_bao":"SB002"}',        N'HoanThanh', 1, 3, NULL, NULL, '2026-11-25 09:00', '2026-11-25 09:00', '2026-11-25 09:03', 'ND002', '2026-11-25 09:00'),
 ('TV003', N'XuatBaoCao', N'{"loai":"DoanhThu","nam":2026,"dinh_dang":"xlsx"}', N'HoanThanh', 1, 3, NULL, N'export/doanh_thu_2026.xlsx', '2026-12-01 08:00', '2026-12-01 08:00', '2026-12-01 08:01', 'ND001', '2026-12-01 08:00'),
 ('TV004', N'GuiEmail',   N'{"loai":"SoBaoMoi","ma_so_bao":"SB005"}',        N'ChoXuLy',   0, 3, NULL, NULL, '2026-12-09 15:00', NULL,               NULL,               'ND001', '2026-12-09 15:00'),
 ('TV005', N'GuiEmail',   N'{"loai":"XacNhanDangKy","ma_hoa_don":"HD004"}',  N'ThatBai',   3, 3, N'SMTP timeout sau 30 giây', NULL, '2026-12-09 15:10', '2026-12-09 15:10', '2026-12-09 15:25', NULL, '2026-12-09 15:10');
GO

-- 14. nhat_ky_email
INSERT [dbo].[nhat_ky_email] ([ma_email], [loai_email], [email_nhan], [ma_doc_gia], [ma_so_bao], [ma_hoa_don], [ma_tac_vu], [tieu_de], [noi_dung], [trang_thai], [so_lan_thu], [loi_gan_nhat], [ngay_tao], [ngay_gui]) VALUES
 ('EM001', N'SoBaoMoi',      'nguyenvanan@gmail.com',  'DG001', 'SB001', NULL,    'TV001', N'Tạp chí Khoa học & Công nghệ - Số 11/2026 đã phát hành', N'Số báo mới sẽ được giao trong 1-2 ngày.', N'DaGui',   1, NULL, '2026-10-25 09:00', '2026-10-25 09:01'),
 ('EM002', N'SoBaoMoi',      'tranthibinh@gmail.com',  'DG002', 'SB001', NULL,    'TV001', N'Tạp chí Khoa học & Công nghệ - Số 11/2026 đã phát hành', N'Số báo mới sẽ được giao trong 1-2 ngày.', N'DaGui',   1, NULL, '2026-10-25 09:00', '2026-10-25 09:01'),
 ('EM003', N'XacNhanDangKy', 'leminhchau@gmail.com',   'DG003', NULL,    'HD003', NULL,    N'Xác nhận đăng ký Tạp chí Giáo dục Ngày nay - 6 tháng',  N'Cảm ơn bạn đã đăng ký. Hoá đơn HD003 đính kèm.', N'DaGui', 1, NULL, '2026-11-16 10:30', '2026-11-16 10:31'),
 ('EM004', N'XacNhanDangKy', 'phamquocdung@gmail.com', 'DG004', NULL,    'HD004', 'TV005', N'Xác nhận đăng ký Tạp chí Khoa học & Công nghệ - 3 tháng', N'Vui lòng thanh toán hoá đơn HD004.', N'ThatBai', 3, N'SMTP timeout sau 30 giây', '2026-12-09 15:10', NULL),
 ('EM005', N'DatLaiMatKhau', 'tranthibinh@gmail.com',  'DG002', NULL,    NULL,    NULL,    N'Đặt lại mật khẩu tài khoản',                              N'Bấm vào liên kết để đặt lại mật khẩu (hết hạn sau 30 phút).', N'DaGui', 1, NULL, '2026-11-12 21:00', '2026-11-12 21:00');
GO

-- 15. nhat_ky_he_thong
INSERT [dbo].[nhat_ky_he_thong] ([ma_nhat_ky], [ma_nguoi_dung], [hanh_dong], [ten_bang], [ma_ban_ghi], [du_lieu_cu], [du_lieu_moi], [dia_chi_ip], [thoi_gian]) VALUES
 ('NK001', 'ND003', N'Them',     N'dang_ky',     'DK001', NULL, N'{"ma_goi":"GOI002","trang_thai":"ChoThanhToan"}', '113.161.10.21', '2026-09-28 20:00'),
 ('NK002', 'ND001', N'Sua',      N'goi_dang_ky', 'GOI003', N'{"gia_goc":400000,"phan_tram_chiet_khau":10}', N'{"gia_goc":420000,"phan_tram_chiet_khau":10}', '10.0.0.5', '2026-10-01 08:00'),
 ('NK003', 'ND002', N'PhatHanh', N'so_bao',      'SB002', N'{"trang_thai":"Nhap"}', N'{"trang_thai":"DaPhatHanh"}', '10.0.0.8', '2026-11-25 09:00'),
 ('NK004', 'ND001', N'DuyetIn',  N'lenh_in',     'LI004', N'{"trang_thai":"ChoDuyet"}', N'{"so_luong_duyet":90,"trang_thai":"DaKhoa"}', '10.0.0.5', '2026-11-29 09:30'),
 ('NK005', 'ND001', N'DangNhap', NULL,           NULL,    NULL, NULL, '10.0.0.5', '2026-12-10 08:00');
GO

-- 16. lich_su_phien_ban
INSERT [dbo].[lich_su_phien_ban] ([ma_phien_ban], [ten_bang], [ma_ban_ghi], [so_phien_ban], [du_lieu], [nguoi_thay_doi], [thoi_gian]) VALUES
 ('PB001', N'goi_dang_ky', 'GOI003', 1, N'{"ten_goi":"KH&CN - 12 tháng","so_thang":12,"gia_goc":400000,"phan_tram_chiet_khau":10}', 'ND001', '2026-01-10 08:10'),
 ('PB002', N'goi_dang_ky', 'GOI003', 2, N'{"ten_goi":"KH&CN - 12 tháng","so_thang":12,"gia_goc":420000,"phan_tram_chiet_khau":10}', 'ND001', '2026-10-01 08:00'),
 ('PB003', N'dang_ky',     'DK001',  1, N'{"ma_goi":"GOI002","gia_tien":199500,"trang_thai":"ChoThanhToan"}', 'ND003', '2026-09-28 20:00'),
 ('PB004', N'dang_ky',     'DK001',  2, N'{"ma_goi":"GOI002","gia_tien":199500,"trang_thai":"DangHieuLuc"}',  NULL,    '2026-09-28 20:05'),
 ('PB005', N'hoa_don',     'HD002',  1, N'{"tong_tien":378000,"trang_thai":"ChuaThanhToan"}', 'ND001', '2026-10-20 19:30');
GO


