using Dapper;
using Microsoft.Extensions.Configuration;
using Model;
using System.Data;
using System.Data.SqlClient;

namespace DAL.Helper
{
    // Dapper lo phần lặp lại của ADO.NET: mở kết nối, gắn tham số,
    // đổ từng cột vào thuộc tính CÙNG TÊN của Model (nên tên thuộc tính phải trùng tên cột SP trả về)
    public class DatabaseHelper : IDatabaseHelper
    {
        private readonly string _chuoiKetNoi;
        public DatabaseHelper(IConfiguration configuration)
        {
            _chuoiKetNoi = configuration.GetConnectionString("DefaultConnection");
        }

        public T LayMot<T>(string tenSP, object thamSo = null)
        {
            using var db = new SqlConnection(_chuoiKetNoi);
            return db.QueryFirstOrDefault<T>(tenSP, thamSo, commandType: CommandType.StoredProcedure);
        }

        public List<T> LayDanhSach<T>(string tenSP, object thamSo = null)
        {
            using var db = new SqlConnection(_chuoiKetNoi);
            return db.Query<T>(tenSP, thamSo, commandType: CommandType.StoredProcedure).ToList();
        }

        public List<T> TimKiem<T>(string tenSP, object thamSo, out long total)
        {
            using var db = new SqlConnection(_chuoiKetNoi);
            long tong = 0;
            // splitOn: các cột trước RecordCount đổ vào T, cột RecordCount đổ vào biến long
            var ds = db.Query<T, long, T>(tenSP, (dong, soDong) => { tong = soDong; return dong; },
                thamSo, splitOn: "RecordCount", commandType: CommandType.StoredProcedure).ToList();
            total = tong;
            return ds;
        }

        public string Ghi(string tenSP, object thamSo = null)
        {
            var kq = LayMot<KetQuaGhi>(tenSP, thamSo);
            if (!string.IsNullOrEmpty(kq.loi))
                throw new NghiepVuException(kq.loi);
            return kq.ma;
        }

        public int DemStoredProcedure()
        {
            using var db = new SqlConnection(_chuoiKetNoi);
            return db.ExecuteScalar<int>("SELECT COUNT(*) FROM sys.procedures WHERE name LIKE 'sp[_]%'");
        }

        private class KetQuaGhi
        {
            public string loi { get; set; }
            public string ma { get; set; }
        }
    }
}
