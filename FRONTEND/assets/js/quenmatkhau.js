// Quên mật khẩu: gửi mã qua email rồi dùng mã đó đặt mật khẩu mới
$(document).ready(function () {
    $("#formGuiMa").submit(function (e) {
        e.preventDefault();
        goiApi("POST", "/api-docgia/users/forgot-password", layForm("#formGuiMa"), function (kq) {
            thongBao(kq.message);
        });
    });

    $("#formDatLai").submit(function (e) {
        e.preventDefault();
        goiApi("POST", "/api-docgia/users/reset-password", layForm("#formDatLai"), function (kq) {
            alert(kq.message);
            location.href = "login.html";
        });
    });
});
