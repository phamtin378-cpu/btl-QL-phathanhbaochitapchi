using DAL.Helper;
using Microsoft.Extensions.Diagnostics.HealthChecks;

namespace WebAPI.CauHinh
{
    // GET /health: kiểm tra API nối được CSDL và đã chạy file stored procedure chưa
    public class KiemTraCSDL : IHealthCheck
    {
        private readonly IDatabaseHelper _db;
        public KiemTraCSDL(IDatabaseHelper db)
        {
            _db = db;
        }

        public Task<HealthCheckResult> CheckHealthAsync(HealthCheckContext context, CancellationToken cancellationToken = default)
        {
            try
            {
                var so = _db.DemStoredProcedure();
                return Task.FromResult(so < 70
                    ? HealthCheckResult.Unhealthy($"Mới có {so} stored procedure. Hãy chạy file SQL/2_Stored_procedure_tat_ca.sql")
                    : HealthCheckResult.Healthy($"CSDL OK, {so} stored procedure"));
            }
            catch
            {
                return Task.FromResult(HealthCheckResult.Unhealthy("Không kết nối được CSDL. Kiểm tra SQL Server đã bật và ConnectionStrings trong appsettings.json"));
            }
        }
    }
}
