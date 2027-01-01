// Độc giả xem, thanh toán, in hoá đơn của mình
kiemTraQuyen(["DocGia"]);

$(document).ready(function () {
    LoadHoaDon(1);
    $("#btnTim").click(function () { LoadHoaDon(1); });
});

function LoadHoaDon(trang) {
    goiApi("POST", "/api-baochi/hoadon/cua-toi", { page_index: trang, page_size: 10, trang_thai: $("#locTrangThai").val() }, function (kq) {
        var html = "";
        $.each(kq.data, function (i, x) {
            var nut = "<button class='btn btn-sm btn-secondary' onclick=\"inHoaDon('" + x.ma_hoa_don + "')\">In</button> ";
            if (x.trang_thai == "ChuaThanhToan")
                nut += "<button class='btn btn-sm btn-success' onclick=\"ThanhToan('" + x.ma_hoa_don + "', false)\">Thanh toán</button> "
                    + "<button class='btn btn-sm btn-outline-danger' onclick=\"ThanhToan('" + x.ma_hoa_don + "', true)\">Thử giao dịch lỗi</button>";
            html += "<tr><td>" + x.ma_hoa_don + "</td>"
                + "<td>" + chu(x.ten_tap_chi) + "<br><small>" + chu(x.ten_goi) + "</small></td>"
                + "<td>" + ngay(x.ngay_lap) + "</td>"
                + "<td>" + ngay(x.han_thanh_toan) + "</td>"
                + "<td>" + tien(x.thanh_tien) + "</td>"
                + "<td>" + nhan(x.trang_thai) + "</td>"
                + "<td>" + nut + "</td></tr>";
        });
        ghiBang("#danhSach", html);
        vePhanTrang(kq, LoadHoaDon);
    });
}

// Thanh toán trực tuyến mô phỏng. giaLapLoi = true để xem trường hợp giao dịch thất bại
function ThanhToan(ma, giaLapLoi) {
    if (!confirm("Thanh toán hoá đơn " + ma + "?")) return;
    goiApi("POST", "/api-baochi/hoadon/thanh-toan", { ma_hoa_don: ma, gia_lap_loi: giaLapLoi }, function (x) {
        if (x.trang_thai == "DaThanhToan") thongBao("Thanh toán thành công, đăng ký đã có hiệu lực.");
        else thongBao("Giao dịch thất bại, hoá đơn vẫn chưa được thanh toán.", true);
        LoadHoaDon(trangHienTai);
    });
}
