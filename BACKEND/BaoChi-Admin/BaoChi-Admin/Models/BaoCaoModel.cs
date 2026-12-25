namespace BaoChi_Admin.Models
{
    // Body các API báo cáo
    public class LocBaoCaoModel
    {
        public DateTime? tu_ngay { get; set; }
        public DateTime? den_ngay { get; set; }
        public string ma_tap_chi { get; set; }
        public string nhom_theo { get; set; }
    }

    public class BaoCaoSoLuongModel
    {
        public string ma { get; set; }
        public string ten { get; set; }
        public int? so_ky_phat_hanh { get; set; }
        public int? so_luong_dang_ky { get; set; }
        public int? so_luong_duyet { get; set; }
        public int? so_luong_in { get; set; }
        public int? so_da_giao { get; set; }
        public int? so_that_bai { get; set; }
    }

    public class BaoCaoDoanhThuModel
    {
        public string ma { get; set; }
        public string ten { get; set; }
        public int? so_giao_dich { get; set; }
        public decimal? doanh_thu { get; set; }
    }

    public class TongQuanModel
    {
        public decimal? tong_doanh_thu { get; set; }
        public decimal? doanh_thu_thang_nay { get; set; }
        public decimal? doanh_thu_thang_truoc { get; set; }
        public decimal? tien_cho_thu { get; set; }
        public int? dang_ky_hieu_luc { get; set; }
        public int? dang_ky_cho_thanh_toan { get; set; }
        public int? dang_ky_sap_het_han { get; set; }
        public int? tong_doc_gia { get; set; }
        public int? tap_chi_dang_phat_hanh { get; set; }
        public int? so_bao_thang_nay { get; set; }
        public int? lenh_in_cho_duyet { get; set; }
        public int? email_that_bai { get; set; }
    }
}
