// Đăng ký tài khoản độc giả
$(document).ready(function () {
    $("#formNhap").submit(function (e) {
        e.preventDefault();
        goiApi("POST", "/api-docgia/users/register", layForm("#formNhap"), function () {
            alert("Đăng ký thành công, hãy đăng nhập.");
            location.href = "login.html";
        });
    });
});
