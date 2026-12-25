using BaoChi_Admin.Code;

// BaoChi-Admin: API dành cho Admin, chạy ở http://localhost:5001
// Đặt báo, hoá đơn, thanh toán nằm ở solution BaoChi
var builder = WebApplication.CreateBuilder(args);
builder.ThemCauHinhChung("BaoChi-Admin - Quản trị");   // JWT, Swagger, log, CORS

builder.Services.AddTransient<Database>();   // gọi stored procedure bằng Dapper
builder.Services.AddTransient<DangNhap>();   // đăng nhập, cấp token

var app = builder.Build();
app.DungCauHinhChung();
app.Run();
