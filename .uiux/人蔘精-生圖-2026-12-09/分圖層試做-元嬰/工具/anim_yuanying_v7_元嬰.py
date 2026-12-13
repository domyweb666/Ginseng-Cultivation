# 元嬰 v7「人蔘根踹飛鍋蓋」（2026-12-12）：照多米對 v6 的三點回饋改
#   1. 踹的是人蔘根（根尾分出根鬚），不是人腳  2. 人蔘精放大（頭寬約 27%）  3. 鍋蓋被踹飛、歪斜、跟鍋口有空隙，每踹一下往上彈、翻一下再落回
"""元嬰 v7 待機動畫。
用法: python anim_yuanying_v7_元嬰.py <分圖層試做-元嬰資料夾> [快看]
圖層：
  v6-下踹/拆層_場景/  0 乾淨背景、1 塵土、2 碎石、3 小元嬰、4 飄的花瓣（構圖 B 的背景就是照這張畫的，直接沿用）
  v7/拆層/            人蔘精、鍋蓋、鍋身（build_v7_layers_元嬰.py 用已知背景去背拆的，座標是構圖 B 的原圖座標）
放大做法：構圖 B 的人蔘精頭寬約 16.8%，鍋子偏大。這裡把人蔘精放大 1.6 倍、鍋子群（鍋身、鍋蓋、塵土、碎石）縮成 0.72 倍，
  兩邊都以「根鬚踹在鍋蓋右緣那點」對齊，所以踹的位置不會跑掉。
疊法（由下往上）：背景 → 瀑布 → 落櫻 → 速度線 → 地上衝擊波紋 → 塵土 → 塵土往外噴 → 後半圈金星 → 鍋身 → 鍋蓋
  → 碎石 → 人蔘精 → 前半圈金星 → 金線 → 小元嬰 → 花瓣 → 紅果閃
"""
import sys, os, math, subprocess, json
import numpy as np, cv2
from PIL import Image

base_dir = sys.argv[1]
QUICK = len(sys.argv) > 2 and sys.argv[2] == "快看"
out = base_dir
CHK = os.path.join(out, "檢查格_v7")
os.makedirs(CHK, exist_ok=True)
FPS, LOOP = 24, 3.0
N = int(FPS * LOOP)


def gem(p):
    a = np.array(Image.open(p).convert("RGBA")).astype(np.float32) / 255
    alpha = np.clip((a[..., 3:4] - 0.2) / 0.8, 0, 1)  # Gemini 圖層外圈半透明暗邊收掉
    return np.dstack([a[..., :3] * alpha, alpha]).astype(np.float32)


def mine(p):
    """自己拆的層：直色 RGBA → premultiplied。"""
    a = np.array(Image.open(p).convert("RGBA")).astype(np.float32) / 255
    return np.dstack([a[..., :3] * a[..., 3:4], a[..., 3:4]]).astype(np.float32)


S_DIR = os.path.join(base_dir, "v6-下踹", "拆層_場景")
L_DIR = os.path.join(base_dir, "v7", "拆層")
bg = np.array(Image.open(os.path.join(S_DIR, "layer_0.png")).convert("RGB")).astype(np.float32)
H, W = bg.shape[:2]
dust0, debris0, mini0, petals = [gem(os.path.join(S_DIR, f"layer_{i}.png")) for i in (1, 2, 3, 4)]
hero, lid, pot = [mine(os.path.join(L_DIR, n + ".png")) for n in ("人蔘精", "鍋蓋", "鍋身")]
MEAS = json.load(open(os.path.join(L_DIR, "_量測.json"), encoding="utf-8"))
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def smoothstep(e0, e1, x):
    u = min(max((x - e0) / (e1 - e0), 0.0), 1.0)
    return u * u * (3 - 2 * u)


def remap(img, mx, my):
    return cv2.remap(img, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def aff(img, m):
    return cv2.warpAffine(img, m.astype(np.float32), (W, H), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def rot_scale(center, rot_deg=0.0, sx=1.0, sy=1.0, tx=0.0, ty=0.0):
    """以 center 為中心縮放、旋轉（正值＝順時針，影像座標 y 朝下），再平移。回傳 2x3。"""
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    m = np.array([[c * sx, -s * sy, 0], [s * sx, c * sy, 0]], np.float64)
    m[:, 2] = [center[0] + tx - (m[0, 0] * center[0] + m[0, 1] * center[1]),
               center[1] + ty - (m[1, 0] * center[0] + m[1, 1] * center[1])]
    return m


def compose(a, b):
    """先 b 再 a。"""
    A = np.vstack([a, [0, 0, 1]])
    B = np.vstack([b, [0, 0, 1]])
    return (A @ B)[:2]


def apply(m, p):
    return np.array([m[0, 0] * p[0] + m[0, 1] * p[1] + m[0, 2], m[1, 0] * p[0] + m[1, 1] * p[1] + m[1, 2]])


def warp(img, center, rot_deg=0.0, sx=1.0, sy=1.0, tx=0.0, ty=0.0):
    h_, w_ = img.shape[:2]
    return cv2.warpAffine(img, rot_scale(center, rot_deg, sx, sy, tx, ty).astype(np.float32), (w_, h_),
                          flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def over(dst, s):
    dst[...] = s[..., :3] * 255 + dst * (1 - s[..., 3:4])


def over_at(dst, s, box):
    x0, y0, x1, y1 = box
    d = dst[y0:y1, x0:x1]
    d[...] = s[..., :3] * 255 + d * (1 - s[..., 3:4])


def paste_clip(f, img, x0, y0):
    h_, w_ = img.shape[:2]
    x1, y1 = x0 + w_, y0 + h_
    if x1 <= 0 or y1 <= 0 or x0 >= W or y0 >= H:
        return
    cx0, cy0 = max(0, -x0), max(0, -y0)
    cx1, cy1 = w_ - max(0, x1 - W), h_ - max(0, y1 - H)
    over_at(f, img[cy0:cy1, cx0:cx1], (x0 + cx0, y0 + cy0, x0 + cx1, y0 + cy1))


# ───────── 構圖：放大人蔘精、縮鍋子，用踹點對齊（座標：構圖 B 原圖 1817x2272）─────────
S_HERO, S_POT = 1.56, 0.75
KICK_B = np.array([770.0, 1180.0])      # 構圖 B 裡根鬚抓在鍋蓋右緣那點
KICK_NEW = np.array([565.0, 1530.0])    # 放大後這點在畫面上的位置
POT_BASE_B = np.array([653.0, 2069.0])  # 構圖 B 的鍋底中間（v6 是 650,2062，幾乎一樣）
LID_PIVOT_B = np.array([262.0, 1440.0])  # 鍋蓋左下緣（靠在鍋口左邊那點），鍋蓋繞這裡翻
LID_REST = -6.0                          # 平常再多翹 6 度（右邊往上），整片歪約 21 度
M_LID_REST = rot_scale(LID_PIVOT_B, LID_REST)
kick_rest = apply(M_LID_REST, KICK_B)
POT_BASE = KICK_NEW - S_POT * (kick_rest - POT_BASE_B)  # 鍋底新位置：讓鍋蓋右緣落在 KICK_NEW
M_POT = rot_scale(POT_BASE_B, 0, S_POT, S_POT, *(POT_BASE - POT_BASE_B))  # 構圖 B → 畫面（鍋子群）
M_HERO = rot_scale(KICK_B, 0, S_HERO, S_HERO, *(KICK_NEW - KICK_B))      # 構圖 B → 畫面（人蔘精）
print("鍋底新位置", POT_BASE.round(1))

# 人蔘精那根往下垂進鍋口的長根尾：放大後會插進鍋身，收短到鍋蓋那一帶（構圖 B 座標 y>1250、x<880 的淡掉）
_hb = np.mgrid[0:H, 0:W].astype(np.float32)
_trim = 1 - np.clip((_hb[0] - 1250) / 30, 0, 1) * np.clip((880 - _hb[1]) / 20, 0, 1)
# 拆層時殘下來的一段金線（額頭左邊那條黃線）：非綠色的都拿掉，葉子留著
_hc = np.where(hero[..., 3:4] > 0, hero[..., :3] / np.maximum(hero[..., 3:4], 1e-3), 0)
_gold = (_hb[1] < 935) & (_hb[0] > 470) & (_hb[0] < 570) & ~(_hc[..., 1] > _hc[..., 0] + 0.04)
_trim = _trim * (1 - cv2.GaussianBlur(_gold.astype(np.float32), (0, 0), 1.5))
hero = hero * _trim[..., None]
del _hb, _trim

# 鍋子群其他層（v6 拆的塵土、碎石）一起縮放搬家
dust = aff(dust0, M_POT)
debris = aff(debris0, M_POT)
# 小元嬰搬到左上（原位置會被放大的葉子擋到）
MINI_B = np.array([603.0, 511.0])
MINI_C = np.array([330.0, 215.0])
mini = aff(mini0, rot_scale(MINI_B, 0, 1, 1, *(MINI_C - MINI_B)))

P = lambda p: apply(M_HERO, p)
HEAD_C = P((1080.0, 585.0))
HEAD_R = 152 * S_HERO
FOREHEAD = P((980.0, 546.0))
BERRY = P((959.0, 296.0))
print("頭中心", HEAD_C.round(0), "頭寬佔畫面", round(2 * HEAD_R / W * 100, 1), "%")
DIVE = np.array([-0.6, 0.8], np.float32)
DIVE /= np.linalg.norm(DIVE)
KICKS = 2


def press(t):
    d = (t * KICKS) % 1.0
    return (1 - math.exp(-d / 0.035)) * math.exp(-4.2 * d) * math.cos(2.6 * math.pi * d)


def lid_pop(t):
    """鍋蓋被踹那下：先往上彈、翻起來，再掉回歪斜的位置彈一下。回傳 (往上幾像素, 多翻幾度)。"""
    d = (t * KICKS) % 1.0
    up = 70 * math.sin(math.pi * min(d / 0.32, 1.0)) if d < 0.32 else 0.0
    if 0.32 <= d < 0.5:  # 落回來小彈一下
        up = 12 * math.sin(math.pi * (d - 0.32) / 0.18)
    rot = -14 * math.sin(math.pi * min(d / 0.36, 1.0)) if d < 0.36 else 3.0 * math.sin(math.pi * min((d - 0.36) / 0.16, 1.0)) if d < 0.52 else 0.0
    ease_in = smoothstep(0.0, 0.04, d)  # 一開始不要瞬間跳
    return up * ease_in, rot * ease_in


SQ_X, SQ_Y = 0.03, 0.05

# 舌頭（鍋身層、構圖 B 座標）
_rgb = np.where(pot[..., 3:4] > 0, pot[..., :3] / np.maximum(pot[..., 3:4], 1e-3), 0)
_pink = ((_rgb[..., 0] > 0.74) & (_rgb[..., 0] - _rgb[..., 1] > 0.23) & (_rgb[..., 2] > 0.39) & (pot[..., 3] > 0.8)).astype(np.uint8)
tx0, ty0, tx1, ty1 = MEAS["tongue"]
_box = np.zeros_like(_pink)
_box[ty0 - 10:ty1 + 20, tx0 - 20:tx1 + 20] = 1
_pink &= _box
_n, _lab, _st, _ = cv2.connectedComponentsWithStats(_pink)
_pink = (_lab == 1 + int(np.argmax(_st[1:, cv2.CC_STAT_AREA]))).astype(np.uint8)
TONGUE_ROOT = (float((tx0 + tx1) / 2 + 20), float(ty0 + 5))
tongue_w = cv2.GaussianBlur(cv2.dilate(_pink, disk(18)).astype(np.float32), (0, 0), 9)
tongue_w *= np.clip((yy - TONGUE_ROOT[1] + 5) / 45, 0, 1)
print("舌頭像素", int(_pink.sum()))
EYES = [((e[0], e[1]), e[2] + 2) for e in MEAS["eyes"]]


def pot_at(t):
    """回傳畫面上的鍋身、鍋蓋（premultiplied）與壓扁量。"""
    v = press(t)
    ang = math.radians(7 * math.sin(2 * math.pi * 2 * t + 0.5) + 10 * v)
    rx, ry = xx - TONGUE_ROOT[0], yy - TONGUE_ROOT[1]
    dx = ((math.cos(ang) - 1) * rx + math.sin(ang) * ry) * tongue_w
    dy = (-math.sin(ang) * rx + (math.cos(ang) - 1) * ry) * tongue_w
    p = remap(pot, xx + dx, yy + dy)
    sx, sy = 1 + SQ_X * v, 1 - SQ_Y * v
    m_sq = rot_scale(POT_BASE, 0, sx, sy)
    pot_t = aff(p, compose(m_sq, M_POT))
    L = lid
    for c, r in EYES:  # 蚊香眼一輪轉兩圈
        m = np.clip((r - np.hypot(xx - c[0], yy - c[1])) / 3 + 0.5, 0, 1)[..., None]
        L = L * (1 - m) + warp(L, c, -720 * t) * m
    up, rot = lid_pop(t)
    # 鍋蓋跟著鍋身壓扁一起沉（樞紐點跟著鍋口走），再加上被踹的彈跳與翻轉
    piv_new = apply(compose(m_sq, M_POT), LID_PIVOT_B)
    m_lid = compose(rot_scale(piv_new, rot, 1, 1, 0, -up), compose(m_sq, compose(M_POT, M_LID_REST)))
    lid_t = aff(L, m_lid)
    return pot_t, lid_t, v, (sx, sy)


# ───────── 人蔘精：袍子、腰帶尾、芽往上飄（構圖 B 座標上做，再放大貼上）─────────
def ell(c, rx, ry, blur):
    m = (((xx - c[0]) / rx) ** 2 + ((yy - c[1]) / ry) ** 2 <= 1).astype(np.float32)
    return cv2.GaussianBlur(m, (0, 0), blur)


sash_w = ell((1460, 755), 110, 70, 16) * np.clip((xx - 1330) / 50, 0, 1)
hem_w = ell((720, 900), 100, 140, 20) * np.clip((800 - xx) / 70, 0, 1)
hem2_w = ell((1080, 1050), 190, 45, 18) * np.clip((yy - 1005) / 35, 0, 1)
sleeve_w = ell((1330, 470), 80, 80, 16) * np.clip((xx - 1270) / 50, 0, 1)
ROOT_HAIR_w = ell((780, 1230), 90, 80, 20) * np.clip((yy - 1150) / 50, 0, 1)
TUCK_w = ell((1160, 1230), 110, 90, 20) * np.clip((yy - 1150) / 60, 0, 1)
STEM = (1020.0, 440.0)
head_d = np.hypot(xx - 1080, yy - 585)
sprout_w = (np.clip((head_d - 150) / 90, 0, 1) * np.clip((470 - yy) / 60, 0, 1)).astype(np.float32)
sprout_w = sprout_w * sprout_w * (3 - 2 * sprout_w)


def lunge(t):
    """每踹一下往俯衝方向衝一點再收回（踹的力道）。"""
    d = (t * KICKS) % 1.0
    return 16 * math.exp(-((d - 0.02) / 0.06) ** 2) - 4 * math.exp(-((d - 0.2) / 0.1) ** 2)


def hero_at(t, pot_dy):
    w = 2 * math.pi
    jx = 1.4 * math.sin(w * 12 * t) + 0.7 * math.sin(w * 17 * t + 1)
    jy = 1.4 * math.sin(w * 14 * t + 2)
    fl = (np.sin(xx / 30 - w * 4 * t) * 0.6 + np.sin(yy / 24 + w * 3 * t) * 0.4)
    ddx = sash_w * (8 * fl) + hem_w * (4 * fl) + hem2_w * (2.5 * fl) + sleeve_w * (2.5 * fl)
    ddy = sash_w * (-6 + 7 * np.sin(xx / 24 - w * 4 * t)) + hem_w * (-5 + 5 * np.sin(yy / 28 - w * 3 * t)) \
        + hem2_w * (-2.5 + 3 * np.sin(xx / 32 - w * 3 * t)) + sleeve_w * (2.5 * np.sin(yy / 24 - w * 3 * t))
    # 根鬚：踹那條根尾的細根鬚、收起來那條根尾，都輕輕扭
    ddx = ddx + ROOT_HAIR_w * (3 * np.sin(yy / 14 - w * 4 * t)) + TUCK_w * (3 * np.sin(yy / 16 - w * 3 * t + 1))
    ddy = ddy + ROOT_HAIR_w * (2 * np.sin(xx / 14 - w * 4 * t)) + TUCK_w * (2 * np.sin(xx / 18 - w * 3 * t))
    sa = math.radians(4 * math.sin(w * 2 * t - 1.2))
    rx, ry = xx - STEM[0], yy - STEM[1]
    sdx = ((math.cos(sa) - 1) * rx - math.sin(sa) * ry) * sprout_w
    sdy = (math.sin(sa) * rx + (math.cos(sa) - 1) * ry) * sprout_w
    hb = remap(hero, xx - ddx - sdx, yy - ddy - sdy)
    L = lunge(t)
    tx, ty = jx + DIVE[0] * L, jy + DIVE[1] * L + pot_dy
    return aff(hb, rot_scale((0, 0), 0, 1, 1, tx, ty) @ np.vstack([M_HERO, [0, 0, 1]])), (tx, ty)


# ───────── 特效 ─────────
# 1. 瀑布（照 v6）
WATERFALLS = [(158, 896, 211, 1060), (58, 906, 79, 1001), (305, 790, 327, 875),
              (1539, 1360, 1613, 1500), (1402, 1191, 1434, 1330)]
WF_TILE, WF_K = 240, 2
_rng = np.random.default_rng(11)
_nz = np.tile(_rng.normal(size=(WF_TILE, W)).astype(np.float32), (3, 1))
_nz = cv2.GaussianBlur(_nz, (0, 0), sigmaX=2.2, sigmaY=13)[WF_TILE:2 * WF_TILE]
wf_noise = _nz / _nz.std()
bg_min = bg.min(-1)
wf_parts = []
for (x0, y0, x1, y1) in WATERFALLS:
    by_, bx_ = yy[y0:y1, x0:x1] - y0, xx[y0:y1, x0:x1] - x0
    h_, w_ = y1 - y0, x1 - x0
    box_w = np.clip(by_ / 18, 0, 1) * np.clip((h_ - by_) / 60, 0, 1) * np.clip(bx_ / 8, 0, 1) * np.clip((w_ - bx_) / 8, 0, 1)
    white = np.clip((bg_min[y0:y1, x0:x1] - 165) / 45, 0, 1)
    wf_parts.append(((x0, y0, x1, y1), cv2.GaussianBlur((box_w * white).astype(np.float32), (0, 0), 1.5)[..., None]))


def waterfall(f, t):
    off = WF_TILE * WF_K * t
    o0 = int(math.floor(off))
    a = off - o0
    for (x0, y0, x1, y1), m in wf_parts:
        rows = np.arange(y0, y1)
        n = (wf_noise[(rows - o0) % WF_TILE, x0:x1] * (1 - a) + wf_noise[(rows - o0 - 1) % WF_TILE, x0:x1] * a)[..., None]
        d = f[y0:y1, x0:x1]
        d[...] = d + (255 - d) * np.clip(np.clip(n - 0.1, 0, None) * 0.7, 0, 1) * m
        d[...] = d * (1 - np.clip(np.clip(-n - 0.5, 0, None) * 0.15, 0, 1) * m * np.array([1.0, 0.85, 0.55], np.float32))


# 2. 落櫻（照 v6）
def make_sakura(L=64, Wd=52, k=4):
    S = 96 * k
    s = np.linspace(0, 1, 60)
    h = Wd / 2 * (s ** 0.55) * (1 - 0.28 * s ** 3)
    pts = np.array([(s_ * L, -h_) for s_, h_ in zip(s, h)] + [(L * 0.86, 0.0)] +
                   [(s_ * L, h_) for s_, h_ in zip(s[::-1], h[::-1])], np.float32)
    pts[:, 0] -= L / 2
    pts = (pts * k + S / 2).astype(np.int32)
    mask = np.zeros((S, S), np.uint8)
    cv2.fillPoly(mask, [pts], 255, lineType=cv2.LINE_AA)
    m = mask.astype(np.float32) / 255
    u = np.clip((np.mgrid[0:S, 0:S][1].astype(np.float32) - (S / 2 - L * k / 2)) / (L * k), 0, 1)[..., None]
    base, tip, rim_c = np.array([230, 108, 148.]), np.array([250, 194, 212.]), np.array([192, 64, 108.])
    col = base * (1 - u) + tip * u
    rim = cv2.GaussianBlur(np.clip(m - cv2.erode(m, disk(3 * k // 2)), 0, 1), (0, 0), k * 0.8)[..., None]
    col = col * (1 - rim) + rim_c * rim
    vein = np.exp(-((np.mgrid[0:S, 0:S][0] - S / 2) ** 2) / (2 * (1.2 * k) ** 2))[..., None] * (1 - u) * 0.35
    col = col * (1 - vein) + rim_c * vein
    a = cv2.GaussianBlur(m, (0, 0), k * 0.6) * 0.95
    return cv2.resize(np.dstack([col / 255 * a[..., None], a]).astype(np.float32), (96, 96), interpolation=cv2.INTER_AREA)


sakura = make_sakura()
_rng = np.random.default_rng(23)
FALL = []
for j in range(9):
    if j % 3 == 2:
        sx0, sy0, dx, dy = _rng.uniform(330, 430), _rng.uniform(560, 760), _rng.uniform(620, 760), _rng.uniform(420, 560)
    else:
        sx0, sy0, dx, dy = _rng.uniform(60, 380), _rng.uniform(380, 760), _rng.uniform(300, 480), _rng.uniform(850, 1050)
    FALL.append(dict(p0=(sx0, sy0), d=(dx, dy), ph=j / 9 + _rng.uniform(-0.03, 0.03), sz=_rng.uniform(0.85, 1.15),
                     sway=_rng.uniform(40, 70), swn=int(_rng.integers(1, 3)), rot0=_rng.uniform(0, 360),
                     spin=float(_rng.choice([-1, 1])) * _rng.uniform(180, 360), flip=int(_rng.integers(2, 4)), fph=_rng.uniform(0, 6.28)))


def falling_petals(f, t):
    for P_ in FALL:
        p = (t + P_["ph"]) % 1.0
        a = smoothstep(0.0, 0.10, p) * (1 - smoothstep(0.78, 1.0, p))
        if a < 0.01:
            continue
        cx = P_["p0"][0] + P_["d"][0] * p + P_["sway"] * math.sin(2 * math.pi * P_["swn"] * p)
        cy = P_["p0"][1] + P_["d"][1] * p
        fl = math.cos(2 * math.pi * P_["flip"] * p + P_["fph"])
        fx = 0.22 + 0.78 * abs(fl)
        ang = math.radians(P_["rot0"] + P_["spin"] * p)
        c, s = math.cos(ang), math.sin(ang)
        A = np.array([[c * fx * P_["sz"], -s * P_["sz"]], [s * fx * P_["sz"], c * P_["sz"]]], np.float32)
        B = 72
        ix, iy = int(cx), int(cy)
        M = np.hstack([A, (np.array([cx - ix + B, cy - iy + B], np.float32) - A @ np.array([48, 48], np.float32))[:, None]])
        img = cv2.warpAffine(sakura, M, (2 * B, 2 * B), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))
        if fl < 0:
            img = img * np.array([0.88, 0.86, 0.9, 1.0], np.float32)
        paste_clip(f, img * a, ix - B, iy - B)


# 3. 速度線：人蔘精身後（右上）往右上抽走。人蔘精變大，帶子往右上搬
_rng = np.random.default_rng(5)
SPEED = []
SPEED_C = P((1150.0, 760.0))
for j in range(11):
    off = (j - 5) * 70 + _rng.uniform(-20, 20)
    base = SPEED_C + np.array([0.8, 0.6]) * off - DIVE * _rng.uniform(120, 320)
    SPEED.append(dict(base=base, L=_rng.uniform(300, 460), ph=j / 11 + _rng.uniform(-0.04, 0.04),
                      wid=_rng.uniform(9, 13), k=int(_rng.choice([2, 3]))))


def speed_lines(f, t, ctr_shift):
    lay = np.zeros((H, W), np.float32)
    for S in SPEED:
        p = (t * S["k"] + S["ph"]) % 1.0
        a = math.sin(math.pi * p) ** 1.5
        if a < 0.02:
            continue
        c = S["base"] + np.array(ctr_shift) - DIVE * (p * 560 - 120)
        p0, p1 = c + DIVE * S["L"] / 2, c - DIVE * S["L"] / 2
        n = 24
        for q in range(n):
            u0, u1 = q / n, (q + 1) / n
            wq = S["wid"] * math.sin(math.pi * (u0 + u1) / 2) ** 0.7
            a0 = p0 + (p1 - p0) * u0
            a1 = p0 + (p1 - p0) * u1
            cv2.line(lay, (int(a0[0] * 4), int(a0[1] * 4)), (int(a1[0] * 4), int(a1[1] * 4)), float(a), max(1, int(wq)), cv2.LINE_AA, shift=2)
    lay = cv2.GaussianBlur(lay, (0, 0), 1.2)
    m = np.clip(lay * 0.85, 0, 1)[..., None]
    f[...] = f * (1 - m) + np.array([255, 252, 240], np.float32) * m


# 4. 地上衝擊波紋（尺寸跟著鍋子縮）
def shock_ring(f, t):
    for k in range(KICKS):
        d = (t * KICKS) % 1.0
        if k:
            d = (d + 0.5) % 1.0
        rx = (380 + 620 * d) * S_POT
        a = (1 - d) ** 1.4 * smoothstep(0.0, 0.05, d) * (1.0 if k == 0 else 0.5)
        if a < 0.02:
            continue
        ry = rx * 0.2
        thick = int(16 * (1 - d) + 6)
        for dy_, col, aa in ((8, (150, 115, 80), 0.55), (0, (255, 246, 222), 1.0)):
            lay = np.zeros((H, W), np.float32)
            cv2.ellipse(lay, (int(POT_BASE[0] * 4), int((POT_BASE[1] - 8 + dy_) * 4)), (int(rx * 4), int(ry * 4)), 0, 0, 360,
                        1.0, thick, cv2.LINE_AA, shift=2)
            m = np.clip(cv2.GaussianBlur(lay, (0, 0), 2.5) * a * aa, 0, 1)[..., None]
            f[...] = f * (1 - m) + np.array(col, np.float32) * m


# 5. 塵土（v6 的寫法，位置照鍋子群搬）
dust_w = cv2.GaussianBlur(cv2.dilate((dust[..., 3] > 0.05).astype(np.uint8), disk(16)).astype(np.float32), (0, 0), 10)


def dust_sprite(cx, cy, r):
    x0, y0, n = int(cx - r * 1.6), int(cy - r * 1.6), int(r * 3.2)
    s = np.zeros((n, n, 4), np.float32)
    sx0, sy0 = max(0, -x0), max(0, -y0)
    blk = dust0[y0 + sy0:y0 + n, x0 + sx0:x0 + n]
    s[sy0:sy0 + blk.shape[0], sx0:sx0 + blk.shape[1]] = blk
    gy, gx = np.mgrid[0:n, 0:n].astype(np.float32)
    s = s * np.exp(-((gx - r * 1.6) ** 2 + (gy - r * 1.6) ** 2) / (2 * (r * 0.75) ** 2))[..., None]
    return cv2.resize(s, (int(n * S_POT), int(n * S_POT)), interpolation=cv2.INTER_AREA)


def dense_center(x0, x1):
    col = dust0[:, x0:x1, 3]
    ys = np.nonzero(col.sum(1) > (x1 - x0) * 0.5)[0]
    return (x0 + x1) / 2, float(np.median(ys)) if len(ys) else 1800.0


PUFF_SPR = [dust_sprite(*dense_center(150, 260), 75), dust_sprite(*dense_center(1080, 1180), 70),
            dust_sprite(*dense_center(300, 400), 65), dust_sprite(*dense_center(950, 1050), 65)]
_PUFFS_B = [((330, 1980), (-330, -90), 0, 0 / 6), ((980, 1980), (360, -80), 1, 1 / 6),
            ((300, 1900), (-300, -160), 2, 2 / 6), ((1010, 1900), (320, -150), 3, 3 / 6),
            ((360, 2020), (-380, -30), 2, 4 / 6), ((950, 2030), (400, -20), 0, 5 / 6)]
PUFFS = [(tuple(apply(M_POT, s0)), (d[0] * S_POT, d[1] * S_POT), k, ph) for s0, d, k, ph in _PUFFS_B]


def dust_puffs(f, t):
    for (sx0, sy0), (dx, dy), k, ph in PUFFS:
        p = (t + ph) % 1.0
        a = 0.95 * smoothstep(0.0, 0.12, p) * (1 - p) ** 1.2
        if a < 0.01:
            continue
        spr = PUFF_SPR[k]
        sc = 0.8 + 0.7 * p
        h_, w_ = spr.shape[:2]
        cx, cy = sx0 + dx * p, sy0 + dy * p
        B = int(max(h_, w_) * 1.6 / 2) + 2
        ix, iy = int(cx), int(cy)
        M = np.array([[sc, 0, cx - ix + B - sc * w_ / 2], [0, sc, cy - iy + B - sc * h_ / 2]], np.float32)
        paste_clip(f, cv2.warpAffine(spr, M, (2 * B, 2 * B), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)) * a, ix - B, iy - B)


# 6. 碎石（v6 的寫法；碎石層已經照鍋子群搬好）
def pieces(layer, min_area=20, pad=24, seed=7):
    n, lab, st, cen = cv2.connectedComponentsWithStats((layer[..., 3] > 0.2).astype(np.uint8))
    rng = np.random.default_rng(seed)
    out_list = []
    for k in range(1, n):
        x, y, w_, h_, area = st[k]
        if area < min_area:
            continue
        x0, y0, x1, y1 = max(0, x - pad), max(0, y - pad), min(W, x + w_ + pad), min(H, y + h_ + pad)
        m = cv2.dilate((lab[y0:y1, x0:x1] == k).astype(np.uint8), disk(2)).astype(np.float32)[..., None]
        out_list.append(dict(box=(x0, y0, x1, y1), img=layer[y0:y1, x0:x1] * m, c=(cen[k][0] - x0, cen[k][1] - y0), cen=cen[k],
                             ph=rng.uniform(0, 1), ph2=rng.uniform(0, 2 * math.pi), sgn=rng.choice([-1, 1])))
    return out_list


rocks = pieces(debris)
petal_list = pieces(petals, min_area=30, seed=8)
GROUND_Y = apply(M_POT, (0, 1900))[1]
print("碎石", len(rocks), "花瓣", len(petal_list))


def draw_rocks(f, t):
    for r in rocks:
        cx, cy = r["cen"]
        v = np.array([cx - POT_BASE[0], cy - (POT_BASE[1] - 45)], np.float32)
        v /= float(np.linalg.norm(v)) + 1e-3
        flying = cy < GROUND_Y
        p = (t * 2 + r["ph"]) % 1.0
        if flying:
            s = (p - 0.5) * 140
            tx, ty = v[0] * s, v[1] * s - 50 * math.sin(math.pi * p) + 30 * (p - 0.5)
            a = smoothstep(0.0, 0.15, p) * (1 - smoothstep(0.8, 1.0, p))
            rot = r["sgn"] * 200 * p
        else:
            tx, ty = 0.0, -8 * max(0.0, math.sin(2 * math.pi * (t * 2 + r["ph"])))
            a, rot = 1.0, r["sgn"] * 8 * math.sin(2 * math.pi * t + r["ph2"])
        if a < 0.02:
            continue
        x0, y0, x1, y1 = r["box"]
        pad = 160
        big = np.zeros((y1 - y0 + 2 * pad, x1 - x0 + 2 * pad, 4), np.float32)
        big[pad:pad + y1 - y0, pad:pad + x1 - x0] = r["img"]
        img = warp(big, (r["c"][0] + pad, r["c"][1] + pad), rot, 1, 1, tx, ty)
        paste_clip(f, img * a, x0 - pad, y0 - pad)


# 7. 金星：繞著鍋蓋（鍋子的頭）轉
LID_C_B = np.array([520.0, 1250.0])
DIZZY_RX, DIZZY_RY, DIZZY_N, DIZZY_R = 250.0, 48.0, 3, 42.0


def _star_patch(R, rot):
    S = 4
    size = int(2 * R + 16)
    big = np.zeros((size * S, size * S), np.uint8)
    edge = np.zeros_like(big)
    c = size * S / 2
    pts = np.array([[c + (R if k % 2 == 0 else R * 0.45) * S * math.cos(math.radians(rot + k * 36 - 90)),
                     c + (R if k % 2 == 0 else R * 0.45) * S * math.sin(math.radians(rot + k * 36 - 90))] for k in range(10)], np.int32)
    cv2.fillPoly(edge, [pts], 255)
    edge = cv2.dilate(edge, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5 * S, 5 * S)))
    cv2.fillPoly(big, [pts], 255)
    a_out = cv2.resize(edge, (size, size), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    a_in = cv2.resize(big, (size, size), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    col = np.array([92, 52, 20], np.float32) * (1 - a_in[..., None]) + np.array([255, 216, 64], np.float32) * a_in[..., None]
    yy_, xx_ = np.mgrid[0:size, 0:size].astype(np.float32)
    hl = np.exp(-((xx_ - size / 2 + R * 0.15) ** 2 + (yy_ - size / 2 + R * 0.2) ** 2) / (2 * (R * 0.28) ** 2)) * a_in
    col = col + (np.array([255, 250, 220], np.float32) - col) * (0.7 * hl[..., None])
    return col, a_out


def dizzy_stars(f, t, front, ctr):
    for k in range(DIZZY_N):
        ph = 2 * math.pi * (t + k / DIZZY_N)
        depth = math.sin(ph)
        if (depth > 0) != front:
            continue
        cx = ctr[0] + DIZZY_RX * math.cos(ph)
        cy = ctr[1] + DIZZY_RY * depth - 8 * math.sin(2 * ph + k)
        col, a = _star_patch(DIZZY_R * (0.8 + 0.25 * depth), math.degrees(ph) * 0.5 + k * 17)
        a = a * (0.75 + 0.25 * depth)
        h_, w_ = a.shape
        x0, y0 = int(cx - w_ / 2), int(cy - h_ / 2)
        x1, y1 = min(W, x0 + w_), min(H, y0 + h_)
        sx0, sy0 = max(0, -x0), max(0, -y0)
        x0, y0 = max(0, x0), max(0, y0)
        win = f[y0:y1, x0:x1]
        aa = a[sy0:sy0 + (y1 - y0), sx0:sx0 + (x1 - x0)][..., None]
        win[...] = win * (1 - aa) + col[sy0:sy0 + (y1 - y0), sx0:sx0 + (x1 - x0)] * aa


# 8. 紅果閃（六境共用，一輪 70% 那格最亮）
SPARK_T, SPARK_W = 0.70, 0.045
_sy, _sx = np.mgrid[-96:97, -96:97].astype(np.float32)


def sparkle(f, t, pos):
    dt = ((t - SPARK_T + 0.5) % 1.0) - 0.5
    e = math.exp(-(dt / SPARK_W) ** 2)
    if e < 0.02:
        return
    ang = math.radians(20 + 40 * dt / SPARK_W * 0.25)
    c, s = math.cos(ang), math.sin(ang)
    ix, iy = int(pos[0]), int(pos[1])
    gx, gy = _sx - (pos[0] - ix), _sy - (pos[1] - iy)
    u, v = c * gx + s * gy, -s * gx + c * gy
    L = 20 + 20 * e
    arms = (np.exp(-np.abs(u) / L) * np.exp(-v ** 2 / (2 * 3.8 ** 2)) + np.exp(-np.abs(v) / L) * np.exp(-u ** 2 / (2 * 3.8 ** 2))) * 1.3
    arms *= np.exp(-(gx ** 2 + gy ** 2) / (2 * 55.0 ** 2))
    I = np.clip((arms + np.exp(-(gx ** 2 + gy ** 2) / (2 * 8.0 ** 2)) * 1.2 + np.exp(-(gx ** 2 + gy ** 2) / (2 * 24.0 ** 2)) * 0.4) * e, 0, 1)[..., None]
    d = f[iy - 96:iy + 97, ix - 96:ix + 97]
    d[...] = d + (255 - d) * I * np.array([1.0, 0.97, 0.88], np.float32)


# 9. 金線：程式畫（小元嬰搬家了，原本的金線層對不上）。從小元嬰右邊彎到額頭
def gold_thread(f, t, a_pt, b_pt):
    n = 60
    mid = (a_pt + b_pt) / 2 + np.array([0, 55 + 10 * math.sin(2 * math.pi * t)])
    pts = [((1 - u) ** 2) * a_pt + 2 * (1 - u) * u * mid + (u ** 2) * b_pt for u in np.linspace(0, 1, n)]
    lay = np.zeros((H, W), np.float32)
    core = np.zeros((H, W), np.float32)
    for p0, p1 in zip(pts[:-1], pts[1:]):
        cv2.line(lay, (int(p0[0] * 4), int(p0[1] * 4)), (int(p1[0] * 4), int(p1[1] * 4)), 1.0, 10, cv2.LINE_AA, shift=2)
        cv2.line(core, (int(p0[0] * 4), int(p0[1] * 4)), (int(p1[0] * 4), int(p1[1] * 4)), 1.0, 4, cv2.LINE_AA, shift=2)
    glow = cv2.GaussianBlur(lay, (0, 0), 7) * 0.9
    f[...] = f + (255 - f) * np.clip(glow, 0, 1)[..., None] * np.array([1.0, 0.85, 0.4], np.float32)
    m = np.clip(cv2.GaussianBlur(core, (0, 0), 0.8), 0, 1)[..., None]
    f[...] = f * (1 - m) + np.array([255, 236, 150], np.float32) * m


def frame_at(i):
    t, w = i / N, 2 * math.pi
    f = bg.copy()
    waterfall(f, t)
    falling_petals(f, t)
    POT_T, LID_T, v, (sx, sy) = pot_at(t)
    kick_dy = (KICK_NEW[1] - POT_BASE[1]) * (sy - 1)  # 鍋子壓下去，人蔘精跟著沉
    CH, (tx, ty) = hero_at(t, kick_dy)
    speed_lines(f, t, (tx, ty))
    shock_ring(f, t)
    ddx = dust_w * (4 * np.sin(yy / 40 + w * t) + 2 * np.sin(xx / 60 - w * 2 * t))
    ddy = dust_w * (4 * np.sin(xx / 50 + w * t) + 2 * np.cos(yy / 35 + w * 2 * t))
    over(f, remap(dust, xx + ddx, yy + ddy))
    dust_puffs(f, t)
    up, rot = lid_pop(t)
    lid_c = apply(M_POT, apply(M_LID_REST, LID_C_B)) + np.array([0, -up - 150 * S_POT])
    dizzy_stars(f, t, False, lid_c)
    over(f, POT_T)
    over(f, LID_T)
    draw_rocks(f, t)
    over(f, CH)
    dizzy_stars(f, t, True, lid_c)
    my_ = -9 * math.sin(w * t + 1.8)
    gold_thread(f, t, MINI_C + np.array([70, 10 + my_]), FOREHEAD + np.array([tx, ty]))
    spark = np.exp(-((xx - FOREHEAD[0] - tx) ** 2 + (yy - FOREHEAD[1] - ty) ** 2) / (2 * 16.0 ** 2)) * (0.75 + 0.25 * math.sin(w * 3 * t))
    f[...] = f + (255 - f) * np.clip(spark, 0, 1)[..., None] * np.array([1.0, 0.85, 0.4], np.float32)
    over(f, warp(mini, MINI_C, 0, 1, 1, 0, my_))
    glow = np.exp(-((xx - MINI_C[0]) ** 2 + (yy - MINI_C[1] - my_) ** 2) / (2 * 110.0 ** 2)) * (0.10 + 0.22 * (0.5 + 0.5 * math.sin(w * 3 * t)))
    f[...] = f + (255 - f) * glow[..., None] * np.array([1.0, 0.88, 0.5], np.float32)
    for p in petal_list:
        img = warp(p["img"], p["c"], p["sgn"] * 18 * math.sin(w * t + p["ph2"]), 1, 1,
                   6 * math.cos(w * t + p["ph"] * 6.28), 6 * math.sin(w * t + p["ph"] * 6.28))
        over_at(f, img, p["box"])
    sparkle(f, t, (BERRY[0] + tx, BERRY[1] + ty))
    return np.clip(f, 0, 255).astype(np.uint8)


CHECK = (0, 3, 6, 12, 18, 36, 50)
if QUICK:
    for i in CHECK:
        Image.fromarray(frame_at(i)).save(os.path.join(CHK, f"第{i:02d}格.png"))
    sheet = Image.new("RGB", (336 * 4 + 24, 420), "white")
    for k, i in enumerate((0, 3, 6, 50)):
        sheet.paste(Image.open(os.path.join(CHK, f"第{i:02d}格.png")).resize((336, 420), Image.LANCZOS), (k * 344, 0))
    sheet.save(os.path.join(CHK, "_手機大小四格.png"))
    raise SystemExit("快看 ok")

mp4 = os.path.join(out, "元嬰_待機預覽_v7.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
frames, phone, diffs = [], [], []
prev = first = None
for i in range(N):
    fr = frame_at(i)
    frames.append(fr.tobytes())
    cur = fr.astype(np.int16)
    if prev is not None:
        diffs.append(float(np.abs(cur - prev).mean()))
    else:
        first = cur
    prev = cur
    if i in CHECK:
        Image.fromarray(fr).save(os.path.join(CHK, f"第{i:02d}格.png"))
    if i in (0, 3, 6, 50):
        phone.append(Image.fromarray(fr).resize((336, 420), Image.LANCZOS))
seam = float(np.abs(first - prev).mean())
print(f"相鄰兩格平均差 {np.mean(diffs):.2f}（{np.min(diffs):.2f}～{np.max(diffs):.2f}），最後一格接第一格 {seam:.2f}")
sheet = Image.new("RGB", (336 * 4 + 24, 420), "white")
for k, im in enumerate(phone):
    sheet.paste(im, (k * 344, 0))
sheet.save(os.path.join(CHK, "_手機大小四格.png"))
for _ in range(3):
    for b in frames:
        proc.stdin.write(b)
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, "元嬰_待機預覽_v7_336x420.gif")
pal = "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a"
if subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP), "-vf", pal, "-loop", "0", gif]).returncode:
    raise SystemExit("gif 失敗")
old_gif = os.path.join(out, "元嬰_待機預覽_v6_336x420.gif")
cmp_gif = os.path.join(out, "元嬰_前後對照_v6_v7_336x420.gif")
if subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", old_gif, "-i", gif, "-filter_complex",
                   "[0:v][1:v]hstack=inputs=2,split[a][b];[a]palettegen=max_colors=220[p];[b][p]paletteuse=dither=sierra2_4a",
                   "-loop", "0", cmp_gif]).returncode:
    raise SystemExit("前後對照 gif 失敗")
print("ok")
