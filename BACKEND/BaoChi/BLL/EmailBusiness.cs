using DAL;
using Model;
using System.Text.Json;

namespace BLL
{
    // Lấy việc trong hàng đợi tac_vu_nen ra làm. Biên tập viên bấm Phát hành hoặc độc giả đặt báo / trả tiền thì SP thêm việc vào hàng đợi
    public class EmailBusiness : IEmailBusiness
    {
        private readonly ITacVuNenRepository _tacVu;
        private readonly INhatKyEmailRepository _nhatKy;
        private readonly ISoBaoRepository _soBao;
        private readonly IHoaDonRepository _hoaDon;
        private readonly IGuiEmail _guiEmail;
        public EmailBusiness(ITacVuNenRepository tacVu, INhatKyEmailRepository nhatKy, ISoBaoRepository soBao, IHoaDonRepository hoaDon, IGuiEmail guiEmail)
        {
            _tacVu = tacVu;
            _nhatKy = nhatKy;
            _soBao = soBao;
            _hoaDon = hoaDon;
            _guiEmail = guiEmail;
        }

        // Lấy tối đa so_luong việc trong hàng đợi ra làm, trả về số việc đã xử lý
        public int XuLyHangDoi(int so_luong)
        {
            var viec = _tacVu.LayViec(so_luong);
            foreach (var tv in viec)
            {
                try
                {
                    var ketQua = XuLy(tv);
                    _tacVu.KetThuc(tv.ma_tac_vu, true, null, ketQua);
                }
                catch (Exception ex)
                {
                    _tacVu.KetThuc(tv.ma_tac_vu, false, CatNgan(LyDo(ex)), null);
                }
            }
            return viec.Count;
        }

        private string XuLy(TacVuNenModel tv)
        {
            if (tv.loai_tac_vu != "GuiEmail")
                throw new Exception("Chưa hỗ trợ loại tác vụ " + tv.loai_tac_vu);
            using var json = JsonDocument.Parse(tv.du_lieu);
            var loai = json.RootElement.GetProperty("loai").GetString();
            switch (loai)
            {
                case "SoBaoMoi": return GuiSoBaoMoi(tv, json.RootElement.GetProperty("ma_so_bao").GetString());
                case "XacNhanDangKy": return GuiXacNhan(tv, json.RootElement.GetProperty("ma_hoa_don").GetString());
                default: throw new Exception("Chưa hỗ trợ loại email " + loai);
            }
        }

        // Gửi cho mọi độc giả còn hạn đăng ký. 1 người lỗi không chặn người khác; chạy lại thì chỉ gửi người chưa nhận được
        private string GuiSoBaoMoi(TacVuNenModel tv, string ma_so_bao)
        {
            var sb = _soBao.GetDatabyID(ma_so_bao) ?? throw new Exception("Không tìm thấy số báo " + ma_so_bao);
            var tieuDe = $"{sb.ten_tap_chi} - {sb.ten_so_bao} đã phát hành";
            int daGui = 0, loi = 0;
            string loiCuoi = null;
            foreach (var dg in _soBao.NguoiNhanEmail(ma_so_bao))
            {
                try
                {
                    Gui(new NhatKyEmailModel { loai_email = "SoBaoMoi", email_nhan = dg.email, ma_doc_gia = dg.ma_doc_gia, ma_so_bao = ma_so_bao, ma_tac_vu = tv.ma_tac_vu, tieu_de = tieuDe },
                        MauHtml.SoBaoMoi(dg.ho_ten, sb));
                    daGui++;
                }
                catch (Exception ex) { loi++; loiCuoi = LyDo(ex); }
            }
            if (loi > 0) throw new Exception($"{loi} email gửi lỗi, {daGui} email gửi được. Lỗi cuối: {loiCuoi}");
            return $"Đã gửi {daGui} email";
        }

        private string GuiXacNhan(TacVuNenModel tv, string ma_hoa_don)
        {
            var hd = _hoaDon.GetDatabyID(ma_hoa_don) ?? throw new Exception("Không tìm thấy hoá đơn " + ma_hoa_don);
            Gui(new NhatKyEmailModel { loai_email = "XacNhanDangKy", email_nhan = hd.email, ma_doc_gia = hd.ma_doc_gia, ma_hoa_don = ma_hoa_don, ma_tac_vu = tv.ma_tac_vu,
                    tieu_de = $"Xác nhận đăng ký {hd.ten_tap_chi} - {hd.so_thang} tháng" },
                MauHtml.XacNhanDangKy(hd));
            return "Đã gửi 1 email";
        }

        private void Gui(NhatKyEmailModel log, string noiDung)
        {
            var ma = _nhatKy.Create(log, noiDung);
            if (ma == "") return;      // người này đã nhận ở lần chạy trước
            try
            {
                _guiEmail.Gui(log.email_nhan, log.tieu_de, noiDung);
                _nhatKy.CapNhat(ma, true, null);
            }
            catch (Exception ex)
            {
                _nhatKy.CapNhat(ma, false, CatNgan(LyDo(ex)));
                throw;
            }
        }

        // SmtpClient chỉ báo "Failure sending mail", lý do thật nằm ở lỗi gốc bên trong
        private static string LyDo(Exception ex) => ex.InnerException == null ? ex.Message : ex.Message + " " + ex.GetBaseException().Message;

        private static string CatNgan(string s) => s.Length > 1000 ? s.Substring(0, 1000) : s;
    }
}
