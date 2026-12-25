using Model;

namespace DAL
{
    public interface ITacVuNenRepository
    {
        List<TacVuNenModel> LayViec(int so_luong);
        string KetThuc(string ma_tac_vu, bool thanh_cong, string loi, string ket_qua);
    }
}
