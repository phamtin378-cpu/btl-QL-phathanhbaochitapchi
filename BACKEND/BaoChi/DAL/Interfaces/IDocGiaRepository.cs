using Model;

namespace DAL
{
    public interface IDocGiaRepository
    {
        DocGiaModel GetByNguoiDung(string ma_nguoi_dung);
    }
}
