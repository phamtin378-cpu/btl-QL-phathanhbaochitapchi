using Model;

namespace DAL
{
    public interface ISoBaoRepository
    {
        SoBaoModel GetDatabyID(string id);
        List<DocGiaModel> NguoiNhanEmail(string id);
    }
}
