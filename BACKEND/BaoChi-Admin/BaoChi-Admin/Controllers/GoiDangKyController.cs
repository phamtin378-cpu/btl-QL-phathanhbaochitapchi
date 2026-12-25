using BaoChi_Admin.Code;
using BaoChi_Admin.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_Admin.Controllers
{
    // Gói đăng ký: báo gì, mấy tháng, giá bao nhiêu
    [Authorize(Roles = Role.Admin)]
    public class GoiDangKyController : CoSoController
    {
        private readonly Database _db;
        public GoiDangKyController(Database db)
        {
            _db = db;
        }

        // Mỗi tạp chí chỉ có 1 gói cho mỗi kỳ hạn 1 / 3 / 6 / 12 tháng. Giá sau chiết khấu do CSDL tự tính
        [Route("create-goi-dang-ky")]
        [HttpPost]
        public IActionResult CreateGoiDangKy([FromBody] GoiDangKyModel model)
        {
            KiemTra.BatBuoc(model.ma_tap_chi, "Vui lòng chọn tạp chí");
            KiemTra.BatBuoc(model.ten_goi, "Vui lòng nhập tên gói");
            KiemTra.BatBuoc(model.so_thang, "Vui lòng chọn kỳ hạn");
            KiemTra.BatBuoc(model.gia_goc, "Vui lòng nhập giá gốc");
            model.phan_tram_chiet_khau ??= 0;
            var ma = _db.Ghi("sp_goi_dang_ky_create", new
            {
                model.ma_tap_chi, model.ten_goi, model.so_thang, model.gia_goc, model.phan_tram_chiet_khau,
                model.mo_ta, nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(ma));
        }

        // Đổi giá không ảnh hưởng đăng ký đã đặt (giá đã chốt trong bảng dang_ky). Mỗi lần sửa lưu 1 phiên bản
        [Route("update-goi-dang-ky")]
        [HttpPost]
        public IActionResult UpdateGoiDangKy([FromBody] GoiDangKyModel model)
        {
            var cu = Lay(model.ma_goi);
            model.ten_goi ??= cu.ten_goi;
            model.gia_goc ??= cu.gia_goc;
            model.phan_tram_chiet_khau ??= cu.phan_tram_chiet_khau;
            model.mo_ta ??= cu.mo_ta;
            model.trang_thai ??= cu.trang_thai;
            _db.Ghi("sp_goi_dang_ky_update", new
            {
                model.ma_goi, model.ten_goi, model.gia_goc, model.phan_tram_chiet_khau, model.mo_ta,
                model.trang_thai, nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(model.ma_goi));
        }

        // Xoá mềm, đăng ký cũ vẫn chạy bình thường
        [Route("delete")]
        [HttpPost]
        public IActionResult Delete([FromBody] GoiDangKyModel model)
        {
            _db.Ghi("sp_goi_dang_ky_delete", new { model.ma_goi, nguoi_thuc_hien = MaNguoiDungHienTai });
            return ThongBao("Xoá gói đăng ký thành công", model.ma_goi);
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
            var data = _db.TimKiem<GoiDangKyModel>("sp_goi_dang_ky_search", new
            {
                model.page_index, model.page_size, model.tu_khoa, model.ma_tap_chi, model.trang_thai,
                model.sap_xep
            }, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        private GoiDangKyModel Lay(string id)
        {
            return _db.LayMot<GoiDangKyModel>("sp_goi_dang_ky_get_by_id", new { ma_goi = id }) ?? throw new KhongTimThayException("Không tìm thấy gói đăng ký");
        }
    }
}
