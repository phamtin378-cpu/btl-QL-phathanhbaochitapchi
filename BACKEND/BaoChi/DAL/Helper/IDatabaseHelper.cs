namespace DAL.Helper
{
    // Mọi truy cập CSDL đều đi qua đây, Repository chỉ cần đưa tên stored procedure + tham số
    public interface IDatabaseHelper
    {
        // SP trả 1 dòng (không có thì trả null)
        T LayMot<T>(string tenSP, object thamSo = null);

        // SP trả nhiều dòng
        List<T> LayDanhSach<T>(string tenSP, object thamSo = null);

        // SP tìm kiếm có phân trang: tổng số dòng nằm ở cột cuối RecordCount
        List<T> TimKiem<T>(string tenSP, object thamSo, out long total);

        // SP thêm / sửa / xoá: trả 1 dòng (loi, ma). Có lỗi nghiệp vụ thì ném NghiepVuException, không thì trả mã bản ghi
        string Ghi(string tenSP, object thamSo = null);

        // Đếm stored procedure đã có trong CSDL, dùng cho trang kiểm tra /health
        int DemStoredProcedure();
    }
}
