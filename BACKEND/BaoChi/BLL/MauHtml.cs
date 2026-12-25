using Model;
using System.Globalization;
using System.Net;

namespace BLL
{
    // Các mẫu HTML: hoá đơn in + nội dung email. Mọi dữ liệu đều được mã hoá HTML để tránh chèn mã (XSS)
    public static class MauHtml
    {
        private static readonly CultureInfo Vi = new CultureInfo("vi-VN");
        private static string H(string s) => WebUtility.HtmlEncode(s ?? "");
        private static string Tien(decimal? so) => (so ?? 0).ToString("#,##0", Vi) + " đ";
        private static string Ngay(DateTime? d) => d?.ToString("dd/MM/yyyy") ?? "";

        private static string TenTrangThai(string tt) => tt switch
        {
            "DaThanhToan" => "ĐÃ THANH TOÁN",
            "DaHuy" => "ĐÃ HUỶ",
            _ => "CHƯA THANH TOÁN"
        };

        public static string HoaDon(HoaDonModel hd)
        {
            return $@"<!DOCTYPE html>
<html lang=""vi""><head><meta charset=""utf-8""><title>Hoá đơn {H(hd.ma_hoa_don)}</title>
<style>
body{{font-family:'Times New Roman',serif;max-width:720px;margin:24px auto;font-size:16px;color:#111}}
h1{{text-align:center;font-size:24px;margin:0}} .giua{{text-align:center}}
table{{width:100%;border-collapse:collapse;margin:16px 0}} th,td{{border:1px solid #444;padding:8px;text-align:left}}
.phai{{text-align:right}} .tt{{font-weight:bold;border:2px solid #111;display:inline-block;padding:4px 12px}}
@media print{{button{{display:none}}}}
</style></head><body>
<h1>HOÁ ĐƠN ĐẶT BÁO</h1>
<p class=""giua"">Số: <b>{H(hd.ma_hoa_don)}</b> - Ngày lập: {Ngay(hd.ngay_lap)}</p>
<p>Khách hàng: <b>{H(hd.ho_ten)}</b> ({H(hd.ma_doc_gia)})<br>Địa chỉ nhận báo: {H(hd.dia_chi)}<br>Điện thoại: {H(hd.so_dien_thoai)} - Email: {H(hd.email)}</p>
<table><tr><th>Nội dung</th><th>Thời hạn</th><th class=""phai"">Số tiền</th></tr>
<tr><td>{H(hd.ten_tap_chi)}<br>Gói: {H(hd.ten_goi)} ({hd.so_thang} tháng)<br>Mã đăng ký: {H(hd.ma_dang_ky)}</td>
<td>{Ngay(hd.ngay_bat_dau)} - {Ngay(hd.ngay_ket_thuc)}</td><td class=""phai"">{Tien(hd.tong_tien)}</td></tr>
<tr><td colspan=""2"" class=""phai"">Giảm giá</td><td class=""phai"">{Tien(hd.giam_gia)}</td></tr>
<tr><td colspan=""2"" class=""phai""><b>Thành tiền</b></td><td class=""phai""><b>{Tien(hd.thanh_tien)}</b></td></tr></table>
<p>Trạng thái: <span class=""tt"">{TenTrangThai(hd.trang_thai)}</span> {(hd.trang_thai == "ChuaThanhToan" ? "Hạn thanh toán: " + Ngay(hd.han_thanh_toan) : Ngay(hd.ngay_thanh_toan))}</p>
<button onclick=""window.print()"">In hoá đơn</button>
</body></html>";
        }

        public static string SoBaoMoi(string hoTen, SoBaoModel sb)
        {
            return $@"<p>Chào {H(hoTen)},</p>
<p><b>{H(sb.ten_tap_chi)} - {H(sb.ten_so_bao)}</b> đã phát hành (ngày {Ngay(sb.ngay_phat_hanh)}).</p>
<p>{H(sb.mo_ta)}</p><p>Báo sẽ được giao tới địa chỉ bạn đã đăng ký.</p>";
        }

        public static string XacNhanDangKy(HoaDonModel hd)
        {
            var loiNhan = hd.trang_thai == "DaThanhToan"
                ? "Chúng tôi đã nhận được thanh toán. Đăng ký của bạn đã có hiệu lực."
                : $"Vui lòng thanh toán trước ngày {Ngay(hd.han_thanh_toan)} để kích hoạt đăng ký.";
            return $"<p>Chào {H(hd.ho_ten)},</p><p>{loiNhan} Hoá đơn của bạn:</p>" + HoaDon(hd);
        }
    }
}
