// Độc giả xem, gia hạn, huỷ các đăng ký của mình
kiemTraQuyen(["DocGia"]);

$(document).ready(function () {
    LoadDangKy(1);
    $("#btnTim").click(function () { LoadDangKy(1); });
});

function LoadDangKy(trang) {
    goiApi("POST", "/api-baochi/dangky/cua-toi", { page_index: trang, page_size: 10, trang_thai: $("#locTrangThai").val() }, function (kq) {
        var html = "";
        $.each(kq.data, function (i, x) {
            var nut = "";
            if (x.trang_thai == "DangHieuLuc" || x.trang_thai == "HetHan")
                nut += "<button class='btn btn-sm btn-info' onclick=\"GiaHan('" + x.ma_dang_ky + "')\">Gia hạn</button> ";
            if (x.trang_thai == "DangHieuLuc" || x.trang_thai == "ChoThanhToan")
                nut += "<button class='btn btn-sm btn-danger' onclick=\"Huy('" + x.ma_dang_ky + "')\">Huỷ</button>";
            html += "<tr><td>" + x.ma_dang_ky + "</td>"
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

// Gia hạn tạo ra 1 đăng ký mới nối tiếp và 1 hoá đơn mới chờ thanh toán
function GiaHan(ma) {
    if (!confirm("Gia hạn đăng ký " + ma + "?")) return;
    goiApi("POST", "/api-baochi/dangky/gia-han", { ma_dang_ky: ma }, function (x) {
        thongBao("Đã gia hạn. Hãy thanh toán hoá đơn " + x.ma_hoa_don + ".");
        LoadDangKy(1);
    });
}

function Huy(ma) {
    var lyDo = prompt("Lý do huỷ đăng ký " + ma + ":");
    if (lyDo == null) return;            // bấm Cancel
    goiApi("POST", "/api-baochi/dangky/huy", { ma_dang_ky: ma, ly_do_huy: lyDo }, function () {
        thongBao("Đã huỷ đăng ký " + ma);
        LoadDangKy(trangHienTai);
    });
}
