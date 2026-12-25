using Microsoft.OpenApi.Models;
using Swashbuckle.AspNetCore.SwaggerGen;

namespace BaoChi_DocGia.Code
{
    // Điền sẵn body mẫu đúng cho từng API trên Swagger, bấm Execute là chạy (thay cho body toàn chữ "string")
    public class ViDuSwagger : IOperationFilter
    {
        private const string TimKiem = """{ "page_index": 1, "page_size": 10, "tu_khoa": "" }""";

        private static readonly Dictionary<string, string> ViDu = new(StringComparer.OrdinalIgnoreCase)
        {
            ["api/Users/login"] = """{ "username": "docgia01", "password": "123456" }""",
            ["api/Users/refresh-token"] = """{ "refresh_token": "dán refresh_token nhận được khi login" }""",
            ["api/Users/logout"] = """{ "refresh_token": "dán refresh_token nhận được khi login" }""",
            ["api/Users/change-password"] = """{ "mat_khau_cu": "123456", "mat_khau_moi": "654321" }""",
            ["api/Users/register"] = """{ "tai_khoan": "docgia10", "mat_khau": "123456", "email": "docgia10@gmail.com", "ho_ten": "Vũ Thị Lan", "so_dien_thoai": "0912000010", "dia_chi": "15 Phố Nối, Mỹ Hào, Hưng Yên" }""",
            ["api/Users/forgot-password"] = """{ "email": "nguyenvanan@gmail.com" }""",
            ["api/Users/reset-password"] = """{ "token": "mã nhận trong email", "mat_khau_moi": "654321" }""",

            ["api/TapChi/so-bao"] = """{ "page_index": 1, "page_size": 10, "ma_tap_chi": "TC001" }""",
            ["api/TapChi/tinh-thu"] = """{ "ma_goi": "GOI003", "ngay_bat_dau": "2027-02-01" }""",

            ["api/HoSo/luu-ho-so"] = """{ "ho_ten": "Nguyễn Văn An", "email": "nguyenvanan@gmail.com", "so_dien_thoai": "0912345671", "dia_chi": "12 Trần Duy Hưng, Cầu Giấy, Hà Nội" }"""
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
