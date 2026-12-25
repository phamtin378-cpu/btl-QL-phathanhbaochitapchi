using BaoChi_Gateway;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using Ocelot.DependencyInjection;
using Ocelot.Middleware;
using System.Text;
using System.Threading.RateLimiting;

// API Gateway - cổng vào duy nhất của hệ thống, chạy ở http://localhost:5000
//   /api-baochi/...      -> BaoChi             (http://localhost:5004)
//   /api-admin/...       -> BaoChi-Admin       (http://localhost:5001)
//   /api-bientapvien/... -> BaoChi-BienTapVien (http://localhost:5002)
//   /api-docgia/...      -> BaoChi-DocGia      (http://localhost:5003)
// Bảng định tuyến nằm trong ocelot.json
var builder = WebApplication.CreateBuilder(args);

builder.Configuration.AddJsonFile("ocelot.json", optional: false, reloadOnChange: true);

builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowAll", policy => policy.AllowAnyOrigin().AllowAnyMethod().AllowAnyHeader());
});

// Kiểm tra JWT ngay tại Gateway: token sai hoặc hết hạn bị chặn (401), không tới được dịch vụ phía sau.
// Tên "Bearer" phải trùng với AuthenticationProviderKeys trong ocelot.json
var key = Encoding.ASCII.GetBytes(builder.Configuration["AppSettings:Secret"]);
builder.Services.AddAuthentication(x =>
{
    x.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
    x.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
})
.AddJwtBearer(JwtBearerDefaults.AuthenticationScheme, x =>
{
    x.RequireHttpsMetadata = false;
    x.SaveToken = true;
    x.MapInboundClaims = false;
    x.TokenValidationParameters = new TokenValidationParameters
    {
        ValidateIssuerSigningKey = true,
        IssuerSigningKey = new SymmetricSecurityKey(key),
        ValidateIssuer = false,
        ValidateAudience = false,
        ValidateLifetime = true,
        ClockSkew = TimeSpan.Zero
    };
});

// Rate limit theo IP: tối đa 300 request/phút, riêng đăng nhập + quên mật khẩu 30 lần/phút để chống dò mật khẩu
builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    options.GlobalLimiter = PartitionedRateLimiter.Create<HttpContext, string>(context =>
    {
        var ip = context.Connection.RemoteIpAddress?.ToString() ?? "khong-ro";
        var path = context.Request.Path.Value?.TrimEnd('/').ToLowerInvariant() ?? "";
        var nhayCam = path.EndsWith("/users/login") || path.EndsWith("/users/forgot-password") || path.EndsWith("/users/reset-password");
        return RateLimitPartition.GetFixedWindowLimiter((nhayCam ? "nhay-cam|" : "chung|") + ip, _ => new FixedWindowRateLimiterOptions
        {
            PermitLimit = nhayCam ? 30 : 300,
            Window = TimeSpan.FromMinutes(1)
        });
    });
    options.OnRejected = async (context, token) =>
        await context.HttpContext.Response.WriteAsJsonAsync(new { message = "Bạn thao tác quá nhanh, vui lòng thử lại sau 1 phút" }, token);
});

builder.Services.AddOcelot(builder.Configuration);

var app = builder.Build();

app.UseCors("AllowAll");
app.UseRateLimiter();
app.UseMiddleware<TrangTrangThaiMiddleware>();   // GET / : xem dịch vụ nào đang chạy
app.UseAuthentication();
await app.UseOcelot();                           // luôn đặt cuối cùng
app.Run();
