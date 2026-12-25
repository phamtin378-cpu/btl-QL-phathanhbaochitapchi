namespace Model
{
    public class DangKyModel
    {
        public string ma_dang_ky { get; set; }
        public string ma_doc_gia { get; set; }
        public string ho_ten { get; set; }
        public string email { get; set; }
        public string ma_goi { get; set; }
        public string ten_goi { get; set; }
        public string ma_tap_chi { get; set; }
        public string ten_tap_chi { get; set; }
        public int? so_thang { get; set; }
        public decimal? gia_tien { get; set; }
        public DateTime? ngay_bat_dau { get; set; }
        public DateTime? ngay_ket_thuc { get; set; }
        public string trang_thai { get; set; }         // ChoThanhToan / DangHieuLuc / HetHan / DaHuy
        public string ma_dang_ky_truoc { get; set; }
        public DateTime? ngay_huy { get; set; }
        public string ly_do_huy { get; set; }
        public string nguoi_tao { get; set; }
        public DateTime? ngay_tao { get; set; }
        public DateTime? ngay_cap_nhat { get; set; }
        public string ma_hoa_don { get; set; }
        public string trang_thai_hoa_don { get; set; }
    }
}
