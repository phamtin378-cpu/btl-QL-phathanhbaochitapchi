namespace BaoChi_BienTapVien.Models
{
    public class PhieuGiaoModel
    {
        public string ma_phieu_giao { get; set; }
        public string ma_so_bao { get; set; }
        public string ten_so_bao { get; set; }
        public string ten_tap_chi { get; set; }
        public string ma_dang_ky { get; set; }
        public string ma_doc_gia { get; set; }
        public string ho_ten { get; set; }
        public string so_dien_thoai { get; set; }
        public string dia_chi_giao { get; set; }
        public string trang_thai { get; set; }         // ChoGiao / DangGiao / DaGiao / GiaoThatBai
        public DateTime? ngay_giao { get; set; }
        public string nguoi_cap_nhat { get; set; }
        public string ghi_chu { get; set; }
        public DateTime? ngay_tao { get; set; }
        public DateTime? ngay_cap_nhat { get; set; }
    }
}
