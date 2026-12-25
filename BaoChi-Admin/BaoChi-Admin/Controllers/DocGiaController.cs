using BaoChi_Admin.Code;
using BaoChi_Admin.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_Admin.Controllers
{
    // Hồ sơ độc giả. Đăng ký, hoá đơn của độc giả nằm ở solution BaoChi
    [Authorize(Roles = Role.Admin)]
    public class DocGiaController : CoSoController
    {
        private readonly Database _db;
        public DocGiaController(Database db)
        {
            _db = db;
        }

        // Độc giả đặt qua điện thoại có thể chưa có tài khoản: để trống ma_nguoi_dung
        [Route("create-doc-gia")]
        [HttpPost]
        public IActionResult CreateDocGia([FromBody] DocGiaModel model)
        {
            KiemTraDuLieu(model);
            var ma = _db.Ghi("sp_doc_gia_create", new
            {
                model.ma_nguoi_dung, model.ho_ten, model.email, model.so_dien_thoai, model.dia_chi,
                model.ghi_chu, nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(ma));
        }

        // Đổi địa chỉ chỉ áp dụng cho phiếu giao lập sau này, phiếu đã lập giữ địa chỉ cũ
        [Route("update-doc-gia")]
        [HttpPost]
        public IActionResult UpdateDocGia([FromBody] DocGiaModel model)
        {
            GiuGiaTriCu(model, Lay(model.ma_doc_gia));
            KiemTraDuLieu(model);
            _db.Ghi("sp_doc_gia_update", new
            {
                model.ma_doc_gia, model.ho_ten, model.email, model.so_dien_thoai, model.dia_chi, model.ghi_chu,
                nguoi_thuc_hien = MaNguoiDungHienTai
            });
            return Ok(Lay(model.ma_doc_gia));
        }

        // Xoá mềm. Còn đăng ký đang hiệu lực hoặc chờ thanh toán thì không cho xoá
        [Route("delete")]
        [HttpPost]
        public IActionResult Delete([FromBody] DocGiaModel model)
        {
            _db.Ghi("sp_doc_gia_delete", new { model.ma_doc_gia, nguoi_thuc_hien = MaNguoiDungHienTai });
            return ThongBao("Xoá độc giả thành công", model.ma_doc_gia);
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
            var data = _db.TimKiem<DocGiaModel>("sp_doc_gia_search", new { model.page_index, model.page_size, model.tu_khoa, model.co_tai_khoan, model.sap_xep }, out long total);
            return KetQuaTimKiem(model, total, data);
        }

        private DocGiaModel Lay(string id)
        {
            return _db.LayMot<DocGiaModel>("sp_doc_gia_get_by_id", new { ma_doc_gia = id }) ?? throw new KhongTimThayException("Không tìm thấy độc giả");
        }

        private static void KiemTraDuLieu(DocGiaModel model)
        {
            KiemTra.BatBuoc(model.ho_ten, "Vui lòng nhập họ tên");
            KiemTra.Email(model.email);
            KiemTra.BatBuoc(model.dia_chi, "Vui lòng nhập địa chỉ nhận báo");
        }

        // Trường nào client không gửi thì giữ giá trị cũ
        private static void GiuGiaTriCu(DocGiaModel model, DocGiaModel cu)
        {
            model.ma_doc_gia = cu.ma_doc_gia;
            model.ho_ten ??= cu.ho_ten;
            model.email ??= cu.email;
            model.so_dien_thoai ??= cu.so_dien_thoai;
            model.dia_chi ??= cu.dia_chi;
            model.ghi_chu ??= cu.ghi_chu;
        }
    }
}
