using DAL;
using Model;

namespace BLL
{
    // Hoá đơn và thanh toán: ChuaThanhToan -> DaThanhToan, hoặc DaHuy
    public class HoaDonBusiness : IHoaDonBusiness
    {
        private readonly IHoaDonRepository _res;
        public HoaDonBusiness(IHoaDonRepository res)
        {
            _res = res;
        }

        // Chi tiết hoá đơn kèm các lần thanh toán. ma_doc_gia = null: Admin; có giá trị: độc giả, chỉ xem được của mình
        public HoaDonModel GetDatabyID(string id, string ma_doc_gia)
        {
            var hd = _res.GetDatabyID(id);
            if (hd == null || (ma_doc_gia != null && hd.ma_doc_gia != ma_doc_gia))
                throw new KhongTimThayException("Không tìm thấy hoá đơn");
            hd.thanh_toan = _res.GetThanhToan(id);
            return hd;
        }

        public List<HoaDonModel> Search(TimKiemModel tk, out long total)
        {
            KiemTra.TimKiem(tk);
            return _res.Search(tk, out total);
        }

        // Xuất hoá đơn dạng HTML, mở bằng trình duyệt rồi Ctrl+P để in hoặc lưu PDF
        public string XuatHtml(string id, string ma_doc_gia)
        {
            return MauHtml.HoaDon(GetDatabyID(id, ma_doc_gia));
        }

        // Admin nhận tiền mặt / chuyển khoản. Phải đúng bằng số tiền hoá đơn.
        // Trong 1 transaction: hoá đơn -> DaThanhToan, đăng ký -> DangHieuLuc, thêm email xác nhận vào hàng đợi.
        // Trả muộn hơn ngày bắt đầu thì kỳ hạn tính lại từ ngày trả
        public void GhiNhanThanhToan(ThanhToanModel model, string nguoi_thuc_hien)
        {
            KiemTra.BatBuoc(model.ma_hoa_don, "Vui lòng nhập mã hoá đơn");
            if (model.phuong_thuc != "TienMat" && model.phuong_thuc != "ChuyenKhoan")
                throw new NghiepVuException("Admin chỉ ghi nhận TienMat hoặc ChuyenKhoan");
            if (model.phuong_thuc == "ChuyenKhoan")
                KiemTra.BatBuoc(model.ma_giao_dich, "Thanh toán chuyển khoản phải có mã giao dịch");
            model.nguoi_ghi_nhan = nguoi_thuc_hien;
            _res.ThanhToan(model, true, nguoi_thuc_hien);
        }

        // Thanh toán trực tuyến MÔ PHỎNG, không nối cổng thanh toán thật.
        // Thành công: hoá đơn -> DaThanhToan, đăng ký -> DangHieuLuc. Lỗi: chỉ lưu 1 lần thanh toán ThatBai, hoá đơn giữ nguyên
        public void ThanhToanTrucTuyen(ThanhToanTrucTuyenModel model, string ma_doc_gia, string nguoi_thuc_hien)
        {
            GetDatabyID(model.ma_hoa_don, ma_doc_gia);   // chặn trả hoá đơn của người khác
            var tt = new ThanhToanModel
            {
                ma_hoa_don = model.ma_hoa_don,
                phuong_thuc = "TrucTuyen",
                ghi_chu = model.gia_lap_loi ? "Mô phỏng giao dịch lỗi" : "Thanh toán mô phỏng"
            };
            _res.ThanhToan(tt, !model.gia_lap_loi, nguoi_thuc_hien);
        }

        public List<ThanhToanModel> SearchThanhToan(TimKiemModel tk, out long total)
        {
            KiemTra.TimKiem(tk);
            return _res.SearchThanhToan(tk, out total);
        }
    }
}
