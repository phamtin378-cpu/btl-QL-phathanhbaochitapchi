using BaoChi_DocGia.Code;
using BaoChi_DocGia.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_DocGia.Controllers
{
    // Hồ sơ nhận báo của tôi (họ tên, điện thoại, địa chỉ giao)
    [Authorize(Roles = Role.DocGia)]
    public class HoSoController : CoSoController
    {
        private readonly Database _db;
        public HoSoController(Database db)
        {
            _db = db;
        }

        [Route("cua-toi")]
        [HttpGet]
        public IActionResult CuaToi()
        {
            return Ok(HoSoCuaToi());
        }

        // Đã có hồ sơ thì sửa, chưa có thì tạo mới. Đổi địa chỉ chỉ áp dụng cho phiếu giao lập sau này
        [Route("luu-ho-so")]
        [HttpPost]
        public IActionResult LuuHoSo([FromBody] DocGiaModel model)
        {
            var cu = _db.LayMot<DocGiaModel>("sp_doc_gia_get_by_nguoi_dung", new { ma_nguoi_dung = MaNguoiDungHienTai });
            if (cu == null)
            {
                model.ma_nguoi_dung = MaNguoiDungHienTai;
                KiemTraDuLieu(model);
                _db.Ghi("sp_doc_gia_create", new
                {
                    model.ma_nguoi_dung, model.ho_ten, model.email, model.so_dien_thoai, model.dia_chi,
                    model.ghi_chu, nguoi_thuc_hien = MaNguoiDungHienTai
                });
            }
            else
            {
                GiuGiaTriCu(model, cu);
                KiemTraDuLieu(model);
                _db.Ghi("sp_doc_gia_update", new
                {
                    model.ma_doc_gia, model.ho_ten, model.email, model.so_dien_thoai, model.dia_chi, model.ghi_chu,
                    nguoi_thuc_hien = MaNguoiDungHienTai
                });
            }
            return Ok(HoSoCuaToi());
        }

        private DocGiaModel HoSoCuaToi()
        {
            return _db.LayMot<DocGiaModel>("sp_doc_gia_get_by_nguoi_dung", new { ma_nguoi_dung = MaNguoiDungHienTai })
                ?? throw new NghiepVuException("Tài khoản chưa có hồ sơ nhận báo. Hãy gọi api/HoSo/luu-ho-so để tạo hồ sơ trước");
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
