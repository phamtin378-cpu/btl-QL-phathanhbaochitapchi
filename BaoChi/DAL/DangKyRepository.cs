using DAL.Helper;
using Model;

namespace DAL
{
    // Đăng ký đặt báo: ChoThanhToan -> DangHieuLuc -> HetHan, hoặc DaHuy
    public class DangKyRepository : IDangKyRepository
    {
        private readonly IDatabaseHelper _dbHelper;
        public DangKyRepository(IDatabaseHelper dbHelper)
        {
            _dbHelper = dbHelper;
        }

        public DangKyModel GetDatabyID(string id)
        {
            return _dbHelper.LayMot<DangKyModel>("sp_dang_ky_get_by_id", new { ma_dang_ky = id });
        }

        public string Create(DangKyModel model, string nguoi_thuc_hien)
        {
            return _dbHelper.Ghi("sp_dang_ky_create", new { model.ma_doc_gia, model.ma_goi, model.ngay_bat_dau, nguoi_thuc_hien });
        }

        public string GiaHan(DangKyModel model, string nguoi_thuc_hien)
        {
            return _dbHelper.Ghi("sp_dang_ky_gia_han", new { model.ma_dang_ky, model.ma_goi, nguoi_thuc_hien });
        }

        public string Huy(DangKyModel model, string nguoi_thuc_hien)
        {
            return _dbHelper.Ghi("sp_dang_ky_huy", new { model.ma_dang_ky, model.ly_do_huy, nguoi_thuc_hien });
        }

        public string QuetHetHan()
        {
            return _dbHelper.Ghi("sp_dang_ky_quet_het_han");
        }

        public List<DangKyModel> Search(TimKiemModel tk, out long total)
        {
            return _dbHelper.TimKiem<DangKyModel>("sp_dang_ky_search", new
            {
                tk.page_index, tk.page_size, tk.tu_khoa, tk.ma_doc_gia, tk.ma_tap_chi, tk.trang_thai,
                tk.tu_ngay, tk.den_ngay, tk.sap_xep
            }, out total);
        }
    }
}
