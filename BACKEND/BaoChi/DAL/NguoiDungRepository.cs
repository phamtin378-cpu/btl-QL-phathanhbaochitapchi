using DAL.Helper;
using Model;

namespace DAL
{
    // Tài khoản đăng nhập (bảng nguoi_dung)
    public class NguoiDungRepository : INguoiDungRepository
    {
        private readonly IDatabaseHelper _dbHelper;
        public NguoiDungRepository(IDatabaseHelper dbHelper)
        {
            _dbHelper = dbHelper;
        }

        public NguoiDungModel GetUser(string tai_khoan, string mat_khau)
        {
            return _dbHelper.LayMot<NguoiDungModel>("sp_nguoi_dung_dang_nhap", new { tai_khoan, mat_khau });
        }
    }
}
