using BLL;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Model;
using WebAPI.CauHinh;

namespace WebAPI.Controllers
{
    // Admin thu tiền
    [Authorize(Roles = Role.Admin)]
    public class ThanhToanController : CoSoController
    {
        private readonly IHoaDonBusiness _hoaDon;
        public ThanhToanController(IHoaDonBusiness hoaDon)
        {
            _hoaDon = hoaDon;
        }

        // Ghi nhận tiền mặt / chuyển khoản, đăng ký được kích hoạt ngay
        [Route("ghi-nhan")]
        [HttpPost]
        public IActionResult GhiNhan([FromBody] ThanhToanModel model)
        {
            _hoaDon.GhiNhanThanhToan(model, MaNguoiDungHienTai);
            return Ok(_hoaDon.GetDatabyID(model.ma_hoa_don, null));
        }

        [Route("search")]
        [HttpPost]
        public IActionResult Search([FromBody] TimKiemModel model)
        {
            var data = _hoaDon.SearchThanhToan(model, out long total);
            return KetQuaTimKiem(model, total, data);
        }
    }
}
