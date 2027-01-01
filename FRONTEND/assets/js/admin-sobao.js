// Quản lý số báo: thêm, sửa, xoá, phát hành, chốt danh sách, lập lệnh in
kiemTraQuyen(["Admin", "BienTapVien"]);

$(document).ready(function () {
    // Lấy danh sách tạp chí cho ô lọc và ô chọn trong hộp nhập
    goiApi("POST", "/api-bientapvien/tapchi/search", { page_size: 0 }, function (kq) {
        doSelect("#locTapChi", kq.data, "ma_tap_chi", "ten_tap_chi");
        doSelect("[name=ma_tap_chi]", kq.data, "ma_tap_chi", "ten_tap_chi");
    });
    LoadSoBao(1);
    $("#btnTim").click(function () { LoadSoBao(1); });
    $("#btnThem").click(ThemMoi);
    $("#formNhap").submit(Luu);
});

function LoadSoBao(trang) {
    var timKiem = {
        page_index: trang, page_size: 10,
        tu_khoa: $("#tuKhoa").val(),
        ma_tap_chi: $("#locTapChi").val(),
        trang_thai: $("#locTrangThai").val()
    };
    goiApi("POST", "/api-bientapvien/sobao/search", timKiem, function (kq) {
        var html = "";
        $.each(kq.data, function (i, x) {
            html += "<tr><td>" + x.ma_so_bao + "</td>"
                + "<td>" + chu(x.ten_tap_chi) + "</td>"
                + "<td>" + chu(x.ten_so_bao) + "</td>"
                + "<td>" + ngay(x.ngay_phat_hanh) + "</td>"
                + "<td>" + chu(x.mo_ta) + "</td>"
                + "<td>" + nhan(x.trang_thai) + "</td>"
                + "<td>" + CacNut(x) + "</td></tr>";
        });
        ghiBang("#danhSach", html);
        vePhanTrang(kq, LoadSoBao);
    });
}

// Số báo ở bước nào thì chỉ hiện nút của bước tiếp theo
function CacNut(x) {
    var ma = "'" + x.ma_so_bao + "'";
    var nut = "";
    if (x.trang_thai == "Nhap")           // backend chỉ cho sửa, xoá khi còn là bản nháp
        nut = "<button class='btn btn-sm btn-warning' onclick=\"Sua(" + ma + ")\">Sửa</button> "
            + "<button class='btn btn-sm btn-danger' onclick=\"Xoa(" + ma + ")\">Xoá</button> "
            + "<button class='btn btn-sm btn-success' onclick=\"PhatHanh(" + ma + ")\">Phát hành</button>";
    if (x.trang_thai == "DaPhatHanh")
        nut = "<button class='btn btn-sm btn-primary' onclick=\"ChotDanhSach(" + ma + ")\">Chốt danh sách</button>";
    if (x.trang_thai == "DaChotDanhSach")
        nut = "<button class='btn btn-sm btn-info' onclick=\"LapLenhIn(" + ma + ")\">Lập lệnh in</button>";
    return nut;
}

function ThemMoi() {
    $("#formNhap")[0].reset();
    $("[name=ma_so_bao]").val("");
    $("[name=ma_tap_chi]").prop("disabled", false);
    $("#tieuDe").text("Thêm số báo");
    $("#hopNhap").modal("show");
}

function Sua(ma) {
    goiApi("GET", "/api-bientapvien/sobao/get-by-id/" + ma, null, function (x) {
        doForm("#formNhap", x);
        $("[name=ma_tap_chi]").prop("disabled", true);     // số báo đã tạo thì không đổi sang tạp chí khác
        $("#tieuDe").text("Sửa số báo " + ma);
        $("#hopNhap").modal("show");
    });
}

function Luu(e) {
    e.preventDefault();
    var x = layForm("#formNhap");
    var api = x.ma_so_bao ? "update-so-bao" : "create-so-bao";
    goiApi("POST", "/api-bientapvien/sobao/" + api, x, function () {
        $("#hopNhap").modal("hide");
        thongBao("Đã lưu số báo.");
        LoadSoBao(trangHienTai);
    });
}

function Xoa(ma) {
    if (!confirm("Xoá số báo " + ma + "?")) return;
    goiApi("POST", "/api-bientapvien/sobao/delete", { ma_so_bao: ma }, function (kq) {
        thongBao(kq.message);
        LoadSoBao(trangHienTai);
    });
}

function PhatHanh(ma) {
    if (!confirm("Phát hành số báo " + ma + "? Độc giả sẽ thấy số báo này.")) return;
    goiApi("POST", "/api-bientapvien/sobao/phat-hanh", { ma_so_bao: ma }, function () {
        thongBao("Đã phát hành số báo " + ma);
        LoadSoBao(trangHienTai);
    });
}

// Backend lấy các đăng ký còn hiệu lực vào ngày phát hành và tạo cho mỗi đăng ký 1 phiếu giao
function ChotDanhSach(ma) {
    if (!confirm("Chốt danh sách nhận báo của " + ma + "?")) return;
    goiApi("POST", "/api-bientapvien/sobao/chot-danh-sach", { ma_so_bao: ma }, function (x) {
        thongBao("Đã chốt danh sách, tạo " + x.so_phieu_giao + " phiếu giao.");
        LoadSoBao(trangHienTai);
    });
}

function LapLenhIn(ma) {
    if (!confirm("Lập lệnh in cho số báo " + ma + "?")) return;
    goiApi("POST", "/api-bientapvien/lenhin/create-lenh-in", { ma_so_bao: ma }, function (x) {
        alert("Đã lập lệnh in " + x.ma_lenh_in + ", đề xuất in " + x.so_luong_de_xuat + " bản.");
        location.href = "admin-lenhin.html";
    });
}
