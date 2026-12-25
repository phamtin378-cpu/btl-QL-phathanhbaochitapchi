using System.ComponentModel.DataAnnotations;

namespace BaoChi_DocGia.Models
{
    // Body api/Users/register
    public class DangKyTaiKhoanModel
    {
        [Required] public string tai_khoan { get; set; }
        [Required] public string mat_khau { get; set; }
        [Required] public string email { get; set; }
        [Required] public string ho_ten { get; set; }
        public string so_dien_thoai { get; set; }
        [Required] public string dia_chi { get; set; }
    }

    // Body api/Users/change-password
    public class DoiMatKhauModel
    {
        [Required] public string mat_khau_cu { get; set; }
        [Required] public string mat_khau_moi { get; set; }
    }

    // Body api/Users/forgot-password
    public class QuenMatKhauModel
    {
        [Required] public string email { get; set; }
    }

    // Body api/Users/reset-password (token lấy trong email)
    public class DatLaiMatKhauModel
    {
        [Required] public string token { get; set; }
        [Required] public string mat_khau_moi { get; set; }
    }
}
