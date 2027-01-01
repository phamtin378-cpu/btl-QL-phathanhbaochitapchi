// Trang chủ: danh sách tạp chí đang phát hành. Ai cũng xem được, không cần đăng nhập
$(document).ready(function () {
    LoadTapChi(1);
    $("#btnTim").click(function () { LoadTapChi(1); });
});

function LoadTapChi(trang) {
    var timKiem = {
        page_index: trang, page_size: 8,
        tu_khoa: $("#tuKhoa").val(),
        chu_ky_phat_hanh: $("#chuKy").val(),
        sap_xep: $("#sapXep").val()
    };
    goiApi("POST", "/api-docgia/tapchi/search", timKiem, function (kq) {
        var html = "";
        $.each(kq.data, function (i, x) {
            html += '<div class="col-md-3 mb-3"><div class="card h-100">'
                + anhBia(x.anh_bia, "anh-bia")
                + '<div class="card-body">'
                + '<h6>' + chu(x.ten_tap_chi) + '</h6>'
                + '<p class="mb-2">' + tenTrangThai(x.chu_ky_phat_hanh) + '<br>' + tien(x.gia_ban_le) + ' / số</p>'
                + '<a class="btn btn-sm btn-primary" href="chitiet.html?ma=' + x.ma_tap_chi + '">Xem và đặt báo</a>'
                + '</div></div></div>';
        });
        $("#danhSach").html(html || '<p class="col-12 text-muted">Không tìm thấy tạp chí nào.</p>');
        vePhanTrang(kq, LoadTapChi);
    });
}
