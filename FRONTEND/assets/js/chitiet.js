// Chi tiết 1 tạp chí: thông tin, các gói đăng ký, các số đã phát hành
// Mã tạp chí nằm trên địa chỉ trang, ví dụ chitiet.html?ma=TC001
var ma_tap_chi = new URLSearchParams(location.search).get("ma");

$(document).ready(function () {
    LoadTapChi();
    LoadGoi();
    LoadSoBao();
});

function LoadTapChi() {
    goiApi("GET", "/api-docgia/tapchi/get-by-id/" + ma_tap_chi, null, function (x) {
        $("#anh").html(anhBia(x.anh_bia, "anh-bia"));
        $("#thongTin").html(
            "<h4>" + chu(x.ten_tap_chi) + "</h4>"
            + "<p>" + chu(x.mo_ta) + "</p>"
            + "<p>Chu kỳ: " + tenTrangThai(x.chu_ky_phat_hanh) + "<br>Giá bán lẻ: " + tien(x.gia_ban_le) + " / số</p>"
            + nhan(x.trang_thai));
    });
}

function LoadGoi() {
    goiApi("GET", "/api-docgia/tapchi/goi-dang-ky/" + ma_tap_chi, null, function (ds) {
        var html = "";
        $.each(ds, function (i, x) {
            html += "<tr><td>" + chu(x.ten_goi) + "</td>"
                + "<td>" + x.so_thang + " tháng</td>"
                + "<td>" + tien(x.gia_goc) + "</td>"
                + "<td>" + x.phan_tram_chiet_khau + "%</td>"
                + "<td><b>" + tien(x.gia_sau_chiet_khau) + "</b></td>"
                + "<td><button class='btn btn-sm btn-info' onclick=\"TinhThu('" + x.ma_goi + "')\">Tính thử</button> "
                + "<button class='btn btn-sm btn-success' onclick=\"DatBao('" + x.ma_goi + "')\">Đặt báo</button></td></tr>";
        });
        ghiBang("#dsGoi", html);
    });
}

function LoadSoBao() {
    goiApi("POST", "/api-docgia/tapchi/so-bao", { ma_tap_chi: ma_tap_chi, page_size: 0 }, function (kq) {
        var html = "";
        $.each(kq.data, function (i, x) {
            html += "<tr><td>" + chu(x.ten_so_bao) + "</td><td>" + ngay(x.ngay_phat_hanh) + "</td><td>" + chu(x.mo_ta) + "</td></tr>";
        });
        ghiBang("#dsSoBao", html);
    });
}

// Tính tiền và thời hạn trước khi đặt, backend không lưu gì
function TinhThu(ma_goi) {
    goiApi("POST", "/api-docgia/tapchi/tinh-thu", { ma_goi: ma_goi, ngay_bat_dau: $("#ngayBatDau").val() || null }, function (x) {
        $("#ketQuaTinh").html('<div class="alert alert-info">' + chu(x.ten_goi)
            + ": nhận báo từ <b>" + ngay(x.ngay_bat_dau) + "</b> đến <b>" + ngay(x.ngay_ket_thuc) + "</b>, giảm "
            + tien(x.tien_giam) + ", còn phải trả <b>" + tien(x.thanh_tien) + "</b></div>");
    });
}

function DatBao(ma_goi) {
    if (_user == null) {
        alert("Bạn cần đăng nhập để đặt báo.");
        location.href = "login.html";
        return;
    }
    if (!confirm("Đặt gói báo này?")) return;
    goiApi("POST", "/api-baochi/dangky/dat-bao", { ma_goi: ma_goi, ngay_bat_dau: $("#ngayBatDau").val() || null }, function (x) {
        alert("Đặt báo thành công. Hoá đơn " + x.ma_hoa_don + " đang chờ thanh toán.");
        location.href = "hoadoncuatoi.html";
    });
}
