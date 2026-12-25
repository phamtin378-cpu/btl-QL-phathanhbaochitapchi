namespace BaoChi_BienTapVien.Models
{
    public class LenhInModel
    {
        public string ma_lenh_in { get; set; }
        public string ma_so_bao { get; set; }
        public string ten_so_bao { get; set; }
        public string ten_tap_chi { get; set; }
        public int? so_luong_dang_ky { get; set; }
        public decimal? phan_tram_du_phong { get; set; }
        public int? so_luong_de_xuat { get; set; }
        public int? nguong_toi_da { get; set; }
        public int? so_luong_duyet { get; set; }
        public int? so_luong_in_thuc_te { get; set; }
        public string trang_thai { get; set; }         // ChoDuyet / DaKhoa / TuChoi / DaIn
        public string nguoi_lap { get; set; }
        public string nguoi_duyet { get; set; }
        public DateTime? ngay_duyet { get; set; }
        public DateTime? ngay_hoan_thanh_in { get; set; }
        public string ghi_chu { get; set; }
        public DateTime? ngay_tao { get; set; }
    }
}
