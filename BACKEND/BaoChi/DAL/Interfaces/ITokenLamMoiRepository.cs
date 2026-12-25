using Model;

namespace DAL
{
    public interface ITokenLamMoiRepository
    {
        string Create(string ma_nguoi_dung, string token, DateTime het_han_luc);
        TokenLamMoiModel GetByToken(string token);
        string Doi(string token_cu, string token_moi, DateTime het_han_luc);
    }
}
