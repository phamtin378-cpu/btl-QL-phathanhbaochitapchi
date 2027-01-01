// Quản trị xem tất cả đăng ký, đặt báo hộ, gia hạn, huỷ
kiemTraQuyen(["Admin"]);

$(document).ready(function () {
    LoadDangKy(1);
    $("#btnTim").click(function () { LoadDangKy(1); });
    $("#btnThem").click(ThemMoi);
    $("#formNhap").submit(Luu);

    // Danh sách cho 2 ô chọn trong hộp nhập
    goiApi("POST", "/api-admin/docgia/search", { page_size: 0 }, function (kq) {
        doSelect("[name=ma_doc_gia]", kq.data, "ma_doc_gia", "ho_ten");
    });
    goiApi("POST", "/api-admin/goidangky/search", { page_size: 0, trang_thai: "HienThi" }, function (kq) {
        $.each(kq.data, function (i, x) { x.ten_day_du = x.ten_tap_chi + " - " + x.so_thang + " tháng - " + tien(x.gia_sau_chiet_khau); });
        doSelect("[name=ma_goi]", kq.data, "ma_goi", "ten_day_du");
    });
});

function LoadDangKy(trang) {
    var timKiem = {
        page_index: trang, page_size: 10,
        tu_khoa: $("#tuKhoa").val(),
        trang_thai: $("#locTrangThai").val()
    };
    goiApi("POST", "/api-baochi/dangky/search", timKiem, function (kq) {
        var html = "";
        $.each(kq.data, function (i, x) {
            var nut = "";
            if (x.trang_thai == "DangHieuLuc" || x.trang_thai == "HetHan")
                nut += "<button class='btn btn-sm btn-info' onclick=\"GiaHan('" + x.ma_dang_ky + "')\">Gia hạn</button> ";
            if (x.trang_thai == "DangHieuLuc" || x.trang_thai == "ChoThanhToan")
                nut += "<button class='btn btn-sm btn-danger' onclick=\"Huy('" + x.ma_dang_ky + "')\">Huỷ</button>";
            html += "<tr><td>" + x.ma_dang_ky + "</td>"
                + "<td>" + chu(x.ho_ten) + "</td>"
                + "<td>" + chu(x.ten_tap_chi) + "</td>"
                + "<td>" + chu(x.ten_goi) + "</td>"
                + "<td>" + ngay(x.ngay_bat_dau) + " - " + ngay(x.ngay_ket_thuc) + "</td>"
                + "<td>" + tien(x.gia_tien) + "</td>"
                + "<td>" + nhan(x.trang_thai) + "</td>"
                + "<td>" + nut + "</td></tr>";
        });
        ghiBang("#danhSach", html);
        vePhanTrang(kq, LoadDangKy);
    });
}

function ThemMoi() {
    $("#formNhap")[0].reset();
    $("#tieuDe").text("Đặt báo cho độc giả");
    $("#hopNhap").modal("show");
}

function Luu(e) {
    e.preventDefault();
    goiApi("POST", "/api-baochi/dangky/create-dang-ky", layForm("#formNhap"), function (x) {
        $("#hopNhap").modal("hide");
        thongBao("Đã đặt báo, hoá đơn " + x.ma_hoa_don + " đang chờ thanh toán.");
        LoadDangKy(1);
    });
}

function GiaHan(ma) {
    if (!confirm("Gia hạn đăng ký " + ma + "?")) return;
    goiApi("POST", "/api-baochi/dangky/gia-han", { ma_dang_ky: ma }, function (x) {
        thongBao("Đã gia hạn thành " + x.ma_dang_ky + ", hoá đơn " + x.ma_hoa_don);
        LoadDangKy(1);
    });
}

function Huy(ma) {
    var lyDo = prompt("Lý do huỷ đăng ký " + ma + ":");
    if (lyDo == null) return;
    goiApi("POST", "/api-baochi/dangky/huy", { ma_dang_ky: ma, ly_do_huy: lyDo }, function () {
        thongBao("Đã huỷ đăng ký " + ma);
        LoadDangKy(trangHienTai);
    });
}
