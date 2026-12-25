using System.ComponentModel.DataAnnotations;

namespace BaoChi_BienTapVien.Models
{
    // Body api/Users/change-password
    public class DoiMatKhauModel
    {
        [Required] public string mat_khau_cu { get; set; }
        [Required] public string mat_khau_moi { get; set; }
    }
}
