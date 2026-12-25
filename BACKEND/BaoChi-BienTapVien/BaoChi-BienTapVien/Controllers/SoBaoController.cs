using BaoChi_BienTapVien.Code;
using BaoChi_BienTapVien.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_BienTapVien.Controllers
{
    // Số báo: Nhap -> DaPhatHanh -> DaChotDanhSach -> DaIn -> HoanThanh
    [Authorize(Roles = Role.Admin + "," + Role.BienTapVien)]
    public class SoBaoController : CoSoController
    {
        private readonly Database _db;
        public SoBaoController(Database db)
        {
            _db = db;
        }

        // Bước 1. Tạo số báo ở trạng thái Nhap. Bỏ trống tên thì tự đặt "Số <kỳ>/<năm>"
        [Route("create-so-bao")]
        [HttpPost]
        public IActionResult CreateSoBao([FromBody] SoBaoModel model)
        {
            KiemTra.BatBuoc(model.ma_tap_chi, "Vui lòng chọn tạp chí");
            KiemTra.BatBuoc(model.so_ky, "Vui lòng nhập số kỳ");
            KiemTra.BatBuoc(model.ngay_phat_hanh, "Vui lòng nhập ngày phát hành");
            var ma = _db.Ghi("sp_so_bao_create", new
            {
                model.ma_tap_chi, model.ten_so_bao, model.so_ky, model.ngay_phat_hanh, model.mo_ta,
                nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(ma));
        }

        // Chỉ sửa được khi còn là Nhap
        [Route("update-so-bao")]
        [HttpPost]
        public IActionResult UpdateSoBao([FromBody] SoBaoModel model)
        {
            var cu = Lay(model.ma_so_bao);
            model.ten_so_bao ??= cu.ten_so_bao;
            model.so_ky ??= cu.so_ky;
            model.ngay_phat_hanh ??= cu.ngay_phat_hanh;
            model.mo_ta ??= cu.mo_ta;
            _db.Ghi("sp_so_bao_update", new
            {
                model.ma_so_bao, model.ten_so_bao, model.so_ky, model.ngay_phat_hanh, model.mo_ta,
                nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(model.ma_so_bao));
        }

        // Chỉ xoá được khi còn là Nhap
        [Route("delete")]
        [HttpPost]
        public IActionResult Delete([FromBody] SoBaoModel model)
        {
            _db.Ghi("sp_so_bao_delete", new { model.ma_so_bao, nguoi_thuc_hien = MaNguoiDungHienTai });
            return ThongBao("Xoá số báo thành công", model.ma_so_bao);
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
            var data = _db.TimKiem<SoBaoModel>("sp_so_bao_search", new
            {
                model.page_index, model.page_size, model.tu_khoa, model.ma_tap_chi, model.trang_thai,
                model.tu_ngay, model.den_ngay, chi_da_phat_hanh = false, model.sap_xep
            }, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        // Bước 2. Nhap -> DaPhatHanh. SP đưa thêm 1 việc "gửi email số báo mới" vào hàng đợi tac_vu_nen,
        // solution BaoChi có job nền lấy việc đó ra gửi cho độc giả còn hạn đăng ký
        [Route("phat-hanh")]
        [HttpPost]
        public IActionResult PhatHanh([FromBody] SoBaoModel model)
        {
            _db.Ghi("sp_so_bao_phat_hanh", new { model.ma_so_bao, nguoi_thuc_hien = MaNguoiDungHienTai });
            return Ok(Lay(model.ma_so_bao));
        }

        // Bước 3. DaPhatHanh -> DaChotDanhSach. Mỗi đăng ký còn hiệu lực vào ngày phát hành sinh ra 1 phiếu giao.
        // Đăng ký sau thời điểm chốt không nhận số báo này
        [Route("chot-danh-sach")]
        [HttpPost]
        public IActionResult ChotDanhSach([FromBody] SoBaoModel model)
        {
            _db.Ghi("sp_so_bao_chot_danh_sach", new { model.ma_so_bao, nguoi_thuc_hien = MaNguoiDungHienTai });
            return Ok(Lay(model.ma_so_bao));
        }

        private SoBaoModel Lay(string id)
        {
            return _db.LayMot<SoBaoModel>("sp_so_bao_get_by_id", new { ma_so_bao = id }) ?? throw new KhongTimThayException("Không tìm thấy số báo");
        }
    }
}
