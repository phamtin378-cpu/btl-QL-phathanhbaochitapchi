using DAL.Helper;
using Model;

namespace DAL
{
    // Hoá đơn và thanh toán: ChuaThanhToan -> DaThanhToan, hoặc DaHuy
    public class HoaDonRepository : IHoaDonRepository
    {
        private readonly IDatabaseHelper _dbHelper;
        public HoaDonRepository(IDatabaseHelper dbHelper)
        {
            _dbHelper = dbHelper;
        }

        public HoaDonModel GetDatabyID(string id)
        {
            return _dbHelper.LayMot<HoaDonModel>("sp_hoa_don_get_by_id", new { ma_hoa_don = id });
        }

        public List<HoaDonModel> Search(TimKiemModel tk, out long total)
        {
            return _dbHelper.TimKiem<HoaDonModel>("sp_hoa_don_search", new
            {
                tk.page_index, tk.page_size, tk.tu_khoa, tk.ma_doc_gia, tk.trang_thai, tk.tu_ngay, tk.den_ngay,
                tk.sap_xep
            }, out total);
        }

        public List<ThanhToanModel> GetThanhToan(string ma_hoa_don)
        {
            return _dbHelper.LayDanhSach<ThanhToanModel>("sp_thanh_toan_get_by_hoa_don", new { ma_hoa_don });
        }

        public string ThanhToan(ThanhToanModel model, bool thanh_cong, string nguoi_thuc_hien)
        {
            return _dbHelper.Ghi("sp_thanh_toan_create", new
            {
                model.ma_hoa_don, model.so_tien, model.phuong_thuc, model.ma_giao_dich, thanh_cong,
                model.ghi_chu, model.nguoi_ghi_nhan, nguoi_thuc_hien
            });
        }

        public List<ThanhToanModel> SearchThanhToan(TimKiemModel tk, out long total)
        {
            return _dbHelper.TimKiem<ThanhToanModel>("sp_thanh_toan_search", new
            {
                tk.page_index, tk.page_size, tk.tu_khoa, tk.phuong_thuc, tk.trang_thai, tk.tu_ngay, tk.den_ngay
            }, out total);
        }
    }
}
