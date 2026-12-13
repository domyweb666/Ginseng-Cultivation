# 化神妖怪鍋 v5（2026-12-12）：斗笠換成定稿 10 號的黑鐵鍋蓋（Gemini 另外畫的透明層），鍋蓋眼睛偶爾往上翻、蓋緣牙齒偶爾咬空氣。其他照 anim_huashen_妖怪鍋.py。
"""化神待機動畫：鍋蓋斗笠微微晃、半閉的眼睛偶爾眨一下。只用 Gemini 圖層的像素。
用法: python anim_huashen.py <場景圖層資料夾> <角色圖層資料夾> <原圖> <輸出資料夾>
場景（4 層）：0 背景、1 金色風帶、2 紫藤花串、3 飄在空中的花瓣
角色（5 層）：1 身體（臉上沒有眼睛）、2 鍋蓋斗笠、3 芽、4 眼睛
疊法：背景 → 紫藤 → 金色風帶（身後段）→ 身體 → 眼睛 → 斗笠 → 芽 → 提環前緣 → 金色風帶（身前段）→ 花瓣
眼睛另外拆一層，臉請 Gemini 畫成沒有眼睛，眨眼時把眼睛往下壓扁，底下露出來的是皮膚。
原圖只拿來判斷誰擋在誰前面，畫面像素不用原圖。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

sdir, cdir, orig_path, out = sys.argv[1:5]
os.makedirs(os.path.join(out, "檢查格_妖怪鍋_v5"), exist_ok=True)
orig_img = Image.open(orig_path).convert("RGB")
W, H = orig_img.size  # 化神定稿 1122x1402
orig = np.array(orig_img).astype(np.float32) / 255
FPS, LOOP = 24, 4.0  # 得意厭世，慢
N = int(FPS * LOOP)


def gem(d, i):
    p = os.path.join(d, f"layer_{i}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺 {p}")
    a = np.array(Image.open(p).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    # Gemini 圖層外圈有很淡的半透明暗邊，收掉（金丹學到的）
    alpha = np.clip((a[..., 3:4] - 0.2) / 0.8, 0, 1)
    return np.dstack([a[..., :3] * alpha, alpha]).astype(np.float32)


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


bg = gem(sdir, 0)[..., :3] * 255
ribbon, wisteria, petals = gem(sdir, 1), gem(sdir, 2), gem(sdir, 3)
body, hat, sprout, eyes = gem(cdir, 1), gem(cdir, 2), gem(cdir, 3), gem(cdir, 4)
MDIR = os.environ.get("MONSTER_DIR", os.path.join("妖怪鍋", "鍋子圖層"))  # v3 的斗笠圖層，只拿來判斷前後（芽、風帶），不畫
hat = gem(MDIR, 2)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)

# ===================== v5：黑鐵鍋蓋（定稿 10 號） =====================
# Gemini 照原圖＋定稿 10 號另外畫的透明層（妖怪鍋_v5/生圖_1/layer_1.png）。Gemini 把鍋蓋放低了，
# 前排牙尖蓋到角色自己的眼睛（從 553 開始），整頂往上平移 LID_DY；寬度、傾斜照原本斗笠，不縮放。
LID_PATH = os.environ.get("LID_PATH", os.path.join("妖怪鍋_v5", "生圖_1", "layer_1.png"))
LID_DX, LID_DY = float(os.environ.get("LID_DX", "0")), float(os.environ.get("LID_DY", "-58"))
_lid = gem(os.path.dirname(LID_PATH), int(os.path.basename(LID_PATH)[6:-4]))
lid = cv2.warpAffine(_lid, np.float32([[1, 0, LID_DX], [0, 1, LID_DY]]), (W, H), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))
_ly, _lx = np.where(lid[..., 3] > 0.5)
print("鍋蓋範圍", _lx.min(), _lx.max(), _ly.min(), _ly.max())


def comp(layers):
    base = bg / 255
    for L in layers:
        base = L[..., :3] + base * (1 - L[..., 3:4])
    return base


def visible_in_orig(layer, under, grow=2, min_area=60):
    """layer 在原圖裡看得到的部分：原圖在這裡比較像 layer，不像底下那張。"""
    rgb = np.where(layer[..., 3:4] > 0, layer[..., :3] / np.maximum(layer[..., 3:4], 1e-3), 0)
    e_layer = np.abs(orig - rgb).sum(-1)
    e_under = np.abs(orig - under).sum(-1)
    m = ((layer[..., 3] > 0.5) & (e_layer + 0.06 < e_under)).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, disk(2))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, disk(4))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros_like(m)
    for k in range(1, n):
        if st[k, cv2.CC_STAT_AREA] > min_area:
            keep[lab == k] = 1
    a = cv2.GaussianBlur(cv2.dilate(keep, disk(grow)).astype(np.float32), (0, 0), 1.2)
    return layer * np.minimum(a, 1)[..., None]


# Gemini 把紫藤畫得比原圖多一大片（左上的樹幹被蓋掉、右邊那叢變大），芽的莖也一路畫到斗笠下面蓋住「煮」字，
# 兩層都只留原圖看得到的部分
wisteria = visible_in_orig(wisteria, comp([]), min_area=200)
sprout = visible_in_orig(sprout, comp([wisteria, ribbon, body, eyes, hat]), min_area=200)
print("紫藤留下", int((wisteria[..., 3] > 0.5).sum()), "芽留下", int((sprout[..., 3] > 0.5).sum()))
# 金色風帶哪幾段在角色前面
ribbon_front = visible_in_orig(ribbon, comp([wisteria, ribbon, body, eyes, hat, sprout]))
ribbon_front_w = np.where(ribbon[..., 3:4] > 1e-3, ribbon_front[..., 3:4] / np.maximum(ribbon[..., 3:4], 1e-3), 0)
# 提環前緣：芽的莖從提環中間穿出來，提環前面那截要蓋在莖上。只看提環附近，免得葉子擺過去被斗笠蓋掉。
RING_BOX = (440, 340, 575, 425)
ring_zone = np.zeros((H, W), np.float32)
ring_zone[RING_BOX[1]:RING_BOX[3], RING_BOX[0]:RING_BOX[2]] = 1
ring_front = visible_in_orig(hat, comp([wisteria, ribbon, body, eyes, hat, sprout])) * ring_zone[..., None]
print("風帶在前面", int((ribbon_front[..., 3] > 0.5).sum()), "提環前緣", int((ring_front[..., 3] > 0.5).sum()))
# v5：新鍋蓋沒有提環可以穿，芽的莖改成從蓋頂一個小洞冒出來。莖在蓋頂以下的那截剪掉，洞口畫一個深色小橢圓。
STEM_X0, STEM_X1 = 485, 535  # 莖的左右範圍（只剪這條，葉子不動）
HOLE_Y = 358.0  # 提把底下的蓋頂（往上平移 58 之後 x=500 那欄蓋頂從 351 開始），洞口中心再往下一點
_stem_cut = ((xx >= STEM_X0) & (xx < STEM_X1) & (yy > HOLE_Y)).astype(np.float32)
_stem_cut = cv2.GaussianBlur(_stem_cut, (0, 0), 1.5)
sprout = sprout * (1 - _stem_cut)[..., None]
_sx = np.where(sprout[int(HOLE_Y) - 3, STEM_X0:STEM_X1, 3] > 0.5)[0]
HOLE_C = (STEM_X0 + (float(_sx.mean()) if len(_sx) else 25.0), HOLE_Y)
HOLE_RX = (len(_sx) / 2 + 9) if len(_sx) else 18
_hole = np.clip(1 - np.sqrt(((xx - HOLE_C[0]) / HOLE_RX) ** 2 + ((yy - HOLE_C[1]) / 6.5) ** 2), 0, 1)
_hole = np.clip(_hole * 4, 0, 1) * (lid[..., 3] > 0.5)
lid[..., :3] = lid[..., :3] * (1 - _hole[..., None]) + np.array([0.09, 0.07, 0.06], np.float32) * _hole[..., None] * lid[..., 3:4]
print("蓋頂小洞", HOLE_C, HOLE_RX)

# 鍋蓋的小動作：眼睛偶爾不甘心地往上翻（眼珠往上縮進眼皮，剩眼白）、蓋緣牙齒偶爾咬一下空氣（牙往下伸長再啪一下收回）
_lv = lid[..., :3].max(-1)
_lbright = ((_lv > 0.78) & (_lv - lid[..., :3].min(-1) < 0.28) & (lid[..., 3] > 0.8)).astype(np.uint8)
_n, _lab, _st, _ = cv2.connectedComponentsWithStats(_lbright)
TEETH_TOP = 488 + (LID_DY + 58)  # 牙根最高到這（往上平移 58 後量的），再上面是蓋緣的亮面
lid_eyes, lid_teeth = [], []
for k in range(1, _n):
    x_, y_, w_, h_, area = _st[k]
    cx_ = x_ + w_ / 2
    if area > 900 and 380 < y_ < 470 and w_ > 60:  # 鍋蓋的兩顆眼白
        m_ = (_lab == k).astype(np.uint8)
        hull = cv2.convexHull(cv2.findNonZero(m_))
        op = np.zeros((H, W), np.uint8)
        cv2.fillConvexPoly(op, hull, 1)
        op = cv2.erode(op, disk(1))
        x0, y0, x1, y1 = x_ - 10, y_ - 14, x_ + w_ + 10, y_ + h_ + 10
        opc = op[y0:y1, x0:x1].astype(bool)
        pup = opc & (_lv[y0:y1, x0:x1] < 0.45)  # 眼珠（深色，連裡面的白色反光一起）
        pup = cv2.morphologyEx(pup.astype(np.uint8), cv2.MORPH_CLOSE, disk(3)).astype(bool) & opc
        rgb8 = np.clip(lid[y0:y1, x0:x1, :3] / np.maximum(lid[y0:y1, x0:x1, 3:4], 1e-3) * 255, 0, 255).astype(np.uint8)
        white = cv2.inpaint(rgb8, cv2.dilate(pup.astype(np.uint8), disk(2)), 5, cv2.INPAINT_TELEA).astype(np.float32) / 255
        pm = cv2.GaussianBlur(cv2.dilate(pup.astype(np.uint8), disk(1)).astype(np.float32), (0, 0), 0.8)
        lid_eyes.append(dict(box=(x0, y0, x1, y1), op=cv2.GaussianBlur(opc.astype(np.float32), (0, 0), 0.7),
                             white=white, pup=np.dstack([rgb8.astype(np.float32) / 255 * pm[..., None], pm])))
# 牙：門檻放寬一點（牙的陰影面比眼白暗），牙根在 TEETH_TOP 以下、細長的亮塊
_tb = ((_lv > 0.70) & (_lv - lid[..., :3].min(-1) < 0.35) & (lid[..., 3] > 0.8)).astype(np.uint8)
_n2, _lab2, _st2, _ = cv2.connectedComponentsWithStats(_tb)
for k in range(1, _n2):
    x_, y_, w_, h_, area = _st2[k]
    if not (y_ >= TEETH_TOP and h_ >= 15 and w_ < 60 and area > 60):
        continue
    m_ = cv2.dilate((_lab2[y_:y_ + h_, x_:x_ + w_] == k).astype(np.uint8), disk(1))
    x0, y0, x1, y1 = x_ - 4, y_, x_ + w_ + 4, y_ + h_ + 4
    mm = np.zeros((y1 - y0, x1 - x0), np.float32)
    mm[:h_, 4:4 + w_] = m_
    mm = cv2.dilate(mm, disk(3))  # 連外面的深色描邊
    mm[:3] = 0
    lid_teeth.append(dict(box=(x0, y0, x1, y1), img=lid[y0:y1, x0:x1] * mm[..., None]))
print("鍋蓋眼睛", len(lid_eyes), "牙", len(lid_teeth))
LID_EYE_UP = 13.0  # 眼珠往上翻多少像素（手機上約 4 像素）
LID_BITE = 0.4     # 咬的時候牙伸長多少（四成）


def lid_roll(t):
    """眼睛往上翻：0.34 開始翻、0.40 翻到頂，撐到 0.50，0.56 翻回來（避開紅果閃 0.27、角色眨眼 0.62）"""
    if 0.34 <= t < 0.40:
        return 0.5 - 0.5 * math.cos(math.pi * (t - 0.34) / 0.06)
    if 0.40 <= t < 0.50:
        return 1.0
    if 0.50 <= t < 0.56:
        return 0.5 + 0.5 * math.cos(math.pi * (t - 0.50) / 0.06)
    return 0.0


def lid_bite(t):
    """咬空氣兩下（0.80～0.92）：牙慢慢伸長（張口），一格就啪地收回，收回那格整頂往下頓一下。回傳（伸長 0～1, 往下頓的像素）"""
    for t0 in (0.80, 0.865):
        d = t - t0
        if 0 <= d < 0.035:
            return 0.5 - 0.5 * math.cos(math.pi * d / 0.035), 0.0
        if 0.035 <= d < 0.06:
            return 0.0, 4.0 * (1 - (d - 0.035) / 0.025)
    return 0.0, 0.0


def lid_at(t):
    r, (b, jolt) = lid_roll(t), lid_bite(t)
    if r <= 0 and b <= 0:
        return lid, jolt
    L = lid.copy()
    if r > 0:
        for e in lid_eyes:
            x0, y0, x1, y1 = e["box"]
            reg = L[y0:y1, x0:x1]
            op = e["op"][..., None]
            reg[..., :3] = reg[..., :3] * (1 - op) + e["white"] * op  # 先擦掉眼珠，剩眼白
            pu = affine(e["pup"], (0, 0), 0, 1, 1, 0, -LID_EYE_UP * r, (x1 - x0, y1 - y0)) * op  # 眼珠往上，眼皮外面的切掉
            reg[..., :3] = pu[..., :3] + reg[..., :3] * (1 - pu[..., 3:4])
    if b > 0:
        for tt in lid_teeth:
            x0, y0, x1, y1 = tt["box"]
            ext = int(math.ceil((y1 - y0) * LID_BITE * b)) + 2
            img = np.zeros((y1 - y0 + ext, x1 - x0, 4), np.float32)
            img[:y1 - y0] = tt["img"]
            st_ = affine(img, (0, 0), 0, 1, 1 + LID_BITE * b, 0, 0, (x1 - x0, y1 - y0 + ext))  # 以牙根為軸往下拉長
            Y1 = min(y1 + ext, H)
            reg = L[y0:Y1, x0:x1]
            st_ = st_[:Y1 - y0]
            reg[...] = st_ + reg * (1 - st_[..., 3:4])
    return L, jolt

FOOT = (522.0, 1252.0)        # 腳底中間，呼吸的軸
HAT_PIVOT = (520.0, 520.0)     # 斗笠壓在頭頂的地方
STEM = (502.0, 420.0)          # 芽從提環冒出來的地方
EYE_BOXES = [(466, 560, 95, 48), (611, 549, 57, 32)]  # 左眼、右眼（從眼睛層量的）
# 眼睛層拆成左右兩塊，各自以下緣為軸壓扁
eye_parts = []
for x, y, w_, h_ in EYE_BOXES:
    m = np.zeros((H, W), np.float32)
    m[y - 6:y + h_ + 6, x - 6:x + w_ + 6] = 1
    eye_parts.append((eyes * m[..., None], (x + w_ / 2, y + h_ + 2)))

# 披風左邊那大片：越往左越飄
cape_w = (np.clip((360 - xx) / 330, 0, 1) * np.clip((yy - 820) / 60, 0, 1) * np.clip((1160 - yy) / 60, 0, 1)).astype(np.float32)
cape_w = cv2.GaussianBlur(cape_w, (0, 0), 15)
# 紫藤：左上那叢從上面垂下來，越下面擺越多；右邊那叢小幅擺
wis_w = np.where(xx < 800, np.clip((yy - 40) / 450, 0, 1), 0.45 * np.clip((yy - 520) / 500, 0, 1)).astype(np.float32)
wis_w = cv2.GaussianBlur(wis_w, (0, 0), 10)
rib_w = cv2.GaussianBlur(cv2.dilate((ribbon[..., 3] > 0.05).astype(np.uint8), disk(10)).astype(np.float32), (0, 0), 6)


def pieces(layer, min_area=20, pad=16):
    n, lab, st, cen = cv2.connectedComponentsWithStats((layer[..., 3] > 0.2).astype(np.uint8))
    rng = np.random.default_rng(11)  # 固定亂數，每次重跑一樣
    res = []
    for k in range(1, n):
        x, y, w_, h_, area = st[k]
        if area < min_area:
            continue
        x0, y0 = max(0, x - pad), max(0, y - pad)
        x1, y1 = min(W, x + w_ + pad), min(H, y + h_ + pad)
        m = cv2.dilate((lab[y0:y1, x0:x1] == k).astype(np.uint8), disk(2)).astype(np.float32)[..., None]
        res.append(dict(box=(x0, y0, x1, y1), img=layer[y0:y1, x0:x1] * m, c=(cen[k][0] - x0, cen[k][1] - y0),
                        ph=rng.uniform(0, 2 * math.pi), ph2=rng.uniform(0, 2 * math.pi), sgn=rng.choice([-1, 1])))
    return res


petal_list = pieces(petals)
print("花瓣", len(petal_list))


def remap(img, mx, my):
    return cv2.remap(img, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def affine(img, pivot, rot_deg, sx, sy, tx, ty, size=None):
    px, py = pivot
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    m = np.array([[c * sx, -s * sy, 0], [s * sx, c * sy, 0]], np.float32)
    m[:, 2] = [px + tx - (m[0, 0] * px + m[0, 1] * py), py + ty - (m[1, 0] * px + m[1, 1] * py)]
    w_, h_ = size if size else (W, H)
    return cv2.warpAffine(img, m, (w_, h_), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def over(dst, src):
    dst[...] = src[..., :3] * 255 + dst * (1 - src[..., 3:4])


def over_at(dst, src, box):
    x0, y0, x1, y1 = box
    d = dst[y0:y1, x0:x1]
    d[...] = src[..., :3] * 255 + d * (1 - src[..., 3:4])


def blink_amount(t):
    """一輪眨一次：0.62 開始閉，0.66 全閉，0.72 睜開。回傳 0（睜）～1（閉）。"""
    if 0.62 <= t < 0.66:
        return (t - 0.62) / 0.04
    if 0.66 <= t < 0.72:
        return 1 - (t - 0.66) / 0.06
    return 0.0


# ===================== 後製特效（2026-12-10） =====================
# 上面原本會動的東西都沒改，這節只加：旗幡飄、空中金色光點閃、宮殿門口金光呼吸、紫藤花瓣落下、紅果星芒。
# 全部用程式畫或拿背景圖層裡現成的像素去動，不另外生圖。所有週期都是一輪（4 秒）的整數倍，最後一格接第一格不會跳。
# 手機上立繪只有 336 寬，是原圖（1122）的 0.3 倍，所以光點、星芒、花瓣都畫得比看起來該有的大，顏色也要跟底下有對比。
fx_rng = np.random.default_rng(1210)


def bump(t, t0, half):
    """t0 前後 half 之內從 0 升到 1 再降回 0；跨一輪邊界也算得對"""
    d = (t - t0 + 0.5) % 1 - 0.5
    return math.cos(math.pi / 2 * d / half) ** 2 if abs(d) < half else 0.0


def paint(f, cx, cy, a, rgb):
    """把以 (cx, cy) 為中心的透明度小圖 a 用顏色 rgb 蓋上去，超出畫面的裁掉。rgb 可以是跟 a 一樣大的彩色圖"""
    h, w_ = a.shape
    x0, y0 = int(round(cx)) - w_ // 2, int(round(cy)) - h // 2
    X0, Y0, X1, Y1 = max(x0, 0), max(y0, 0), min(x0 + w_, W), min(y0 + h, H)
    if X0 >= X1 or Y0 >= Y1:
        return
    aa = a[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0, None]
    col = np.asarray(rgb, np.float32)
    if col.ndim == 3:
        col = col[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]
    f[Y0:Y1, X0:X1] = f[Y0:Y1, X0:X1] * (1 - aa) + col * aa


def blob(sigma):
    r = int(sigma * 3) + 2
    py, px = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    return np.exp(-(px ** 2 + py ** 2) / (2 * sigma ** 2))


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


# 1. 旗幡：四面旗的旗面（橫桿底下那塊布），照背景的金黃色挑出來。旗面從背景剪下來另外疊，
#    原本的位置用 inpaint 補成後面的宮殿、天空，旗面擺開時露出來的就是補好的背景。
#    每面旗各自剪、各自擺，免得兩面靠很近的旗互相拉到。
#    (旗面左、右、上緣=掛在橫桿的地方、燕尾凹口、燕尾尖、旗桿中線、相位、擺幅)
#    最右邊那面大半在畫面外，擺太大會露出補背景的地方，擺幅只給六成。
BANNERS = [(808, 869, 404, 514, 556, 839, 0.0, 1.0), (883, 932, 443, 530, 561, 908, 1.9, 1.0),
           (1050, 1104, 528, 632, 656, 1078, 3.6, 1.0), (1097, 1122, 453, 545, 568, 1113, 5.0, 0.6)]
POLE_HALF = 6  # 燕尾凹口底下露出來的旗桿半寬，這段不跟著旗面動
_gold = ((bg[..., 0] > 200) & (bg[..., 1] > 150) & (bg[..., 2] < 175) & (bg[..., 0] - bg[..., 2] > 70)).astype(np.uint8)
flag_mask = np.zeros((H, W), np.uint8)
pole_keep = np.zeros((H, W), np.uint8)
flags = []
for x0_, x1_, y0_, notch, y1_, pole, ph, amp_ in BANNERS:
    sub = np.zeros((H, W), np.uint8)
    sub[y0_:y1_, x0_:x1_] = _gold[y0_:y1_, x0_:x1_]
    sub[notch:y1_ + 4, pole - POLE_HALF:pole + POLE_HALF + 1] = 0
    pole_keep[notch - 2:y1_ + 12, pole - POLE_HALF - 1:pole + POLE_HALF + 2] = 1
    sub = cv2.morphologyEx(sub, cv2.MORPH_CLOSE, disk(3))
    n_, lab_, st_, _ = cv2.connectedComponentsWithStats(sub)
    if n_ > 1:  # 只留最大那塊（旗面），零星金點不要
        k_ = 1 + int(np.argmax(st_[1:, cv2.CC_STAT_AREA]))
        sub = (lab_ == k_).astype(np.uint8)
        cs, _ = cv2.findContours(sub, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        cv2.drawContours(sub, cs, -1, 1, -1)  # 把旗面裡的洞補滿
    sub = cv2.dilate(sub, disk(2))  # 連外緣的深色邊一起拿
    sub[notch:y1_ + 4, pole - POLE_HALF:pole + POLE_HALF + 1] = 0
    flag_mask |= sub
    # 這面旗的小框，留夠擺動的空間
    bx0, by0, bx1, by1 = max(x0_ - 34, 0), y0_ - 6, min(x1_ + 34, W), y1_ + 8
    a_ = cv2.GaussianBlur(sub.astype(np.float32), (0, 0), 0.8)[by0:by1, bx0:bx1]
    lay = np.dstack([bg[by0:by1, bx0:bx1] / 255 * a_[..., None], a_]).astype(np.float32)
    fy_, fx_ = yy[by0:by1, bx0:bx1], xx[by0:by1, bx0:bx1]
    s_ = np.clip((fy_ - y0_) / (y1_ - y0_), 0, 1.1)  # 0 掛在橫桿不動、1 燕尾尖
    out_ = np.clip(np.abs(fx_ - pole) / ((x1_ - x0_) / 2), 0, 1.2)  # 離旗桿多遠
    flags.append(dict(box=(bx0, by0, bx1, by1), lay=lay, fx=fx_ - bx0, fy=fy_ - by0, s=s_, out=out_, ph=ph, amp=amp_))
hole_w = (cv2.dilate(flag_mask, disk(3)) & (1 - pole_keep)).astype(np.float32)[..., None]
bg_noflag = cv2.inpaint(np.clip(bg, 0, 255).astype(np.uint8), (hole_w[..., 0] > 0).astype(np.uint8), 7, cv2.INPAINT_TELEA).astype(np.float32)
print("旗面像素", int(flag_mask.sum()))


def flag_move(fl, t):
    """一面旗每個點往左右擺多少（像素）跟亮暗（摺痕）。越往下、越往外擺越多，波從橫桿往下傳"""
    w = 2 * math.pi
    s_, ph = fl["s"], fl["ph"]
    amp = fl["amp"] * s_ ** 1.2 * (1 + 0.25 * fl["out"])
    a1, k1, a2, k2 = 9.0, 2.4, 3.5, 7.0
    dx = amp * (a1 * np.sin(w * 2 * t - k1 * s_ + ph)          # 整面晃，下面慢半拍
                + a2 * np.sin(w * 4 * t - k2 * s_ + 1.7 * ph))  # 細的波紋往下跑
    # 摺痕：布面斜的地方暗一點、正對的地方亮一點，手機上靠這個看出在飄
    slope = fl["amp"] * s_ ** 1.2 * (-k1 * a1 * np.cos(w * 2 * t - k1 * s_ + ph) - k2 * a2 * np.cos(w * 4 * t - k2 * s_ + 1.7 * ph))
    return dx, np.clip(slope / 50, -1, 1)


# 2. 空中的金色光點：畫在金色風帶那層裡的小圓點（面積 40 以上、夠圓、夠亮）。
#    每顆各自一明一暗，錯開時間；亮的時候外面加一圈金光，手機上才看得到。
_ra = ribbon[..., 3]
_n, _lab, _st, _cen = cv2.connectedComponentsWithStats((_ra > 0.35).astype(np.uint8))
sparks = []
for k in range(1, _n):
    x_, y_, w_, h_, area = _st[k]
    if area < 40 or w_ > 24 or h_ > 24 or area / (w_ * h_) < 0.5 or _ra[_lab == k].max() < 0.9:
        continue
    cx_, cy_ = float(_cen[k][0]), float(_cen[k][1])
    front_ = float(ribbon_front_w[int(cy_), int(cx_), 0]) > 0.5
    if body[int(cy_), int(cx_), 3] > 0.5 and not front_:
        continue  # 躲在角色後面的不閃
    m_ = np.zeros((H, W), np.float32)
    m_[_lab == k] = 1
    bx0, by0, bx1, by1 = max(x_ - 8, 0), max(y_ - 8, 0), min(x_ + w_ + 8, W), min(y_ + h_ + 8, H)
    m_ = cv2.GaussianBlur(cv2.dilate(m_, disk(3)), (0, 0), 2)[by0:by1, bx0:bx1]
    sparks.append(dict(c=(cx_, cy_), front=front_, box=(bx0, by0, bx1, by1), m=m_, size=math.sqrt(area / 90),
                       mul=int(fx_rng.choice([1, 2])), ph=len(sparks) * 0.382 % 1 + fx_rng.uniform(0, 0.05)))
print("金色光點", len(sparks), "在角色前面", sum(s["front"] for s in sparks))


def spark_level(s, t):
    """0（暗）～1（最亮），大部分時間偏暗，一下亮起來"""
    return (0.5 + 0.5 * math.cos(2 * math.pi * (s["mul"] * t + s["ph"]))) ** 3


def spark_gain(t):
    """金色風帶那層的亮度倍數：光點暗的時候淡到 2 成，其他地方不變"""
    g = np.ones((H, W), np.float32)
    for s in sparks:
        x0_, y0_, x1_, y1_ = s["box"]
        lv = 0.2 + 0.8 * spark_level(s, t)
        g[y0_:y1_, x0_:x1_] *= 1 - s["m"] * (1 - lv)
    return g


def fx_sparks(f, t, gdx, gdy, front):
    for s in sparks:
        if s["front"] != front:
            continue
        a = spark_level(s, t)
        if a < 0.03:
            continue
        cx, cy = s["c"]
        ix, iy = int(cy), int(cx)
        px, py = cx - gdx[ix, iy], cy - gdy[ix, iy]  # 跟著風帶一起扭
        z = 0.8 + 0.4 * s["size"]
        paint(f, px, py, blob(13 * z) * (0.55 * a), (255, 178, 50))
        paint(f, px, py, np.clip(blob(5 * z) * 1.8, 0, 1) * a, (255, 244, 190))
        if a > 0.5:
            paint(f, px, py, star(30 * z, 2.5, 3) * ((a - 0.5) * 1.6), (255, 252, 230))


# 3. 宮殿門口的金光：門裡那塊亮的（從背景量出來，中心約 (1043, 435)），一明一暗；亮的時候門外泛一圈金光
DX0, DY0, DX1, DY1 = 985, 372, 1100, 500
_dreg = bg[DY0:DY1, DX0:DX1]
_dy, _dx = yy[DY0:DY1, DX0:DX1], xx[DY0:DY1, DX0:DX1]
_dell = np.clip(1.25 - np.sqrt(((_dx - 1043) / 48) ** 2 + ((_dy - 432) / 58) ** 2), 0, 1)
door_w = (np.clip((_dreg.mean(-1) - 170) / 70, 0, 1) * np.clip((_dreg[..., 0] - _dreg[..., 2] - 15) / 40, 0, 1) * _dell)
door_w = cv2.GaussianBlur(door_w.astype(np.float32), (0, 0), 2)[..., None]
DOOR_C = (1043.0, 440.0)
door_halo = blob(46.0)
FX_DOOR_T = 0.5  # 第 48 格最亮


# 4. 紫藤花瓣零星落下：左上那叢 4 片、右邊那叢 2 片。程式畫的小花瓣，比原地飄的那 15 片小、紫一點，
#    一輪從花串底下冒出來、往左下飄、邊飄邊翻，落一段淡掉。
FALL = [  # 起點、一輪往下多少、往左多少、出現的時間
    ((70, 250), 430, 70, 0.00), ((300, 230), 400, 95, 0.52), ((175, 300), 380, 60, 0.26),
    ((395, 170), 300, 85, 0.78), ((1085, 720), 380, 150, 0.12), ((1060, 860), 320, 130, 0.64)]
fall = []
for (sx0, sy0), dy_, dx_, ph in FALL:
    fall.append(dict(x=sx0, y=sy0, dy=dy_, dx=dx_, ph=ph, sway=fx_rng.uniform(14, 22), sph=fx_rng.uniform(0, 6.28),
                     rot0=fx_rng.uniform(0, 180), fph=fx_rng.uniform(0, 6.28), size=fx_rng.uniform(0.95, 1.15)))
# 左上的天空是淺紫色，花瓣中間要比天空深才看得到（第一版中間色跟天空差不多，手機上幾乎看不到）
PETAL_LIGHT = np.array([226, 194, 248], np.float32)
PETAL_DARK = np.array([106, 54, 164], np.float32)


def petal_sprite(size, rot_deg, flip):
    """一片紫藤花瓣：圓頭尖尾的水滴形，柔邊，中間亮外圈深；flip（-1～1）是翻面，翻到側面變細，翻到背面暗一點"""
    L, Wd = 23 * size, 17 * size * max(abs(flip), 0.35)
    r = int(L) + 3
    py, px = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    u, v = c * px + s * py, -s * px + c * py
    taper = np.clip(0.75 + 0.3 * (u / L), 0.3, 1)  # 一頭圓一頭稍尖
    d = np.sqrt((u / L) ** 2 + (v / (Wd * taper)) ** 2)
    a = np.clip((1 - d) / 0.18, 0, 1) ** 1.2
    k = np.clip(1 - d, 0, 1) ** 1.4  # 外圈深紫、中間一點淺色反光
    col = PETAL_DARK[None, None] + (PETAL_LIGHT - PETAL_DARK)[None, None] * k[..., None]
    if flip < 0:
        col = col * 0.82
    return a * 0.95, col


def fx_fall_petals(f, t):
    w = 2 * math.pi
    for p in fall:
        q = (t - p["ph"]) % 1  # 這片在這一輪走到哪
        a = min(1.0, q / 0.12) * min(1.0, (0.85 - q) / 0.2) if q < 0.85 else 0.0
        if a <= 0.02:
            continue
        cx = p["x"] - p["dx"] * q + p["sway"] * math.sin(w * 2 * q + p["sph"])
        cy = p["y"] + p["dy"] * q
        rot = p["rot0"] + 40 * math.sin(w * 2 * q + p["sph"] + 0.8)
        flip = math.cos(w * 3 * q + p["fph"])
        al, col = petal_sprite(p["size"], rot, flip)
        paint(f, cx, cy, al * a, col)


# 5. 紅果星芒（六境共用）：最上面那顆紅果原本的白色高光 (511, 183) 上出一個白星芒，跟著芽、斗笠、呼吸一起動
BERRY = (511.0, 183.0)
FX_BERRY_T = 26 / N  # 斗笠晃到一邊停住的時候閃，跟眨眼（第 60～69 格）錯開


def move_pt(p, pivot, rot_deg, tx=0.0, ty=0.0):
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    rx, ry = p[0] - pivot[0], p[1] - pivot[1]
    return pivot[0] + c * rx - s * ry + tx, pivot[1] + s * rx + c * ry + ty


def fx_berry(f, t, sprout_rot, hat_rot, head_dy):
    e = bump(t, FX_BERRY_T, 0.08)
    if e <= 0:
        return
    p = move_pt(move_pt(BERRY, STEM, sprout_rot), HAT_PIVOT, hat_rot, 0, head_dy)
    # 頭頂上面是淺紫色天空，白星芒疊上去對比不夠，芒加長加粗，外圈再墊一層淡金
    paint(f, *p, blob(24.0) * (0.55 * e), (255, 236, 200))
    paint(f, *p, star(100 * (0.45 + 0.55 * e), 10, 10) * (0.7 * e), (255, 214, 120))
    paint(f, *p, star(88 * (0.45 + 0.55 * e), 6, 8) * e, (255, 255, 255))


def fx_background(f, t):
    """背景上的特效，在紫藤、角色疊上去之前畫：門口金光、旗幡"""
    w = 2 * math.pi
    # 旗面原本的位置先換成補好的背景（旗面最後才疊回去，擋在門口金光前面）
    for fl in flags:
        x0_, y0_, x1_, y1_ = fl["box"]
        reg, hw = f[y0_:y1_, x0_:x1_], hole_w[y0_:y1_, x0_:x1_]
        reg[...] = reg * (1 - hw) + bg_noflag[y0_:y1_, x0_:x1_] * hw
    # 宮殿門口金光呼吸：暗的時候門裡壓成暖橘，亮的時候門外泛一圈金光
    pl = bump(t, FX_DOOR_T, 0.5)
    reg = f[DY0:DY1, DX0:DX1]
    dim = door_w * (1 - pl) * 0.75
    reg[...] = reg * (1 - dim) + reg * np.array([0.8, 0.55, 0.3], np.float32) * dim
    paint(f, *DOOR_C, door_halo * (0.6 * pl), (255, 205, 95))
    # 旗幡：每面旗各自擺開疊回去（右邊那面出畫面的部分用邊緣補，才不會擺進來時缺一塊）
    for fl in flags:
        dx, shade = flag_move(fl, t)
        x0_, y0_, x1_, y1_ = fl["box"]
        reg = f[y0_:y1_, x0_:x1_]
        lay = cv2.remap(fl["lay"], (fl["fx"] - dx).astype(np.float32), fl["fy"].astype(np.float32),
                        cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE if x1_ >= W else cv2.BORDER_CONSTANT)
        sh = (1 + 0.22 * shade)[..., None]
        reg[...] = np.clip(lay[..., :3] * 255 * sh, 0, 255) + reg * (1 - lay[..., 3:4])


def frame_at(i):
    t, w = i / N, 2 * math.pi
    f = bg.copy()
    fx_background(f, t)  # 後製特效：門口金光、旗幡
    # 紫藤跟著風擺
    wdx = wis_w * (7 * np.sin(w * t + yy / 160) + 2 * np.sin(w * 2 * t + xx / 90))
    over(f, remap(wisteria, xx - wdx, yy))
    # 金色風帶：原地輕輕扭，亮的那截沿著帶子往前跑
    gdx = rib_w * 3 * np.sin(yy / 30 + w * 2 * t)
    gdy = rib_w * 3 * np.sin(xx / 35 - w * 2 * t)
    wave = 0.5 + 0.5 * np.cos((xx * 0.011 + yy * 0.006) - w * 2 * t)
    rb = remap(ribbon * ((0.7 + 0.3 * wave) * spark_gain(t))[..., None], xx + gdx, yy + gdy)  # spark_gain：後製特效，光點一明一暗
    rbw = remap(np.ascontiguousarray(ribbon_front_w[..., 0]), xx + gdx, yy + gdy)[..., None]
    over(f, rb * (1 - rbw))
    fx_sparks(f, t, gdx, gdy, front=False)  # 後製特效
    # 身體：以腳底為軸呼吸，披風左邊飄
    br = math.sin(w * t)
    sx, sy = 1 + 0.003 * br, 1 + 0.006 * br
    cdx = cape_w * 7 * np.sin(yy / 40 - w * 2 * t)
    cdy = cape_w * 4 * np.sin(xx / 50 + w * 2 * t)
    over(f, affine(remap(body, xx - cdx, yy - cdy), FOOT, 0, sx, sy, 0, 0))
    head_dy = (HAT_PIVOT[1] - FOOT[1]) * (sy - 1)  # 頭頂跟著呼吸上下的量
    # 眼睛：一輪眨一次，往下緣壓扁
    k = blink_amount(t)
    for part, pivot in eye_parts:
        # 只壓扁的話會剩一條白縫夾兩條黑線，不像閉眼；閉的時候眼白、眼珠一起變成眼線的深褐色
        e = affine(part, pivot, 0, 1, 1 - 0.9 * k, 0, 0)
        if k > 0:
            e[..., :3] = e[..., :3] * (1 - k) + e[..., 3:4] * np.array([0.22, 0.15, 0.12], np.float32) * k
        over(f, affine(e, FOOT, 0, sx, sy, 0, 0))
    # 斗笠：在頭頂上左右晃，芽黏在提環上跟著走，自己再晚半拍擺
    hat_rot = 2.2 * math.sin(w * t + 0.4)
    # v5：斗笠換成黑鐵鍋蓋（眼睛偶爾往上翻、牙偶爾咬空氣，咬完整頂連芽往下頓一下）；沒有提環，芽從蓋頂小洞冒出來
    lid_t, jolt = lid_at(t)
    over(f, affine(lid_t, HAT_PIVOT, hat_rot, 1, 1, 0, head_dy + jolt))
    sp = affine(sprout, STEM, 4 * math.sin(w * t - 0.8), 1, 1, 0, 0)
    over(f, affine(sp, HAT_PIVOT, hat_rot, 1, 1, 0, head_dy + jolt))
    over(f, rb * rbw)
    fx_sparks(f, t, gdx, gdy, front=True)  # 後製特效
    # 花瓣各自在小圈裡飄、翻
    for p in petal_list:
        img = affine(p["img"], p["c"], p["sgn"] * 20 * math.sin(w * t + p["ph2"]), 1, 1,
                     6 * math.cos(w * t + p["ph"]), 6 * math.sin(w * t + p["ph"]),
                     (p["box"][2] - p["box"][0], p["box"][3] - p["box"][1]))
        over_at(f, img, p["box"])
    # 後製特效：紫藤花瓣落下、紅果星芒
    fx_fall_petals(f, t)
    fx_berry(f, t, 4 * math.sin(w * t - 0.8), hat_rot, head_dy)
    return np.clip(f, 0, 255).astype(np.uint8)


# 特效檢查格：第 0 格、紅果閃（26）、門口最亮（48）、閉眼（63）、門口最暗附近（90）
CHECK = (0, 26, 42, 48, 63, 80, 81, 90)  # v5 多看 42（眼睛翻到頂）、80（牙伸最長）、81（啪地收回、往下頓）


def save_checks(get):
    smalls = []
    for i in CHECK:
        fr = get(i)
        Image.fromarray(fr).save(os.path.join(out, "檢查格_妖怪鍋_v5", f"特效_第{i:02d}格.png"))
        smalls.append(Image.fromarray(fr).resize((336, 420), Image.LANCZOS))
    # 手機大小的四格總覽（紅果閃、門口最亮、閉眼、門口暗）
    sheet = Image.new("RGB", (346 * (len(smalls) - 1) - 10, 420), (255, 255, 255))
    for k, im in enumerate(smalls[1:]):
        sheet.paste(im, (k * 346, 0))
    sheet.save(os.path.join(out, "檢查格_妖怪鍋_v5", "特效_手機大小四格.png"))
    # 接縫檢查：一輪最後一格之後的那格要跟第 0 格一樣
    diff = np.abs(get(N).astype(int) - get(0).astype(int)).max()
    print("第 N 格跟第 0 格最大差", diff)


if len(sys.argv) > 5 and sys.argv[5] == "--check":  # 只出檢查格，不出影片（調特效用）
    save_checks(frame_at)
    raise SystemExit(0)

mp4 = os.path.join(out, "化神_待機預覽_特效_妖怪鍋_v5.mp4")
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
gif = os.path.join(out, "化神_待機預覽_特效_妖怪鍋_v5_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
# 前後對照：左邊加特效前、右邊加特效後，手機大小
old_gif = os.path.join(out, "化神_待機預覽_特效_妖怪鍋_336x420.gif")  # 左 v3、右 v5
if os.path.exists(old_gif):
    r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", old_gif, "-i", gif, "-filter_complex",
                        "[0:v][1:v]hstack=inputs=2,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a",
                        "-loop", "0", os.path.join(out, "化神_前後對照_妖怪鍋_v5_336x420.gif")])
    if r.returncode != 0:
        raise SystemExit("前後對照 gif 失敗")
print("ok")
