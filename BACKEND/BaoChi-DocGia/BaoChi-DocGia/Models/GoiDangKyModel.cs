namespace BaoChi_DocGia.Models
{
    public class GoiDangKyModel
    {
        public string ma_goi { get; set; }
        public string ma_tap_chi { get; set; }
        public string ten_tap_chi { get; set; }
        public string ten_goi { get; set; }
        public int? so_thang { get; set; }             // 1 / 3 / 6 / 12
        public decimal? gia_goc { get; set; }
        public decimal? phan_tram_chiet_khau { get; set; }
        public decimal? gia_sau_chiet_khau { get; set; }
        public string mo_ta { get; set; }
        public string trang_thai { get; set; }         // HienThi / An
        public DateTime? ngay_tao { get; set; }
        public DateTime? ngay_cap_nhat { get; set; }
    }

    // Body api/TapChi/tinh-thu
    public class TinhThuModel
    {
        public string ma_goi { get; set; }
        public DateTime? ngay_bat_dau { get; set; }   // bỏ trống: tính từ hôm nay
    }

    // Kết quả tính thử thành tiền + thời hạn trước khi đặt
    public class TinhThuGoiModel
    {
        public string ma_goi { get; set; }
        public string ten_goi { get; set; }
        public decimal? gia_goc { get; set; }
        public decimal? tien_giam { get; set; }
        public decimal? thanh_tien { get; set; }
        public DateTime ngay_bat_dau { get; set; }
        public DateTime ngay_ket_thuc { get; set; }
    }
}
