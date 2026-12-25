using Model;

namespace BLL
{
    public interface IDangKyBusiness
    {
        DangKyModel GetDatabyID(string id, string ma_doc_gia);
        string Create(DangKyModel model, string nguoi_thuc_hien);
        string GiaHan(DangKyModel model, string ma_doc_gia, string nguoi_thuc_hien);
        void Huy(DangKyModel model, string ma_doc_gia, string nguoi_thuc_hien);
        int QuetHetHan();
        List<DangKyModel> Search(TimKiemModel tk, out long total);
    }
}
