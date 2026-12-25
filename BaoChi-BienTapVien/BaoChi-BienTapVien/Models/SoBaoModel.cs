namespace BaoChi_BienTapVien.Models
{
    public class SoBaoModel
    {
        public string ma_so_bao { get; set; }
        public string ma_tap_chi { get; set; }
        public string ten_tap_chi { get; set; }
        public string ten_so_bao { get; set; }
        public int? so_ky { get; set; }
        public DateTime? ngay_phat_hanh { get; set; }
        public string mo_ta { get; set; }
        public string trang_thai { get; set; }         // Nhap / DaPhatHanh / DaChotDanhSach / DaIn / HoanThanh
        public DateTime? phat_hanh_luc { get; set; }
        public string nguoi_phat_hanh { get; set; }
        public DateTime? ngay_tao { get; set; }
        public DateTime? ngay_cap_nhat { get; set; }
        public int? so_phieu_giao { get; set; }
    }
}
