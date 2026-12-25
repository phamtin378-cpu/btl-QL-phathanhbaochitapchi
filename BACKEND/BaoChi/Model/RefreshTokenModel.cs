using System.ComponentModel.DataAnnotations;

namespace Model
{
    // Body gửi lên cho api/Users/refresh-token và api/Users/logout
    public class RefreshTokenModel
    {
        [Required]
        public string refresh_token { get; set; }
    }
}
