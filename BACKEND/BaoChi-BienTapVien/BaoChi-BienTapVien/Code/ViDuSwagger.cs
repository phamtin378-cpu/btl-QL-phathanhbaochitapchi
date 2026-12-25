using Microsoft.OpenApi.Models;
using Swashbuckle.AspNetCore.SwaggerGen;

namespace BaoChi_BienTapVien.Code
{
    // Điền sẵn body mẫu đúng cho từng API trên Swagger, bấm Execute là chạy (thay cho body toàn chữ "string")
    public class ViDuSwagger : IOperationFilter
    {
        private const string TimKiem = """{ "page_index": 1, "page_size": 10, "tu_khoa": "" }""";

        private static readonly Dictionary<string, string> ViDu = new(StringComparer.OrdinalIgnoreCase)
        {
            ["api/Users/login"] = """{ "username": "btv01", "password": "123456" }""",
            ["api/Users/refresh-token"] = """{ "refresh_token": "dán refresh_token nhận được khi login" }""",
            ["api/Users/logout"] = """{ "refresh_token": "dán refresh_token nhận được khi login" }""",
            ["api/Users/change-password"] = """{ "mat_khau_cu": "123456", "mat_khau_moi": "654321" }""",

            ["api/TapChi/create-tap-chi"] = """{ "ten_tap_chi": "Tạp chí Công nghệ số", "mo_ta": "Chuyển đổi số", "chu_ky_phat_hanh": "Thang", "gia_ban_le": 40000 }""",
            ["api/TapChi/update-tap-chi"] = """{ "ma_tap_chi": "TC001", "gia_ban_le": 38000 }""",
            ["api/TapChi/delete"] = """{ "ma_tap_chi": "TC005" }""",

            ["api/SoBao/create-so-bao"] = """{ "ma_tap_chi": "TC001", "so_ky": 1, "ngay_phat_hanh": "2027-01-01", "mo_ta": "Số đầu năm" }""",
            ["api/SoBao/update-so-bao"] = """{ "ma_so_bao": "SB006", "mo_ta": "Nội dung mới" }""",
            ["api/SoBao/delete"] = """{ "ma_so_bao": "SB006" }""",
            ["api/SoBao/phat-hanh"] = """{ "ma_so_bao": "SB006" }""",
            ["api/SoBao/chot-danh-sach"] = """{ "ma_so_bao": "SB006" }""",

            ["api/LenhIn/create-lenh-in"] = """{ "ma_so_bao": "SB006", "phan_tram_du_phong": 10 }""",
            ["api/LenhIn/xac-nhan-in"] = """{ "ma_lenh_in": "LI004", "so_luong_in_thuc_te": 88 }""",
            ["api/PhieuGiao/cap-nhat"] = """{ "ma_phieu_giao": "PG003", "trang_thai": "DaGiao" }"""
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
