using Model;

namespace DAL
{
    public interface IDangKyRepository
    {
        DangKyModel GetDatabyID(string id);
        string Create(DangKyModel model, string nguoi_thuc_hien);
        string GiaHan(DangKyModel model, string nguoi_thuc_hien);
        string Huy(DangKyModel model, string nguoi_thuc_hien);
        string QuetHetHan();
        List<DangKyModel> Search(TimKiemModel tk, out long total);
    }
}
