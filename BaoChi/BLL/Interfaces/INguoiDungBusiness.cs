using Model;

namespace BLL
{
    public interface INguoiDungBusiness
    {
        NguoiDungModel Authenticate(string username, string password);
        NguoiDungModel RefreshToken(string refresh_token);
    }
}
