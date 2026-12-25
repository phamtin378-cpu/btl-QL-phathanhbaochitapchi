using BaoChi_BienTapVien.Code;
using BaoChi_BienTapVien.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_BienTapVien.Controllers
{
    // Đăng nhập, token, tài khoản của mình
    [Authorize]
    public class UsersController : CoSoController
    {
        private readonly DangNhap _dangNhap;
        private readonly Database _db;
        public UsersController(DangNhap dangNhap, Database db)
        {
            _dangNhap = dangNhap;
            _db = db;
        }

        [AllowAnonymous]
        [Route("login")]
        [HttpPost]
        public IActionResult Login([FromBody] AuthenticateModel model)
        {
            return Ok(KetQuaToken(_dangNhap.Authenticate(model.Username, model.Password)));
        }

        // Access token hết hạn (30 phút) thì đổi refresh token lấy cặp token mới, không phải đăng nhập lại
        [AllowAnonymous]
        [Route("refresh-token")]
        [HttpPost]
        public IActionResult RefreshToken([FromBody] RefreshTokenModel model)
        {
            return Ok(KetQuaToken(_dangNhap.RefreshToken(model.refresh_token)));
        }

        [Route("logout")]
        [HttpPost]
        public IActionResult Logout([FromBody] RefreshTokenModel model)
        {
            _dangNhap.Logout(model.refresh_token, MaNguoiDungHienTai);
            return ThongBao("Đăng xuất thành công");
        }

        // Thông tin người đang đăng nhập
        [Route("me")]
        [HttpGet]
        public IActionResult Me()
        {
            return Ok(Lay(MaNguoiDungHienTai));
        }

        [Route("change-password")]
        [HttpPost]
        public IActionResult ChangePassword([FromBody] DoiMatKhauModel model)
        {
            KiemTra.MatKhau(model.mat_khau_moi);
            _db.Ghi("sp_nguoi_dung_doi_mat_khau", new
            {
                ma_nguoi_dung = MaNguoiDungHienTai, mat_khau_cu = MaHoa.Sha256(model.mat_khau_cu),
                mat_khau_moi = MaHoa.Sha256(model.mat_khau_moi)
            });
            return ThongBao("Đổi mật khẩu thành công, vui lòng đăng nhập lại ở các thiết bị khác");
        }

        private NguoiDungModel Lay(string id)
        {
            return _db.LayMot<NguoiDungModel>("sp_nguoi_dung_get_by_id", new { ma_nguoi_dung = id }) ?? throw new KhongTimThayException("Không tìm thấy người dùng");
        }
    }
}
