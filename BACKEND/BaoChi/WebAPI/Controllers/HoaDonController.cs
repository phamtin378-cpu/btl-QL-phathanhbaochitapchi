using BLL;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Model;
using WebAPI.CauHinh;

namespace WebAPI.Controllers
{
    // Hoá đơn: ChuaThanhToan -> DaThanhToan, hoặc DaHuy
    [Authorize(Roles = Role.Admin + "," + Role.DocGia)]
    public class HoaDonController : CoSoController
    {
        private readonly IHoaDonBusiness _hoaDon;
        private readonly IDocGiaBusiness _docGia;
        public HoaDonController(IHoaDonBusiness hoaDon, IDocGiaBusiness docGia)
        {
            _hoaDon = hoaDon;
            _docGia = docGia;
        }

        // Mã độc giả của người đang đăng nhập, luôn tra từ token, không bao giờ lấy mã client gửi lên
        private string MaDocGia => _docGia.GetByNguoiDung(MaNguoiDungHienTai).ma_doc_gia;

        // Độc giả chỉ đụng được tới dữ liệu của mình; Admin thì không giới hạn (null)
        private string GioiHan => User.IsInRole(Role.Admin) ? null : MaDocGia;

        // Độc giả xem hoá đơn của mình
        [Authorize(Roles = Role.DocGia)]
        [Route("cua-toi")]
        [HttpPost]
        public IActionResult CuaToi([FromBody] TimKiemModel model)
        {
            model.ma_doc_gia = MaDocGia;
            var data = _hoaDon.Search(model, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        // Admin tìm trên mọi độc giả
        [Authorize(Roles = Role.Admin)]
        [Route("search")]
        [HttpPost]
        public IActionResult Search([FromBody] TimKiemModel model)
        {
            var data = _hoaDon.Search(model, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        [Route("get-by-id/{id}")]
        [HttpGet]
        public IActionResult GetDatabyID(string id)
        {
            return Ok(_hoaDon.GetDatabyID(id, GioiHan));
        }

        // Hoá đơn dạng HTML để in
        [Route("xuat-hoa-don/{id}")]
        [HttpGet]
        public IActionResult XuatHoaDon(string id)
        {
            return Content(_hoaDon.XuatHtml(id, GioiHan), "text/html; charset=utf-8");
        }

        // Độc giả thanh toán trực tuyến MÔ PHỎNG. gia_lap_loi = true để thử giao dịch thất bại
        [Authorize(Roles = Role.DocGia)]
        [Route("thanh-toan")]
        [HttpPost]
        public IActionResult ThanhToan([FromBody] ThanhToanTrucTuyenModel model)
        {
            var ma_doc_gia = MaDocGia;
            _hoaDon.ThanhToanTrucTuyen(model, ma_doc_gia, MaNguoiDungHienTai);
            return Ok(_hoaDon.GetDatabyID(model.ma_hoa_don, ma_doc_gia));
        }
    }
}
