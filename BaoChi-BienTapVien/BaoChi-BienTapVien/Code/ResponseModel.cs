namespace BaoChi_BienTapVien.Code
{
    // Kết quả tìm kiếm có phân trang
    public class ResponseModel
    {
        public long TotalItems { get; set; }
        public int Page { get; set; }
        public int PageSize { get; set; }
        public dynamic Data { get; set; }
    }
}
