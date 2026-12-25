using Model;

namespace DAL
{
    public interface IHoaDonRepository
    {
        HoaDonModel GetDatabyID(string id);
        List<HoaDonModel> Search(TimKiemModel tk, out long total);
        List<ThanhToanModel> GetThanhToan(string ma_hoa_don);
        string ThanhToan(ThanhToanModel model, bool thanh_cong, string nguoi_thuc_hien);
        List<ThanhToanModel> SearchThanhToan(TimKiemModel tk, out long total);
    }
}
