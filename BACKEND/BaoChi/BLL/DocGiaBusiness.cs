using DAL;
using Model;

namespace BLL
{
    // Hồ sơ nhận báo
    public class DocGiaBusiness : IDocGiaBusiness
    {
        private readonly IDocGiaRepository _res;
        public DocGiaBusiness(IDocGiaRepository res)
        {
            _res = res;
        }

        // nguoi_dung là tài khoản đăng nhập, doc_gia là hồ sơ nhận báo (địa chỉ giao). Từ tài khoản tìm ra hồ sơ
        public DocGiaModel GetByNguoiDung(string ma_nguoi_dung)
        {
            return _res.GetByNguoiDung(ma_nguoi_dung)
                ?? throw new NghiepVuException("Tài khoản chưa có hồ sơ nhận báo. Hãy tạo hồ sơ ở BaoChi-DocGia (api/HoSo/luu-ho-so) trước");
        }
    }
}
