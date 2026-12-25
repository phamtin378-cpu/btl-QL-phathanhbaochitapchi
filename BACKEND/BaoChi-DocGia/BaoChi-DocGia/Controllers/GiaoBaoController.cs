using BaoChi_DocGia.Code;
using BaoChi_DocGia.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_DocGia.Controllers
{
    // Theo dõi báo đang giao tới tôi
    [Authorize(Roles = Role.DocGia)]
    public class GiaoBaoController : CoSoController
    {
        private readonly Database _db;
        public GiaoBaoController(Database db)
        {
            _db = db;
        }

        [Route("cua-toi")]
        [HttpPost]
        public IActionResult CuaToi([FromBody] TimKiemModel model)
        {
            // mã độc giả tra từ token, không lấy mã client gửi lên
            var hoSo = _db.LayMot<DocGiaModel>("sp_doc_gia_get_by_nguoi_dung", new { ma_nguoi_dung = MaNguoiDungHienTai })
                ?? throw new NghiepVuException("Tài khoản chưa có hồ sơ nhận báo. Hãy gọi api/HoSo/luu-ho-so để tạo hồ sơ trước");
            model.ma_doc_gia = hoSo.ma_doc_gia;
            KiemTra.TimKiem(model);
            var data = _db.TimKiem<PhieuGiaoModel>("sp_phieu_giao_search", new
            {
                model.page_index, model.page_size, model.tu_khoa, model.ma_so_bao, model.ma_doc_gia,
                model.trang_thai
            }, out long total);
            return KetQuaTimKiem(model, total, data);
        }
    }
}
