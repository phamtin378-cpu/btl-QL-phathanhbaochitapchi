namespace Model
{
    // Hàng đợi tác vụ (tac_vu_nen)
    public class TacVuNenModel
    {
        public string ma_tac_vu { get; set; }
        public string loai_tac_vu { get; set; }
        public string du_lieu { get; set; }
        public string trang_thai { get; set; }         // ChoXuLy / DangXuLy / HoanThanh / ThatBai
        public int? so_lan_thu { get; set; }
        public int? so_lan_thu_toi_da { get; set; }
        public string loi_gan_nhat { get; set; }
        public string ket_qua { get; set; }
        public DateTime? chay_luc { get; set; }
        public DateTime? bat_dau_luc { get; set; }
        public DateTime? ket_thuc_luc { get; set; }
        public string nguoi_tao { get; set; }
        public DateTime? ngay_tao { get; set; }
    }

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
