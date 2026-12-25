using Dapper;
using System.Data;
using System.Data.SqlClient;

namespace BaoChi_BienTapVien.Code
{
    // Mọi truy cập CSDL đều đi qua đây: controller chỉ cần đưa tên stored procedure + tham số.
    // Dapper lo phần lặp lại của ADO.NET: mở kết nối, gắn tham số,
    // đổ từng cột vào thuộc tính CÙNG TÊN của Model (nên tên thuộc tính phải trùng tên cột SP trả về)
    public class Database
    {
        private readonly string _chuoiKetNoi;
        public Database(IConfiguration configuration)
        {
            _chuoiKetNoi = configuration.GetConnectionString("DefaultConnection");
        }

        // SP trả 1 dòng (không có thì trả null)
        public T LayMot<T>(string tenSP, object thamSo = null)
        {
            using var db = new SqlConnection(_chuoiKetNoi);
            return db.QueryFirstOrDefault<T>(tenSP, thamSo, commandType: CommandType.StoredProcedure);
        }

        // SP trả nhiều dòng
        public List<T> LayDanhSach<T>(string tenSP, object thamSo = null)
        {
            using var db = new SqlConnection(_chuoiKetNoi);
            return db.Query<T>(tenSP, thamSo, commandType: CommandType.StoredProcedure).ToList();
        }

        // SP tìm kiếm có phân trang: tổng số dòng nằm ở cột cuối RecordCount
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

        // SP thêm / sửa / xoá: trả 1 dòng (loi, ma). Có lỗi nghiệp vụ thì ném NghiepVuException, không thì trả mã bản ghi
        public string Ghi(string tenSP, object thamSo = null)
        {
            var kq = LayMot<KetQuaGhi>(tenSP, thamSo);
            if (!string.IsNullOrEmpty(kq.loi))
                throw new NghiepVuException(kq.loi);
            return kq.ma;
        }

        // Dùng cho trang kiểm tra /health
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
