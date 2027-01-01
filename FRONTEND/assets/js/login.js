// Trang đăng nhập, dùng chung cho cả 3 vai trò
$(document).ready(function () {
    $("#formNhap").submit(function (e) {
        e.preventDefault();          // không cho form tự tải lại trang, để mình gọi API bằng ajax
        goiApi("POST", "/api-baochi/users/login", layForm("#formNhap"), function (user) {
            luuNguoiDung(user);      // cất token vào localStorage, các trang sau lấy ra dùng
            if (user.vai_tro == "Admin") location.href = "admin-tongquan.html";
            else if (user.vai_tro == "BienTapVien") location.href = "admin-tapchi.html";
            else location.href = "index.html";
        });
    });
});
