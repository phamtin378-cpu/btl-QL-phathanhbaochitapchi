using BaoChi_BienTapVien.Code;
using BaoChi_BienTapVien.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_BienTapVien.Controllers
{
    // Lệnh in: ChoDuyet -> DaKhoa -> DaIn, hoặc TuChoi. Bước duyệt nằm ở BaoChi-Admin
    [Authorize(Roles = Role.Admin + "," + Role.BienTapVien)]
    public class LenhInController : CoSoController
    {
        private readonly Database _db;
        public LenhInController(Database db)
        {
            _db = db;
        }

        // Bước 4. Lập lệnh in (ChoDuyet). Số đề xuất = số phiếu giao + % dự phòng (mặc định 10%), làm tròn lên.
        // Vượt ngưỡng tối đa thì không cho lập. Lệnh bị Admin từ chối thì gọi lại hàm này để lập lại
        [Route("create-lenh-in")]
        [HttpPost]
        public IActionResult CreateLenhIn([FromBody] LenhInModel model)
        {
            KiemTra.BatBuoc(model.ma_so_bao, "Vui lòng chọn số báo");
            var ma = _db.Ghi("sp_lenh_in_create", new
            {
                model.ma_so_bao, model.phan_tram_du_phong, model.nguong_toi_da, model.ghi_chu,
                nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(ma));
        }

        // Bước 6. In xong (DaKhoa -> DaIn). Số in thực tế không vượt số Admin đã duyệt và phải đủ để giao.
        // Số báo chuyển sang DaIn, bắt đầu giao được
        [Route("xac-nhan-in")]
        [HttpPost]
        public IActionResult XacNhanIn([FromBody] LenhInModel model)
        {
            KiemTra.BatBuoc(model.so_luong_in_thuc_te, "Vui lòng nhập số lượng in thực tế");
            _db.Ghi("sp_lenh_in_xac_nhan_in", new
            {
                model.ma_lenh_in, model.so_luong_in_thuc_te, model.ghi_chu,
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
