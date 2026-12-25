using BaoChi_Admin.Code;
using BaoChi_Admin.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_Admin.Controllers
{
    // Đăng nhập, token, tài khoản của mình và quản lý người dùng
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

        /* ===== Quản lý người dùng: chỉ Admin ===== */

        // Tạo tài khoản cho nhân viên hoặc độc giả. Mật khẩu chỉ lưu bản băm SHA-256
        [Authorize(Roles = Role.Admin)]
        [Route("create-user")]
        [HttpPost]
        public IActionResult CreateUser([FromBody] NguoiDungModel model)
        {
            KiemTra.BatBuoc(model.tai_khoan, "Vui lòng nhập tài khoản");
            KiemTra.MatKhau(model.mat_khau);
            KiemTra.Email(model.email);
            KiemTra.BatBuoc(model.ho_ten, "Vui lòng nhập họ tên");
            KiemTra.BatBuoc(model.vai_tro, "Vui lòng chọn vai trò");
            model.tai_khoan = model.tai_khoan.Trim();
            model.mat_khau = MaHoa.Sha256(model.mat_khau);
            var ma = _db.Ghi("sp_nguoi_dung_create", new
            {
                model.tai_khoan, model.mat_khau, model.email, model.ho_ten, model.so_dien_thoai, model.vai_tro,
                nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(ma));
        }

        // Sửa thông tin, đổi vai trò, khoá / mở tài khoản (trang_thai: HoatDong / Khoa)
        [Authorize(Roles = Role.Admin)]
        [Route("update-user")]
        [HttpPost]
        public IActionResult UpdateUser([FromBody] NguoiDungModel model)
        {
            var cu = Lay(model.ma_nguoi_dung);
            model.email ??= cu.email;
            model.ho_ten ??= cu.ho_ten;
            model.so_dien_thoai ??= cu.so_dien_thoai;
            model.vai_tro ??= cu.vai_tro;
            model.trang_thai ??= cu.trang_thai;
            KiemTra.Email(model.email);
            if (model.ma_nguoi_dung == MaNguoiDungHienTai && (model.trang_thai != "HoatDong" || model.vai_tro != Role.Admin))
                throw new NghiepVuException("Không thể tự khoá hoặc tự bỏ quyền Admin của tài khoản đang đăng nhập");
            _db.Ghi("sp_nguoi_dung_update", new
            {
                model.ma_nguoi_dung, model.email, model.ho_ten, model.so_dien_thoai, model.vai_tro,
                model.trang_thai, nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(model.ma_nguoi_dung));
        }

        // Xoá mềm, không được tự xoá mình
        [Authorize(Roles = Role.Admin)]
        [Route("delete")]
        [HttpPost]
        public IActionResult Delete([FromBody] NguoiDungModel model)
        {
            if (model.ma_nguoi_dung == MaNguoiDungHienTai)
                throw new NghiepVuException("Không thể tự xoá tài khoản đang đăng nhập");
            _db.Ghi("sp_nguoi_dung_delete", new { model.ma_nguoi_dung, nguoi_thuc_hien = MaNguoiDungHienTai });
            return ThongBao("Xoá người dùng thành công", model.ma_nguoi_dung);
        }

        [Authorize(Roles = Role.Admin)]
        [Route("get-by-id/{id}")]
        [HttpGet]
        public IActionResult GetDatabyID(string id)
        {
            return Ok(Lay(id));
        }

        [Authorize(Roles = Role.Admin)]
        [Route("search")]
        [HttpPost]
        public IActionResult Search([FromBody] TimKiemModel model)
        {
            KiemTra.TimKiem(model);
            var data = _db.TimKiem<NguoiDungModel>("sp_nguoi_dung_search", new
            {
                model.page_index, model.page_size, model.tu_khoa, model.vai_tro, model.trang_thai,
                model.sap_xep
            }, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        private NguoiDungModel Lay(string id)
        {
            return _db.LayMot<NguoiDungModel>("sp_nguoi_dung_get_by_id", new { ma_nguoi_dung = id }) ?? throw new KhongTimThayException("Không tìm thấy người dùng");
        }
    }
}
