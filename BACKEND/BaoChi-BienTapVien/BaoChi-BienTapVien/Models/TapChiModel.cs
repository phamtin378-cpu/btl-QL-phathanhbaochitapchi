namespace BaoChi_BienTapVien.Models
{
    public class TapChiModel
    {
        public string ma_tap_chi { get; set; }
        public string ten_tap_chi { get; set; }
        public string mo_ta { get; set; }
        public string chu_ky_phat_hanh { get; set; }   // Tuan / NuaThang / Thang / Quy
        public decimal? gia_ban_le { get; set; }
        public string anh_bia { get; set; }
        public string trang_thai { get; set; }         // DangPhatHanh / NgungPhatHanh
        public DateTime? ngay_tao { get; set; }
        public DateTime? ngay_cap_nhat { get; set; }
        public int? tong_so_bao { get; set; }
        public int? tong_goi { get; set; }
    }
}
