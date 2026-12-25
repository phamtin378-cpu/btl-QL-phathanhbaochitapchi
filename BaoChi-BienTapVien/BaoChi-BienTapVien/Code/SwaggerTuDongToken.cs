using Swashbuckle.AspNetCore.SwaggerUI;

namespace BaoChi_BienTapVien.Code
{
    // Swagger tự lưu token sau khi login, tự gắn Bearer vào request sau và tự làm mới khi sắp hết hạn
    public static class SwaggerTuDongToken
    {
        public static void TuDongGanToken(this SwaggerUIOptions c)
        {
            // Swashbuckle nhúng chuỗi JS dạng JSON rồi tự dựng lại hàm (bỏ mất chữ async)
            // => gộp về 1 dòng, không dùng dấu \, không dùng async/await (dùng Promise .then)
            // 1) Trước mỗi request: access token sắp hết hạn thì tự gọi refresh-token, rồi gắn "Bearer <token>"
            var requestJs = """
                (req) => {
                  var u = req.url || '';
                  if (u.indexOf('/api/Users/login') >= 0 || u.indexOf('/api/Users/refresh-token') >= 0) return req;
                  var ganToken = function () {
                    var t = localStorage.getItem('qlbc_token');
                    if (t && !req.headers['Authorization'] && !req.headers['authorization']) req.headers['Authorization'] = 'Bearer ' + t;
                    return req;
                  };
                  var xoaToken = function () {
                    localStorage.removeItem('qlbc_token'); localStorage.removeItem('qlbc_refresh'); localStorage.removeItem('qlbc_het_han');
                  };
                  var token = localStorage.getItem('qlbc_token');
                  var refresh = localStorage.getItem('qlbc_refresh');
                  var hetHan = Number(localStorage.getItem('qlbc_het_han') || 0);
                  if (token && refresh && Date.now() > hetHan - 30000) {
                    return fetch('/api/Users/refresh-token', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ refresh_token: refresh }) })
                      .then(function (r) { if (r.ok) return r.json(); throw new Error('refresh that bai'); })
                      .then(function (d) {
                        localStorage.setItem('qlbc_token', d.token);
                        localStorage.setItem('qlbc_refresh', d.refresh_token);
                        localStorage.setItem('qlbc_het_han', String(Date.parse(d.token_het_han)));
                        console.log('[Swagger] Access token het han, da tu lam moi');
                        return ganToken();
                      })
                      .catch(function () { xoaToken(); console.log('[Swagger] Refresh token khong con hop le, can dang nhap lai'); return ganToken(); });
                  }
                  return ganToken();
                }
                """;

            // 2) Sau mỗi response: login / refresh-token thành công thì lưu token; logout thì xoá
            var responseJs = """
                (res) => {
                  try {
                    var u = res.url || '';
                    var d = res.body || res.obj;
                    var laLayToken = u.indexOf('/api/Users/login') >= 0 || u.indexOf('/api/Users/refresh-token') >= 0;
                    if (laLayToken && res.ok && d && d.token) {
                      localStorage.setItem('qlbc_token', d.token);
                      localStorage.setItem('qlbc_refresh', d.refresh_token);
                      localStorage.setItem('qlbc_het_han', String(Date.parse(d.token_het_han)));
                      console.log('[Swagger] Da luu token tu dong cho ' + d.tai_khoan + ' (' + d.vai_tro + ')');
                    }
                    if (u.indexOf('/api/Users/logout') >= 0 && res.ok) {
                      localStorage.removeItem('qlbc_token'); localStorage.removeItem('qlbc_refresh'); localStorage.removeItem('qlbc_het_han');
                      console.log('[Swagger] Da dang xuat, xoa token');
                    }
                  } catch (e) { }
                  return res;
                }
                """;

            c.UseRequestInterceptor(requestJs.ReplaceLineEndings(" "));
            c.UseResponseInterceptor(responseJs.ReplaceLineEndings(" "));
        }
    }
}
