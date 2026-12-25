namespace BaoChi_BienTapVien.Models
{
    // Kết quả SP sp_token_lam_moi_get_by_token (token_lam_moi JOIN nguoi_dung)
    public class TokenLamMoiModel
    {
        public string ma_token { get; set; }
        public string ma_nguoi_dung { get; set; }
        public DateTime? het_han_luc { get; set; }
        public DateTime? thu_hoi_luc { get; set; }
        public DateTime? ngay_tao { get; set; }

        public string tai_khoan { get; set; }
        public string ho_ten { get; set; }
        public string vai_tro { get; set; }
        public string trang_thai { get; set; }
        public bool? da_xoa { get; set; }
    }
}
