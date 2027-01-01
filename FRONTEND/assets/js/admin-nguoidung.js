// Quản lý tài khoản đăng nhập: thêm, sửa vai trò, khoá, xoá
kiemTraQuyen(["Admin"]);

$(document).ready(function () {
    LoadNguoiDung(1);
    $("#btnTim").click(function () { LoadNguoiDung(1); });
    $("#btnThem").click(ThemMoi);
    $("#formNhap").submit(Luu);
});

function LoadNguoiDung(trang) {
    var timKiem = {
        page_index: trang, page_size: 10,
        tu_khoa: $("#tuKhoa").val(),
        vai_tro: $("#locVaiTro").val(),
        trang_thai: $("#locTrangThai").val()
    };
    goiApi("POST", "/api-admin/users/search", timKiem, function (kq) {
        var html = "";
        $.each(kq.data, function (i, x) {
            html += "<tr><td>" + x.ma_nguoi_dung + "</td>"
                + "<td>" + chu(x.tai_khoan) + "</td>"
                + "<td>" + chu(x.ho_ten) + "</td>"
                + "<td>" + chu(x.email) + "</td>"
                + "<td>" + nhan(x.vai_tro) + "</td>"
                + "<td>" + nhan(x.trang_thai) + "</td>"
                + "<td>" + ngay(x.lan_dang_nhap_cuoi) + "</td>"
                + "<td><button class='btn btn-sm btn-warning' onclick=\"Sua('" + x.ma_nguoi_dung + "')\">Sửa</button> "
                + "<button class='btn btn-sm btn-danger' onclick=\"Xoa('" + x.ma_nguoi_dung + "')\">Xoá</button></td></tr>";
        });
        ghiBang("#danhSach", html);
        vePhanTrang(kq, LoadNguoiDung);
    });
}

function ThemMoi() {
    $("#formNhap")[0].reset();
    $("[name=ma_nguoi_dung]").val("");
    $("#oTaoMoi").show();                 // tài khoản, mật khẩu chỉ nhập lúc tạo
    $("#oTrangThai").hide();
    $("#tieuDe").text("Thêm tài khoản");
    $("#hopNhap").modal("show");
}

function Sua(ma) {
    goiApi("GET", "/api-admin/users/get-by-id/" + ma, null, function (x) {
        doForm("#formNhap", x);
        $("#oTaoMoi").hide();
        $("#oTrangThai").show();
        $("#tieuDe").text("Sửa tài khoản " + x.tai_khoan);
        $("#hopNhap").modal("show");
    });
}

function Luu(e) {
    e.preventDefault();
    var x = layForm("#formNhap");
    var api = x.ma_nguoi_dung ? "update-user" : "create-user";
    goiApi("POST", "/api-admin/users/" + api, x, function () {
        $("#hopNhap").modal("hide");
        thongBao("Đã lưu tài khoản.");
        LoadNguoiDung(trangHienTai);
    });
}

function Xoa(ma) {
    if (!confirm("Xoá tài khoản " + ma + "?")) return;
    goiApi("POST", "/api-admin/users/delete", { ma_nguoi_dung: ma }, function (kq) {
        thongBao(kq.message);
        LoadNguoiDung(trangHienTai);
    });
}
