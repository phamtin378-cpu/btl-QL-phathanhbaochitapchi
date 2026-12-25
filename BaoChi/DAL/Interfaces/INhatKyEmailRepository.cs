using Model;

namespace DAL
{
    public interface INhatKyEmailRepository
    {
        string Create(NhatKyEmailModel model, string noi_dung);
        string CapNhat(string ma_email, bool thanh_cong, string loi);
    }
}
