using DAL.Helper;
using Model;

namespace DAL
{
    // Refresh token (bảng token_lam_moi, chỉ lưu bản băm SHA-256)
    public class TokenLamMoiRepository : ITokenLamMoiRepository
    {
        private readonly IDatabaseHelper _dbHelper;
        public TokenLamMoiRepository(IDatabaseHelper dbHelper)
        {
            _dbHelper = dbHelper;
        }

        public string Create(string ma_nguoi_dung, string token, DateTime het_han_luc)
        {
            return _dbHelper.Ghi("sp_token_lam_moi_create", new { ma_nguoi_dung, token, het_han_luc });
        }

        public TokenLamMoiModel GetByToken(string token)
        {
            return _dbHelper.LayMot<TokenLamMoiModel>("sp_token_lam_moi_get_by_token", new { token });
        }

        public string Doi(string token_cu, string token_moi, DateTime het_han_luc)
        {
            return _dbHelper.Ghi("sp_token_lam_moi_doi", new { token_cu, token_moi, het_han_luc });
        }
    }
}
