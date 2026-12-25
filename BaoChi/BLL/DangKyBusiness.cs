using DAL;
using Model;

namespace BLL
{
    // Đăng ký đặt báo: ChoThanhToan -> DangHieuLuc -> HetHan, hoặc DaHuy
    public class DangKyBusiness : IDangKyBusiness
    {
        private readonly IDangKyRepository _res;
        public DangKyBusiness(IDangKyRepository res)
        {
            _res = res;
        }

        // ma_doc_gia = null: Admin, thao tác trên mọi độc giả. Có giá trị: độc giả, chỉ được đụng tới của mình.
        // Của người khác cũng báo "không tìm thấy", để không lộ là mã đó có tồn tại
        public DangKyModel GetDatabyID(string id, string ma_doc_gia)
        {
            var dk = _res.GetDatabyID(id);
            if (dk == null || (ma_doc_gia != null && dk.ma_doc_gia != ma_doc_gia))
                throw new KhongTimThayException("Không tìm thấy đăng ký");
            return dk;
        }

        // Đặt báo: tạo đăng ký (ChoThanhToan) + hoá đơn hạn 7 ngày + email xác nhận trong 1 transaction.
        // Không cho 2 đăng ký cùng tạp chí chồng thời gian. Bỏ trống ngày bắt đầu thì tính từ hôm nay
        public string Create(DangKyModel model, string nguoi_thuc_hien)
        {
            KiemTra.BatBuoc(model.ma_doc_gia, "Vui lòng chọn độc giả");
            KiemTra.BatBuoc(model.ma_goi, "Vui lòng chọn gói đăng ký");
            return _res.Create(model, nguoi_thuc_hien);
        }

        // Tạo đăng ký mới nối tiếp đăng ký cũ (ma_dang_ky_truoc). Còn hạn: bắt đầu ngay sau ngày kết thúc cũ.
        // Đã hết hạn: tính từ hôm nay. Bỏ trống ma_goi thì giữ gói cũ
        public string GiaHan(DangKyModel model, string ma_doc_gia, string nguoi_thuc_hien)
        {
            GetDatabyID(model.ma_dang_ky, ma_doc_gia);   // chặn độc giả gia hạn đăng ký của người khác
            return _res.GiaHan(model, nguoi_thuc_hien);
        }

        // Hoá đơn chưa trả thì huỷ theo. Đã trả rồi thì không hoàn tiền, hoá đơn giữ nguyên để doanh thu đúng
        public void Huy(DangKyModel model, string ma_doc_gia, string nguoi_thuc_hien)
        {
            GetDatabyID(model.ma_dang_ky, ma_doc_gia);   // chặn độc giả huỷ đăng ký của người khác
            _res.Huy(model, nguoi_thuc_hien);
        }

        // Job nền gọi mỗi giờ: đăng ký quá ngày kết thúc chuyển DangHieuLuc -> HetHan. Trả về số đăng ký vừa chuyển
        public int QuetHetHan()
        {
            return int.Parse(_res.QuetHetHan());
        }

        public List<DangKyModel> Search(TimKiemModel tk, out long total)
        {
            KiemTra.TimKiem(tk);
            return _res.Search(tk, out total);
        }
    }
}
