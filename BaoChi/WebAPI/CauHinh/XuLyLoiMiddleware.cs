using Model;

namespace WebAPI.CauHinh
{
    // Đổi lỗi thành JSON { message } ở 1 chỗ, controller không phải viết try/catch lặp lại
    //   NghiepVuException -> 400, KhongTimThayException -> 404, lỗi khác -> 500 (chi tiết xem trong Logs)
    public class XuLyLoiMiddleware
    {
        private readonly RequestDelegate _next;
        private readonly ILogger<XuLyLoiMiddleware> _logger;
        private readonly IWebHostEnvironment _env;
        public XuLyLoiMiddleware(RequestDelegate next, ILogger<XuLyLoiMiddleware> logger, IWebHostEnvironment env)
        {
            _next = next;
            _logger = logger;
            _env = env;
        }

        public async Task Invoke(HttpContext context)
        {
            try
            {
                await _next(context);
            }
            catch (NghiepVuException ex)
            {
                await TraLoi(context, 400, new { message = ex.Message });
            }
            catch (KhongTimThayException ex)
            {
                await TraLoi(context, 404, new { message = ex.Message });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Lỗi khi xử lý {Method} {Path}", context.Request.Method, context.Request.Path);
                // Chi tiết lỗi SQL chỉ hiện khi chạy Development
                var chiTiet = _env.IsDevelopment() ? ex.Message.Split('\n')[0].Trim() : null;
                await TraLoi(context, 500, new { message = "Lỗi hệ thống, vui lòng thử lại sau", chi_tiet = chiTiet });
            }
        }

        private static Task TraLoi(HttpContext context, int ma, object noiDung)
        {
            context.Response.Clear();
            context.Response.StatusCode = ma;
            return context.Response.WriteAsJsonAsync(noiDung);
        }
    }
}
