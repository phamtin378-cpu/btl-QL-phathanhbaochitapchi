using Model;

namespace DAL
{
    public interface INguoiDungRepository
    {
        NguoiDungModel GetUser(string tai_khoan, string mat_khau);
    }
}
