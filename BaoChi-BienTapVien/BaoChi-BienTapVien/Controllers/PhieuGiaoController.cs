using BaoChi_BienTapVien.Code;
using BaoChi_BienTapVien.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_BienTapVien.Controllers
{
    // Giao báo: ChoGiao -> DangGiao -> DaGiao / GiaoThatBai
    [Authorize(Roles = Role.Admin + "," + Role.BienTapVien)]
    public class PhieuGiaoController : CoSoController
    {
        private readonly Database _db;
        public PhieuGiaoController(Database db)
        {
            _db = db;
        }

        // Bước 7. ChoGiao -> DangGiao -> DaGiao hoặc GiaoThatBai; GiaoThatBai -> DangGiao để giao lại.
        // Phiếu cuối cùng DaGiao thì số báo tự chuyển sang HoanThanh
        [Route("cap-nhat")]
        [HttpPost]
        public IActionResult CapNhat([FromBody] PhieuGiaoModel model)
        {
            KiemTra.BatBuoc(model.trang_thai, "Vui lòng chọn trạng thái giao");
            if (model.trang_thai == "GiaoThatBai")
                KiemTra.BatBuoc(model.ghi_chu, "Giao thất bại phải ghi lý do vào ghi_chu");
            _db.Ghi("sp_phieu_giao_cap_nhat", new
            {
                model.ma_phieu_giao, model.trang_thai, model.ghi_chu, nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(model.ma_phieu_giao));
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
            var data = _db.TimKiem<PhieuGiaoModel>("sp_phieu_giao_search", new
            {
                model.page_index, model.page_size, model.tu_khoa, model.ma_so_bao, model.ma_doc_gia,
                model.trang_thai
            }, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        private PhieuGiaoModel Lay(string id)
        {
            return _db.LayMot<PhieuGiaoModel>("sp_phieu_giao_get_by_id", new { ma_phieu_giao = id }) ?? throw new KhongTimThayException("Không tìm thấy phiếu giao");
        }
    }
}
