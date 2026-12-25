using BLL;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Model;
using WebAPI.CauHinh;

namespace WebAPI.Controllers
{
    // Đăng ký đặt báo: ChoThanhToan -> DangHieuLuc -> HetHan, hoặc DaHuy
    [Authorize(Roles = Role.Admin + "," + Role.DocGia)]
    public class DangKyController : CoSoController
    {
        private readonly IDangKyBusiness _dangKy;
        private readonly IDocGiaBusiness _docGia;
        public DangKyController(IDangKyBusiness dangKy, IDocGiaBusiness docGia)
        {
            _dangKy = dangKy;
            _docGia = docGia;
        }

        // Mã độc giả của người đang đăng nhập, luôn tra từ token, không bao giờ lấy mã client gửi lên
        private string MaDocGia => _docGia.GetByNguoiDung(MaNguoiDungHienTai).ma_doc_gia;

        // Độc giả chỉ đụng được tới dữ liệu của mình; Admin thì không giới hạn (null)
        private string GioiHan => User.IsInRole(Role.Admin) ? null : MaDocGia;

        // Độc giả tự đặt báo: tạo đăng ký + hoá đơn chờ thanh toán
        [Authorize(Roles = Role.DocGia)]
        [Route("dat-bao")]
        [HttpPost]
        public IActionResult DatBao([FromBody] DangKyModel model)
        {
            model.ma_doc_gia = MaDocGia;
            var ma = _dangKy.Create(model, MaNguoiDungHienTai);
            return Ok(_dangKy.GetDatabyID(ma, model.ma_doc_gia));
        }

        // Admin đặt báo hộ độc giả (khách gọi điện, tới quầy), phải gửi ma_doc_gia
        [Authorize(Roles = Role.Admin)]
        [Route("create-dang-ky")]
        [HttpPost]
        public IActionResult CreateDangKy([FromBody] DangKyModel model)
        {
            var ma = _dangKy.Create(model, MaNguoiDungHienTai);
            return Ok(_dangKy.GetDatabyID(ma, null));
        }

        // Độc giả xem "Đăng ký của tôi"
        [Authorize(Roles = Role.DocGia)]
        [Route("cua-toi")]
        [HttpPost]
        public IActionResult CuaToi([FromBody] TimKiemModel model)
        {
            model.ma_doc_gia = MaDocGia;
            var data = _dangKy.Search(model, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        // Admin tìm trên mọi độc giả. Gửi ma_doc_gia để xem riêng 1 người
        [Authorize(Roles = Role.Admin)]
        [Route("search")]
        [HttpPost]
        public IActionResult Search([FromBody] TimKiemModel model)
        {
            var data = _dangKy.Search(model, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        [Route("get-by-id/{id}")]
        [HttpGet]
        public IActionResult GetDatabyID(string id)
        {
            return Ok(_dangKy.GetDatabyID(id, GioiHan));
        }

        // Độc giả tự gia hạn, hoặc Admin gia hạn hộ
        [Route("gia-han")]
        [HttpPost]
        public IActionResult GiaHan([FromBody] DangKyModel model)
        {
            var gioiHan = GioiHan;
            var ma = _dangKy.GiaHan(model, gioiHan, MaNguoiDungHienTai);
            return Ok(_dangKy.GetDatabyID(ma, gioiHan));
        }

        // Độc giả tự huỷ, hoặc Admin huỷ hộ
        [Route("huy")]
        [HttpPost]
        public IActionResult Huy([FromBody] DangKyModel model)
        {
            var gioiHan = GioiHan;
            _dangKy.Huy(model, gioiHan, MaNguoiDungHienTai);
            return Ok(_dangKy.GetDatabyID(model.ma_dang_ky, gioiHan));
        }
    }
}
