using BaoChi_BienTapVien.Models;
using Microsoft.AspNetCore.Mvc;

namespace BaoChi_BienTapVien.Code
{
    // Lớp cha của mọi controller: route api/[controller]/<hành động> như mẫu
    [ApiController]
    [Route("api/[controller]")]
    public abstract class CoSoController : ControllerBase
    {
        // Mã người dùng (NDxxx) lấy từ token
        protected string MaNguoiDungHienTai => User.FindFirst(LoaiClaim.MaNguoiDung)?.Value;

        protected IActionResult ThongBao(string message, string ma = null)
        {
            return Ok(new { message, ma });
        }

        protected IActionResult KetQuaTimKiem(TimKiemModel tk, long total, object data)
        {
            return Ok(new ResponseModel { TotalItems = total, Page = tk.page_index, PageSize = tk.page_size, Data = data });
        }

        protected static object KetQuaToken(NguoiDungModel user) => new
        {
            user.ma_nguoi_dung,
            user.ho_ten,
            user.tai_khoan,
            user.vai_tro,
            user.token,
            user.refresh_token,
            user.token_het_han
        };
    }
}
