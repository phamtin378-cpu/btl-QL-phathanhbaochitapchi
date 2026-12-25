using System.Text.Json;

namespace BaoChi_Gateway
{
    // Mở http://localhost:5000 để biết Gateway, 4 API và CSDL có đang chạy không
    public class TrangTrangThaiMiddleware
    {
        private static readonly HttpClient _http = new() { Timeout = TimeSpan.FromSeconds(20) };
        private readonly RequestDelegate _next;
        private readonly IConfiguration _config;
        public TrangTrangThaiMiddleware(RequestDelegate next, IConfiguration config)
        {
            _next = next;
            _config = config;
        }

        public async Task Invoke(HttpContext context)
        {
            if (context.Request.Path != "/")
            {
                await _next(context);
                return;
            }
            var ketQua = new Dictionary<string, string> { ["Gateway"] = "Đang chạy" };
            foreach (var dv in _config.GetSection("DichVu").GetChildren())
                ketQua[dv.Key] = await KiemTra(dv.Value);
            await context.Response.WriteAsJsonAsync(ketQua, new JsonSerializerOptions
            {
                WriteIndented = true,
                Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping
            });
        }

        private static async Task<string> KiemTra(string diaChi)
        {
            try
            {
                var json = await _http.GetStringAsyncKeCaLoi(diaChi + "/health");
                using var doc = JsonDocument.Parse(json);
                return $"Đang chạy ({diaChi}) - {doc.RootElement.GetProperty("chi_tiet").GetString()}";
            }
            catch
            {
                return $"KHÔNG kết nối được ({diaChi}). Hãy chạy solution này";
            }
        }
    }

    internal static class HttpClientMoRong
    {
        // /health trả mã 503 khi CSDL lỗi nhưng vẫn có nội dung cần đọc
        public static async Task<string> GetStringAsyncKeCaLoi(this HttpClient http, string url)
        {
            using var res = await http.GetAsync(url);
            return await res.Content.ReadAsStringAsync();
        }
    }
}
