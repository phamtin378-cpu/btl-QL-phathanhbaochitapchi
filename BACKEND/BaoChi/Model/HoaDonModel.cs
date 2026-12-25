namespace Model
{
    public class HoaDonModel
    {
        public string ma_hoa_don { get; set; }
        public string ma_dang_ky { get; set; }
        public string ma_doc_gia { get; set; }
        public string ho_ten { get; set; }
        public string email { get; set; }
        public string so_dien_thoai { get; set; }
        public string dia_chi { get; set; }
        public string ten_tap_chi { get; set; }
        public string ten_goi { get; set; }
        public int? so_thang { get; set; }
        public DateTime? ngay_bat_dau { get; set; }
        public DateTime? ngay_ket_thuc { get; set; }
        public decimal? tong_tien { get; set; }
        public decimal? giam_gia { get; set; }
        public decimal? thanh_tien { get; set; }
        public string trang_thai { get; set; }         // ChuaThanhToan / DaThanhToan / DaHuy
        public DateTime? ngay_lap { get; set; }
        public DateTime? han_thanh_toan { get; set; }
        public DateTime? ngay_thanh_toan { get; set; }
        public string ghi_chu { get; set; }
        public List<ThanhToanModel> thanh_toan { get; set; }   // chỉ có ở get-by-id
    }

    public class ThanhToanModel
    {
        public string ma_thanh_toan { get; set; }
        public string ma_hoa_don { get; set; }
        public string ho_ten { get; set; }
        public decimal? so_tien { get; set; }
        public string phuong_thuc { get; set; }        // TienMat / ChuyenKhoan / TrucTuyen
        public string ma_giao_dich { get; set; }
        public string trang_thai { get; set; }         // ThanhCong / ThatBai
        public DateTime? ngay_thanh_toan { get; set; }
        public string nguoi_ghi_nhan { get; set; }
        public string ghi_chu { get; set; }
    }

    // Body độc giả thanh toán trực tuyến mô phỏng
    public class ThanhToanTrucTuyenModel
    {
        public string ma_hoa_don { get; set; }
        public bool gia_lap_loi { get; set; }          // true: giả lập giao dịch thất bại
    }
}
