using BaoChi_BienTapVien.Code;
using BaoChi_BienTapVien.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_BienTapVien.Controllers
{
    // Danh mục tạp chí
    [Authorize(Roles = Role.Admin + "," + Role.BienTapVien)]
    public class TapChiController : CoSoController
    {
        private readonly Database _db;
        public TapChiController(Database db)
        {
            _db = db;
        }

        // Tên tạp chí không được trùng. Chu kỳ: Tuan / NuaThang / Thang / Quy
        [Route("create-tap-chi")]
        [HttpPost]
        public IActionResult CreateTapChi([FromBody] TapChiModel model)
        {
            KiemTra.BatBuoc(model.ten_tap_chi, "Vui lòng nhập tên tạp chí");
            KiemTra.BatBuoc(model.chu_ky_phat_hanh, "Vui lòng chọn chu kỳ phát hành");
            KiemTra.BatBuoc(model.gia_ban_le, "Vui lòng nhập giá bán lẻ");
            var ma = _db.Ghi("sp_tap_chi_create", new
            {
                model.ten_tap_chi, model.mo_ta, model.chu_ky_phat_hanh, model.gia_ban_le, model.anh_bia,
                nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(ma));
        }

        // Trường nào client không gửi thì giữ giá trị cũ
        [Route("update-tap-chi")]
        [HttpPost]
        public IActionResult UpdateTapChi([FromBody] TapChiModel model)
        {
            var cu = Lay(model.ma_tap_chi);
            model.ten_tap_chi ??= cu.ten_tap_chi;
            model.mo_ta ??= cu.mo_ta;
            model.chu_ky_phat_hanh ??= cu.chu_ky_phat_hanh;
            model.gia_ban_le ??= cu.gia_ban_le;
            model.anh_bia ??= cu.anh_bia;
            model.trang_thai ??= cu.trang_thai;
            _db.Ghi("sp_tap_chi_update", new
            {
                model.ma_tap_chi, model.ten_tap_chi, model.mo_ta, model.chu_ky_phat_hanh, model.gia_ban_le,
                model.anh_bia, model.trang_thai, nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(model.ma_tap_chi));
        }

        // Xoá mềm (da_xoa = 1). Còn đăng ký đang hiệu lực thì không cho xoá, phải chuyển sang NgungPhatHanh
        [Route("delete")]
        [HttpPost]
        public IActionResult Delete([FromBody] TapChiModel model)
        {
            _db.Ghi("sp_tap_chi_delete", new { model.ma_tap_chi, nguoi_thuc_hien = MaNguoiDungHienTai });
            return ThongBao("Xoá tạp chí thành công", model.ma_tap_chi);
        }

        [Route("get-by-id/{id}")]
        [HttpGet]
        public IActionResult GetDatabyID(string id)
        {
            return Ok(Lay(id));
        }

        [Route("search")]
        [HttpPost]
        public IActionResult Search([FromBody] TimKiemModel model)
        {
            KiemTra.TimKiem(model);
            var data = _db.TimKiem<TapChiModel>("sp_tap_chi_search", new
            {
                model.page_index, model.page_size, model.tu_khoa, model.chu_ky_phat_hanh, model.trang_thai,
                model.sap_xep
            }, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        private TapChiModel Lay(string id)
        {
            return _db.LayMot<TapChiModel>("sp_tap_chi_get_by_id", new { ma_tap_chi = id }) ?? throw new KhongTimThayException("Không tìm thấy tạp chí");
        }
    }
}
