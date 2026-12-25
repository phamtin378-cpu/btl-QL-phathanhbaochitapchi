using Model;

namespace BLL
{
    public interface IDocGiaBusiness
    {
        DocGiaModel GetByNguoiDung(string ma_nguoi_dung);
    }
}
