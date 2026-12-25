using BaoChi_DocGia.Models;
using System.Net.Mail;

namespace BaoChi_DocGia.Code
{
    // Kiểm tra dữ liệu đầu vào trước khi gọi stored procedure
    public static class KiemTra
    {
        public static void BatBuoc(string giaTri, string thongBao)
        {
            if (string.IsNullOrWhiteSpace(giaTri)) throw new NghiepVuException(thongBao);
        }

        public static void BatBuoc<T>(T? giaTri, string thongBao) where T : struct
        {
            if (giaTri == null) throw new NghiepVuException(thongBao);
        }

        public static void MatKhau(string matKhau)
        {
            if (string.IsNullOrEmpty(matKhau) || matKhau.Length < 6)
                throw new NghiepVuException("Mật khẩu phải có ít nhất 6 ký tự");
        }

        public static void Email(string email)
        {
            BatBuoc(email, "Vui lòng nhập email");
            if (!MailAddress.TryCreate(email, out var kq) || kq.Address != email.Trim())
                throw new NghiepVuException("Email không đúng định dạng");
        }

        public static void TimKiem(TimKiemModel tk)
        {
            if (tk.page_index < 1) tk.page_index = 1;
            if (tk.page_size < 0) tk.page_size = 10;
        }
    }
}
