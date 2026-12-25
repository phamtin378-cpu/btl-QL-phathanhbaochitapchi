using DAL.Helper;
using Model;

namespace DAL
{
    // Hàng đợi việc chạy nền (bảng tac_vu_nen)
    public class TacVuNenRepository : ITacVuNenRepository
    {
        private readonly IDatabaseHelper _dbHelper;
        public TacVuNenRepository(IDatabaseHelper dbHelper)
        {
            _dbHelper = dbHelper;
        }

        public List<TacVuNenModel> LayViec(int so_luong)
        {
            return _dbHelper.LayDanhSach<TacVuNenModel>("sp_tac_vu_nen_lay", new { so_luong });
        }

        public string KetThuc(string ma_tac_vu, bool thanh_cong, string loi, string ket_qua)
        {
            return _dbHelper.Ghi("sp_tac_vu_nen_ket_thuc", new { ma_tac_vu, thanh_cong, loi, ket_qua });
        }
    }
}
