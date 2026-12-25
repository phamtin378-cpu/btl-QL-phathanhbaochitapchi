using BLL;

namespace WebAPI
{
    // Job nền chạy cùng solution BaoChi:
    //   - mỗi 5 giây: lấy việc trong hàng đợi tac_vu_nen ra làm (gửi email)
    //   - lúc khởi động và mỗi giờ: chuyển đăng ký quá ngày kết thúc sang Hết hạn
    public class TacVuNenWorker : BackgroundService
    {
        private readonly IServiceScopeFactory _scopeFactory;
        private readonly ILogger<TacVuNenWorker> _logger;
        public TacVuNenWorker(IServiceScopeFactory scopeFactory, ILogger<TacVuNenWorker> logger)
        {
            _scopeFactory = scopeFactory;
            _logger = logger;
        }

        protected override async Task ExecuteAsync(CancellationToken stoppingToken)
        {
            await Task.Yield();
            var lanQuetTiep = DateTime.MinValue;
            var cho = TimeSpan.FromSeconds(5);
            while (!stoppingToken.IsCancellationRequested)
            {
                try
                {
                    using var scope = _scopeFactory.CreateScope();
                    if (DateTime.Now >= lanQuetTiep)
                    {
                        var so = scope.ServiceProvider.GetRequiredService<IDangKyBusiness>().QuetHetHan();
                        if (so > 0) _logger.LogInformation("Đã chuyển {So} đăng ký sang Hết hạn", so);
                        lanQuetTiep = DateTime.Now.AddHours(1);
                    }
                    var daLam = scope.ServiceProvider.GetRequiredService<IEmailBusiness>().XuLyHangDoi(10);
                    if (daLam > 0) _logger.LogInformation("Đã xử lý {So} tác vụ trong hàng đợi", daLam);
                    cho = TimeSpan.FromSeconds(5);
                }
                catch (Exception ex)
                {
                    // CSDL chưa sẵn sàng thì thử lại sau, không làm sập API
                    _logger.LogError("Job nền lỗi, thử lại sau 30 giây: {Loi}", ex.Message.Split('\n')[0]);
                    cho = TimeSpan.FromSeconds(30);
                }
                try { await Task.Delay(cho, stoppingToken); }
                catch (OperationCanceledException) { }
            }
        }
    }
}
