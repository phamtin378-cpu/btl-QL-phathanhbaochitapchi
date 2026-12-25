using DAL.Helper;
using Model;

namespace DAL
{
    // Hồ sơ nhận báo
    public class DocGiaRepository : IDocGiaRepository
    {
        private readonly IDatabaseHelper _dbHelper;
        public DocGiaRepository(IDatabaseHelper dbHelper)
        {
            _dbHelper = dbHelper;
        }

        public DocGiaModel GetByNguoiDung(string ma_nguoi_dung)
        {
            return _dbHelper.LayMot<DocGiaModel>("sp_doc_gia_get_by_nguoi_dung", new { ma_nguoi_dung });
        }
    }
}
