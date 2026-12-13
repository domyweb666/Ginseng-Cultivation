# v3（2026-12-12）：眼淚改成照原畫那滴淚的畫法，從眼眶的淚長大再滑下。其他同 v2。
# 妖怪鍋 v2（make_v2_scripts.py 產生）：在上一輪妖怪鍋版上加鍋子的小動畫，輸出名加 _v2。
# 妖怪鍋版（2026-12-12，make_monster_scripts.py 產生）：只換鍋子圖層、輸出名加「_妖怪鍋」，其他照原腳本。
"""金丹待機動畫：只用 Gemini 圖層的像素。
用法: python anim_jindan.py <場景圖層資料夾> <角色圖層資料夾> <原圖> <輸出資料夾> <石灶圖層資料夾>
場景（6 層）：0 背景、1 金光、2 鍋子（含湯、沒杓子）、3 灶口的火、4 石灶、5 蒸氣
角色（4 層）：1 角色（沒杓子、沒汗滴）、2 木杓、3 汗滴
石灶（3 層）：1 灶口的火、2 石灶。場景那次拆的石灶畫高一截、灶口也變大，對不齊原圖，所以火和石灶另外重拆一次
疊法：背景 → 金光（身後段）→ 角色 → 汗滴 → 金光（身前段）→ 鍋子 → 火 → 石灶 → 蒸氣 → 木杓 → 握杓的手
原圖只拿來判斷金光哪幾段在角色前面，畫面像素不用原圖。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

sdir, cdir, orig_path, out, kdir = sys.argv[1:6]
os.makedirs(out, exist_ok=True)
orig_img = Image.open(orig_path).convert("RGB")
W, H = orig_img.size  # 金丹定稿 1792x2240，座標都照這個量
orig = np.array(orig_img).astype(np.float32) / 255
FPS, LOOP = 24, 4.0  # 金丹是強裝鎮定，比築基（2 秒）慢一倍
N = int(FPS * LOOP)


def gem(d, i):
    p = os.path.join(d, f"layer_{i}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺 {p}")
    a = np.array(Image.open(p).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:4]
    return a


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def soft(a, grow, blur):
    m = cv2.dilate((a > 0.05).astype(np.uint8), disk(grow)).astype(np.float32)
    return cv2.GaussianBlur(m, (0, 0), blur)


bg = gem(sdir, 0)[..., :3] * 255
swirl, pot, steam = gem(sdir, 1), gem(sdir, 2), gem(sdir, 5)
MDIR = os.environ.get("MONSTER_DIR", os.path.join("妖怪鍋", "鍋子圖層"))  # 妖怪鍋：鍋子圖層換這裡的
pot = gem(MDIR, 2)
import sys as _sys
_sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "妖怪鍋成品", "工具"))
import monster_fx as mfx

# ===== 妖怪鍋 v2：鍋子的小動畫 =====
pot_closed = gem(os.path.join("妖怪鍋", "鍋子圖層_v2閉眼"), 2)  # Gemini 畫的閉眼關鍵格（其他地方跟 pot 一樣）
pot_plain = gem("gemini分層_場景", 2)  # 沒有臉的舊鍋，舌頭縮進去時墊在底下
TONGUE_ROOT = (1125.0, 1442.0)
_tm = mfx.soft_ellipse(H, W, (1112.0, 1466.0), 62.0, 44.0, 5.0)
_rgb = np.where(pot[..., 3:4] > 0, pot[..., :3] / np.maximum(pot[..., 3:4], 1e-3), 0)
_pink = ((_rgb[..., 0] > 0.55) & (_rgb[..., 0] - _rgb[..., 1] > 0.15) & (_rgb[..., 2] > 0.3) & (_tm > 0.3)).astype(np.uint8)
_pink = cv2.morphologyEx(_pink, cv2.MORPH_CLOSE, disk(5))
_n, _lab, _st, _ = cv2.connectedComponentsWithStats(_pink)
_pink = (_lab == 1 + int(np.argmax(_st[1:, cv2.CC_STAT_AREA]))).astype(np.uint8) if _n > 1 else _pink
_cn, _ = cv2.findContours(_pink, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
_pink = np.zeros_like(_pink)
cv2.drawContours(_pink, _cn, -1, 1, -1)
tongue_m = cv2.GaussianBlur(cv2.dilate(_pink, disk(11)).astype(np.float32), (0, 0), 1.5)  # 舌頭（粉紅色那塊＋一圈描邊）
TEARS = [((1049.0, 1664.0), 0.50), ((1543.0, 1655.0), 0.02)]  # v3：從眼眶那滴淚的位置冒出來（1792x2240）


def pot_v2(t):
    b = mfx.pulse(t, 0.30, 0.012, 0.03, 0.022)  # 一輪眨一次眼（約 0.15 秒閉著）
    p = pot * (1 - b) + pot_closed * b
    sy = 0.5 + 0.5 * (0.5 + 0.5 * math.cos(2 * math.pi * t))  # 舌頭慢慢縮到一半再吐出來
    moved = mfx.warp(p * tongue_m[..., None], TONGUE_ROOT, 0, 1.0, sy)
    return mfx.replace_region(p, pot_plain, tongue_m, moved)


def draw_tears(f, t):
    # v3：照原畫那滴淚的顏色和畫法（mfx.teardrop_painted）。先在眼眶那滴淚上長大，再拉長滑下鍋身、淡掉。
    for k, ((x, y), t0) in enumerate(TEARS):
        u = (t - t0) % 1.0
        if u > 0.45:
            continue
        if u < 0.12:  # 在眼眶那滴淚上慢慢長大
            g = mfx.smooth01(u / 0.12)
            mfx.teardrop_painted(f, x, y + 6 * g, 22 + 22 * g, 0.5 + 0.5 * g, 1.0, k)
            continue
        v = (u - 0.12) / 0.33
        a = 1 - max(0.0, (v - 0.65) / 0.35)
        mfx.teardrop_painted(f, x - 6 * v, y + 6 + 175 * v * v, 44 + 4 * v, a, 1.0 + 0.35 * v, k)

fire, stove = gem(kdir, 1), gem(kdir, 2)
char, ladle, drop = gem(cdir, 1), gem(cdir, 2), gem(cdir, 3)
# Gemini 角色層外圈有 1～2 像素半透明的暗邊，疊上背景像一圈霧，把很淡的那截收掉
char_a = np.clip((char[..., 3:4] - 0.2) / 0.8, 0, 1)
char = np.dstack([char[..., :3] / np.maximum(char[..., 3:4], 1e-3) * char_a, char_a]).astype(np.float32)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def over(dst, src):
    dst[...] = src[..., :3] * 255 + dst * (1 - src[..., 3:4])


def premul_over(top, base):
    return top + base * (1 - top[..., 3:4])


# 金光哪幾段在角色前面：看原圖在重疊處比較像「金光蓋角色」還是「角色蓋金光」
overlap = (swirl[..., 3] > 0.08) & (char[..., 3] > 0.5)
as_front = premul_over(swirl, char)[..., :3]
as_back = char[..., :3]
err_f = np.abs(orig - as_front).sum(-1)
err_b = np.abs(orig - as_back).sum(-1)
# Gemini 的角色層跟原圖有些微差，要明顯比較像金光才算前面，不然胸口會多一條
front_m = (overlap & (swirl[..., 3] > 0.25) & (err_f + 0.06 < err_b)).astype(np.uint8)
front_m = cv2.morphologyEx(front_m, cv2.MORPH_OPEN, disk(3))
front_m = cv2.morphologyEx(front_m, cv2.MORPH_CLOSE, disk(8))
front_w = cv2.GaussianBlur(cv2.dilate(front_m, disk(4)).astype(np.float32), (0, 0), 3)[..., None]
print("金光在前面的像素", int((front_w[..., 0] > 0.5).sum()))


def visible_in_orig(layer, under, grow=3):
    """layer 在原圖裡看得到的部分：原圖在這裡比較像 layer，不像底下那張。
    Gemini 會把被擋住的部分也補畫完整（石灶畫高一截、杓碗整個畫出湯面），疊上去會蓋掉別人，所以只留原圖看得到的。"""
    rgb = np.where(layer[..., 3:4] > 0, layer[..., :3] / np.maximum(layer[..., 3:4], 1e-3), 0)
    e_layer = np.abs(orig - rgb).sum(-1)
    e_under = np.abs(orig - under).sum(-1)
    m = ((layer[..., 3] > 0.5) & (e_layer < e_under)).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, disk(3))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, disk(6))
    # 只留大塊，零星雜點不要
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros_like(m)
    for k in range(1, n):
        if st[k, cv2.CC_STAT_AREA] > 1500:
            keep[lab == k] = 1
    a = cv2.GaussianBlur(cv2.dilate(keep, disk(grow)).astype(np.float32), (0, 0), 1.5)
    return layer * np.minimum(a, 1)[..., None]


# 靜止時（第 0 格不算呼吸）石灶、木杓底下是什麼
base = bg / 255
for L in (swirl * (1 - front_w), char, drop, swirl * front_w, pot, fire):
    base = L[..., :3] + base * (1 - L[..., 3:4])
stove = visible_in_orig(stove, base)
base = stove[..., :3] + base * (1 - stove[..., 3:4])
base = steam[..., :3] + base * (1 - steam[..., 3:4])
ladle = visible_in_orig(ladle, base)
print("石灶留下", int((stove[..., 3] > 0.5).sum()), "木杓留下", int((ladle[..., 3] > 0.5).sum()))

# 金光沿著圈流動：照繞角色的角度，亮的一截往前跑
SW_C, SW_A, SW_B = (640.0, 1200.0), 640.0, 230.0
theta = np.arctan2((yy - SW_C[1]) / SW_B, (xx - SW_C[0]) / SW_A).astype(np.float32)

# 握杓的手：從角色層切出來，疊在木杓上面
GRIP = (1190.0, 1130.0)
hand_r = ((xx - GRIP[0]) ** 2 + (yy - GRIP[1]) ** 2 < 82 ** 2).astype(np.float32)
hand_r = cv2.GaussianBlur(hand_r, (0, 0), 2)[..., None]
hand = char * hand_r

# 芽：不切開，改成連續變形。頭（含頭頂那圈黑線）完全不動，離頭越遠擺越多。
# 2026-12-10 第一版用一個圓把芽和頭切開分別動，圓比頭小一點，頭頂黑線跟著芽晃，多出第二條線，接縫還透出背景。
# 頭的圓是從角色層的膚色量出來的（膚色上緣半徑 339），外加 35 像素蓋住黑線。
HEAD_C, HEAD_FIXED = (693.0, 981.0), 339.0 + 35.0
head_d = np.sqrt((xx - HEAD_C[0]) ** 2 + (yy - HEAD_C[1]) ** 2)
sprout_w = (np.clip((head_d - HEAD_FIXED) / 110, 0, 1) * np.clip((800 - yy) / 60, 0, 1)).astype(np.float32)
sprout_w = sprout_w * sprout_w * (3 - 2 * sprout_w)  # 平滑起步，不會在交界折一下
STEM, FOOT = (628.0, 650.0), (640.0, 1974.0)

# 湯面：鍋口裡的橢圓，攪的時候湯和茶葉一起轉
SOUP_C, SOUP_A, SOUP_B = (1340.0, 1395.0), 330.0, 50.0
su, sv = (xx - SOUP_C[0]) / SOUP_A, (yy - SOUP_C[1]) / SOUP_B
soup_r2 = (su ** 2 + sv ** 2).astype(np.float32)
soup_in = cv2.GaussianBlur((soup_r2 < 0.92).astype(np.float32), (0, 0), 4)
soup_ang = np.arctan2(sv, su).astype(np.float32)
soup_rad = np.sqrt(soup_r2).astype(np.float32)

fire_rgb = np.where(fire[..., 3:4] > 0, fire[..., :3] / np.maximum(fire[..., 3:4], 1e-3), 0)
flame = (fire[..., 3] > 0.5) & (fire_rgb[..., 0] > 0.75) & (fire_rgb[..., 1] > 0.35)
fire_w = soft(flame.astype(np.float32), 6, 5)
steam_w = soft(steam[..., 3], 24, 14)
PENDANT = (545.0, 1485.0)
DROP_C = (454.0, 905.0)


def affine(img, pivot, rot_deg, sx, sy, tx, ty):
    px, py = pivot
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    m = np.array([[c * sx, -s * sy, 0], [s * sx, c * sy, 0]], np.float32)
    m[:, 2] = [px + tx - (m[0, 0] * px + m[0, 1] * py), py + ty - (m[1, 0] * px + m[1, 1] * py)]
    return cv2.warpAffine(img, m, (W, H), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)), m


def remap(img, mx, my):
    return cv2.remap(img, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


# ===================== 後製特效（2026-12-10） =====================
# 上面原本會動的東西都沒改，這節只加：光束一明一暗＋光塵、石燈籠燭火、藍水晶星芒、瀑布水流、紅果星芒。
# 全部用程式畫，不另外生圖。所有週期都是一輪（4 秒）的整數倍，最後一格接第一格不會跳。
# 手機上立繪只有 336 寬，是原圖的 0.19 倍，所以光點、星芒都畫得比看起來該有的大，顏色也要跟底下有對比。
fx_rng = np.random.default_rng(1210)


def bump(t, t0, half):
    """t0 前後 half 之內從 0 升到 1 再降回 0；跨一輪邊界也算得對"""
    d = (t - t0 + 0.5) % 1 - 0.5
    return math.cos(math.pi / 2 * d / half) ** 2 if abs(d) < half else 0.0


def paint(f, cx, cy, a, rgb):
    """把以 (cx, cy) 為中心的透明度小圖 a 用顏色 rgb 蓋上去，超出畫面的裁掉"""
    h, w_ = a.shape
    x0, y0 = int(round(cx)) - w_ // 2, int(round(cy)) - h // 2
    X0, Y0, X1, Y1 = max(x0, 0), max(y0, 0), min(x0 + w_, W), min(y0 + h, H)
    if X0 >= X1 or Y0 >= Y1:
        return
    aa = a[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0, None]
    f[Y0:Y1, X0:X1] = f[Y0:Y1, X0:X1] * (1 - aa) + np.asarray(rgb, np.float32) * aa


def blob(sigma, sub=(0.0, 0.0)):
    r = int(sigma * 3) + 2
    py, px = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    return np.exp(-((px - sub[0]) ** 2 + (py - sub[1]) ** 2) / (2 * sigma ** 2))


def star(arm, width, core):
    """四芒星（上下左右長、斜的短），柔邊；arm 是單邊長度"""
    r = int(arm) + 2
    py, px = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)

    def one(a, b, L, wd):
        k = np.clip(1 - np.abs(a) / L, 0, 1)
        return k ** 1.5 * np.exp(-(b / (wd * k + 0.8)) ** 2)

    d1, d2 = (px + py) / math.sqrt(2), (px - py) / math.sqrt(2)
    s = np.maximum.reduce([one(py, px, arm, width), one(px, py, arm, width),
                           one(d1, d2, arm * 0.42, width * 0.7), one(d2, d1, arm * 0.42, width * 0.7)])
    return np.clip(s + np.exp(-(px ** 2 + py ** 2) / (2 * core ** 2)), 0, 1)


# 1. 右上的光束：從畫面外右上方（BEAM_APEX）照下來的一束扇形，角度 -27°～-9°（0° 是正下方）
BEAM_APEX = (1660.0, -515.0)
BX0, BY0, BX1, BY1 = 1000, 0, 1792, 820
_by, _bx = yy[BY0:BY1, BX0:BX1], xx[BY0:BY1, BX0:BX1]
_phi = np.degrees(np.arctan2(_bx - BEAM_APEX[0], _by - BEAM_APEX[1]))
_sector = np.clip((_phi + 29) / 4, 0, 1) * np.clip((-7 - _phi) / 4, 0, 1)
_radial = np.clip((720 - _by) / 260, 0, 1)
_breg = bg[BY0:BY1, BX0:BX1]
# 光束裡一條一條比較亮的光：亮、顏色淡的地方
_rays = np.clip((_breg.mean(-1) - 170) / 60, 0, 1) * np.clip((90 - (_breg.max(-1) - _breg.min(-1))) / 60, 0, 1)
_rays = cv2.GaussianBlur(_rays.astype(np.float32), (0, 0), 6)
beam_w = (_sector * _radial * (0.35 + 0.65 * _rays)).astype(np.float32)[..., None]
BEAM_WARM = np.array([1.0, 0.93, 0.72], np.float32)

# 光塵：在光束裡隨機撒，每顆一輪（或半輪）裡淡入、順著光往下飄、淡出
dust = []
for k in range(20):
    y0_ = fx_rng.uniform(70, 560)
    ph_ = fx_rng.uniform(-24, -11)
    x0_ = BEAM_APEX[0] + (y0_ - BEAM_APEX[1]) * math.tan(math.radians(ph_))
    dust.append(dict(x=x0_, y=y0_, dir=math.radians(ph_), dist=fx_rng.uniform(90, 140),
                     sway=fx_rng.uniform(8, 16), sph=fx_rng.uniform(0, 6.28), phase=k / 20 + fx_rng.uniform(0, 0.04),
                     speed=1 if k % 3 else 2, size=fx_rng.uniform(0.9, 1.35)))

# 2. 石燈籠：窗格裡暖色的亮光（從背景量出來），中心 (1636, 994)
LX0, LY0, LX1, LY1 = 1595, 950, 1728, 1040
_lreg = bg[LY0:LY1, LX0:LX1]
_lwin = ((_lreg[..., 0] > 190) & (_lreg[..., 0] - _lreg[..., 2] > 35)) | (_lreg.mean(-1) > 225)
lan_w = cv2.GaussianBlur(cv2.dilate(_lwin.astype(np.uint8), disk(2)).astype(np.float32), (0, 0), 2)[..., None]
LAN_C = (1636.0, 994.0)
lan_halo = blob(58.0)

# 3. 藍水晶：主晶柱上半部出星芒，水晶周圍泛一圈藍光
CRYSTAL_STAR, CRYSTAL_C = (1390.0, 572.0), (1395.0, 625.0)
crystal_halo = blob(70.0)

# 4. 瀑布：只在落水那一塊（四邊形）裡、而且是水的顏色才動，捲動一條條直的白水紋
WF_POLY = np.array([[1332, 838], [1450, 832], [1437, 985], [1307, 985]], np.int32)
WX0, WY0, WX1, WY1 = 1290, 820, 1465, 1000
_wpoly = np.zeros((H, W), np.uint8)
cv2.fillPoly(_wpoly, [WF_POLY], 1)
_wpoly = cv2.GaussianBlur(cv2.erode(_wpoly, disk(3)).astype(np.float32), (0, 0), 4)[WY0:WY1, WX0:WX1]
_wreg = bg[WY0:WY1, WX0:WX1]
_water = (_wreg[..., 2] > _wreg[..., 0] + 5) | (_wreg.mean(-1) > 200)
_water = cv2.GaussianBlur(cv2.dilate(_water.astype(np.uint8), disk(2)).astype(np.float32), (0, 0), 3)
wf_w = (_wpoly * _water)[..., None]
WF_P = 160  # 水紋上下重複的長度；一輪往下捲 3 個 WF_P，每格剛好 5 像素
_noise = fx_rng.random((WF_P, WX1 - WX0)).astype(np.float32)
_tall = cv2.GaussianBlur(np.vstack([_noise] * 3), (0, 0), sigmaX=5, sigmaY=22)[WF_P:2 * WF_P]
wf_tex = np.clip((_tall - _tall.mean()) / _tall.std() * 0.85, -1, 1)
_wrows = np.arange(WY1 - WY0)

# 5. 紅果星芒（六境共用）：最上面那顆紅果原本的白色高光上出一個白星芒，跟著芽一起擺
# 座標是第 0 格量的，第 0 格芽已經偏了一點，下面換回不擺時的位置
_b0 = (608.0, 330.0)
_sa0 = math.radians(2.5 * math.sin(-1.2))
_c, _s = math.cos(-_sa0), math.sin(-_sa0)
BERRY = (STEM[0] + _c * (_b0[0] - STEM[0]) - _s * (_b0[1] - STEM[1]),
         STEM[1] + _s * (_b0[0] - STEM[0]) + _c * (_b0[1] - STEM[1]))

FX_BERRY_T, FX_CRYSTAL_T = 18 / N, 66 / N  # 紅果在汗滴還沒滑之前閃；水晶錯開到後半輪


def fx_background(f, t):
    """背景上的特效，在角色、鍋子疊上去之前畫"""
    w = 2 * math.pi
    # 瀑布：白水紋往下捲，水紋之間略深一點，才看得出在流
    off = int(round(3 * WF_P * t))
    tex = wf_tex[(_wrows - off) % WF_P][..., None]
    reg = f[WY0:WY1, WX0:WX1]
    al = np.clip(tex, 0, 1) * 0.7 * wf_w
    ad = np.clip(-tex, 0, 1) * 0.4 * wf_w
    reg[...] = reg * (1 - al) + np.array([238, 248, 255], np.float32) * al
    reg[...] = reg * (1 - ad) + np.array([92, 148, 200], np.float32) * ad
    # 光束一明一暗：暗的時候壓低一點，亮的時候疊暖白光
    pl = 0.5 - 0.5 * math.cos(w * t)
    reg = f[BY0:BY1, BX0:BX1]
    reg *= 1 - 0.16 * beam_w * (1 - pl)
    reg += (255 - reg) * 0.4 * beam_w * pl * BEAM_WARM
    # 光塵：金色柔邊光點，中間偏白
    for d in dust:
        p = (d["phase"] + d["speed"] * t) % 1
        a = math.sin(math.pi * p) ** 1.5 * (0.8 + 0.2 * math.sin(w * 3 * p + d["sph"]))
        if a < 0.02:
            continue
        cx = d["x"] + math.sin(d["dir"]) * d["dist"] * p + d["sway"] * math.sin(w * 1.5 * p + d["sph"])
        cy = d["y"] + math.cos(d["dir"]) * d["dist"] * p
        s = d["size"]
        paint(f, cx, cy, blob(20 * s) * (0.6 * a), (255, 184, 60))
        paint(f, cx, cy, np.clip(blob(8 * s) * 1.6, 0, 1) * a, (255, 232, 150))
    # 石燈籠燭火：窗格亮度一閃一閃，亮的時候外面泛一圈橘光
    fl = float(np.clip(0.55 + 0.25 * math.sin(w * 3 * t + 0.3) + 0.15 * math.sin(w * 7 * t + 1.3) + 0.1 * math.sin(w * 13 * t + 2.1), 0, 1))
    reg = f[LY0:LY1, LX0:LX1]
    dim = lan_w * (1 - fl) * 0.9
    reg[...] = reg * (1 - dim) + reg * np.array([0.78, 0.6, 0.42], np.float32) * dim
    reg += (255 - reg) * lan_w * (fl * 0.3) * np.array([1.0, 0.9, 0.6], np.float32)
    h = lan_halo * (0.75 * fl)
    paint(f, *LAN_C, h, (255, 170, 70))
    # 藍水晶：一輪閃一次，先泛藍光再出星芒
    e = bump(t, FX_CRYSTAL_T, 0.09)
    if e > 0:
        paint(f, *CRYSTAL_C, crystal_halo * (0.55 * e), (90, 180, 255))
        paint(f, *CRYSTAL_STAR, star(150 * (0.45 + 0.55 * e), 13, 15) * (0.85 * e), (80, 165, 255))
        paint(f, *CRYSTAL_STAR, star(115 * (0.45 + 0.55 * e), 6, 10) * e, (255, 255, 255))


def fx_berry(f, t, sa, bodypt):
    """紅果星芒，所有東西疊完再畫，跟著芽和呼吸走"""
    e = bump(t, FX_BERRY_T, 0.08)
    if e <= 0:
        return
    c, s = math.cos(sa), math.sin(sa)
    rx, ry = BERRY[0] - STEM[0], BERRY[1] - STEM[1]
    px, py = bodypt((STEM[0] + c * rx - s * ry, STEM[1] + s * rx + c * ry))
    paint(f, px, py, blob(30.0) * (0.6 * e), (255, 240, 235))
    paint(f, px, py, star(115 * (0.45 + 0.55 * e), 11, 13) * e, (255, 255, 255))


def frame_at(i):
    t, w = i / N, 2 * math.pi
    f = bg.copy()
    fx_background(f, t)
    # 呼吸：以腳底為軸，上下撐一點點
    br = math.sin(w * t)
    sx, sy = 1 + 0.003 * br, 1 + 0.006 * br

    def bodymove(img):
        return affine(img, FOOT, 0, sx, sy, 0, 0)[0]

    def bodypt(p):
        return FOOT[0] + (p[0] - FOOT[0]) * sx, FOOT[1] + (p[1] - FOOT[1]) * sy

    # 金光：亮的兩截沿圈跑一圈，整體再輕輕閃
    wave = 0.5 + 0.5 * np.cos(2 * theta - w * 2 * t)
    # 只調透明度、不調顏色，金光才不會變淡發白；暗的那截也留七成
    gain = (0.7 + 0.3 * wave * (0.9 + 0.1 * math.sin(w * 4 * t)))[..., None]
    sw = swirl * gain
    over(f, sw * (1 - front_w))
    # 角色＋芽晚半拍擺
    sa = math.radians(2.5 * math.sin(w * 2 * t - 1.2))
    rx, ry = xx - STEM[0], yy - STEM[1]
    sdx = ((math.cos(sa) - 1) * rx - math.sin(sa) * ry) * sprout_w
    sdy = (math.sin(sa) * rx + (math.cos(sa) - 1) * ry) * sprout_w
    over(f, bodymove(remap(char, xx - sdx, yy - sdy)))
    # 汗滴：一輪裡滑下來一次，滑到底淡掉，再在原位淡入
    ph = t
    if ph < 0.45:
        dy, da = 0.0, 1.0
    elif ph < 0.75:
        k = (ph - 0.45) / 0.3
        dy, da = 34 * k * k, 1.0 - max(0.0, (k - 0.6) / 0.4)
    elif ph < 0.85:
        dy, da = 34.0, 0.0
    else:
        dy, da = 0.0, (ph - 0.85) / 0.15
    d = affine(drop, DROP_C, 0, 1 - 0.06 * min(dy / 34, 1), 1 + 0.12 * min(dy / 34, 1), 0, dy)[0] * da
    over(f, bodymove(d))
    over(f, bodymove(sw * front_w))
    # 墜子發光一明一暗（疊亮，不蓋東西）
    px, py = bodypt(PENDANT)
    glow = np.exp(-((xx - px) ** 2 + (yy - py) ** 2) / (2 * 38.0 ** 2)) * (0.18 + 0.22 * (0.5 + 0.5 * math.sin(w * 2 * t + 0.5)))
    f[...] = f + (255 - f) * glow[..., None] * np.array([1.0, 0.85, 0.45], np.float32)
    # 鍋子：湯面跟著杓子來回轉，越靠中間轉越多
    stir = math.sin(w * 2 * t)
    twist = 0.22 * stir * (1 - np.clip(soup_rad, 0, 1)) ** 1.5 * soup_in
    ang = soup_ang - twist
    mx = np.where(soup_in > 0, SOUP_C[0] + np.cos(ang) * soup_rad * SOUP_A, xx)
    my = np.where(soup_in > 0, SOUP_C[1] + np.sin(ang) * soup_rad * SOUP_B, yy)
    rip = soup_in * 1.6 * np.sin(soup_rad * 18 - w * 3 * t)
    over(f, remap(pot_v2(t), mx + rip, my))
    draw_tears(f, t)
    # 火在灶口裡扭，石灶擋在前面
    fdx = fire_w * (3 * np.sin(yy / 9 + w * 6 * t) + 1.5 * np.sin(xx / 13 + w * 8 * t))
    fdy = fire_w * (4 * np.sin(xx / 11 - w * 6 * t) + 2.5 * np.cos(yy / 7 + w * 10 * t))
    over(f, remap(fire, xx + fdx, yy + fdy))
    over(f, stove)
    # 蒸氣慢慢翻
    sdx = steam_w * (5 * np.sin(yy / 38 + w * 2 * t) + 3 * np.sin(xx / 55 - w * 1 * t))
    sdy = steam_w * (6 * np.sin(xx / 47 + yy / 60 + w * 2 * t) + 4 * np.sin(yy / 30 + w * 3 * t) - 3)
    over(f, remap(steam, xx + sdx, yy + sdy))
    # 木杓：以握的地方為軸來回擺，杓碗在湯裡劃，再疊回握杓的手
    gx, gy = bodypt(GRIP)
    lad = affine(ladle, GRIP, -3.2 * stir, 1, 1, gx - GRIP[0], gy - GRIP[1])[0]
    over(f, lad)
    over(f, bodymove(hand))
    fx_berry(f, t, sa, bodypt)
    return np.clip(f, 0, 255).astype(np.uint8)


# 特效檢查格：第 0 格、紅果閃（18）、光束最亮（48）、水晶閃（66）、燭火暗的時候（80）
CHECK = (0, 18, 48, 66, 80)
os.makedirs(os.path.join(out, "檢查格_妖怪鍋_v3"), exist_ok=True)


def save_checks(get):
    smalls = []
    for i in CHECK:
        fr = get(i)
        Image.fromarray(fr).save(os.path.join(out, "檢查格_妖怪鍋_v3", f"特效_第{i:02d}格.png"))
        smalls.append(Image.fromarray(fr).resize((336, 420), Image.LANCZOS))
    # 手機大小的四格總覽（紅果閃、光束亮、水晶閃、燭火暗）
    sheet = Image.new("RGB", (336 * 4 + 30, 420), (255, 255, 255))
    for k, im in enumerate(smalls[1:]):
        sheet.paste(im, (k * 346, 0))
    sheet.save(os.path.join(out, "檢查格_妖怪鍋_v3", "特效_手機大小四格.png"))
    # 接縫檢查：一輪最後一格之後的那格要跟第 0 格一樣
    diff = np.abs(get(N).astype(int) - get(0).astype(int)).max()
    print("第 N 格跟第 0 格最大差", diff)


if len(sys.argv) > 6 and sys.argv[6] == "--check":  # 只出檢查格，不出影片（調特效用）
    save_checks(frame_at)
    raise SystemExit(0)

mp4 = os.path.join(out, "金丹_待機預覽_特效_妖怪鍋_v3.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
frames = []
for i in range(N):
    fr = frame_at(i)
    frames.append(fr.tobytes())


def stored(i):  # 第 N 格另外算一次，拿來比接縫
    return frame_at(N) if i == N else np.frombuffer(frames[i], np.uint8).reshape(H, W, 3)


save_checks(stored)
for _ in range(2):  # 一輪 4 秒，重複 2 輪共 8 秒
    for b in frames:
        proc.stdin.write(b)
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, "金丹_待機預覽_特效_妖怪鍋_v3_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
# 前後對照：左邊加特效前、右邊加特效後，手機大小
old_gif = os.path.join(out, "金丹_待機預覽_特效_妖怪鍋_v2_336x420.gif")
if os.path.exists(old_gif):
    r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", old_gif, "-i", gif, "-filter_complex",
                        "[0:v][1:v]hstack=inputs=2,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a",
                        "-loop", "0", os.path.join(out, "金丹_前後對照_妖怪鍋_v3_336x420.gif")])
    if r.returncode != 0:
        raise SystemExit("前後對照 gif 失敗")
print("ok")
