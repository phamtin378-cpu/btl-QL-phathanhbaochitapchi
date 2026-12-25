using BaoChi_DocGia.Models;
using System.Net;
using System.Net.Mail;
using System.Text;

namespace BaoChi_DocGia.Code
{
    // Gửi email đặt lại mật khẩu. Email xác nhận đăng ký và số báo mới do solution BaoChi gửi (job nền)
    // Email:CheDo trong appsettings.json
    //   "GhiFile": không gửi thật, ghi email thành file .html vào thư mục Email:ThuMuc (để test khi chưa có tài khoản SMTP)
    //   "Smtp"   : gửi thật qua Email:Host, Port, TaiKhoan, MatKhau (Gmail dùng "mật khẩu ứng dụng")
    public class GuiEmail
    {
        private readonly Database _db;
        private readonly IConfiguration _config;
        public GuiEmail(Database db, IConfiguration config)
        {
            _db = db;
            _config = config;
        }

        // Gửi ngay, không qua hàng đợi. Nội dung ghi nhật ký KHÔNG chứa mã đặt lại (nếu không, ai xem được nhật ký sẽ đổi được mật khẩu)
        public void GuiDatLaiMatKhau(NguoiDungModel user, string token)
        {
            try
            {
                Gui(new NhatKyEmailModel { loai_email = "DatLaiMatKhau", email_nhan = user.email, tieu_de = "Đặt lại mật khẩu tài khoản" },
                    NoiDung(user.ho_ten, token), "Mã đặt lại mật khẩu đã gửi (hết hạn sau 30 phút).");
            }
            catch
            {
                // lỗi đã ghi vào nhat_ky_email; không báo ra ngoài để không lộ email nào có thật
            }
        }

        private void Gui(NhatKyEmailModel log, string noiDung, string noiDungGhiLog)
        {
            var ma = _db.Ghi("sp_nhat_ky_email_create", new
            {
                log.loai_email, log.email_nhan, log.ma_doc_gia, log.ma_so_bao, log.ma_hoa_don, log.ma_tac_vu, log.tieu_de,
                noi_dung = noiDungGhiLog
            });
            try
            {
                GuiDi(log.email_nhan, log.tieu_de, noiDung);
                _db.Ghi("sp_nhat_ky_email_cap_nhat", new { ma_email = ma, thanh_cong = true, loi = (string)null });
            }
            catch (Exception ex)
            {
                _db.Ghi("sp_nhat_ky_email_cap_nhat", new { ma_email = ma, thanh_cong = false, loi = CatNgan(LyDo(ex)) });
                throw;
            }
        }

        // SmtpClient chỉ báo "Failure sending mail", lý do thật nằm ở lỗi gốc bên trong
        private static string LyDo(Exception ex) => ex.InnerException == null ? ex.Message : ex.Message + " " + ex.GetBaseException().Message;

        private static string CatNgan(string s) => s.Length > 1000 ? s.Substring(0, 1000) : s;

        private static string NoiDung(string hoTen, string token)
        {
            return $@"<p>Chào {WebUtility.HtmlEncode(hoTen)},</p><p>Mã đặt lại mật khẩu của bạn (hết hạn sau 30 phút, dùng 1 lần):</p>
<p style=""font-size:18px""><b>{WebUtility.HtmlEncode(token)}</b></p><p>Nếu bạn không yêu cầu, hãy bỏ qua email này.</p>";
        }

        private void GuiDi(string den, string tieuDe, string noiDungHtml)
        {
            if (_config["Email:CheDo"] == "Smtp") GuiSmtp(den, tieuDe, noiDungHtml);
            else GhiFile(den, tieuDe, noiDungHtml);
        }

        private void GuiSmtp(string den, string tieuDe, string noiDungHtml)
        {
            using var smtp = new SmtpClient(_config["Email:Host"], int.Parse(_config["Email:Port"] ?? "587"))
            {
                EnableSsl = true,
                Timeout = 30000,
                Credentials = new NetworkCredential(_config["Email:TaiKhoan"], _config["Email:MatKhau"])
            };
            using var mail = new MailMessage
            {
                From = new MailAddress(_config["Email:TaiKhoan"], _config["Email:TenHienThi"] ?? "Phát hành báo chí", Encoding.UTF8),
                Subject = tieuDe,
                SubjectEncoding = Encoding.UTF8,
                Body = noiDungHtml,
                BodyEncoding = Encoding.UTF8,
                IsBodyHtml = true
            };
            mail.To.Add(den);
            smtp.Send(mail);
        }

        private void GhiFile(string den, string tieuDe, string noiDungHtml)
        {
            var thuMuc = _config["Email:ThuMuc"] ?? "EmailDaGui";
            Directory.CreateDirectory(thuMuc);
            var ten = $"{DateTime.Now:yyyyMMdd_HHmmss_fff}_{den.Replace('@', '_')}.html";
            foreach (var c in Path.GetInvalidFileNameChars()) ten = ten.Replace(c, '_');
            File.WriteAllText(Path.Combine(thuMuc, ten),
                $"<!-- Đến: {WebUtility.HtmlEncode(den)} | Tiêu đề: {WebUtility.HtmlEncode(tieuDe)} -->\n<meta charset=\"utf-8\">{noiDungHtml}", Encoding.UTF8);
        }
    }
}
