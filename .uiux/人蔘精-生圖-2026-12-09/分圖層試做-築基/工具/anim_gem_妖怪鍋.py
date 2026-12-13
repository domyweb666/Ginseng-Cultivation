"""妖怪鍋版（2026-12-12）：鍋子換成會咬人的妖怪鍋，其他層、動作、後製特效全部照 anim_gem.py。
用法: python anim_gem_妖怪鍋.py gemini分層_兩耳 圖層 . ../第二輪-修改後/1築基_兩耳.png 妖怪鍋/拆層_1
第 5 個參數的資料夾：layer_0 = 妖怪鍋本體（鍋身、下顎牙、舌頭、口水、嘴裡；嘴裡被上顎蓋住的地方也畫了），layer_1 = 上顎（眼睛、上排牙）。
上顎以後左邊的鉸鏈為軸一開一合（咬合），嘴裡只露在上顎下緣以下。

以下是原本 anim_gem.py 的說明：
用 Gemini 分圖層做待機動畫。
用法: python anim_gem.py <Gemini 圖層資料夾> <本機圖層資料夾> <輸出資料夾> [原圖]
6 層（有 layer_5）：背景 → 鍋子 → 火 → 火堆石頭 → 蒸氣 → 角色，全部用 Gemini 像素。
5 層（舊）：背景 → 鍋子 → 原圖的前景火堆（火＋石頭）→ 蒸氣 → 角色。
角色層再切成身體、芽、驚嘆號。
本機圖層只拿來當「芽」「驚嘆號」的位置範圍，像素全部是 Gemini 的。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

gdir, ldir, out = sys.argv[1:4]
# 第 4 個參數：原圖。2026-12-09 改成兩耳版後要指給新檔；沒給就用舊定稿。
orig_path = sys.argv[4] if len(sys.argv) > 4 else os.path.join(ldir, "..", "..", "第二輪-修改後", "1築基.png")
# 6 層版多拆一層「擋在鍋底前面的火堆石頭」，就不用再借原圖像素做前景。
SIX = os.path.exists(os.path.join(gdir, "layer_5.png"))
MDIR = sys.argv[5]  # 妖怪鍋圖層
os.makedirs(out, exist_ok=True)
FPS, LOOP = 24, 2.0
N = int(FPS * LOOP)
W, H = 1122, 1402  # 跟原圖一樣，所有座標沿用


def gem(i):
    p = os.path.join(gdir, f"layer_{i}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺 {p}")
    a = np.array(Image.open(p).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:4]
    return a


def local_alpha(name):
    p = os.path.join(ldir, f"{name}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺 {p}")
    return np.array(Image.open(p))[..., 3].astype(np.float32) / 255


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


bg = gem(0)[..., :3] * 255
if SIX:
    pot, fire, stones, steam, char = gem(1), gem(2), gem(3), gem(4), gem(5)
    _g = gdir
    gdir = MDIR
    pot, jaw = gem(0), gem(1)  # 妖怪鍋：本體換掉舊鍋子，上顎另外一層
    gdir = _g
else:
    pot, fire, steam, char = gem(1), gem(2), gem(3), gem(4)

# 角色切三塊：芽、驚嘆號用本機範圍（外擴一點）去裁 Gemini 的角色層
def region(name, grow):
    m = cv2.dilate((local_alpha(name) > 0.05).astype(np.uint8), disk(grow)).astype(np.float32)
    return cv2.GaussianBlur(m, (0, 0), 1.5)[..., None]

sprout_r = region("角色_芽", 8)
bang_r = region("角色_驚嘆號", 10)
sprout = char * sprout_r
bang = char * bang_r * (1 - sprout_r)
body = char * (1 - sprout_r) * (1 - bang_r)

yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def soft(a, grow, blur):
    m = cv2.dilate((a > 0.05).astype(np.uint8), disk(grow)).astype(np.float32)
    return cv2.GaussianBlur(m, (0, 0), blur)


if SIX:
    # 6 層版：火、石頭都是 Gemini 拆好的層，照原圖前後疊：鍋子 → 火 → 石頭。
    fire_w = soft(fire[..., 3], 10, 6)
else:
    # 前景：原圖裡擋在鍋底前面的火和火堆石頭。Gemini 把石頭放進背景、火只剩一條，
    # 鍋底整個露出來很怪，所以這片改用原圖像素疊在鍋子上面（角色身後那圈不拿，避免挖洞痕跡）。
    orig = np.array(Image.open(orig_path).convert("RGB")).astype(np.float32) / 255
    if orig.shape[:2] != (H, W):
        raise SystemExit("原圖尺寸不是 1122x1402")
    local_pot = local_alpha("鍋子") > 0.5
    local_fire = local_alpha("火") > 0.3
    char_zone = cv2.dilate((local_alpha("角色_身體") + local_alpha("角色_芽") > 0.02).astype(np.uint8), disk(12)).astype(bool)
    front_m = (((pot[..., 3] > 0.5) & ~local_pot & (yy > 560)) | local_fire) & ~char_zone
    front_m = cv2.morphologyEx(front_m.astype(np.uint8), cv2.MORPH_OPEN, disk(2))
    front_a = np.clip(cv2.GaussianBlur(front_m.astype(np.float32), (0, 0), 1.5) * 1.2, 0, 1)[..., None]
    front = np.dstack([orig * front_a, front_a]).astype(np.float32)
    fire_w = soft(local_fire.astype(np.float32), 10, 6)
steam_w = soft(steam[..., 3], 24, 14)
pot_ys = np.where(pot[..., 3].max(1) > 0.5)[0]
POT_BOTTOM = float(pot_ys.max())
pot_up = np.clip((POT_BOTTOM - yy) / (POT_BOTTOM - pot_ys.min()), 0, 1).astype(np.float32)
rgb_p = np.where(pot[..., 3:4] > 0, pot[..., :3] / np.maximum(pot[..., 3:4], 1e-3), 0) * 255
soup = ((yy < 520) & (pot[..., 3] > 0.5) & (rgb_p[..., 0] > 170) & (rgb_p[..., 1] > 130) & (rgb_p[..., 0] - rgb_p[..., 2] > 60)).astype(np.uint8)
# 6 層版：Gemini 把湯後面的蒸氣補完整，蒸氣層又疊在鍋子上，金黃色的湯會被蓋掉。
# 原圖是湯在前、蒸氣在後，所以湯這塊在蒸氣之後再疊一次。
soup_front = pot * cv2.GaussianBlur(cv2.dilate(cv2.morphologyEx(soup, cv2.MORPH_OPEN, disk(2)), disk(3)).astype(np.float32), (0, 0), 1.5)[..., None]
soup = cv2.GaussianBlur(cv2.morphologyEx(soup, cv2.MORPH_OPEN, disk(2)).astype(np.float32), (0, 0), 4)


# ===================== 妖怪鍋：上顎咬合 =====================
HINGE = (168.0, 448.0)  # 上顎後左邊的鉸鏈（1122x1402 座標）
# 嘴裡：上顎「現在這個角度」的下緣以上要藏起來（不然上顎一合，嘴裡那片紅色會從上顎上面冒出來）
_ja = jaw[..., 3] > 0.5
_cols = np.where(_ja.any(0))[0]
_low = np.full(W, -1)
for _x in _cols:
    _low[_x] = np.where(_ja[:, _x])[0].max()
above0 = ((yy <= _low[None, :]) & (_low[None, :] >= 0)).astype(np.float32)
above0 = cv2.GaussianBlur(above0, (0, 0), 1.0)
mouth_in = pot * above0[..., None]  # 本體裡被上顎蓋住的那片嘴裡
pot_rest = pot * (1 - above0[..., None])


BITE_OPEN = -3.5
def smooth01(u):
    u = min(1.0, max(0.0, u))
    return u * u * (3 - 2 * u)


def bite_angle(t):
    """一輪咬兩口。正的是往下合（畫面順時針）。0 度是原畫的張嘴角度。"""
    p = (t * 2) % 1.0
    OPEN, SHUT = BITE_OPEN, 12.0
    if p < 0.45:
        return OPEN * smooth01(p / 0.45)
    if p < 0.56:
        u = (p - 0.45) / 0.11
        return OPEN + (SHUT - OPEN) * u * u
    if p < 0.66:
        return SHUT - 1.5 * math.sin(math.pi * (p - 0.56) / 0.10)
    return SHUT * (1 - smooth01((p - 0.66) / 0.34))


def affine(img, pivot, rot_deg, sx, sy, tx, ty):
    px, py = pivot
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    m = np.array([[c * sx, -s * sy, 0], [s * sx, c * sy, 0]], np.float32)
    m[:, 2] = [px + tx - (m[0, 0] * px + m[0, 1] * py), py + ty - (m[1, 0] * px + m[1, 1] * py)]
    return cv2.warpAffine(img, m, (W, H), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def remap(img, dx, dy):
    return cv2.remap(img, (xx + dx).astype(np.float32), (yy + dy).astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def over(dst, src):
    dst[...] = src[..., :3] * 255 + dst * (1 - src[..., 3:4])


# ===================== 後製特效（2026-12-10） =====================
# 原本會動的東西都沒改，只在下面加五個特效，每個都以一輪（t 從 0 到 1）為週期，頭尾接得起來。
# 全部用程式畫或拿背景層原本的像素去動，不叫任何要花錢的 API。
# 要關掉特效：環境變數 FX=0。備份的無特效版在 工具/anim_gem_無特效.py。
FX = os.environ.get("FX", "1") != "0"
rng = np.random.default_rng(20261210)


def paint(dst, cx, cy, rad, color, a, feather=3.0):
    """柔邊實心圓，用一般覆蓋（不用疊亮），淺色背景上也看得到。"""
    if a <= 0.003 or rad <= 0.3:
        return
    e = rad + feather + 1
    x0, x1 = max(0, int(cx - e)), min(W, int(cx + e) + 2)
    y0, y1 = max(0, int(cy - e)), min(H, int(cy + e) + 2)
    if x0 >= x1 or y0 >= y1:
        return
    d = np.hypot(xx[y0:y1, x0:x1] - cx, yy[y0:y1, x0:x1] - cy)
    m = (np.clip((rad - d) / feather + 0.5, 0, 1) * a)[..., None]
    win = dst[y0:y1, x0:x1]
    win[...] = win * (1 - m) + np.array(color, np.float32) * m


def ease_out(u):
    return 1 - (1 - u) ** 2


# --- 1. 雲：只在天空那塊往右飄。兩份錯開半輪交叉淡入淡出，往右滑 CLOUD_S 像素，接頭無縫。
CLOUD_S = 44.0
CLOUD_K = 3.0  # 交叉淡入淡出的快慢：越大，每份雲完整露出的時間越長、換手越快
CY0, CY1, CX0 = 0, 320, 430
_b = bg[CY0:CY1, CX0:]
_r, _bl = _b[..., 0], _b[..., 2]
_ridge = np.interp(np.arange(CX0, W), [0, 560, 650, 730, 820, 870, 950, 1017, 1100, 1122],
                   [300, 300, 300, 270, 232, 252, 200, 176, 205, 205])  # 遠山稜線，稜線以下不動
_yc = yy[CY0:CY1, CX0:]
_zone = ((_yc < _ridge[None, :] - 4) & (_bl > 215) & (_bl >= _r) & (_bl >= _b[..., 1])).astype(np.uint8)
_zone = cv2.morphologyEx(_zone, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
_n, _lab = cv2.connectedComponents(_zone)
_keep = np.zeros_like(_zone)
for _k in range(1, _n):  # 只留連到右邊大片天空的那塊，樹葉縫裡的小塊天空不動
    _m = _lab == _k
    if _m.sum() > 2000 and _m[:, 560 - CX0:].any():
        _keep |= _m.astype(np.uint8)
_zone = cv2.morphologyEx(_keep, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
sky_zone = cv2.GaussianBlur(_zone.astype(np.float32), (0, 0), 1.2)[..., None]
_inner = cv2.erode(_zone, np.ones((13, 13), np.uint8))  # 雲離天空邊緣（樹葉、山）至少 6 像素，才不會把葉子一起拖走
_ca = (np.clip((_r - 200) / 30, 0, 1) * np.clip((50 - (_bl - _r)) / 25, 0, 1) * _inner
       * np.clip((_ridge[None, :] - 18 - _yc) / 20, 0, 1) * np.clip((np.arange(CX0, W)[None, :] - CX0 - 40) / 60, 0, 1))
cloud_a = cv2.GaussianBlur(_ca.astype(np.float32), (0, 0), 1.0)
sky_plate = cv2.inpaint(np.clip(_b, 0, 255).astype(np.uint8), cv2.dilate((_ca > 0.05).astype(np.uint8), np.ones((9, 9), np.uint8)),
                        9, cv2.INPAINT_TELEA).astype(np.float32)  # 雲拿掉後的天空
cloud_rgba = np.dstack([_b * cloud_a[..., None], cloud_a]).astype(np.float32)


def _shift(img, dx):
    m = np.float32([[1, 0, dx], [0, 1, 0]])
    return cv2.warpAffine(img, m, (img.shape[1], img.shape[0]), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def fx_clouds(frame, t):
    out = np.zeros_like(sky_plate)
    for ph in (t, (t + 0.5) % 1.0):
        c = _shift(cloud_rgba, CLOUD_S * ph)
        wgt = min(1.0, max(0.0, 0.5 + CLOUD_K * (0.25 - abs(ph - 0.5))))  # 兩份的權重加起來永遠是 1
        out += wgt * (c[..., :3] + sky_plate * (1 - c[..., 3:4]))
    reg = frame[CY0:CY1, CX0:]
    reg[...] = reg * (1 - sky_zone) + out * sky_zone


# --- 2. 瀑布：只在瀑布的水裡讓一團團水紋往下捲。紋路是上下接得起來的雜訊，一輪剛好捲 WATER_K 圈。
WATER_P, WATER_K = 128, 2
_wb = np.zeros((H, W), bool)
_wb[325:445, 895:1005] = True
_wb[445:505, 835:1010] = True
_R, _G, _B = bg[..., 0], bg[..., 1], bg[..., 2]
_wm = (_wb & (_B > 205) & (_B - _R > -8) & ((_R + _G + _B) / 3 > 170)).astype(np.uint8)
_wm = cv2.morphologyEx(cv2.morphologyEx(_wm, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
WY0, WY1, WX0, WX1 = 320, 510, 830, 1015
water_m = cv2.GaussianBlur(_wm.astype(np.float32), (0, 0), 1.5)[WY0:WY1, WX0:WX1, None]
_noise = rng.standard_normal((WATER_P, WX1 - WX0)).astype(np.float32)
_noise = cv2.GaussianBlur(np.vstack([_noise] * 3), (0, 0), sigmaX=3.0, sigmaY=8.0)[WATER_P:2 * WATER_P]  # 疊三份再模糊，上下才接得起來
water_tex = np.tanh(1.4 * _noise / _noise.std())
_wrows = np.arange(WY1 - WY0)


def fx_water(frame, t):
    off = int(round(WATER_K * WATER_P * t))  # 每格往下移整數像素，一輪剛好移整數圈
    T = water_tex[(_wrows - off) % WATER_P][..., None]
    reg = frame[WY0:WY1, WX0:WX1]
    white = np.array([250, 253, 255], np.float32)
    deep = np.array([88, 146, 214], np.float32)
    lit = reg + (white - reg) * (0.6 * np.clip(T, 0, 1))
    shade = reg + (deep - reg) * (0.55 * np.clip(-T, 0, 1))
    new = np.where(T > 0, lit, shade)
    reg[...] = reg * (1 - water_m) + new * water_m


# --- 3. 火星：從灶火上緣往上竄、往外飄一點、一閃一閃很快熄掉。
# 小小的亮黃白芯＋很窄的橘紅外圈，沿飛的方向拉成短短一小截（拖影長約 2～3 倍芯寬）。
# 一半從火焰尖端往上竄（飛不高就熄，不會停在鍋身正面），一半從左邊的火往左上飄，貼著鍋子左側外緣。
_fa = fire[..., 3]
_fire_top = {}
for _x in range(60, 481, 4):
    _col = np.where(_fa[:, _x - 2:_x + 3].max(1) > 0.5)[0]
    if len(_col):
        _fire_top[_x] = int(_col.min())
_fxs = np.array(sorted(_fire_top))
SPARKS = []
for _k in range(12):
    if _k < 7:  # 火焰尖端往上竄，左半往左、右半往右偏一點
        _x = float(rng.choice(_fxs[(_fxs >= 120) & (_fxs <= 470)]))
        vx = (-1 if _x < 290 else 1) * rng.uniform(10, 35)
        rise = rng.uniform(70, 115)
    else:  # 左邊的火往左上飄，沿鍋子左側外緣
        _x = float(rng.choice(_fxs[_fxs <= 120]))
        vx = -rng.uniform(40, 75)
        rise = rng.uniform(130, 190)
    SPARKS.append(dict(x=_x, y=_fire_top[int(_x)] - rng.uniform(8, 22), m=int(rng.choice([3, 4])), ph=rng.uniform(0, 1),
                       vx=vx, rise=rise, sway=rng.uniform(3, 7), f=rng.uniform(1.5, 3), fl=rng.uniform(0, 6.28),
                       rc=rng.uniform(6.0, 7.0)))
SPARK_ON = 0.55  # 每個週期只亮前 55%，其他時間不在畫面上，數量看起來才稀


def paint_streak(dst, p0, p1, rad, color, a, feather=1.5):
    """柔邊短棒（膠囊形）：p0 是頭，p1 是拖影尾端，尾端漸淡。"""
    if a <= 0.003:
        return
    e = rad + feather + 1
    x0, x1 = max(0, int(min(p0[0], p1[0]) - e)), min(W, int(max(p0[0], p1[0]) + e) + 2)
    y0, y1 = max(0, int(min(p0[1], p1[1]) - e)), min(H, int(max(p0[1], p1[1]) + e) + 2)
    if x0 >= x1 or y0 >= y1:
        return
    X, Y = xx[y0:y1, x0:x1] - p0[0], yy[y0:y1, x0:x1] - p0[1]
    vx, vy = p1[0] - p0[0], p1[1] - p0[1]
    L2 = max(vx * vx + vy * vy, 1e-6)
    h = np.clip((X * vx + Y * vy) / L2, 0, 1)
    d = np.hypot(X - vx * h, Y - vy * h)
    m = (np.clip((rad * (1 - 0.45 * h) - d) / feather + 0.5, 0, 1) * a * (1 - 0.6 * h))[..., None]
    win = dst[y0:y1, x0:x1]
    win[...] = win * (1 - m) + np.array(color, np.float32) * m


def _spark_pos(s, u):
    return (s["x"] + s["vx"] * u + s["sway"] * math.sin(2 * math.pi * s["f"] * u + s["fl"]),
            s["y"] - s["rise"] * ease_out(u))


def fx_sparks(frame, t):
    for s in SPARKS:
        c = (t * s["m"] + s["ph"]) % 1.0  # 一輪整數次
        if c >= SPARK_ON:
            continue
        u = c / SPARK_ON
        hx, hy = _spark_pos(s, u)
        px, py = _spark_pos(s, max(0.0, u - 0.06))
        dx, dy = hx - px, hy - py
        n = math.hypot(dx, dy) or 1.0
        rc = s["rc"] * (1 - 0.4 * u)
        tail = 2.5 * 2 * rc  # 拖影長度約 2.5 倍芯寬
        p1 = (hx - dx / n * tail, hy - dy / n * tail)
        flick = 0.6 + 0.4 * (0.5 + 0.5 * math.sin(2 * math.pi * 7 * u + s["fl"]))  # 很快的閃
        a = min(1.0, u / 0.08) * (1 - u ** 3) * flick
        paint_streak(frame, (hx, hy), p1, rc + 3.5, (242 - 50 * u, 88 - 40 * u, 18), a)  # 窄窄的橘紅外圈
        paint_streak(frame, (hx, hy), p1, rc, (255, 240 - 30 * u, 160 - 70 * u), a)  # 亮黃白芯


# --- 4. 腳下的土：一輪 4 步，落地那下（t = 0、1/4、2/4、3/4）從腳邊冒兩三小團塵土，往後下方散開、長大、變淡。
# 顏色和紋理直接取背景層裡原本畫的那串塵土雲裡面（不含咖啡色描邊）的一小塊像素，柔邊、不描邊，下緣只加很淡的暖褐陰影。
DUST_LIFE = 0.8  # 秒
_tex = bg[975:1035, 320:400].copy()  # 背景那串塵土雲最上面那團的內部，奶油米色帶淡橘筆觸
DUST = []
for _k in range(4):
    nb = 3 if _k % 2 == 0 else 2
    DUST.append(dict(t0=_k / 4, x=758 + rng.uniform(-8, 8), y=1300 + rng.uniform(-5, 5),
                     blobs=[(rng.uniform(45, 70) * (0.8 + 0.5 * j), rng.uniform(-14, 4) + 8 * j, rng.uniform(33, 38) + 6 * j)
                            for j in range(nb)]))  # (往後距離, 往下距離, 最後半徑)
DUST_SHADE = np.array([200, 150, 100], np.float32)


def fx_dust(frame, t):
    for d in DUST:
        age = ((t - d["t0"]) % 1.0) * LOOP
        if age >= DUST_LIFE:
            continue
        u = age / DUST_LIFE
        e = ease_out(u)
        a = min(1.0, u / 0.08) * (1 - u ** 1.8)
        for bx, by, br in d["blobs"]:
            cx, cy, r = d["x"] - bx * e, d["y"] + by * e, br * (0.5 + 0.6 * e)
            ex = r + 10
            x0, x1, y0, y1 = max(0, int(cx - ex)), min(W, int(cx + ex) + 2), max(0, int(cy - ex)), min(H, int(cy + ex) + 2)
            X, Y = xx[y0:y1, x0:x1], yy[y0:y1, x0:x1]
            dist = np.hypot(X - cx, Y - cy)
            m = np.clip((r - dist) / (0.4 * r), 0, 1) * 0.95 * a  # 很柔的邊
            tex = cv2.resize(_tex, (x1 - x0, y1 - y0), interpolation=cv2.INTER_LINEAR)
            g = np.clip((Y - cy) / r, 0, 1)[..., None] * 0.35  # 下半邊淡淡的暖褐陰影
            col = tex * (1 - g) + DUST_SHADE * g
            win = frame[y0:y1, x0:x1]
            win[...] = win * (1 - m[..., None]) + col * m[..., None]


# --- 5. 紅果閃一下（六境共用）：一輪一次，最上面那顆紅果的高光上冒一個白色星芒，跟著芽一起動。
GLINT_AT, GLINT_LEN = 0.625, 0.2  # 0.625 是芽擺到最邊、動作最慢那下
GLINT_P = (745.0, 491.0)  # 最上面那顆紅果的高光，角色層靜止時的位置（不是動畫第 0 格的位置，第 0 格已經壓扁、芽已經擺過去）


def aff_pt(p, pivot, rot_deg, sx, sy, tx, ty):
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    dx, dy = p[0] - pivot[0], p[1] - pivot[1]
    return (c * sx * dx - s * sy * dy + pivot[0] + tx, s * sx * dx + c * sy * dy + pivot[1] + ty)


def fx_glint(frame, t, sprout_rot, tilt, sx, sy, lift):
    u = (t - GLINT_AT) / GLINT_LEN + 0.5
    if not 0 < u < 1:
        return
    env = math.sin(math.pi * u) ** 1.5
    cx, cy = aff_pt(aff_pt(GLINT_P, STEM, sprout_rot, 1, 1, 0, 0), FOOT, tilt, sx, sy, 0, lift)
    L, wd = 60 * env, 4.5
    e = int(L + 12)
    x0, x1, y0, y1 = int(cx) - e, int(cx) + e + 1, int(cy) - e, int(cy) + e + 1
    ang = math.radians(15 * u)
    dx, dy = xx[y0:y1, x0:x1] - cx, yy[y0:y1, x0:x1] - cy
    rx, ry = dx * math.cos(ang) + dy * math.sin(ang), -dx * math.sin(ang) + dy * math.cos(ang)
    arm = lambda a_, b_, l_: np.clip(1.6 * np.exp(-(a_ / wd) ** 2), 0, 1) * np.clip(1 - np.abs(b_) / max(l_, 1e-3), 0, 1) ** 0.7
    d45 = 0.7071
    star = np.maximum.reduce([arm(rx, ry, L), arm(ry, rx, L), 0.8 * arm((rx + ry) * d45, (rx - ry) * d45, L * 0.45),
                              0.8 * arm((rx - ry) * d45, (rx + ry) * d45, L * 0.45)])
    core = np.clip((14 * env - np.hypot(dx, dy)) / 2 + 0.5, 0, 1)
    m = np.clip(np.maximum(star, core) * min(1.0, env * 1.6), 0, 1)[..., None]
    win = frame[y0:y1, x0:x1]
    paint(frame, cx, cy, 20 * env, (255, 246, 230), 0.25 * env, 8)  # 一圈淡淡的暖白暈
    win[...] = win * (1 - m) + np.array([255, 255, 255], np.float32) * m


# 上顎往上張時，原本被上顎前半蓋住、本體又沒畫到嘴裡的那條縫，會露出後面的蒸氣和天空。
# 先墊一塊嘴裡的暗紅色：上顎下緣從「原畫角度」掃到「張最大」時掃過的那片，只在嘴的高度、上顎前端以內。
_mi_rgb = np.where(mouth_in[..., 3:4] > 0.5, mouth_in[..., :3] / np.maximum(mouth_in[..., 3:4], 1e-3), np.nan)
_red = (_mi_rgb[..., 0] > _mi_rgb[..., 1] + 0.1)
THROAT = np.nanmedian(_mi_rgb[_red], axis=0) * 0.8
# 墊底範圍：嘴的整個開口（鉸鏈到上顎前端、上顎張最大時的下緣到鍋口），手量的多邊形，畫在本體後面，
# 所以本體有畫嘴裡的地方照舊，只有本體沒畫到的縫（上排牙後面）才看得到這塊。上顎下緣以上一樣藏起來。
_poly = np.array([[168, 452], [190, 340], [470, 336], [480, 420], [505, 478], [168, 486]], np.int32)
_wedge = np.zeros((H, W), np.uint8)
cv2.fillPoly(_wedge, [_poly], 1)
# 多邊形右邊收在上顎前端內側（x 470～505），上顎外面照舊是蒸氣和天空
_wedge = cv2.GaussianBlur(_wedge.astype(np.float32), (0, 0), 2.0)
throat_back = np.dstack([THROAT[None, None, :] * _wedge[..., None], _wedge]).astype(np.float32)
print("嘴裡墊底色", (THROAT * 255).astype(int), "面積", int((_wedge > 0.5).sum()))


FOOT, STEM = (780.0, 1330.0), (745.0, 700.0)
frames = []
for i in range(N):
    t, w = i / N, 2 * math.pi
    frame = bg.copy()
    if FX:  # 後製特效：背景裡的雲和瀑布
        fx_clouds(frame, t)
        fx_water(frame, t)
    # 鍋子：鍋底不動，越往上抖得越多、往上鼓，湯面冒泡
    beat = math.sin(w * 8 * t)
    kick = max(0.0, math.sin(w * 8 * t + 0.6)) ** 2
    pdx = pot_up * 2.2 * beat + soup * 2.5 * np.sin(xx / 21 + w * 6 * t)
    pdy = -pot_up * (POT_BOTTOM - yy) * 0.022 * kick + soup * 3.0 * np.sin(xx / 17 - w * 8 * t)
    ang = bite_angle(t)
    _ab0 = remap(np.dstack([affine(np.dstack([above0] * 4), HINGE, ang, 1, 1, 0, 0)[..., 3]] * 4), -pdx, -pdy)[..., 3]
    over(frame, remap(throat_back, -pdx, -pdy) * (1 - _ab0[..., None]))
    over(frame, remap(pot_rest, -pdx, -pdy))
    _ab = affine(np.dstack([above0] * 4), HINGE, ang, 1, 1, 0, 0)[..., 3]
    _ab = remap(np.dstack([_ab] * 4), -pdx, -pdy)[..., 3]
    over(frame, remap(mouth_in, -pdx, -pdy) * (1 - _ab[..., None]))
    # 火原地扭；石頭擋在鍋底和火前面不動（5 層版改用原圖的火＋石頭當前景）
    fdx = fire_w * (4 * np.sin(yy / 9 + w * 6 * t) + 2 * np.sin(xx / 13 + w * 8 * t))
    fdy = fire_w * (5 * np.sin(xx / 11 - w * 6 * t) + 3 * np.cos(yy / 7 + w * 10 * t))
    if SIX:
        over(frame, remap(fire, fdx, fdy))
        over(frame, stones)
    else:
        over(frame, remap(front, fdx, fdy))
    if FX:  # 後製特效：火星疊在火和石頭上面、蒸氣下面
        fx_sparks(frame, t)
    # 蒸氣：自己翻，跟著鍋口鼓一下
    sdx = steam_w * (5 * np.sin(yy / 38 + w * 2 * t) + 3 * np.sin(xx / 55 - w * 1 * t))
    sdy = steam_w * (6 * np.sin(xx / 47 + yy / 60 + w * 2 * t) + 4 * np.sin(yy / 30 + w * 3 * t)) + 4 * kick
    over(frame, remap(steam, sdx, sdy) * (1 - _wedge[..., None]))  # 妖怪鍋：嘴裡不要有蒸氣（上顎一張開會露出一片白）
    if SIX:
        over(frame, remap(soup_front, -pdx, -pdy))
    # 上顎：跟著鍋子一起抖，再繞鉸鏈開合
    over(frame, remap(affine(jaw, HINGE, ang, 1, 1, 0, 0), -pdx, -pdy))
    if FX:  # 後製特效：腳下的土在角色後面
        fx_dust(frame, t)
    # 角色：一輪跑 4 步，彈起、落地壓扁、尾巴甩、芽晚半拍擺、驚嘆號跳
    hop = abs(math.sin(math.pi * ((t * 4) % 1.0)))
    lift, squash = -14 * hop, 1 - hop
    sx, sy = 1 + 0.035 * squash ** 3, 1 - 0.04 * squash ** 3 + 0.015 * hop
    tilt = 2.2 * math.sin(w * 2 * t)
    b = affine(body, FOOT, tilt, sx, sy, 0, lift)
    tail = (np.clip((yy - 1000) / 300, 0, 1) ** 1.5 * 10 * math.sin(w * 4 * t - 0.8)).astype(np.float32)
    b = remap(b, -tail, 0)
    s1 = affine(affine(sprout, STEM, 6 * math.sin(w * 4 * t - 1.6), 1, 1, 0, 0), FOOT, tilt, sx, sy, 0, lift)
    pop = 1 + 0.12 * max(0.0, math.sin(w * 4 * t))
    over(frame, b)
    over(frame, s1)
    over(frame, affine(bang, (930, 600), 0, pop, pop, 0, lift * 0.6))
    if FX:  # 後製特效：紅果閃一下，用跟芽一樣的轉法算位置
        fx_glint(frame, t, 6 * math.sin(w * 4 * t - 1.6), tilt, sx, sy, lift)
    frames.append(np.clip(frame, 0, 255).astype(np.uint8))

NAME = "築基_待機預覽_特效_妖怪鍋" if FX else "築基_待機預覽_無特效_妖怪鍋"
mp4 = os.path.join(out, NAME + ".mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
for _ in range(4):
    for f in frames:
        proc.stdin.write(f.tobytes())
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, NAME + "_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
print("ok")

if FX:
    # 前後對照：左邊是加特效前的 gif，右邊是新的，左右並排
    old_gif = os.path.join(out, "築基_待機預覽_特效_336x420.gif")
    if os.path.exists(old_gif):
        cmp_gif = os.path.join(out, "築基_前後對照_妖怪鍋_336x420.gif")
        r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", old_gif, "-i", gif, "-filter_complex",
                            "[0]format=rgb24[a0];[1]format=rgb24[a1];[a0][a1]hstack=inputs=2,split[a][b];[a]palettegen=max_colors=220[p];[b][p]paletteuse=dither=sierra2_4a",
                            "-loop", "0", cmp_gif])
        if r.returncode != 0:
            raise SystemExit("對照 gif 失敗")
    # 檢查格：全尺寸幾張，加一張手機大小（336x420）的四格總覽
    chk = os.path.join(out, "檢查格_妖怪鍋")
    os.makedirs(chk, exist_ok=True)
    for k in (0, 6, 11, 14, 30, 47):
        Image.fromarray(frames[k]).save(os.path.join(chk, f"全尺寸_第{k:02d}格.png"))
    tiles = [Image.fromarray(frames[k]).resize((336, 420), Image.LANCZOS) for k in (6, 18, 30, 42)]
    sheet = Image.new("RGB", (672, 840))
    for j, im in enumerate(tiles):
        sheet.paste(im, ((j % 2) * 336, (j // 2) * 420))
    sheet.save(os.path.join(chk, "手機大小_四格總覽_第06_18_30_42格.png"))
    print("對照與檢查格 ok")
