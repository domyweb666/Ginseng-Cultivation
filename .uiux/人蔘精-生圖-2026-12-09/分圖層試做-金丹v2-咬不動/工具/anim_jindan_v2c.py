"""金丹 v2「咬不動」待機動畫，v2c（2026-12-12）：上排牙整排疊到人蔘精前面。
用法（在 分圖層試做-金丹v2-咬不動/ 裡）: PYTHONIOENCODING=utf-8 python 工具/anim_jindan_v2c.py [--check]
跟 v2b 的差別：
- 上顎整排牙（頭頂正上方、紅果和葉子上方、右眼上面那兩顆都算）切出來疊在他前面，跟著上顎動；切法改成整顆填滿（陰影裡的灰米色牙也實心）
- 右眼上面那兩顆牙尖不能壓到眼睛：上顎整段往上抬（張開 -6.25 度、咬到底 -1.75 度，行程一樣 4.5 度），
  鍋子使勁壓扁從 0.024 減到 0.012、咬住時抖從 0.5 度減到 0.35 度；96 格都算過牙跟眼睛（上緣往上留 3 像素）不重疊
- 金光芒放在新的牙尖碰觸點：左獠牙壓左葉、右邊那顆壓頭右上緣（碎牙從這兩點噴）、頭頂那顆壓紅果（小），下排兩個小的照舊
輸出 金丹v2_待機預覽_特效_v2c.mp4／_336x420.gif、檢查格_v2c/；不加 OUTDIR 跑時順便出 ../妖怪鍋成品/v4/realm1.mp4、realm1_第0格.jpg、
複製到 ../妖怪鍋成品/目前採用/2金丹_realm1.mp4（舊檔第一次跑改名加 _v2b），前後對照 gif（左 v2b 右 v2c）、規格與接縫_v2c.txt。

故事：妖怪鍋把人蔘精含在嘴裡想咬下去，金丹護體咬不動，牙崩了、痛到流淚；人蔘精照樣喝茶。
圖層（全部是 Gemini 的像素，原圖只拿來核對）：
  拆層/拆層_1/  0 背景、1 嘴裡（喉嚨、後排下牙）、2 上顎（眼睛、眉、上排牙）、3 角色（沒用，下面拆得更細）、
               4 鍋子前半（前排下牙、鍋肚、煮紙、環耳、腳）、5 飛出去的碎牙、淚、金光（只拿碎牙和淚當素材）
  拆層/拆層_2手杯/ 0 角色身體（拿掉手和茶杯，底下補好）、1 雙手＋茶杯＋熱氣
疊法：背景 → 背景特效 → 嘴裡 → 上顎（含臉上的淚）→ 角色身體 → 雙手茶杯 → 金丹護體光 → 上排整排牙 → 鍋子前半（含下排前牙） → 金光芒 → 淚滴 → 碎牙 → 紅果星芒
一輪 4 秒（96 格），鍋子咬兩口：猛咬下去 → 撞到金光、牙崩一顆往外飛 → 咬住不放在抖 → 放鬆。
人蔘精在第二口咬住時慢慢舉杯喝一口。所有週期都是一輪的整數倍，最後一格接第一格不會跳。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "妖怪鍋成品", "工具"))
import monster_fx as mfx

CHECK_ONLY = "--check" in sys.argv
L1, L2 = os.path.join("拆層", "拆層_1"), os.path.join("拆層", "拆層_2手杯")
W, H = Image.open(os.path.join(L1, "layer_0.png")).size  # 1817x2272，座標都照這個量
FPS, LOOP = 24, 4.0
N = int(FPS * LOOP)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def load(d, i):
    a = np.array(Image.open(os.path.join(d, f"layer_{i}.png")).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:4]
    return a


def over(f, L):
    f[...] = f * (1 - L[..., 3:4]) + L[..., :3] * 255


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def smooth(u):
    u = min(max(u, 0.0), 1.0)
    return u * u * (3 - 2 * u)


def bump(t, t0, half):
    d = (t - t0 + 0.5) % 1 - 0.5
    return math.cos(math.pi / 2 * d / half) ** 2 if abs(d) < half else 0.0


def mat_about(c, rot=0.0, sx=1.0, sy=1.0, tx=0.0, ty=0.0):
    """3x3：繞 c 旋轉（正＝畫面順時針）、縮放，再平移"""
    co, si = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    A = np.array([[co * sx, -si * sy], [si * sx, co * sy]], np.float64)
    M = np.eye(3)
    M[:2, :2] = A
    M[:2, 2] = np.array(c) + np.array([tx, ty]) - A @ np.array(c)
    return M


def warpM(L, M):
    return cv2.warpAffine(L, M[:2].astype(np.float32), (W, H), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def apply(M, p):
    v = M @ np.array([p[0], p[1], 1.0])
    return float(v[0]), float(v[1])


def paint(f, cx, cy, a, rgb):
    h, w_ = a.shape
    x0, y0 = int(round(cx)) - w_ // 2, int(round(cy)) - h // 2
    X0, Y0, X1, Y1 = max(x0, 0), max(y0, 0), min(x0 + w_, W), min(y0 + h, H)
    if X0 >= X1 or Y0 >= Y1:
        return
    aa = a[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0, None]
    f[Y0:Y1, X0:X1] = f[Y0:Y1, X0:X1] * (1 - aa) + np.asarray(rgb, np.float32) * aa


def blob(sigma):
    r = int(sigma * 3) + 2
    py, px = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    return np.exp(-(px ** 2 + py ** 2) / (2 * sigma ** 2))


def star(arm, width, core):
    r = int(arm) + 2
    py, px = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)

    def one(a, b, L, wd):
        k = np.clip(1 - np.abs(a) / L, 0, 1)
        return k ** 1.5 * np.exp(-(b / (wd * k + 0.8)) ** 2)

    d1, d2 = (px + py) / math.sqrt(2), (px - py) / math.sqrt(2)
    s = np.maximum.reduce([one(py, px, arm, width), one(px, py, arm, width),
                           one(d1, d2, arm * 0.42, width * 0.7), one(d2, d1, arm * 0.42, width * 0.7)])
    return np.clip(s + np.exp(-(px ** 2 + py ** 2) / (2 * core ** 2)), 0, 1)


def sprite_put(f, spr, cx, cy, rot=0.0, scale=1.0, alpha=1.0):
    """把預乘 RGBA 小圖以 (cx,cy) 為中心旋轉縮放後蓋上去"""
    h, w_ = spr.shape[:2]
    R = int(math.hypot(h, w_) * scale / 2) + 3
    M = cv2.getRotationMatrix2D((w_ / 2, h / 2), -rot, scale)
    M[:, 2] += [R - w_ / 2, R - h / 2]
    s = cv2.warpAffine(spr, M, (2 * R, 2 * R), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)) * alpha
    x0, y0 = int(round(cx)) - R, int(round(cy)) - R
    X0, Y0, X1, Y1 = max(x0, 0), max(y0, 0), min(x0 + 2 * R, W), min(y0 + 2 * R, H)
    if X0 >= X1 or Y0 >= Y1:
        return
    s = s[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]
    f[Y0:Y1, X0:X1] = f[Y0:Y1, X0:X1] * (1 - s[..., 3:4]) + s[..., :3] * 255


# ===================== 圖層 =====================
bg = load(L1, 0)[..., :3] * 255
throat, jaw, front, fxl = load(L1, 1), load(L1, 2), load(L1, 4), load(L1, 5)
body, hands = load(L2, 0), load(L2, 1)


def erase_chips(L, boxes):
    """鍋肚上 Gemini 畫了兩塊貼著的碎牙（不會動，看起來像黏在鍋上），用周圍的鐵補掉"""
    rgb = np.clip(L[..., :3] / np.maximum(L[..., 3:4], 1e-3), 0, 1)
    m = np.zeros((H, W), np.uint8)
    for x0, y0, x1, y1 in boxes:
        reg = rgb[y0:y1, x0:x1]
        m[y0:y1, x0:x1] = ((reg.mean(-1) > 0.5) | (reg.max(-1) - reg.min(-1) < 0.25) & (reg.mean(-1) > 0.38)).astype(np.uint8)
    m = cv2.dilate(m, disk(7))
    fixed = cv2.inpaint((rgb * 255).astype(np.uint8), m, 11, cv2.INPAINT_TELEA).astype(np.float32) / 255
    out = L.copy()
    out[..., :3] = np.where(m[..., None] > 0, fixed * L[..., 3:4], L[..., :3])
    return out


front = erase_chips(front, [(482, 1525, 582, 1676), (632, 1609, 674, 1663)])

# 第 5 層只拿兩種素材：上顎臉上那兩道淚（貼回上顎，跟著上顎動）、碎牙和一顆淚滴（當會飛的小圖）
_tear_boxes = [(960, 425, 1150, 575), (405, 600, 560, 1005), (330, 675, 400, 770)]
_tm = np.zeros((H, W), np.float32)
for x0, y0, x1, y1 in _tear_boxes:
    _tm[y0:y1, x0:x1] = 1
jaw_tears = fxl * _tm[..., None]
jaw = jaw_tears + jaw * (1 - jaw_tears[..., 3:4])


def cut_teeth(L, seeds, grow=6):
    """從圖層裡把指定的幾顆牙（含黑色外框）切出來。seeds：每顆牙裡面的一個點"""
    rgb = np.clip(L[..., :3] / np.maximum(L[..., 3:4], 1e-3), 0, 1)
    hsv = cv2.cvtColor((rgb * 255).astype(np.uint8), cv2.COLOR_RGB2HSV)
    cream = (L[..., 3] > 0.5) & (hsv[..., 2] > 150) & (hsv[..., 1] < 120) & (hsv[..., 0] < 40)
    cream = cv2.morphologyEx(cream.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    _, lab = cv2.connectedComponents(cream)
    sel = np.isin(lab, [lab[y, x] for x, y in seeds if lab[y, x] > 0]).astype(np.uint8)
    dark = (hsv[..., 2] < 125) & (L[..., 3] > 0.5)
    ring = cv2.dilate(sel, disk(grow)) & dark.astype(np.uint8)
    m = cv2.morphologyEx(sel | ring, cv2.MORPH_CLOSE, disk(2)).astype(np.float32)
    m = cv2.GaussianBlur(m, (0, 0), 0.8)
    return L * m[..., None]


def upper_row_seeds(L):
    """上顎整排牙每顆裡面的一個點：奶油色區塊裡，上緣在鍋蓋邊（y>=565）以下、夠大的；
    左眼下緣那三小塊（眼白、淚光）排掉"""
    rgb = np.clip(L[..., :3] / np.maximum(L[..., 3:4], 1e-3), 0, 1)
    hsv = cv2.cvtColor((rgb * 255).astype(np.uint8), cv2.COLOR_RGB2HSV)
    cream = (L[..., 3] > 0.5) & (hsv[..., 2] > 150) & (hsv[..., 1] < 120) & (hsv[..., 0] < 40)
    cream = cv2.morphologyEx(cream.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(cream)
    seeds = []
    for i in range(1, n):
        x, y, w, h, a = st[i]
        if a < 350 or y < 565 or (x + w < 650 and y < 660):
            continue
        ys, xs = np.where(lab == i)
        k = len(ys) // 2
        seeds.append((int(xs[k]), int(ys[k])))
    return seeds


# v2c：上排牙整排（鍋蓋垂下來那一整排，含他頭頂正上方、紅果和葉子上方那幾顆、右眼上面那兩顆）
# 全部從上顎切出來，疊在人蔘精前面、跟著上顎動，牙尖壓在紅果、葉子、頭頂上
def cut_teeth_full(L, seeds, grow=7):
    """v2c 的切牙：v2b 的 cut_teeth 只抓得到亮的奶油色，右邊那排在陰影裡的灰米色牙會切成空心（疊到前面看得到後面的葉子）。
    這裡每顆牙用「不偏紅、夠亮」的顏色從種子長出來，加上 grow 內的黑外框，取凸包整顆填滿（牙都是凸的三角形）。
    臉上的淚先排掉，免得左下那顆牙跟淚連成一大塊"""
    rgb = np.clip(L[..., :3] / np.maximum(L[..., 3:4], 1e-3), 0, 1)
    hsv = cv2.cvtColor((rgb * 255).astype(np.uint8), cv2.COLOR_RGB2HSV)
    toothy = (L[..., 3] > 0.5) & (hsv[..., 2] > 118) & (hsv[..., 1] < 115) & ((hsv[..., 0] < 40) | (hsv[..., 1] < 40))
    toothy &= jaw_tears[..., 3] < 0.2
    toothy = cv2.morphologyEx(toothy.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    _, lab = cv2.connectedComponents(toothy)
    dark = ((hsv[..., 2] < 125) & (L[..., 3] > 0.5)).astype(np.uint8)
    m = np.zeros((H, W), np.uint8)
    for x, y in seeds:
        if lab[y, x] == 0:
            continue
        c = (lab == lab[y, x]).astype(np.uint8)
        u = c | (cv2.dilate(c, disk(grow)) & dark)
        cv2.fillConvexPoly(m, cv2.convexHull(cv2.findNonZero(u)), 1)
    m &= (L[..., 3] > 0.5).astype(np.uint8)
    m = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 0.8)
    return L * m[..., None]


FRONT_UP_SEEDS = upper_row_seeds(jaw)
jaw_front = cut_teeth_full(jaw, FRONT_UP_SEEDS)


def cut_sprite(box, thr=0.4):
    x0, y0, x1, y1 = box
    s = fxl[y0:y1, x0:x1].copy()
    m = (s[..., 3] > thr).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    k = 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))
    keep = cv2.GaussianBlur(cv2.dilate((lab == k).astype(np.uint8), disk(3)).astype(np.float32), (0, 0), 1.0)
    return s * keep[..., None]


CHIPS = [cut_sprite(b) for b in [(1440, 1080, 1540, 1190), (200, 1188, 305, 1318), (1325, 1468, 1425, 1612), (478, 1520, 588, 1680)]]
DROP = cut_sprite((1195, 793, 1245, 878))

# ===================== 位置（1817x2272 量的） =====================
POT_PIVOT = (895.0, 2130.0)   # 鍋底中間，鍋子使勁時以這裡為軸壓扁
HINGE = (300.0, 1110.0)       # 上顎左邊的鉸鏈
# v2c：上排牙整排在他前面，右眼上面那兩顆牙尖不能壓到眼睛，所以上顎整段往上抬：
# 張開時 THETA_OPEN、咬到底時 THETA_BITE（咬合行程一樣 4.5 度），咬住時抖 HOLD_SHAKE 度
THETA_BITE = float(os.environ.get("THETA_BITE", "-1.75"))
THETA_OPEN = THETA_BITE - 4.5
HOLD_SHAKE = float(os.environ.get("HOLD_SHAKE", "0.35"))
HINGE_BITE = THETA_BITE
SQY = float(os.environ.get("SQY", "0.012"))  # 鍋子使勁時壓扁的量（v2b 是 0.024）
SQX = SQY * 0.02 / 0.024
# 金光芒的位置 = 牙咬到底時牙尖碰到他的地方（x, y, 大小，鍋子座標，上顎轉 THETA_BITE 後的位置）：
# 上排：左大獠牙尖 634,863 壓在左葉、右葉旁那顆牙尖 1106,869 壓在頭右上緣（碎牙從這兩點噴）、
# 頭頂正上方那顆牙尖 815,711 壓在紅果上（小一點）；額頭上那兩顆離眼睛太近，不放光芒免得蓋到眼睛。
# 下排前牙尖頂在袍子上（729,1293、1137,1305）兩個小的
_MB = mat_about(HINGE, THETA_BITE)
BURSTS = [(*apply(_MB, (634.0, 863.0)), 0.78),
          (*apply(_MB, (1106.0, 869.0)), 0.78),
          (*apply(_MB, (815.0, 711.0)), 0.55),
          (729.0, 1300.0, 0.5), (1137.0, 1312.0, 0.5)]
CUP = (965.0, 1125.0)         # 茶杯中心
BODY_PIVOT = (880.0, 1540.0)  # 呼吸的軸（腳底）
PENDANT = (975.0, 1292.0)
BERRY = (855.0, 698.0)        # 最上面那顆紅果的白色高光
TEAR_SPAWN = [((478.0, 992.0), 0.10), ((1108.0, 560.0), 0.62)]  # 上顎臉上兩道淚的末端，滴落的時間

PH0 = 0.42  # 第 0 格落在第一口剛咬下去之後（金光正亮、碎牙剛飛出去），靜態墊底圖也看得懂


def bite(t):
    """回傳 (上顎往下的角度, 使勁程度 0~1, 金光閃 0~1, 這一口是第幾口, 咬到後經過的時間 d)"""
    p = (2 * t + PH0) % 1.0
    k = int(math.floor(2 * t + PH0)) % 2
    if p < 0.25:
        env = 0.0
    elif p < 0.33:
        env = smooth((p - 0.25) / 0.08)
    elif p < 0.72:
        env = 1.0
    elif p < 0.92:
        env = 1 - smooth((p - 0.72) / 0.20)
    else:
        env = 0.0
    hold = 1.0 if 0.33 <= p < 0.72 else 0.0
    ang = THETA_OPEN + (THETA_BITE - THETA_OPEN) * env + HOLD_SHAKE * hold * math.sin(2 * math.pi * 22 * p)
    d = (p - 0.33) % 1.0
    flash = math.exp(-d / 0.10) if d < 0.6 else 0.0
    flash = max(flash, smooth((p - 0.29) / 0.04) if 0.29 <= p < 0.33 else 0.0)
    return ang, env, flash, k, d, p


def pot_matrix(t):
    ang, env, flash, k, d, p = bite(t)
    shake = env * (0.55 + 0.45 * math.exp(-max(d, 0) / 0.15) if d < 0.6 else env * 0.55)
    tx = 8.0 * shake * math.sin(2 * math.pi * 16 * p)
    return mat_about(POT_PIVOT, 0.0, 1 + SQX * env, 1 - SQY * env, tx, 0.0)


# 金丹護體光：身體＋手的輪廓往外一圈
_cm = np.maximum(body[..., 3], hands[..., 3])
_cmb = cv2.GaussianBlur((_cm > 0.3).astype(np.float32), (0, 0), 3)
aura_ring = np.clip(cv2.GaussianBlur(cv2.dilate((_cm > 0.3).astype(np.uint8), disk(22)).astype(np.float32), (0, 0), 16) - _cmb, 0, 1)
AY0, AY1, AX0, AX1 = 560, 1640, 480, 1340  # 只在這塊算，省時間
aura_ring = aura_ring[AY0:AY1, AX0:AX1, None]
AURA_COL = np.array([1.0, 0.82, 0.38], np.float32)

# 金光芒：每個碰撞點一圈長短不一的尖刺（形狀固定，亮度、長度跟著咬合閃）
rng = np.random.default_rng(1212)
RAYS = []
for (bx, by, sc) in BURSTS:
    n = 9
    base = rng.uniform(0, 2 * math.pi)
    rays = [(base + 2 * math.pi * i / n + rng.uniform(-0.18, 0.18), rng.uniform(0.6, 1.0)) for i in range(n)]
    RAYS.append(rays)


def draw_rays(f, t, flash, env, M):
    for (bx, by, sc), rays in zip(BURSTS, RAYS):
        I = 0.14 + 0.24 * env + 0.62 * flash  # 上顎抬起來時牙尖離開光點，光芒跟著暗下去
        Ls = (0.72 + 0.4 * flash) * sc
        R = int(260 * sc * 1.15) + 20
        S = 2
        m = np.zeros((2 * R * S, 2 * R * S), np.uint8)
        for ang, ln in rays:
            r0, r1 = 30 * sc, (110 + 190 * ln) * Ls
            wd = (24 + 12 * ln) * sc
            ca, sa = math.cos(ang), math.sin(ang)
            px, py = -sa, ca
            pts = np.array([[R + ca * r0 + px * wd / 2, R + sa * r0 + py * wd / 2],
                            [R + ca * r1, R + sa * r1],
                            [R + ca * r0 - px * wd / 2, R + sa * r0 - py * wd / 2]]) * S
            cv2.fillPoly(m, [np.round(pts).astype(np.int32)], 255, lineType=cv2.LINE_AA)
        m = cv2.resize(m, (2 * R, 2 * R), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
        glow = cv2.GaussianBlur(m, (0, 0), 7)
        cx, cy = apply(M, (bx, by))
        paint(f, cx, cy, np.clip(glow * 1.4, 0, 1) * (0.8 * I), (235, 140, 20))
        paint(f, cx, cy, m * I, (255, 196, 45))
        core = cv2.erode(m, disk(int(4 * sc) + 2))
        paint(f, cx, cy, np.clip(cv2.GaussianBlur(core, (0, 0), 2) * 1.3, 0, 1) * I, (255, 246, 190))
        paint(f, cx, cy, np.clip(blob(26 * sc) * 1.5, 0, 1) * (0.55 + 0.45 * flash) * I, (255, 250, 220))


# ===================== 背景特效 =====================
# 1. 瀑布：落水那塊裡捲動直的白水紋
WF_POLY = np.array([[1335, 852], [1462, 846], [1447, 1000], [1318, 1000]], np.int32)
WX0, WY0, WX1, WY1 = 1300, 830, 1480, 1012
_wp = np.zeros((H, W), np.uint8)
cv2.fillPoly(_wp, [WF_POLY], 1)
_wp = cv2.GaussianBlur(cv2.erode(_wp, disk(3)).astype(np.float32), (0, 0), 4)[WY0:WY1, WX0:WX1]
_wreg = bg[WY0:WY1, WX0:WX1]
_water = (_wreg[..., 2] > _wreg[..., 0] + 5) | (_wreg.mean(-1) > 200)
_water = cv2.GaussianBlur(cv2.dilate(_water.astype(np.uint8), disk(2)).astype(np.float32), (0, 0), 3)
wf_w = (_wp * _water)[..., None]
WF_P = 160
_noise = rng.random((WF_P, WX1 - WX0)).astype(np.float32)
_tall = cv2.GaussianBlur(np.vstack([_noise] * 3), (0, 0), sigmaX=5, sigmaY=22)[WF_P:2 * WF_P]
wf_tex = np.clip((_tall - _tall.mean()) / _tall.std() * 0.85, -1, 1)
_wrows = np.arange(WY1 - WY0)

# 2. 右上的光束一明一暗（只動光束那個扇形）
BEAM_APEX = (1683.0, -522.0)
BX0, BY0, BX1, BY1 = 1000, 0, W, 830
_by, _bx = yy[BY0:BY1, BX0:BX1], xx[BY0:BY1, BX0:BX1]
_phi = np.degrees(np.arctan2(_bx - BEAM_APEX[0], _by - BEAM_APEX[1]))
_sector = np.clip((_phi + 29) / 4, 0, 1) * np.clip((-7 - _phi) / 4, 0, 1)
_radial = np.clip((730 - _by) / 260, 0, 1)
_breg = bg[BY0:BY1, BX0:BX1]
_rays = np.clip((_breg.mean(-1) - 170) / 60, 0, 1) * np.clip((90 - (_breg.max(-1) - _breg.min(-1))) / 60, 0, 1)
_rays = cv2.GaussianBlur(_rays.astype(np.float32), (0, 0), 6)
beam_w = (_sector * _radial * (0.35 + 0.65 * _rays)).astype(np.float32)[..., None]

# 3. 石燈籠燭火
LX0, LY0, LX1, LY1 = 1615, 960, 1765, 1060
_lreg = bg[LY0:LY1, LX0:LX1]
_lwin = ((_lreg[..., 0] > 190) & (_lreg[..., 0] - _lreg[..., 2] > 35)) | (_lreg.mean(-1) > 225)
lan_w = cv2.GaussianBlur(cv2.dilate(_lwin.astype(np.uint8), disk(2)).astype(np.float32), (0, 0), 2)[..., None]
LAN_C = (1662.0, 1010.0)
lan_halo = blob(58.0)

# 4. 藍水晶
CRYSTAL_STAR, CRYSTAL_C = (1408.0, 585.0), (1410.0, 640.0)
crystal_halo = blob(70.0)
FX_BERRY_T, FX_CRYSTAL_T = 20 / N, 70 / N


def fx_background(f, t):
    w = 2 * math.pi
    off = int(round(3 * WF_P * t))
    tex = wf_tex[(_wrows - off) % WF_P][..., None]
    reg = f[WY0:WY1, WX0:WX1]
    al = np.clip(tex, 0, 1) * 0.7 * wf_w
    ad = np.clip(-tex, 0, 1) * 0.4 * wf_w
    reg[...] = reg * (1 - al) + np.array([238, 248, 255], np.float32) * al
    reg[...] = reg * (1 - ad) + np.array([92, 148, 200], np.float32) * ad
    pl = 0.5 - 0.5 * math.cos(w * t)
    reg = f[BY0:BY1, BX0:BX1]
    reg *= 1 - 0.16 * beam_w * (1 - pl)
    reg += (255 - reg) * 0.4 * beam_w * pl * np.array([1.0, 0.93, 0.72], np.float32)
    fl = float(np.clip(0.55 + 0.25 * math.sin(w * 3 * t + 0.3) + 0.15 * math.sin(w * 7 * t + 1.3) + 0.1 * math.sin(w * 13 * t + 2.1), 0, 1))
    reg = f[LY0:LY1, LX0:LX1]
    dim = lan_w * (1 - fl) * 0.9
    reg[...] = reg * (1 - dim) + reg * np.array([0.78, 0.6, 0.42], np.float32) * dim
    reg += (255 - reg) * lan_w * (fl * 0.3) * np.array([1.0, 0.9, 0.6], np.float32)
    paint(f, *LAN_C, lan_halo * (0.75 * fl), (255, 170, 70))
    e = bump(t, FX_CRYSTAL_T, 0.09)
    if e > 0:
        paint(f, *CRYSTAL_C, crystal_halo * (0.55 * e), (90, 180, 255))
        paint(f, *CRYSTAL_STAR, star(150 * (0.45 + 0.55 * e), 13, 15) * (0.85 * e), (80, 165, 255))
        paint(f, *CRYSTAL_STAR, star(115 * (0.45 + 0.55 * e), 6, 10) * e, (255, 255, 255))


# ===================== 人蔘精：呼吸、舉杯、熱氣 =====================
HX0, HY0, HX1, HY1 = 760, 900, 1160, 1300  # 手和茶杯那塊（含熱氣）
_hy, _hx = yy[HY0:HY1, HX0:HX1], xx[HY0:HY1, HX0:HX1]
_hd = np.hypot(_hx - CUP[0], (_hy - CUP[1]) * 1.15)
hand_w = np.clip((270 - _hd) / 170, 0, 1)
hand_w = hand_w * hand_w * (3 - 2 * hand_w)  # 茶杯整個抬，手臂越靠袖口抬越少
steam_w = np.clip((1080 - _hy) / 40, 0, 1) * np.clip((_hx - 880) / 30, 0, 1) * np.clip((1060 - _hx) / 30, 0, 1)


def sip(t):
    if t < 0.50:
        return 0.0
    if t < 0.64:
        return smooth((t - 0.50) / 0.14)
    if t < 0.80:
        return 1.0
    if t < 0.94:
        return 1 - smooth((t - 0.80) / 0.14)
    return 0.0


def hands_at(t):
    lift = 36.0 * sip(t)
    w = 2 * math.pi
    sdx = steam_w * (6 * np.sin(_hy / 26 + w * 3 * t) + 3 * np.sin(_hx / 19 - w * 2 * t))
    sdy = steam_w * (4 * np.sin(_hx / 23 + w * 2 * t))
    mx = (_hx + sdx).astype(np.float32)
    my = (_hy + lift * hand_w + sdy).astype(np.float32)
    big = np.zeros_like(hands)
    big[HY0:HY1, HX0:HX1] = cv2.remap(hands, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=(0, 0, 0, 0))
    return big


def frame_at(i):
    t = (i % N) / N
    w = 2 * math.pi
    f = bg.copy()
    fx_background(f, t)
    ang, env, flash, k, d, p = bite(t)
    Mp = pot_matrix(t)
    Mj = Mp @ mat_about(HINGE, ang)
    over(f, warpM(throat, Mp))
    over(f, warpM(jaw, Mj))
    # 人蔘精：只有很輕的呼吸，鍋子再怎麼抖他都不動
    br = math.sin(w * t)
    Mb = mat_about(BODY_PIVOT, 0.0, 1 - 0.003 * br, 1 + 0.006 * br)
    over(f, warpM(body, Mb))
    over(f, warpM(hands_at(t), Mb))
    # 金丹護體光：一陣一陣，牙撞上來那下最亮
    k_a = 0.22 + 0.5 * flash + 0.1 * (0.5 + 0.5 * math.sin(w * 4 * t))
    reg = f[AY0:AY1, AX0:AX1]
    reg += (255 - reg) * aura_ring * k_a * AURA_COL
    pa = 0.35 + 0.4 * (0.5 + 0.5 * math.sin(w * 2 * t + 0.5)) + 0.25 * flash
    px, py = apply(Mb, PENDANT)
    paint(f, px, py, blob(34.0) * (0.5 * pa), (255, 214, 110))
    over(f, warpM(jaw_front, Mj))
    over(f, warpM(front, Mp))
    draw_rays(f, t, flash, env, Mp)
    # 鍋子臉上的淚滴下來（跟著上顎動，往下掉、淡掉）
    for (sx_, sy_), t0 in TEAR_SPAWN:
        u = (t - t0) % 1.0
        if u < 0.32:
            x0, y0 = apply(Mj, (sx_, sy_))
            tau = u / 0.32
            a = min(1.0, tau / 0.12) * (1 - smooth((tau - 0.7) / 0.3))
            sprite_put(f, DROP, x0, y0 + 20 + 330 * tau * tau, 0.0, 1.25, a)
    # 碎牙：每一口崩兩顆，從碰撞點往外上方噴出、轉著掉下去
    for side, (bx, by, _) in enumerate(BURSTS[:2]):
        if d >= 0.5:
            continue
        tau = d * 2.0  # 秒（一口 2 秒）
        dirx = -1 if side == 0 else 1
        vx = dirx * (560 if (k + side) % 2 == 0 else 470)
        vy = -700 if side == 0 else -620
        x0, y0 = apply(Mp, (bx, by))
        x = x0 + vx * tau
        y = y0 + vy * tau + 0.5 * 1900 * tau * tau
        a = min(1.0, tau / 0.06) * (1 - smooth((tau - 0.7) / 0.3))
        spr = CHIPS[2 * k + side]
        sprite_put(f, spr, x, y, dirx * 760 * tau + 25 * side, 1.35, a)
    # 紅果星芒（六境共用）
    e = bump(t, FX_BERRY_T, 0.08)
    if e > 0:
        bx_, by_ = apply(Mb, BERRY)
        paint(f, bx_, by_, blob(30.0) * (0.6 * e), (255, 240, 235))
        paint(f, bx_, by_, star(115 * (0.45 + 0.55 * e), 11, 13) * e, (255, 255, 255))
    return np.clip(f, 0, 255).astype(np.uint8)


OUT = os.environ.get("OUTDIR", ".")
CHECK = (0, 10, 20, 40, 46, 52, 70, 84)
os.makedirs(os.path.join(OUT, "檢查格_v2c"), exist_ok=True)


def save_checks(get):
    smalls = []
    for i in CHECK:
        fr = get(i)
        Image.fromarray(fr).save(os.path.join(OUT, "檢查格_v2c", f"第{i:02d}格.png"))
        smalls.append(Image.fromarray(fr).resize((336, 420), Image.LANCZOS))
    sheet = Image.new("RGB", (346 * len(smalls), 420), (255, 255, 255))
    for k, im in enumerate(smalls):
        sheet.paste(im, (k * 346, 0))
    sheet.save(os.path.join(OUT, "檢查格_v2c", "手機大小_檢查格.png"))
    diff = np.abs(get(N).astype(int) - get(0).astype(int)).max()
    print("第 N 格跟第 0 格最大差", diff)


if CHECK_ONLY:
    save_checks(frame_at)
    raise SystemExit(0)

mp4 = os.path.join(OUT, "金丹v2_待機預覽_特效_v2c.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "16", mp4], stdin=subprocess.PIPE)
frames = [frame_at(i).tobytes() for i in range(N)]


def stored(i):
    return frame_at(N) if i == N else np.frombuffer(frames[i], np.uint8).reshape(H, W, 3)


save_checks(stored)
for _ in range(3):  # 重複 3 輪
    for b in frames:
        proc.stdin.write(b)
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(OUT, "金丹v2_待機預覽_特效_v2c_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
print("預覽 ok")

# ===================== 成品：v4/realm1 與 目前採用/2金丹_realm1 =====================
# 覆蓋前把舊檔（v2b 圖層版）改名加 _v2b 留著；第一次跑才改名，之後重跑只覆蓋新版
import json, shutil
if OUT == ".":
    V4 = os.path.join("..", "妖怪鍋成品", "v4")
    ADOPT = os.path.join("..", "妖怪鍋成品", "目前採用", "2金丹_realm1.mp4")
    V3 = os.path.join("..", "妖怪鍋成品", "v3", "realm1.mp4")

    def run(cmd):
        r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        if r.returncode != 0:
            raise SystemExit(" ".join(cmd) + "\n" + r.stderr[-1500:])
        return r.stdout

    for p_, old in ((os.path.join(V4, "realm1.mp4"), os.path.join(V4, "realm1_v2b.mp4")),
                    (os.path.join(V4, "realm1_第0格.jpg"), os.path.join(V4, "realm1_第0格_v2b.jpg")),
                    (ADOPT, ADOPT.replace(".mp4", "_v2b.mp4"))):
        if not os.path.exists(old):
            os.rename(p_, old)
    dst = os.path.join(V4, "realm1.mp4")
    run(["ffmpeg", "-y", "-v", "error", "-i", mp4, "-frames:v", str(N), "-an", "-c:v", "libx265", "-crf", "20", "-preset", "medium",
         "-x265-params", "log-level=error", "-tag:v", "hvc1", "-pix_fmt", "yuv420p", "-movflags", "+faststart", dst])
    run(["ffmpeg", "-y", "-v", "error", "-i", dst, "-frames:v", "1", "-q:v", "3", os.path.join(V4, "realm1_第0格.jpg")])
    shutil.copyfile(dst, ADOPT)
    cmp_gif = "金丹_前後對照_v2b_vs_v2c_336x420.gif"
    run(["ffmpeg", "-y", "-v", "error", "-i", os.path.join(V4, "realm1_v2b.mp4"), "-i", dst, "-filter_complex",
         "[0:v]scale=336:420:flags=lanczos,trim=end_frame=96,setpts=PTS-STARTPTS[a];[1:v]scale=336:420:flags=lanczos,trim=end_frame=96,setpts=PTS-STARTPTS[b];"
         "[a][b]hstack=inputs=2,fps=24,split[x][y];[x]palettegen=max_colors=200[p];[y][p]paletteuse=dither=sierra2_4a",
         "-frames:v", str(N), "-loop", "0", cmp_gif])

    def probe(p):
        j = json.loads(run(["ffprobe", "-v", "error", "-show_streams", "-show_format", "-count_frames", "-of", "json", p]))
        v = [s for s in j["streams"] if s["codec_type"] == "video"][0]
        a = [s for s in j["streams"] if s["codec_type"] == "audio"]
        head = open(p, "rb").read(4096)
        moov_first = head.find(b"moov") != -1 and (head.find(b"mdat") == -1 or head.find(b"moov") < head.find(b"mdat"))
        return {"codec": v["codec_name"], "profile": v.get("profile"), "tag": v.get("codec_tag_string"), "size": f'{v["width"]}x{v["height"]}',
                "pix_fmt": v["pix_fmt"], "fps": v["r_frame_rate"], "frames": int(v.get("nb_read_frames", 0)),
                "duration": round(float(j["format"]["duration"]), 3), "audio": len(a), "faststart": moov_first,
                "MB": round(os.path.getsize(p) / 1e6, 2)}

    def frames_of(p, n):
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-frames:v", str(n), "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
        return np.frombuffer(raw, np.uint8).reshape(-1, 1260, 1008, 3).astype(np.int16)

    a_, b_ = probe(V3), probe(dst)
    lines = ["項目\tv3 realm1\tv4 realm1（v2c）\t一樣？"]
    for k_ in a_:
        same = "（大小不比）" if k_ == "MB" else ("一樣" if a_[k_] == b_[k_] else "不同")
        lines.append(f"{k_}\t{a_[k_]}\t{b_[k_]}\t{same}")
    fr = frames_of(dst, N)
    adj = [np.abs(fr[i + 1] - fr[i]).mean() for i in range(N - 1)]
    src = frames_of(mp4, N + 1)
    sadj = [np.abs(src[i + 1] - src[i]).mean() for i in range(N)]
    lines.append(f"成品相鄰差 {min(adj):.2f}~{max(adj):.2f}，成品末格接首格 {np.abs(fr[0] - fr[-1]).mean():.2f}")
    lines.append(f"來源相鄰差 {min(sadj[:-1]):.2f}~{max(sadj[:-1]):.2f}，來源第 95 格接第 96 格（接縫） {sadj[-1]:.2f}")
    lines.append(f"目前採用/2金丹_realm1.mp4 跟 v4/realm1.mp4 同一份：{open(ADOPT, 'rb').read() == open(dst, 'rb').read()}")
    txt = "\n".join(lines)
    open("規格與接縫_v2c.txt", "w", encoding="utf-8").write(txt + "\n")
    print(txt)
