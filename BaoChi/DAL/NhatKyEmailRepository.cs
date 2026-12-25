using DAL.Helper;
using Model;

namespace DAL
{
    // Nhật ký từng email đã gửi (bảng nhat_ky_email)
    public class NhatKyEmailRepository : INhatKyEmailRepository
    {
        private readonly IDatabaseHelper _dbHelper;
        public NhatKyEmailRepository(IDatabaseHelper dbHelper)
        {
            _dbHelper = dbHelper;
        }

        public string Create(NhatKyEmailModel model, string noi_dung)
        {
            return _dbHelper.Ghi("sp_nhat_ky_email_create", new
            {
                model.loai_email, model.email_nhan, model.ma_doc_gia, model.ma_so_bao, model.ma_hoa_don,
                model.ma_tac_vu, model.tieu_de, noi_dung
            });
        }

        public string CapNhat(string ma_email, bool thanh_cong, string loi)
        {
            return _dbHelper.Ghi("sp_nhat_ky_email_cap_nhat", new { ma_email, thanh_cong, loi });
        }
    }
}
