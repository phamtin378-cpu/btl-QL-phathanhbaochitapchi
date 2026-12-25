using Microsoft.OpenApi.Models;
using Swashbuckle.AspNetCore.SwaggerGen;

namespace BaoChi_Admin.Code
{
    // Điền sẵn body mẫu đúng cho từng API trên Swagger, bấm Execute là chạy (thay cho body toàn chữ "string")
    public class ViDuSwagger : IOperationFilter
    {
        private const string TimKiem = """{ "page_index": 1, "page_size": 10, "tu_khoa": "" }""";
        private const string BaoCao = """{ "tu_ngay": "2026-01-01", "den_ngay": "2027-12-31", "nhom_theo": "thang" }""";

        private static readonly Dictionary<string, string> ViDu = new(StringComparer.OrdinalIgnoreCase)
        {
            ["api/Users/login"] = """{ "username": "admin", "password": "123456" }""",
            ["api/Users/refresh-token"] = """{ "refresh_token": "dán refresh_token nhận được khi login" }""",
            ["api/Users/logout"] = """{ "refresh_token": "dán refresh_token nhận được khi login" }""",
            ["api/Users/change-password"] = """{ "mat_khau_cu": "123456", "mat_khau_moi": "654321" }""",
            ["api/Users/create-user"] = """{ "tai_khoan": "btv02", "mat_khau": "123456", "email": "btv02@baochi.vn", "ho_ten": "Đỗ Biên Tập", "so_dien_thoai": "0901000003", "vai_tro": "BienTapVien" }""",
            ["api/Users/update-user"] = """{ "ma_nguoi_dung": "ND003", "so_dien_thoai": "0912999999" }""",
            ["api/Users/delete"] = """{ "ma_nguoi_dung": "ND006" }""",

            ["api/DocGia/create-doc-gia"] = """{ "ho_ten": "Bùi Văn Nam", "email": "buivannam@gmail.com", "so_dien_thoai": "0912000011", "dia_chi": "3 Nguyễn Văn Linh, Hưng Yên" }""",
            ["api/DocGia/update-doc-gia"] = """{ "ma_doc_gia": "DG001", "dia_chi": "20 Trần Duy Hưng, Cầu Giấy, Hà Nội" }""",
            ["api/DocGia/delete"] = """{ "ma_doc_gia": "DG005" }""",

            ["api/GoiDangKy/create-goi-dang-ky"] = """{ "ma_tap_chi": "TC004", "ten_goi": "Du lịch - 12 tháng", "so_thang": 12, "gia_goc": 200000, "phan_tram_chiet_khau": 10 }""",
            ["api/GoiDangKy/update-goi-dang-ky"] = """{ "ma_goi": "GOI001", "phan_tram_chiet_khau": 3 }""",
            ["api/GoiDangKy/delete"] = """{ "ma_goi": "GOI005" }""",

            ["api/LenhIn/duyet"] = """{ "ma_lenh_in": "LI005", "so_luong_duyet": 70 }""",
            ["api/LenhIn/tu-choi"] = """{ "ma_lenh_in": "LI005", "ghi_chu": "Kiểm tra lại số lượng" }""",

            ["api/BaoCao/so-luong-phat-hanh"] = BaoCao,
            ["api/BaoCao/doanh-thu"] = BaoCao,
            ["api/NhatKy/chay-lai-tac-vu"] = """{ "ma_tac_vu": "TV005" }"""
        };

        public void Apply(OpenApiOperation operation, OperationFilterContext context)
        {
            if (operation.RequestBody == null) return;
            var json = ViDu.TryGetValue(context.ApiDescription.RelativePath ?? "", out var v) ? v : TimKiem;
            foreach (var noiDung in operation.RequestBody.Content.Values)
                noiDung.Example = OpenApiAnyFactory.CreateFromJson(json);
        }
    }
}
