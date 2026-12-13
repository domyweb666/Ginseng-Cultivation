# 元嬰 v8「壓扁更大」（2026-12-12）：從 anim_yuanying_v6_元嬰.py 複製。多米很喜歡鍋子被往下踹到壓扁，要壓扁形變更大更明顯：
#   每踹一下鍋子壓到高 70%、寬 118%（鍋底貼地），再大幅回彈（拉高超過原高一點）彈兩下回來，像果凍。其他照 v6。
# 以下是 v6 原註解：元嬰 v6「往下踹」（2026-12-12）：多米要「由上往下的飛踢」。整張重新構圖（構圖 C：人蔘精從右上往左下俯衝，
#   一腳踹進妖怪鍋的鍋蓋），重新拆層，動畫從頭寫，特效照 v5 的寫法改位置。
"""元嬰 v6 待機動畫：人蔘精停在半空、一腳踹著鍋蓋不放，鍋子被一下下往下壓扁再回彈。
用法: python anim_yuanying_v8_元嬰.py <v6-下踹資料夾> <輸出資料夾> [快看]
圖層（全是 Gemini 拆的，畫面像素不用原圖）：
  拆層_場景/      0 背景、1 塵土、2 碎石、3 小元嬰（含蓮花、光圈）、4 飄在空中的花瓣
  拆層_角色鍋子/  1 妖怪鍋（鍋蓋凹、蚊香眼、舌頭）、2 人蔘精（踹的那隻腳畫完整）、3 金線
疊法（由下往上）：背景 → 瀑布 → 落櫻 → 速度線 → 地上衝擊波紋 → 塵土 → 塵土往外噴 → 後半圈金星 → 鍋子
  → 碎石 → 人蔘精 → 前半圈金星 → 金線 → 小元嬰 → 花瓣 → 紅果閃
座標都照 Gemini 圖層原尺寸 1817x2272 量。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

src, out = sys.argv[1:3]
QUICK = len(sys.argv) > 3 and sys.argv[3] == "快看"
CHK = os.path.join(out, "檢查格_v8")
os.makedirs(CHK, exist_ok=True)
FPS, LOOP = 24, 3.0
N = int(FPS * LOOP)


def gem(p):
    a = np.array(Image.open(p).convert("RGBA")).astype(np.float32) / 255
    alpha = np.clip((a[..., 3:4] - 0.2) / 0.8, 0, 1)  # Gemini 圖層外圈半透明暗邊收掉
    return np.dstack([a[..., :3] * alpha, alpha]).astype(np.float32)


S_DIR, C_DIR = os.path.join(src, "拆層_場景"), os.path.join(src, "拆層_角色鍋子")
bg = np.array(Image.open(os.path.join(S_DIR, "layer_0.png")).convert("RGB")).astype(np.float32)
H, W = bg.shape[:2]
dust, debris, mini, petals = [gem(os.path.join(S_DIR, f"layer_{i}.png")) for i in (1, 2, 3, 4)]
pot, char, thread = [gem(os.path.join(C_DIR, f"layer_{i}.png")) for i in (1, 2, 3)]
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def smoothstep(e0, e1, x):
    u = min(max((x - e0) / (e1 - e0), 0.0), 1.0)
    return u * u * (3 - 2 * u)


def remap(img, mx, my):
    return cv2.remap(img, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def warp(img, center, rot_deg=0.0, sx=1.0, sy=1.0, tx=0.0, ty=0.0):
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    m = np.array([[c * sx, -s * sy, 0], [s * sx, c * sy, 0]], np.float32)
    m[:, 2] = [center[0] + tx - (m[0, 0] * center[0] + m[0, 1] * center[1]),
               center[1] + ty - (m[1, 0] * center[0] + m[1, 1] * center[1])]
    h_, w_ = img.shape[:2]
    return cv2.warpAffine(img, m, (w_, h_), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def over(dst, s):
    dst[...] = s[..., :3] * 255 + dst * (1 - s[..., 3:4])


def over_at(dst, s, box):
    x0, y0, x1, y1 = box
    d = dst[y0:y1, x0:x1]
    d[...] = s[..., :3] * 255 + d * (1 - s[..., 3:4])


def paste_clip(f, img, x0, y0):
    """img（premultiplied RGBA）左上角貼在 (x0, y0)，超出畫面的切掉。"""
    h_, w_ = img.shape[:2]
    x1, y1 = x0 + w_, y0 + h_
    if x1 <= 0 or y1 <= 0 or x0 >= W or y0 >= H:
        return
    cx0, cy0 = max(0, -x0), max(0, -y0)
    cx1, cy1 = w_ - max(0, x1 - W), h_ - max(0, y1 - H)
    over_at(f, img[cy0:cy1, cx0:cx1], (x0 + cx0, y0 + cy0, x0 + cx1, y0 + cy1))


# ───────── 位置（從圖層量的）─────────
POT_BASE = (650.0, 2062.0)     # 鍋底中間：壓扁時這裡不動
FOOT = (742.0, 1290.0)         # 腳底踩在鍋蓋上那點
EYES = [((562.0, 1354.0), 37.0), ((795.0, 1372.0), 36.0)]  # 鍋蓋上的蚊香眼（圓心、半徑）
TONGUE_ROOT = (515.0, 1515.0)  # 舌頭根（鍋蓋和鍋口的縫）
HEAD_C, HEAD_R = (1054.0, 600.0), 175.0
STEM = (1010.0, 420.0)         # 芽的根
FOREHEAD = (999.0, 525.0)      # 金線起點（額頭）
MINI_C = (603.0, 511.0)        # 小元嬰
THREAD_X0, THREAD_X1 = 667.0, 999.0
BERRY = (965.0, 292.0)         # 最上面那顆紅果的反光點
DIVE = np.array([-0.6, 0.8], np.float32)  # 俯衝方向（右上往左下）
DIVE /= np.linalg.norm(DIVE)

# 一輪 3 秒踹兩下：每下先壓扁、再彈兩下回來
KICKS = 2


# v8：壓扁曲線改成「兩格壓到底、停一下、果凍彈兩下」。v = 1 壓到最扁；v < 0 拉高（比原高還高）。
SQ_HIT, SQ_HOLD = 0.055, 0.10   # 一下踹 36 格：約 2 格壓到底，停到第 3～4 格
SQ_F, SQ_K = 3.2, 5.0           # 回彈頻率（一下裡約彈兩趟半）、衰減
SQ_UP = 0.62                    # 往上拉高那半邊打折：最高約 +8%，第二次約 +2%


def press(t):
    d = (t * KICKS) % 1.0
    if d < SQ_HIT:
        u = d / SQ_HIT
        return 1 - (1 - u) ** 2          # 被踹那一下很快壓下去
    if d < SQ_HOLD:
        return 1.0
    e = d - SQ_HOLD
    v = math.exp(-SQ_K * e) * math.cos(2 * math.pi * SQ_F * e)
    v = v * SQ_UP if v < 0 else v
    return v * (1 - smoothstep(0.90, 1.0, d))  # 最後一點收乾淨，接下一下


SQ_X, SQ_Y = 0.18, 0.30  # 壓到最扁：寬 +18%、高 -30%（v6 只有 +4.5%、-7.5%）

# 舌頭：粉紅那塊＋一圈描邊，晃的時候只動這一帶，根部不動
_rgb = np.where(pot[..., 3:4] > 0, pot[..., :3] / np.maximum(pot[..., 3:4], 1e-3), 0)
_pink = ((_rgb[..., 0] > 0.74) & (_rgb[..., 0] - _rgb[..., 1] > 0.23) & (_rgb[..., 2] > 0.39) & (pot[..., 3] > 0.8)).astype(np.uint8)
_pink[:1490] = 0
_pink[1700:] = 0
_pink[:, 620:] = 0
_n, _lab, _st, _ = cv2.connectedComponentsWithStats(_pink)
_pink = (_lab == 1 + int(np.argmax(_st[1:, cv2.CC_STAT_AREA]))).astype(np.uint8)
tongue_w = cv2.GaussianBlur(cv2.dilate(_pink, disk(22)).astype(np.float32), (0, 0), 10)
tongue_w *= np.clip((yy - TONGUE_ROOT[1] + 10) / 50, 0, 1)  # 根部不動，越往下甩越多
print("舌頭像素", int(_pink.sum()))


def pot_at(t):
    p = pot
    for c, r in EYES:  # 蚊香眼一輪轉兩圈（往裡轉）
        m = np.clip((r - np.hypot(xx - c[0], yy - c[1])) / 3 + 0.5, 0, 1)[..., None]
        p = p * (1 - m) + warp(p, c, -720 * t) * m
    v = press(t)
    ang = math.radians(7 * math.sin(2 * math.pi * 2 * t + 0.5) + 9 * v)  # 平常晃，被踹那下甩一大下
    rx, ry = xx - TONGUE_ROOT[0], yy - TONGUE_ROOT[1]
    dx = ((math.cos(ang) - 1) * rx + math.sin(ang) * ry) * tongue_w
    dy = (-math.sin(ang) * rx + (math.cos(ang) - 1) * ry) * tongue_w
    p = remap(p, xx + dx, yy + dy)
    sx, sy = 1 + SQ_X * v, 1 - SQ_Y * v
    return warp(p, POT_BASE, 0, sx, sy), v, (sx, sy)


# ───────── 人蔘精：袍子、腰帶尾、芽往上飄（他正往下衝）─────────
def ell(c, rx, ry, blur):
    m = (((xx - c[0]) / rx) ** 2 + ((yy - c[1]) / ry) ** 2 <= 1).astype(np.float32)
    return cv2.GaussianBlur(m, (0, 0), blur)


char_a = char[..., 3]
# 腰帶飄出去的兩條尾巴（右邊）、袍子下襬（左下那片）、袖口（左手）
sash_w = ell((1450, 745), 130, 75, 18) * (xx > 1320)
hem_w = ell((700, 990), 120, 80, 22) * np.clip((780 - xx) / 80, 0, 1)
hem2_w = ell((960, 1050), 150, 55, 20) * np.clip((yy - 1000) / 40, 0, 1)
sleeve_w = ell((1330, 420), 90, 80, 18) * np.clip((xx - 1260) / 60, 0, 1)
head_d = np.hypot(xx - HEAD_C[0], yy - HEAD_C[1])
sprout_w = (np.clip((head_d - HEAD_R) / 90, 0, 1) * np.clip((470 - yy) / 60, 0, 1)).astype(np.float32)
sprout_w = sprout_w * sprout_w * (3 - 2 * sprout_w)


def char_at(t, foot_dx, foot_dy):
    w = 2 * math.pi
    # 踹著不放：整個人跟著鍋蓋往下沉（腳一直踩在鍋蓋上），再加很小的快速抖動
    jx = 1.6 * math.sin(w * 12 * t) + 0.8 * math.sin(w * 17 * t + 1)
    jy = 1.6 * math.sin(w * 14 * t + 2)
    # 往上飄：衣角、腰帶尾越外面晃越多，往上、往右上翻（跟俯衝方向相反）
    fl = (np.sin(xx / 38 - w * 4 * t) * 0.6 + np.sin(yy / 30 + w * 3 * t) * 0.4)
    ddx = sash_w * (10 * fl) + hem_w * (5 * fl) + hem2_w * (3 * fl) + sleeve_w * (3 * fl)
    ddy = sash_w * (-8 + 9 * np.sin(xx / 30 - w * 4 * t)) + hem_w * (-6 + 6 * np.sin(xx / 35 - w * 3 * t)) \
        + hem2_w * (-3 + 4 * np.sin(xx / 40 - w * 3 * t)) + sleeve_w * (3 * np.sin(yy / 30 - w * 3 * t))
    # 芽被風往上掀，晚半拍
    sa = math.radians(4 * math.sin(w * 2 * t - 1.2))
    rx, ry = xx - STEM[0], yy - STEM[1]
    sdx = ((math.cos(sa) - 1) * rx - math.sin(sa) * ry) * sprout_w
    sdy = (math.sin(sa) * rx + (math.cos(sa) - 1) * ry) * sprout_w
    tx, ty = foot_dx + jx, foot_dy + jy
    return remap(char, xx - ddx - sdx - tx, yy - ddy - sdy - ty), (tx, ty)


# ───────── 特效 ─────────
# 1. 瀑布：框裡夠白的地方畫往下捲的水紋（照 v5）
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


# 2. 落櫻（照 v5：程式畫的櫻花瓣，從左上那棵樹落下，畫在角色後面）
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
    for P in FALL:
        p = (t + P["ph"]) % 1.0
        a = smoothstep(0.0, 0.10, p) * (1 - smoothstep(0.78, 1.0, p))
        if a < 0.01:
            continue
        cx = P["p0"][0] + P["d"][0] * p + P["sway"] * math.sin(2 * math.pi * P["swn"] * p)
        cy = P["p0"][1] + P["d"][1] * p
        fl = math.cos(2 * math.pi * P["flip"] * p + P["fph"])
        fx = 0.22 + 0.78 * abs(fl)
        ang = math.radians(P["rot0"] + P["spin"] * p)
        c, s = math.cos(ang), math.sin(ang)
        A = np.array([[c * fx * P["sz"], -s * P["sz"]], [s * fx * P["sz"], c * P["sz"]]], np.float32)
        B = 72
        ix, iy = int(cx), int(cy)
        M = np.hstack([A, (np.array([cx - ix + B, cy - iy + B], np.float32) - A @ np.array([48, 48], np.float32))[:, None]])
        img = cv2.warpAffine(sakura, M, (2 * B, 2 * B), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))
        if fl < 0:
            img = img * np.array([0.88, 0.86, 0.9, 1.0], np.float32)
        paste_clip(f, img * a, ix - B, iy - B)


# 3. 速度線：人蔘精身後（右上）幾條細長、兩頭尖的白線，順著俯衝方向往右上抽走，表示他正往下衝。
#    畫在角色後面。v5 以前拆層時把定稿的風線都拿掉了，這次改成程式畫、會動。
_rng = np.random.default_rng(5)
SPEED = []
for j in range(11):
    # 起點散在角色身後一條帶子上（垂直俯衝方向排開）
    off = (j - 5) * 62 + _rng.uniform(-20, 20)
    base = np.array([1180.0, 640.0]) + np.array([0.8, 0.6]) * off - DIVE * _rng.uniform(80, 260)
    SPEED.append(dict(base=base, L=_rng.uniform(260, 420), ph=j / 11 + _rng.uniform(-0.04, 0.04),
                      wid=_rng.uniform(8, 12), k=int(_rng.choice([2, 3]))))


def speed_lines(f, t, ctr_shift):
    lay = np.zeros((H, W), np.float32)
    for S in SPEED:
        p = (t * S["k"] + S["ph"]) % 1.0  # 一條線一輪抽 2～3 次
        a = math.sin(math.pi * p) ** 1.5
        if a < 0.02:
            continue
        c = S["base"] + np.array(ctr_shift) - DIVE * (p * 520 - 120)  # 往右上（跟俯衝相反）抽走
        p0, p1 = c + DIVE * S["L"] / 2, c - DIVE * S["L"] / 2
        n = 24
        for q in range(n):  # 兩頭尖、中間粗
            u0, u1 = q / n, (q + 1) / n
            wq = S["wid"] * math.sin(math.pi * (u0 + u1) / 2) ** 0.7
            a0 = p0 + (p1 - p0) * u0
            a1 = p0 + (p1 - p0) * u1
            cv2.line(lay, (int(a0[0] * 4), int(a0[1] * 4)), (int(a1[0] * 4), int(a1[1] * 4)), float(a), max(1, int(wq)), cv2.LINE_AA, shift=2)
    lay = cv2.GaussianBlur(lay, (0, 0), 1.2)
    m = np.clip(lay * 0.85, 0, 1)[..., None]
    f[...] = f * (1 - m) + np.array([255, 252, 240], np.float32) * m


# 4. 地上的衝擊波紋：每踹一下，鍋底往外擴一圈扁扁的橢圓環（米白、帶一點土色），邊擴邊淡。畫在鍋子後面。
def shock_ring(f, t):
    for k in range(KICKS):
        d = (t * KICKS - k * 0) % 1.0
        if k:
            d = (d + 0.5) % 1.0  # 第二圈慢半拍，地上同時有一大一小兩圈
        rx = 470 + 620 * d  # v8 鍋子壓扁會寬到 1.18 倍，環從鍋緣外開始
        a = (1 - d) ** 1.4 * smoothstep(0.0, 0.05, d) * (1.0 if k == 0 else 0.5)
        if a < 0.02:
            continue
        ry = rx * 0.2
        thick = int(18 * (1 - d) + 6)
        # 先畫一圈偏下的土褐影子，再畫米白的環，淺色石台上才看得出來
        for dy_, col, aa in ((8, (150, 115, 80), 0.55), (0, (255, 246, 222), 1.0)):
            lay = np.zeros((H, W), np.float32)
            cv2.ellipse(lay, (int(POT_BASE[0] * 4), int((POT_BASE[1] - 10 + dy_) * 4)), (int(rx * 4), int(ry * 4)), 0, 0, 360,
                        1.0, thick, cv2.LINE_AA, shift=2)
            m = np.clip(cv2.GaussianBlur(lay, (0, 0), 2.5) * a * aa, 0, 1)[..., None]
            f[...] = f * (1 - m) + np.array(col, np.float32) * m


# 5. 塵土：整層慢慢翻＋從鍋底兩側一團團往外噴（照 v5 的土團寫法，方向改成往左右兩邊平平噴出去）
dust_w = cv2.GaussianBlur(cv2.dilate((dust[..., 3] > 0.05).astype(np.uint8), disk(16)).astype(np.float32), (0, 0), 10)


def dust_sprite(cx, cy, r):
    x0, y0, n = int(cx - r * 1.6), int(cy - r * 1.6), int(r * 3.2)
    s = np.zeros((n, n, 4), np.float32)
    sx0, sy0 = max(0, -x0), max(0, -y0)
    s[sy0:, sx0:] = dust[y0 + sy0:y0 + n, x0 + sx0:x0 + n]
    gy, gx = np.mgrid[0:n, 0:n].astype(np.float32)
    return s * np.exp(-((gx - r * 1.6) ** 2 + (gy - r * 1.6) ** 2) / (2 * (r * 0.75) ** 2))[..., None]


def dense_center(x0, x1):
    col = dust[:, x0:x1, 3]
    ys = np.nonzero(col.sum(1) > (x1 - x0) * 0.5)[0]
    return (x0 + x1) / 2, float(np.median(ys)) if len(ys) else 1800.0


PUFF_SPR = [dust_sprite(*dense_center(150, 260), 75), dust_sprite(*dense_center(1080, 1180), 70),
            dust_sprite(*dense_center(300, 400), 65), dust_sprite(*dense_center(950, 1050), 65)]
PUFFS = [((330, 1980), (-330, -90), 0, 0 / 6), ((980, 1980), (360, -80), 1, 1 / 6),
         ((300, 1900), (-300, -160), 2, 2 / 6), ((1010, 1900), (320, -150), 3, 3 / 6),
         ((360, 2020), (-380, -30), 2, 4 / 6), ((950, 2030), (400, -20), 0, 5 / 6)]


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


# 6. 碎石：拆成一塊一塊，從鍋底往外噴出去（一塊一輪噴兩趟），邊飛邊轉，到頭淡掉再從裡面冒出來
def pieces(layer, min_area=30, pad=24, seed=7):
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
petal_list = pieces(petals, seed=8)
print("碎石", len(rocks), "花瓣", len(petal_list))


def draw_rocks(f, t):
    for r in rocks:
        cx, cy = r["cen"]
        v = np.array([cx - POT_BASE[0], cy - (POT_BASE[1] - 60)], np.float32)
        dist = float(np.linalg.norm(v)) + 1e-3
        v /= dist
        flying = cy < 1900  # 在空中的那幾塊會噴；躺在地上的只微微彈
        p = (t * 2 + r["ph"]) % 1.0
        if flying:
            s = (p - 0.5) * 170
            tx, ty = v[0] * s, v[1] * s - 60 * math.sin(math.pi * p) + 40 * (p - 0.5)
            a = smoothstep(0.0, 0.15, p) * (1 - smoothstep(0.8, 1.0, p))
            rot = r["sgn"] * 200 * p
        else:
            tx, ty = 0.0, -10 * max(0.0, math.sin(2 * math.pi * (t * 2 + r["ph"])))
            a, rot = 1.0, r["sgn"] * 8 * math.sin(2 * math.pi * t + r["ph2"])
        if a < 0.02:
            continue
        x0, y0, x1, y1 = r["box"]
        pad = 200
        big = np.zeros((y1 - y0 + 2 * pad, x1 - x0 + 2 * pad, 4), np.float32)
        big[pad:pad + y1 - y0, pad:pad + x1 - x0] = r["img"]
        img = warp(big, (r["c"][0] + pad, r["c"][1] + pad), rot, 1, 1, tx, ty)
        paste_clip(f, img * a, x0 - pad, y0 - pad)


# 7. 金星：三顆五角星繞著鍋蓋轉（後半圈在鍋子後面、前半圈在前面）
DIZZY_C, DIZZY_RX, DIZZY_RY, DIZZY_N, DIZZY_R = (660.0, 1200.0), 330.0, 60.0, 3, 50.0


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


def dizzy_stars(f, t, front, dy_top):
    for k in range(DIZZY_N):
        ph = 2 * math.pi * (t + k / DIZZY_N)
        depth = math.sin(ph)
        if (depth > 0) != front:
            continue
        cx = DIZZY_C[0] + DIZZY_RX * math.cos(ph)
        cy = DIZZY_C[1] + dy_top + DIZZY_RY * depth - 10 * math.sin(2 * ph + k)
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


# 8. 紅果閃一下（六境共用，一輪 70% 那格最亮）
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


thread_s = np.clip((xx - THREAD_X0) / (THREAD_X1 - THREAD_X0), 0, 1).astype(np.float32)


def frame_at(i):
    t, w = i / N, 2 * math.pi
    f = bg.copy()
    waterfall(f, t)
    falling_petals(f, t)
    POT_T, v, (sx, sy) = pot_at(t)
    # 腳踩的那點跟著鍋蓋往下沉
    fdx = (FOOT[0] - POT_BASE[0]) * (sx - 1)
    fdy = (FOOT[1] - POT_BASE[1]) * (sy - 1)
    CH, (tx, ty) = char_at(t, fdx, fdy)
    speed_lines(f, t, (tx, ty))
    shock_ring(f, t)
    ddx = dust_w * (4 * np.sin(yy / 40 + w * t) + 2 * np.sin(xx / 60 - w * 2 * t))
    ddy = dust_w * (4 * np.sin(xx / 50 + w * t) + 2 * np.cos(yy / 35 + w * 2 * t))
    over(f, remap(dust, xx + ddx, yy + ddy))
    dust_puffs(f, t)
    top_dy = (DIZZY_C[1] - POT_BASE[1]) * (sy - 1)
    dizzy_stars(f, t, False, top_dy)
    over(f, POT_T)
    draw_rocks(f, t)
    over(f, CH)
    dizzy_stars(f, t, True, top_dy)
    # 金線：額頭那頭跟著人蔘精、小元嬰那頭跟著小元嬰
    my_ = -9 * math.sin(w * t + 1.8)
    tdx = thread_s * tx
    tdy = (1 - thread_s) * my_ + thread_s * ty
    th = remap(thread, xx - tdx, yy - tdy)
    th_glow = cv2.GaussianBlur(th[..., 3], (0, 0), 6) * 0.9
    spark = np.exp(-((xx - FOREHEAD[0] - tx) ** 2 + (yy - FOREHEAD[1] - ty) ** 2) / (2 * 14.0 ** 2)) * (0.75 + 0.25 * math.sin(w * 3 * t))
    f[...] = f + (255 - f) * np.clip(th_glow + spark, 0, 1)[..., None] * np.array([1.0, 0.85, 0.4], np.float32)
    over(f, np.clip(th * 1.5, 0, 1))
    over(f, warp(mini, MINI_C, 0, 1, 1, 0, my_))
    glow = np.exp(-((xx - MINI_C[0]) ** 2 + (yy - MINI_C[1] - my_) ** 2) / (2 * 110.0 ** 2)) * (0.10 + 0.22 * (0.5 + 0.5 * math.sin(w * 3 * t)))
    f[...] = f + (255 - f) * glow[..., None] * np.array([1.0, 0.88, 0.5], np.float32)
    for p in petal_list:
        x0, y0, x1, y1 = p["box"]
        img = warp(p["img"], p["c"], p["sgn"] * 18 * math.sin(w * t + p["ph2"]), 1, 1,
                   6 * math.cos(w * t + p["ph"] * 6.28), 6 * math.sin(w * t + p["ph"] * 6.28))
        over_at(f, img, p["box"])
    sparkle(f, t, (BERRY[0] + tx, BERRY[1] + ty))
    return np.clip(f, 0, 255).astype(np.uint8)


CHECK = (0, 2, 3, 6, 9, 14, 18, 36, 39)
if QUICK:
    for i in CHECK:
        Image.fromarray(frame_at(i)).save(os.path.join(CHK, f"第{i:02d}格.png"))
    sheet = Image.new("RGB", (336 * 4 + 24, 420), "white")
    for k, i in enumerate((0, 3, 9, 14)):
        sheet.paste(Image.open(os.path.join(CHK, f"第{i:02d}格.png")).resize((336, 420), Image.LANCZOS), (k * 344, 0))
    sheet.save(os.path.join(CHK, "_手機大小四格.png"))
    raise SystemExit("快看 ok")

mp4 = os.path.join(out, "元嬰_待機預覽_v8.mp4")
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
    if i in (0, 3, 9, 14):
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
gif = os.path.join(out, "元嬰_待機預覽_v8_336x420.gif")
pal = "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a"
if subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP), "-vf", pal, "-loop", "0", gif]).returncode:
    raise SystemExit("gif 失敗")
old_gif = os.path.join(out, "元嬰_待機預覽_v6_336x420.gif")
cmp_gif = os.path.join(out, "元嬰_前後對照_v6_v8_336x420.gif")
if subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", old_gif, "-i", gif, "-filter_complex",
                   "[0:v][1:v]hstack=inputs=2,split[a][b];[a]palettegen=max_colors=220[p];[b][p]paletteuse=dither=sierra2_4a",
                   "-loop", "0", cmp_gif]).returncode:
    raise SystemExit("前後對照 gif 失敗")
print("ok")
