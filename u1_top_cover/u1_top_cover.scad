// Snapmaker U1 用 トップカバー（自作・パラメトリック）
// 構成: 正面 = 造形フレーム / 左右・背面・天面 = PPシート
// 造形部品は「角」と「クリップ」だけにしてフィラメントを節約する。
//
// 使い方:
//   part = "assembly" で組立プレビュー。
//   part に部品名を入れて STL を出力（部品名は下の part 一覧）。
//   openscad -D 'part="corner_top_L"' -o corner_top_L.stl u1_top_cover.scad

/* [出力する部品] */
// assembly / corner_top_L / corner_top_R / corner_bot_L / corner_bot_R /
// clip_edge / clip_bottom / post_L / post_R /
// bar_top_L / bar_top_R / bar_bot_L / bar_bot_R
part = "assembly";

/* [外形寸法 mm] ※初期値は公式トップカバー 424×510×307。実機の実測で置き換えること */
W = 424;   // 幅 (X)
D = 510;   // 奥行き (Y, 正面が Y=0)
H = 307;   // 高さ (Z)

/* [PPシート] */
t   = 3.0;  // シート厚
clr = 0.4;  // 溝のすき間（シート厚 + clr が溝幅）

/* [造形部品] */
w   = 2.0;  // 外皮の厚さ（シート外面〜部品外面）
g   = 4.0;  // 角でシート同士を離す距離（部品の内外をつなぐ肉になる）
bf  = 2.5;  // 下側クリップ・下側コーナーの床厚
c   = 18;   // コーナー・クリップの断面サイズ
L   = 30;   // クリップの長さ
clip_pitch = 150; // クリップの最大間隔

/* [正面フレーム] */
fd  = 20;   // フレーム奥行き
fw  = 22;   // フレーム幅（柱・梁）
sd  = 10;   // シートの差し込み深さ
lap = 30;   // 梁中央の重ね継ぎ長さ
mag_d = 6.2; // 磁石穴径（6×3mm 磁石想定）
mag_h = 3.2; // 磁石穴深さ
scr_d = 3.4; // M3 通し穴
scr_p = 2.6; // M3 下穴（タッピング）
scr_hd = 6.5; // 皿/頭用座ぐり径
scr_hh = 3.0; // 座ぐり深さ

$fn = 32;

s  = t + clr;      // 溝幅
e  = 0.5;          // 溝のシート端方向の逃げ
yf = fd - sd;      // 側面・天面シートの前端 Y

// ---------- シート寸法（切り出し寸法） ----------
side_y = (D - w - s - g) - yf;
side_z = (H - w - s - g) - bf;
top_x  = W - 2 * (w + s + g);
top_y  = side_y;
back_x = top_x;
back_z = side_z;
door_m = 3;
door_x = W - 2 * door_m;
door_z = H - 2 * door_m;

echo(str("PPシート 側面 x2: ", side_y, " x ", side_z, " mm"));
echo(str("PPシート 天面 x1: ", top_x, " x ", top_y, " mm"));
echo(str("PPシート 背面 x1: ", back_x, " x ", back_z, " mm"));
echo(str("（任意）扉シート x1: ", door_x, " x ", door_z, " mm"));

module box(x0, x1, y0, y1, z0, z1) {
    translate([x0, y0, z0]) cube([x1 - x0, y1 - y0, z1 - z0]);
}

// シートの入る溝（全シート分）
module cuts() {
    // 左側面
    box(w, w + s, yf - e, D - w - s - g + e, bf, H - w - s - g + e);
    // 右側面
    box(W - w - s, W - w, yf - e, D - w - s - g + e, bf, H - w - s - g + e);
    // 天面
    box(w + s + g - e, W - w - s - g + e, yf - e, D - w - s - g + e, H - w - s, H - w);
    // 背面
    box(w + s + g - e, W - w - s - g + e, D - w - s, D - w, bf, H - w - s - g + e);
}

// ---------- 角・クリップ ----------
module corner_top(right = false) {
    x0 = right ? W - c : 0;
    difference() { box(x0, x0 + c, D - c, D, H - c, H); cuts(); }
}
module corner_bot(right = false) {
    x0 = right ? W - c : 0;
    difference() { box(x0, x0 + c, D - c, D, 0, c); cuts(); }
}
// クリップは断面プロファイルを押し出して作る（u: 外面1からの距離, v: 外面2からの距離）
// 縁クリップ: 天面の左右縁・背面側の縁・背面の縦縁 すべて同じ断面
module clip_edge_2d() {
    difference() {
        square([c, c]);
        translate([w, w + s + g - e]) square([s, c]);
        translate([w + s + g - e, w]) square([c, s]);
    }
}
// 下側クリップ: 側面・背面の下縁 共通（床 bf の上にシートが載る）
module clip_bottom_2d() {
    difference() {
        square([c, c]);
        translate([w, bf]) square([s, c]);
    }
}
module clip_edge()   { linear_extrude(L) clip_edge_2d(); }
module clip_bottom() { linear_extrude(L) clip_bottom_2d(); }

// origin + u*U + v*V + n*N に配置
module place(o, U, V, N) {
    multmatrix([[U[0], V[0], N[0], o[0]],
                [U[1], V[1], N[1], o[1]],
                [U[2], V[2], N[2], o[2]],
                [0, 0, 0, 1]]) children();
}

// ---------- 正面フレーム ----------
module frame_body() {
    difference() {
        box(0, W, 0, fd, 0, H);
        box(fw, W - fw, -1, fd + 1, fw, H - fw);
    }
}

function mag_post_z() = [H * 0.2, H * 0.5, H * 0.8];
function mag_bar_x()  = [W * 0.25, W * 0.75];

module frame_holes() {
    // 磁石穴（正面側）
    for (z = mag_post_z()) for (x = [fw / 2, W - fw / 2])
        translate([x, -0.01, z]) rotate([-90, 0, 0]) cylinder(d = mag_d, h = mag_h);
    for (x = mag_bar_x()) for (z = [fw / 2, H - fw / 2])
        translate([x, -0.01, z]) rotate([-90, 0, 0]) cylinder(d = mag_d, h = mag_h);

    // 柱 → 梁 のネジ（X方向、柱の外側から）
    for (zc = [fw / 2, H - fw / 2]) for (dz = [-5, 5]) {
        z = zc + dz;
        // 左
        translate([-1, 5, z]) rotate([0, 90, 0]) cylinder(d = scr_d, h = fw + 1.01);
        translate([-1, 5, z]) rotate([0, 90, 0]) cylinder(d = scr_hd, h = scr_hh + 1);
        translate([fw, 5, z]) rotate([0, 90, 0]) cylinder(d = scr_p, h = 15);
        // 右
        translate([W - fw - 0.01, 5, z]) rotate([0, 90, 0]) cylinder(d = scr_d, h = fw + 1.01);
        translate([W - scr_hh, 5, z]) rotate([0, 90, 0]) cylinder(d = scr_hd, h = scr_hh + 1);
        translate([W - fw - 15, 5, z]) rotate([0, 90, 0]) cylinder(d = scr_p, h = 15);
    }

    // 梁中央の重ね継ぎネジ（Y方向、正面から）
    for (zc = [fw / 2 - 4, H - fw / 2 - 4]) for (dx = [-lap / 4, lap / 4]) {
        x = W / 2 + dx;
        translate([x, -1, zc]) rotate([-90, 0, 0]) cylinder(d = scr_d, h = fd / 2 + 1.01);
        translate([x, -1, zc]) rotate([-90, 0, 0]) cylinder(d = scr_hd, h = scr_hh + 1);
        translate([x, fd / 2, zc]) rotate([-90, 0, 0]) cylinder(d = scr_p, h = fd / 2 - 1.5);
    }
}

module frame_piece(name) {
    zb = (name == "bar_top_L" || name == "bar_top_R") ? H - fw : 0;
    difference() {
        intersection() {
            frame_body();
            if (name == "post_L") box(0, fw, -1, fd + 1, -1, H + 1);
            else if (name == "post_R") box(W - fw, W, -1, fd + 1, -1, H + 1);
            else if (name == "bar_top_L" || name == "bar_bot_L")
                union() {
                    box(fw, W / 2 - lap / 2, -1, fd + 1, zb, zb + fw);
                    box(W / 2 - lap / 2 - 0.01, W / 2 + lap / 2, -1, fd / 2, zb, zb + fw);
                }
            else
                union() {
                    box(W / 2 + lap / 2, W - fw, -1, fd + 1, zb, zb + fw);
                    box(W / 2 - lap / 2, W / 2 + lap / 2 + 0.01, fd / 2, fd + 1, zb, zb + fw);
                }
        }
        cuts();
        frame_holes();
    }
}

// ---------- 配置 ----------
function clip_pos(a0, a1) =
    let (n = max(1, ceil((a1 - a0) / clip_pitch)))
    [for (i = [0 : n - 1]) a0 + (a1 - a0) * (i + 0.5) / n - L / 2];

module all_printed() {
    for (p = ["post_L", "post_R", "bar_top_L", "bar_top_R", "bar_bot_L", "bar_bot_R"])
        frame_piece(p);
    corner_top(false); corner_top(true);
    corner_bot(false); corner_bot(true);

    for (y = clip_pos(fd, D - c)) {
        place([0, y, H], [1, 0, 0], [0, 0, -1], [0, 1, 0]) clip_edge();   // 天面 左縁
        place([W, y, H], [-1, 0, 0], [0, 0, -1], [0, 1, 0]) clip_edge();  // 天面 右縁
        place([0, y, 0], [1, 0, 0], [0, 0, 1], [0, 1, 0]) clip_bottom();  // 左 下縁
        place([W, y, 0], [-1, 0, 0], [0, 0, 1], [0, 1, 0]) clip_bottom(); // 右 下縁
    }
    for (x = clip_pos(c, W - c)) {
        place([x, D, H], [0, -1, 0], [0, 0, -1], [1, 0, 0]) clip_edge();  // 天面 背面側縁
        place([x, D, 0], [0, -1, 0], [0, 0, 1], [1, 0, 0]) clip_bottom(); // 背面 下縁
    }
    for (z = clip_pos(c, H - c)) {
        place([0, D, z], [1, 0, 0], [0, -1, 0], [0, 0, 1]) clip_edge();   // 背面 左縦縁
        place([W, D, z], [-1, 0, 0], [0, -1, 0], [0, 0, 1]) clip_edge();  // 背面 右縦縁
    }
}

function count_edge_clips() =
    2 * len(clip_pos(fd, D - c)) + len(clip_pos(c, W - c)) + 2 * len(clip_pos(c, H - c));
function count_bottom_clips() = 2 * len(clip_pos(fd, D - c)) + len(clip_pos(c, W - c));
echo(str("clip_edge 必要数: ", count_edge_clips()));
echo(str("clip_bottom 必要数: ", count_bottom_clips()));

module sheets() {
    color("white", 0.35) {
        box(w + clr / 2, w + clr / 2 + t, yf, yf + side_y, bf, bf + side_z);
        box(W - w - clr / 2 - t, W - w - clr / 2, yf, yf + side_y, bf, bf + side_z);
        box(w + s + g, w + s + g + top_x, yf, yf + top_y, H - w - clr / 2 - t, H - w - clr / 2);
        box(w + s + g, w + s + g + back_x, D - w - clr / 2 - t, D - w - clr / 2, bf, bf + back_z);
    }
}

// ---------- 出力 ----------
// 印刷向きに置き直す（最小座標を原点へ）
module at_origin(x0, y0, z0) { translate([-x0, -y0, -z0]) children(); }
if (part == "assembly") {
    color("orange") all_printed();
    sheets();
}
else if (part == "corner_top_L") at_origin(0, D - c, H - c) corner_top(false);
else if (part == "corner_top_R") at_origin(W - c, D - c, H - c) corner_top(true);
else if (part == "corner_bot_L") at_origin(0, D - c, 0) corner_bot(false);
else if (part == "corner_bot_R") at_origin(W - c, D - c, 0) corner_bot(true);
else if (part == "clip_edge")    clip_edge();
else if (part == "clip_bottom")  clip_bottom();
else {
    // 正面フレーム: Y=0（正面）を Z=0 に
    multmatrix([[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0], [0, 0, 0, 1]])
        frame_piece(part);
}
