using System.Text.Json.Serialization;

namespace BaoChi_BienTapVien.Models
{
    // Tên thuộc tính trùng tên cột SP trả về (bảng nguoi_dung)
    public class NguoiDungModel
    {
        public string ma_nguoi_dung { get; set; }
        public string tai_khoan { get; set; }

        // Chỉ dùng khi tạo mới; không bao giờ trả ra ngoài
        [JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)]
        public string mat_khau { get; set; }

        public string email { get; set; }
        public string ho_ten { get; set; }
        public string so_dien_thoai { get; set; }
        public string vai_tro { get; set; }
        public string trang_thai { get; set; }
        public DateTime? lan_dang_nhap_cuoi { get; set; }
        public DateTime? ngay_tao { get; set; }
        public DateTime? ngay_cap_nhat { get; set; }

        // Không phải cột CSDL: chỉ có giá trị sau khi đăng nhập / làm mới token
        [JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)]
        public string token { get; set; }
        [JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)]
        public string refresh_token { get; set; }
        [JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)]
        public DateTime? token_het_han { get; set; }
    }
}
