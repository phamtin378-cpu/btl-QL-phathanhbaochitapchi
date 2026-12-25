using BaoChi_DocGia.Code;

// BaoChi-DocGia: API dành cho Độc giả, chạy ở http://localhost:5003
// Đặt báo, hoá đơn, thanh toán nằm ở solution BaoChi
var builder = WebApplication.CreateBuilder(args);
builder.ThemCauHinhChung("BaoChi-DocGia - Dành cho độc giả");   // JWT, Swagger, log, CORS

builder.Services.AddTransient<Database>();   // gọi stored procedure bằng Dapper
builder.Services.AddTransient<DangNhap>();   // đăng nhập, cấp token
builder.Services.AddTransient<GuiEmail>();   // email đặt lại mật khẩu

var app = builder.Build();
app.DungCauHinhChung();
app.Run();
