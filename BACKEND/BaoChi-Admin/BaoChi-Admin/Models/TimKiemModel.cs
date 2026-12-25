namespace BaoChi_Admin.Models
{
    // Body dùng chung cho mọi API search. Trường nào không cần thì bỏ, không phải gửi.
    public class TimKiemModel
    {
        public int page_index { get; set; } = 1;
        public int page_size { get; set; } = 10;     // 0 = lấy tất cả
        public string tu_khoa { get; set; }
        public string trang_thai { get; set; }
        public string sap_xep { get; set; }
        public DateTime? tu_ngay { get; set; }
        public DateTime? den_ngay { get; set; }

        public string vai_tro { get; set; }
        public string ma_tap_chi { get; set; }
        public string ma_so_bao { get; set; }
        public string ma_nguoi_dung { get; set; }
        public string loai_email { get; set; }
        public string hanh_dong { get; set; }
        public string ten_bang { get; set; }
        public bool? co_tai_khoan { get; set; }
    }
}
