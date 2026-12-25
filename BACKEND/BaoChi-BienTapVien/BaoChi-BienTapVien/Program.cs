using BaoChi_BienTapVien.Code;

// BaoChi-BienTapVien: API dành cho Biên tập viên, chạy ở http://localhost:5002
// Admin cũng vào được solution này (xem [Authorize] trên các controller)
var builder = WebApplication.CreateBuilder(args);
builder.ThemCauHinhChung("BaoChi-BienTapVien - Biên tập và phát hành");   // JWT, Swagger, log, CORS

builder.Services.AddTransient<Database>();   // gọi stored procedure bằng Dapper
builder.Services.AddTransient<DangNhap>();   // đăng nhập, cấp token

var app = builder.Build();
app.DungCauHinhChung();
app.Run();
