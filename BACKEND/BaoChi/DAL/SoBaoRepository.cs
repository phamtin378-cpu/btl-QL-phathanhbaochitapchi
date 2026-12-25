using DAL.Helper;
using Model;

namespace DAL
{
    // Số báo: Nhap -> DaPhatHanh -> DaChotDanhSach -> DaIn -> HoanThanh
    public class SoBaoRepository : ISoBaoRepository
    {
        private readonly IDatabaseHelper _dbHelper;
        public SoBaoRepository(IDatabaseHelper dbHelper)
        {
            _dbHelper = dbHelper;
        }

        public SoBaoModel GetDatabyID(string id)
        {
            return _dbHelper.LayMot<SoBaoModel>("sp_so_bao_get_by_id", new { ma_so_bao = id });
        }

        public List<DocGiaModel> NguoiNhanEmail(string id)
        {
            return _dbHelper.LayDanhSach<DocGiaModel>("sp_so_bao_nguoi_nhan_email", new { ma_so_bao = id });
        }
    }
}
