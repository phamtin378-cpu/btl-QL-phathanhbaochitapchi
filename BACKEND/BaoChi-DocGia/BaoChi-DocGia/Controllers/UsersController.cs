using BaoChi_DocGia.Code;
using BaoChi_DocGia.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_DocGia.Controllers
{
    // Đăng nhập, token, tài khoản của mình, tự đăng ký tài khoản, quên mật khẩu
    [Authorize]
    public class UsersController : CoSoController
    {
        private readonly DangNhap _dangNhap;
        private readonly Database _db;
        private readonly GuiEmail _email;
        public UsersController(DangNhap dangNhap, Database db, GuiEmail email)
        {
            _dangNhap = dangNhap;
            _db = db;
            _email = email;
        }

        // Độc giả tự tạo tài khoản, kèm luôn hồ sơ nhận báo
        [AllowAnonymous]
        [Route("register")]
        [HttpPost]
        public IActionResult Register([FromBody] DangKyTaiKhoanModel model)
        {
            KiemTra.BatBuoc(model.tai_khoan, "Vui lòng nhập tài khoản");
            KiemTra.MatKhau(model.mat_khau);
            KiemTra.Email(model.email);
            KiemTra.BatBuoc(model.ho_ten, "Vui lòng nhập họ tên");
            KiemTra.BatBuoc(model.dia_chi, "Vui lòng nhập địa chỉ nhận báo");
            model.tai_khoan = model.tai_khoan.Trim();
            model.mat_khau = MaHoa.Sha256(model.mat_khau);
            var ma = _db.Ghi("sp_nguoi_dung_dang_ky", new
            {
                model.tai_khoan, model.mat_khau, model.email, model.ho_ten, model.so_dien_thoai, model.dia_chi
            });
            return Ok(Lay(ma));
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

        // Email không tồn tại cũng trả lời y hệt, để người ngoài không dò được email nào đã đăng ký
        [AllowAnonymous]
        [Route("forgot-password")]
        [HttpPost]
        public IActionResult ForgotPassword([FromBody] QuenMatKhauModel model)
        {
            var token = MaHoa.TaoMaDatLai();
            var user = _db.LayMot<NguoiDungModel>("sp_token_dat_lai_mat_khau_create", new { model.email, token = MaHoa.Sha256(token), het_han_luc = DateTime.Now.AddMinutes(30) });
            if (user != null) _email.GuiDatLaiMatKhau(user, token);
            return ThongBao("Nếu email đã đăng ký, mã đặt lại mật khẩu sẽ được gửi tới hộp thư của bạn");
        }

        [AllowAnonymous]
        [Route("reset-password")]
        [HttpPost]
        public IActionResult ResetPassword([FromBody] DatLaiMatKhauModel model)
        {
            KiemTra.MatKhau(model.mat_khau_moi);
            _db.Ghi("sp_nguoi_dung_dat_lai_mat_khau", new
            {
                token = MaHoa.Sha256(model.token.Trim()), mat_khau_moi = MaHoa.Sha256(model.mat_khau_moi)
            });
            return ThongBao("Đặt lại mật khẩu thành công, hãy đăng nhập bằng mật khẩu mới");
        }

        private NguoiDungModel Lay(string id)
        {
            return _db.LayMot<NguoiDungModel>("sp_nguoi_dung_get_by_id", new { ma_nguoi_dung = id }) ?? throw new KhongTimThayException("Không tìm thấy người dùng");
        }
    }
}
