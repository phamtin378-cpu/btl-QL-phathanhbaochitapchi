namespace BaoChi_DocGia.Models
{
    public class NhatKyEmailModel
    {
        public string ma_email { get; set; }
        public string loai_email { get; set; }
        public string email_nhan { get; set; }
        public string ma_doc_gia { get; set; }
        public string ma_so_bao { get; set; }
        public string ma_hoa_don { get; set; }
        public string ma_tac_vu { get; set; }
        public string tieu_de { get; set; }
        public string trang_thai { get; set; }         // ChoGui / DaGui / ThatBai
        public int? so_lan_thu { get; set; }
        public string loi_gan_nhat { get; set; }
        public DateTime? ngay_tao { get; set; }
        public DateTime? ngay_gui { get; set; }
    }
}
