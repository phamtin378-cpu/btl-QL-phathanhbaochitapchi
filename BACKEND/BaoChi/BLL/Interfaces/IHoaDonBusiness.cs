using Model;

namespace BLL
{
    public interface IHoaDonBusiness
    {
        HoaDonModel GetDatabyID(string id, string ma_doc_gia);
        List<HoaDonModel> Search(TimKiemModel tk, out long total);
        string XuatHtml(string id, string ma_doc_gia);
        void GhiNhanThanhToan(ThanhToanModel model, string nguoi_thuc_hien);
        void ThanhToanTrucTuyen(ThanhToanTrucTuyenModel model, string ma_doc_gia, string nguoi_thuc_hien);
        List<ThanhToanModel> SearchThanhToan(TimKiemModel tk, out long total);
    }
}
