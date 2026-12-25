namespace BaoChi_DocGia.Models
{
    public class DocGiaModel
    {
        public string ma_doc_gia { get; set; }
        public string ma_nguoi_dung { get; set; }
        public string tai_khoan { get; set; }
        public string ho_ten { get; set; }
        public string email { get; set; }
        public string so_dien_thoai { get; set; }
        public string dia_chi { get; set; }
        public string ghi_chu { get; set; }
        public DateTime? ngay_tao { get; set; }
        public DateTime? ngay_cap_nhat { get; set; }
        public int? so_dang_ky_hieu_luc { get; set; }
    }
}
