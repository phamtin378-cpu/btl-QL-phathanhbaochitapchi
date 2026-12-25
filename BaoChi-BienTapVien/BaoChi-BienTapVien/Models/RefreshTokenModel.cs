using System.ComponentModel.DataAnnotations;

namespace BaoChi_BienTapVien.Models
{
    // Body gửi lên cho api/Users/refresh-token và api/Users/logout
    public class RefreshTokenModel
    {
        [Required]
        public string refresh_token { get; set; }
    }
}
