// Hồ sơ nhận báo của độc giả: họ tên, điện thoại, địa chỉ giao
kiemTraQuyen(["DocGia"]);

$(document).ready(function () {
    goiApi("GET", "/api-docgia/hoso/cua-toi", null, function (x) {
        doForm("#formNhap", x);
    });

    $("#formNhap").submit(function (e) {
        e.preventDefault();
        goiApi("POST", "/api-docgia/hoso/luu-ho-so", layForm("#formNhap"), function () {
            thongBao("Đã lưu hồ sơ.");
        });
    });
});
