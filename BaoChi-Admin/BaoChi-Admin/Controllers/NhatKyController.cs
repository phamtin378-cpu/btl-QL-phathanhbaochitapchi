using BaoChi_Admin.Code;
using BaoChi_Admin.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_Admin.Controllers
{
    // Nhật ký email, tác vụ nền, hệ thống. Việc gửi email do job nền của solution BaoChi làm
    [Authorize(Roles = Role.Admin)]
    public class NhatKyController : CoSoController
    {
        private readonly Database _db;
        public NhatKyController(Database db)
        {
            _db = db;
        }

        // Lịch sử gửi email
        [Route("email")]
        [HttpPost]
        public IActionResult Email([FromBody] TimKiemModel model)
        {
            KiemTra.TimKiem(model);
            var data = _db.TimKiem<NhatKyEmailModel>("sp_nhat_ky_email_search", new
            {
                model.page_index, model.page_size, model.tu_khoa, model.loai_email, model.trang_thai,
                model.ma_so_bao
            }, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        // Hàng đợi tác vụ nền
        [Route("tac-vu")]
        [HttpPost]
        public IActionResult TacVu([FromBody] TimKiemModel model)
        {
            KiemTra.TimKiem(model);
            var data = _db.TimKiem<TacVuNenModel>("sp_tac_vu_nen_search", new { model.page_index, model.page_size, model.trang_thai }, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        // Tác vụ đã ThatBai (gửi email lỗi quá số lần thử) thì bấm chạy lại
        [Route("chay-lai-tac-vu")]
        [HttpPost]
        public IActionResult ChayLai([FromBody] TacVuNenModel model)
        {
            _db.Ghi("sp_tac_vu_nen_chay_lai", new { model.ma_tac_vu, nguoi_thuc_hien = MaNguoiDungHienTai });
            return ThongBao("Đã đưa tác vụ vào hàng đợi để chạy lại", model.ma_tac_vu);
        }

        // Audit log: ai làm gì, lúc nào, dữ liệu trước và sau
        [Route("he-thong")]
        [HttpPost]
        public IActionResult HeThong([FromBody] TimKiemModel model)
        {
            KiemTra.TimKiem(model);
            var data = _db.TimKiem<NhatKyHeThongModel>("sp_nhat_ky_he_thong_search", new
            {
                model.page_index, model.page_size, model.ma_nguoi_dung, model.hanh_dong, model.ten_bang,
                model.tu_ngay, model.den_ngay
            }, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        // Lịch sử thay đổi. ten_bang: goi_dang_ky / dang_ky / hoa_don
        [Route("phien-ban/{ten_bang}/{ma}")]
        [HttpGet]
        public IActionResult PhienBan(string ten_bang, string ma)
        {
            return Ok(_db.LayDanhSach<LichSuPhienBanModel>("sp_lich_su_phien_ban_get", new { ten_bang, ma_ban_ghi = ma }));
        }
    }
}
