using BaoChi_DocGia.Code;
using BaoChi_DocGia.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_DocGia.Controllers
{
    // Trang công khai: chưa đăng nhập vẫn xem được. Đặt báo thì gọi sang solution BaoChi
    [AllowAnonymous]
    public class TapChiController : CoSoController
    {
        private readonly Database _db;
        public TapChiController(Database db)
        {
            _db = db;
        }

        // Các tạp chí đang phát hành
        [Route("search")]
        [HttpPost]
        public IActionResult Search([FromBody] TimKiemModel model)
        {
            model.trang_thai = "DangPhatHanh";
            KiemTra.TimKiem(model);
            var data = _db.TimKiem<TapChiModel>("sp_tap_chi_search", new
            {
                model.page_index, model.page_size, model.tu_khoa, model.chu_ky_phat_hanh, model.trang_thai,
                model.sap_xep
            }, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        [Route("get-by-id/{id}")]
        [HttpGet]
        public IActionResult GetDatabyID(string id)
        {
            return Ok(_db.LayMot<TapChiModel>("sp_tap_chi_get_by_id", new { ma_tap_chi = id }) ?? throw new KhongTimThayException("Không tìm thấy tạp chí"));
        }

        // Các số báo đã phát hành (không hiện bản nháp)
        [Route("so-bao")]
        [HttpPost]
        public IActionResult SoBao([FromBody] TimKiemModel model)
        {
            KiemTra.TimKiem(model);
            var data = _db.TimKiem<SoBaoModel>("sp_so_bao_search", new
            {
                model.page_index, model.page_size, model.tu_khoa, model.ma_tap_chi, model.trang_thai,
                model.tu_ngay, model.den_ngay, chi_da_phat_hanh = true, model.sap_xep
            }, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        // Các gói đang bán của 1 tạp chí
        [Route("goi-dang-ky/{ma_tap_chi}")]
        [HttpGet]
        public IActionResult GoiDangKy(string ma_tap_chi)
        {
            var model = new TimKiemModel { ma_tap_chi = ma_tap_chi, trang_thai = "HienThi", page_size = 0 };
            return Ok(_db.TimKiem<GoiDangKyModel>("sp_goi_dang_ky_search", new
            {
                model.page_index, model.page_size, model.tu_khoa, model.ma_tap_chi, model.trang_thai,
                model.sap_xep
            }, out _));
        }

        // Tính thử thành tiền và thời hạn trước khi đặt, không lưu gì vào CSDL
        [Route("tinh-thu")]
        [HttpPost]
        public IActionResult TinhThu([FromBody] TinhThuModel model)
        {
            var goi = _db.LayMot<GoiDangKyModel>("sp_goi_dang_ky_get_by_id", new { model.ma_goi }) ?? throw new KhongTimThayException("Không tìm thấy gói đăng ký");
            var batDau = (model.ngay_bat_dau ?? DateTime.Today).Date;
            return Ok(new TinhThuGoiModel
            {
                ma_goi = goi.ma_goi,
                ten_goi = goi.ten_goi,
                gia_goc = goi.gia_goc,
                tien_giam = goi.gia_goc - goi.gia_sau_chiet_khau,
                thanh_tien = goi.gia_sau_chiet_khau,
                ngay_bat_dau = batDau,
                ngay_ket_thuc = batDau.AddMonths(goi.so_thang ?? 0).AddDays(-1)
            });
        }
    }
}
