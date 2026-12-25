using System.ComponentModel.DataAnnotations;

namespace BaoChi_BienTapVien.Models
{
    public class AuthenticateModel
    {
        [Required]
        public string Username { get; set; }

        [Required]
        public string Password { get; set; }
    }
}
