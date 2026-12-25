using BaoChi_Admin.Code;
using BaoChi_Admin.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_Admin.Controllers
{
    // Duyệt số lượng in: ChoDuyet -> DaKhoa hoặc TuChoi.
    // Lập lệnh in và xác nhận in nằm ở BaoChi-BienTapVien
    [Authorize(Roles = Role.Admin)]
    public class LenhInController : CoSoController
    {
        private readonly Database _db;
        public LenhInController(Database db)
        {
            _db = db;
        }

        // Bước 5. Admin duyệt và KHOÁ số lượng (ChoDuyet -> DaKhoa). Bỏ trống số lượng thì duyệt đúng số đề xuất.
        // Số duyệt phải đủ cho mọi đăng ký và không vượt ngưỡng tối đa
        [Route("duyet")]
        [HttpPost]
        public IActionResult Duyet([FromBody] LenhInModel model)
        {
            _db.Ghi("sp_lenh_in_duyet", new
            {
                model.ma_lenh_in, dong_y = true, model.so_luong_duyet, model.ghi_chu,
                nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(model.ma_lenh_in));
        }

        // ChoDuyet -> TuChoi, Biên tập viên phải lập lại lệnh in
        [Route("tu-choi")]
        [HttpPost]
        public IActionResult TuChoi([FromBody] LenhInModel model)
        {
            KiemTra.BatBuoc(model.ghi_chu, "Vui lòng nhập lý do từ chối vào ghi_chu");
            _db.Ghi("sp_lenh_in_duyet", new
            {
                model.ma_lenh_in, dong_y = false, model.so_luong_duyet, model.ghi_chu,
                nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(model.ma_lenh_in));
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
            var data = _db.TimKiem<LenhInModel>("sp_lenh_in_search", new { model.page_index, model.page_size, model.tu_khoa, model.ma_so_bao, model.trang_thai }, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        private LenhInModel Lay(string id)
        {
            return _db.LayMot<LenhInModel>("sp_lenh_in_get_by_id", new { ma_lenh_in = id }) ?? throw new KhongTimThayException("Không tìm thấy lệnh in");
        }
    }
}
