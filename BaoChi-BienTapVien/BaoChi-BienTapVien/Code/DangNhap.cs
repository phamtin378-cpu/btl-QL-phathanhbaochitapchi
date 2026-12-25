using BaoChi_BienTapVien.Models;
using Microsoft.IdentityModel.Tokens;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;

namespace BaoChi_BienTapVien.Code
{
    // Đăng nhập và cấp token, giống nhau ở cả 3 solution
    public class DangNhap
    {
        private readonly Database _db;
        private readonly string Secret;
        private readonly int AccessTokenMinutes;
        private readonly int RefreshTokenDays;

        public DangNhap(Database db, IConfiguration configuration)
        {
            _db = db;
            Secret = configuration["AppSettings:Secret"];
            AccessTokenMinutes = int.TryParse(configuration["AppSettings:AccessTokenMinutes"], out var phut) ? phut : 30;
            RefreshTokenDays = int.TryParse(configuration["AppSettings:RefreshTokenDays"], out var ngay) ? ngay : 7;
        }

        public NguoiDungModel Authenticate(string username, string password)
        {
            var user = _db.LayMot<NguoiDungModel>("sp_nguoi_dung_dang_nhap", new { tai_khoan = username, mat_khau = MaHoa.Sha256(password) });
            if (user == null)
                throw new NghiepVuException("Tài khoản hoặc mật khẩu không đúng");
            if (user.trang_thai != "HoatDong")
                throw new NghiepVuException("Tài khoản đã bị khoá, vui lòng liên hệ quản trị viên");

            // Refresh token: gửi chuỗi gốc cho client, CSDL chỉ lưu bản băm
            var refreshToken = MaHoa.TaoRefreshToken();
            _db.Ghi("sp_token_lam_moi_create", new
            {
                user.ma_nguoi_dung, token = MaHoa.Sha256(refreshToken),
                het_han_luc = DateTime.Now.AddDays(RefreshTokenDays)
            });

            GanAccessToken(user);
            user.refresh_token = refreshToken;
            return user;
        }

        public NguoiDungModel RefreshToken(string refresh_token)
        {
            var tokenCu = MaHoa.Sha256(refresh_token);
            var info = _db.LayMot<TokenLamMoiModel>("sp_token_lam_moi_get_by_token", new { token = tokenCu });
            if (info == null || info.thu_hoi_luc != null || info.het_han_luc == null || info.het_han_luc <= DateTime.Now)
                throw new NghiepVuException("Refresh token không hợp lệ, đã hết hạn hoặc đã bị thu hồi");
            if (info.da_xoa == true || info.trang_thai != "HoatDong")
                throw new NghiepVuException("Tài khoản đã bị khoá hoặc không còn tồn tại");

            // Xoay vòng: thu hồi token cũ, cấp token mới (mỗi refresh token chỉ dùng được 1 lần)
            var refreshMoi = MaHoa.TaoRefreshToken();
            _db.Ghi("sp_token_lam_moi_doi", new
            {
                token_cu = tokenCu, token_moi = MaHoa.Sha256(refreshMoi),
                het_han_luc = DateTime.Now.AddDays(RefreshTokenDays)
            });

            var user = new NguoiDungModel
            {
                ma_nguoi_dung = info.ma_nguoi_dung,
                tai_khoan = info.tai_khoan,
                ho_ten = info.ho_ten,
                vai_tro = info.vai_tro,
                trang_thai = info.trang_thai
            };
            GanAccessToken(user);
            user.refresh_token = refreshMoi;
            return user;
        }

        public void Logout(string refresh_token, string ma_nguoi_dung)
        {
            _db.Ghi("sp_token_lam_moi_thu_hoi", new { token = MaHoa.Sha256(refresh_token), ma_nguoi_dung });
        }

        // Tạo JWT (access token). Gateway và mọi API dùng chung AppSettings:Secret nên nơi nào cũng kiểm tra được token này
        private void GanAccessToken(NguoiDungModel user)
        {
            var tokenHandler = new JwtSecurityTokenHandler();
            var key = Encoding.ASCII.GetBytes(Secret);
            var hetHan = DateTime.UtcNow.AddMinutes(AccessTokenMinutes);
            var tokenDescriptor = new SecurityTokenDescriptor
            {
                Subject = new ClaimsIdentity(new[]
                {
                    new Claim(LoaiClaim.MaNguoiDung, user.ma_nguoi_dung),
                    new Claim(LoaiClaim.HoTen, user.ho_ten ?? ""),
                    new Claim(LoaiClaim.TaiKhoan, user.tai_khoan ?? ""),
                    new Claim(LoaiClaim.VaiTro, user.vai_tro)
                }),
                Expires = hetHan,
                SigningCredentials = new SigningCredentials(new SymmetricSecurityKey(key), SecurityAlgorithms.HmacSha256Signature)
            };
            user.token = tokenHandler.WriteToken(tokenHandler.CreateToken(tokenDescriptor));
            user.token_het_han = hetHan;
        }
    }
}
