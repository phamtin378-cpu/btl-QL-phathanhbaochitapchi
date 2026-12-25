namespace BaoChi_Admin.Models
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
}
