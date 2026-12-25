using Microsoft.Extensions.Configuration;
using System.Net;
using System.Net.Mail;
using System.Text;

namespace BLL
{
    public interface IGuiEmail
    {
        void Gui(string den, string tieuDe, string noiDungHtml);
    }

    // Email:CheDo trong appsettings.json
    //   "GhiFile": không gửi thật, ghi email thành file .html vào thư mục Email:ThuMuc (để test khi chưa có tài khoản SMTP)
    //   "Smtp"   : gửi thật qua Email:Host, Port, TaiKhoan, MatKhau (Gmail dùng "mật khẩu ứng dụng")
    public class GuiEmail : IGuiEmail
    {
        private readonly IConfiguration _config;
        public GuiEmail(IConfiguration config)
        {
            _config = config;
        }

        public void Gui(string den, string tieuDe, string noiDungHtml)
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
