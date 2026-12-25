using BLL;
using DAL;
using DAL.Helper;
using WebAPI;
using WebAPI.CauHinh;

// BaoChi: đăng ký đặt báo, hoá đơn, thanh toán. Admin và Độc giả cùng dùng, chạy ở http://localhost:5004
var builder = WebApplication.CreateBuilder(args);
builder.ThemCauHinhChung("BaoChi - Đặt báo, hoá đơn, thanh toán");   // JWT, Swagger, log, CORS: xem thư mục CauHinh

// Controller -> Business (BLL) -> Repository (DAL) -> stored procedure
builder.Services.AddTransient<IDatabaseHelper, DatabaseHelper>();

builder.Services.AddTransient<INguoiDungRepository, NguoiDungRepository>();
builder.Services.AddTransient<ITokenLamMoiRepository, TokenLamMoiRepository>();
builder.Services.AddTransient<INguoiDungBusiness, NguoiDungBusiness>();

builder.Services.AddTransient<IDocGiaRepository, DocGiaRepository>();
builder.Services.AddTransient<IDocGiaBusiness, DocGiaBusiness>();

builder.Services.AddTransient<IDangKyRepository, DangKyRepository>();
builder.Services.AddTransient<IDangKyBusiness, DangKyBusiness>();

builder.Services.AddTransient<IHoaDonRepository, HoaDonRepository>();
builder.Services.AddTransient<IHoaDonBusiness, HoaDonBusiness>();

// Gửi email
builder.Services.AddTransient<ISoBaoRepository, SoBaoRepository>();
builder.Services.AddTransient<INhatKyEmailRepository, NhatKyEmailRepository>();
builder.Services.AddTransient<ITacVuNenRepository, TacVuNenRepository>();
builder.Services.AddTransient<IGuiEmail, GuiEmail>();
builder.Services.AddTransient<IEmailBusiness, EmailBusiness>();

// Job nền: gửi email trong hàng đợi, chuyển đăng ký quá hạn sang HetHan
builder.Services.AddHostedService<TacVuNenWorker>();

var app = builder.Build();
//app.UseApiKeyMiddleware();   // có sẵn trong mẫu BanOto, đang tắt vì đã dùng JWT
app.DungCauHinhChung();
app.Run();
