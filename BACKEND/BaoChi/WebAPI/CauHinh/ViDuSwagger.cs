using Microsoft.OpenApi.Models;
using Swashbuckle.AspNetCore.SwaggerGen;

namespace WebAPI.CauHinh
{
    // Điền sẵn body mẫu đúng cho từng API trên Swagger, bấm Execute là chạy (thay cho body toàn chữ "string")
    public class ViDuSwagger : IOperationFilter
    {
        private const string TimKiem = """{ "page_index": 1, "page_size": 10, "tu_khoa": "" }""";

        private static readonly Dictionary<string, string> ViDu = new(StringComparer.OrdinalIgnoreCase)
        {
            ["api/Users/login"] = """{ "username": "admin", "password": "123456" }""",
            ["api/Users/refresh-token"] = """{ "refresh_token": "dán refresh_token nhận được khi login" }""",

            ["api/DangKy/create-dang-ky"] = """{ "ma_doc_gia": "DG005", "ma_goi": "GOI005" }""",
            ["api/DangKy/dat-bao"] = """{ "ma_goi": "GOI004" }""",
            ["api/DangKy/gia-han"] = """{ "ma_dang_ky": "DK001" }""",
            ["api/DangKy/huy"] = """{ "ma_dang_ky": "DK004", "ly_do_huy": "Đổi địa chỉ" }""",
            ["api/HoaDon/thanh-toan"] = """{ "ma_hoa_don": "HD006", "gia_lap_loi": false }""",
            ["api/ThanhToan/ghi-nhan"] = """{ "ma_hoa_don": "HD004", "so_tien": 105000, "phuong_thuc": "TienMat" }"""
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
