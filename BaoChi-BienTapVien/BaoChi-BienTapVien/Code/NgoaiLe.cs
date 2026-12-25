namespace BaoChi_BienTapVien.Code
{
    // Vi phạm quy tắc nghiệp vụ (trùng tài khoản, hoá đơn đã trả...) -> API trả 400
    public class NghiepVuException : Exception
    {
        public NghiepVuException(string message) : base(message) { }
    }

    // Không tìm thấy bản ghi -> API trả 404
    public class KhongTimThayException : Exception
    {
        public KhongTimThayException(string message) : base(message) { }
    }
}
