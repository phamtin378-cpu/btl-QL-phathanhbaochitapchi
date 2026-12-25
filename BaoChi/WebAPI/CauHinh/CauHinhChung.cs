using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Diagnostics.HealthChecks;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using Model;
using Serilog;
using System.Text;

namespace WebAPI.CauHinh
{
    // Cấu hình kỹ thuật (JWT, Swagger, log, CORS), giống nhau ở cả 4 solution API. Đọc nghiệp vụ thì bỏ qua file này
    public static class CauHinhChung
    {
        public static void ThemCauHinhChung(this WebApplicationBuilder builder, string tieuDe)
        {
            // Serilog: log ra console + file theo ngày
            Log.Logger = new LoggerConfiguration()
                .MinimumLevel.Information()
                .WriteTo.Console()
                .WriteTo.File("Logs/log-.txt", rollingInterval: RollingInterval.Day)
                .CreateLogger();
            builder.Host.UseSerilog();

            builder.Services.AddCors(options =>
            {
                options.AddPolicy("AllowAll", policy => policy.AllowAnyOrigin().AllowAnyMethod().AllowAnyHeader());
            });

            builder.Services.ThemJwt(builder.Configuration["AppSettings:Secret"]);

            builder.Services.AddHealthChecks().AddCheck<KiemTraCSDL>("csdl");
            builder.Services.AddControllers();
            builder.Services.AddEndpointsApiExplorer();
            builder.Services.AddSwaggerGen(c =>
            {
                c.SwaggerDoc("v1", new OpenApiInfo { Title = tieuDe, Version = "v1" });
                c.OperationFilter<ViDuSwagger>();
                c.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
                {
                    Name = "Authorization",
                    Type = SecuritySchemeType.Http,
                    Scheme = "bearer",
                    BearerFormat = "JWT",
                    In = ParameterLocation.Header,
                    Description = "Token được gắn TỰ ĐỘNG sau khi gọi api/Users/login. Chỉ dán tay khi muốn thử token khác."
                });
                c.AddSecurityRequirement(new OpenApiSecurityRequirement
                {
                    {
                        new OpenApiSecurityScheme { Reference = new OpenApiReference { Type = ReferenceType.SecurityScheme, Id = "Bearer" } },
                        Array.Empty<string>()
                    }
                });
            });
        }

        private static void ThemJwt(this IServiceCollection services, string secret)
        {
            services.AddAuthentication(x =>
            {
                x.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
                x.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
            })
            .AddJwtBearer(x =>
            {
                x.RequireHttpsMetadata = false;
                x.SaveToken = true;
                x.MapInboundClaims = false;            // giữ nguyên tên claim ngắn: nameid, unique_name, role
                x.TokenValidationParameters = new TokenValidationParameters
                {
                    ValidateIssuerSigningKey = true,
                    IssuerSigningKey = new SymmetricSecurityKey(Encoding.ASCII.GetBytes(secret)),
                    ValidateIssuer = false,
                    ValidateAudience = false,
                    ValidateLifetime = true,
                    ClockSkew = TimeSpan.Zero,         // hết hạn là từ chối ngay
                    RoleClaimType = LoaiClaim.VaiTro,  // [Authorize(Roles = ...)] đọc claim "role"
                    NameClaimType = LoaiClaim.HoTen
                };
            });
            services.AddAuthorization();
        }

        public static void DungCauHinhChung(this WebApplication app)
        {
            app.UseMiddleware<XuLyLoiMiddleware>();
            if (app.Environment.IsDevelopment())
            {
                app.UseSwagger();
                app.UseSwaggerUI(c => c.TuDongGanToken());
            }
            app.UseRouting();
            app.UseCors("AllowAll");
            app.UseAuthentication();
            app.UseAuthorization();
            app.MapHealthChecks("/health", new HealthCheckOptions
            {
                ResponseWriter = (context, kq) => context.Response.WriteAsJsonAsync(new
                {
                    trang_thai = kq.Status.ToString(),
                    chi_tiet = string.Join("; ", kq.Entries.Values.Select(e => e.Description))
                })
            });
            app.MapControllers();
        }
    }
}
