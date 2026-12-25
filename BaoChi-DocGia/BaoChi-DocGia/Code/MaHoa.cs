using System.Security.Cryptography;
using System.Text;

namespace BaoChi_DocGia.Code
{
    public static class MaHoa
    {
        // SHA-256 dạng HEX in hoa, khớp CONVERT(varchar(64), HASHBYTES('SHA2_256', '123456'), 2) trong SQL
        public static string Sha256(string input)
        {
            var bytes = SHA256.HashData(Encoding.UTF8.GetBytes(input ?? ""));
            return Convert.ToHexString(bytes);
        }

        // Chuỗi ngẫu nhiên dùng làm refresh token
        public static string TaoRefreshToken()
        {
            return Convert.ToBase64String(RandomNumberGenerator.GetBytes(64));
        }

        // Mã đặt lại mật khẩu gửi qua email (chỉ gồm chữ và số để dễ copy)
        public static string TaoMaDatLai()
        {
            return Convert.ToHexString(RandomNumberGenerator.GetBytes(24));
        }
    }
}
