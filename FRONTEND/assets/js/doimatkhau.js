// Xem thông tin tài khoản đang đăng nhập và đổi mật khẩu
kiemTraQuyen(["Admin", "BienTapVien", "DocGia"]);

$(document).ready(function () {
    goiApi("GET", apiTaiKhoan() + "/me", null, function (x) {
        $("#thongTin").html(
            "<tr><th>Tài khoản</th><td>" + chu(x.tai_khoan) + "</td></tr>"
            + "<tr><th>Họ tên</th><td>" + chu(x.ho_ten) + "</td></tr>"
            + "<tr><th>Email</th><td>" + chu(x.email) + "</td></tr>"
            + "<tr><th>Vai trò</th><td>" + nhan(x.vai_tro) + "</td></tr>");
    });

    $("#formNhap").submit(function (e) {
        e.preventDefault();
        goiApi("POST", apiTaiKhoan() + "/change-password", layForm("#formNhap"), function () {
            alert("Đổi mật khẩu thành công, hãy đăng nhập lại bằng mật khẩu mới.");
            xoaNguoiDung();
            location.href = "login.html";
        });
    });
});
