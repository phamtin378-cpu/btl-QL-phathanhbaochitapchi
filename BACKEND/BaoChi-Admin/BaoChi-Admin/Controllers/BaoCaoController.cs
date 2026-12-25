using BaoChi_Admin.Code;
using BaoChi_Admin.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_Admin.Controllers
{
    // Báo cáo
    [Authorize(Roles = Role.Admin)]
    public class BaoCaoController : CoSoController
    {
        private readonly Database _db;
        public BaoCaoController(Database db)
        {
            _db = db;
        }

        // Các con số cho thẻ KPI trên dashboard
        [Route("tong-quan")]
        [HttpGet]
        public IActionResult TongQuan()
        {
            return Ok(_db.LayMot<TongQuanModel>("sp_bao_cao_tong_quan"));
        }

        // So sánh số đăng ký, số duyệt in, số in thực tế, số đã giao. nhom_theo: so_bao / tap_chi / thang
        [Route("so-luong-phat-hanh")]
        [HttpPost]
        public IActionResult SoLuongPhatHanh([FromBody] LocBaoCaoModel model)
        {
            return Ok(_db.LayDanhSach<BaoCaoSoLuongModel>("sp_bao_cao_so_luong_phat_hanh", new { model.tu_ngay, model.den_ngay, model.ma_tap_chi, model.nhom_theo }));
        }

        // Doanh thu = tổng các lần thanh toán ThanhCong. nhom_theo: thang / tap_chi / phuong_thuc / ngay
        [Route("doanh-thu")]
        [HttpPost]
        public IActionResult DoanhThu([FromBody] LocBaoCaoModel model)
        {
            return Ok(_db.LayDanhSach<BaoCaoDoanhThuModel>("sp_bao_cao_doanh_thu", new { model.tu_ngay, model.den_ngay, model.ma_tap_chi, model.nhom_theo }));
        }
    }
}
