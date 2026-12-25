using BLL;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Model;
using WebAPI.CauHinh;

namespace WebAPI.Controllers
{
    // Đăng nhập để thử riêng solution này. Token lấy ở BaoChi-Admin hoặc BaoChi-DocGia cũng dùng được ở đây
    [AllowAnonymous]
    public class UsersController : CoSoController
    {
        private readonly INguoiDungBusiness _nguoiDung;
        public UsersController(INguoiDungBusiness nguoiDung)
        {
            _nguoiDung = nguoiDung;
        }

        [Route("login")]
        [HttpPost]
        public IActionResult Login([FromBody] AuthenticateModel model)
        {
            return Ok(KetQuaToken(_nguoiDung.Authenticate(model.Username, model.Password)));
        }

        // Access token hết hạn (30 phút) thì đổi refresh token lấy cặp token mới, không phải đăng nhập lại
        [Route("refresh-token")]
        [HttpPost]
        public IActionResult RefreshToken([FromBody] RefreshTokenModel model)
        {
            return Ok(KetQuaToken(_nguoiDung.RefreshToken(model.refresh_token)));
        }
    }
}
