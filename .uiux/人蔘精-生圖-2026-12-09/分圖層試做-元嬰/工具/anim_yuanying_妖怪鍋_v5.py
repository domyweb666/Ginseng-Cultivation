# 妖怪鍋 v5（2026-12-12，從 _v4 複製）：鍋子照妖怪鍋定稿重畫。鍋身沒有臉（開口、下排牙、舌頭、三隻腳、環耳、煮紙），
#   蚊香眼和粗眉在飛出去的鍋蓋上（鍋蓋＝上顎）。鍋身、鍋蓋、沒舌頭的鍋身三層在 妖怪鍋v5/鍋子圖層/（工具/build_v5_layers_元嬰.py 切的）。
#   蚊香眼改在鍋蓋上轉、跟著鍋蓋晃；舌頭、壓扁回彈、金星照舊。其他全照 v4，輸出名加 _v5。
# 妖怪鍋 v4（2026-12-12，從 _v2 複製）：只把角色換成紅衣層（角色_v4紅衣/layer_1.png，工具/recolor_robe_v4.py 換色），其他全照 v2，輸出名加 _v4。
# 妖怪鍋 v2（make_v2_scripts.py 產生）：在上一輪妖怪鍋版上加鍋子的小動畫，輸出名加 _v2。
# 妖怪鍋版（2026-12-12，make_monster_scripts.py 產生）：只換鍋子圖層、輸出名加「_妖怪鍋」，其他照原腳本。
"""元嬰待機動畫：蹬起來那一瞬間停住。只用 Gemini 圖層的像素。
用法: python anim_yuanying.py <場景圖層資料夾> <角色圖層資料夾> <鍋子圖層資料夾> <原圖> <輸出資料夾>
場景（6 層）：0 背景、1 塵土、2 鍋子（沒對齊，不用）、3 鍋蓋、4 小元嬰（含蓮花、光圈、金點）、5 碎石
角色（4 層）：1 角色（腳畫完整、插進鍋裡那截也有）、2 金線、3 飄在空中的花瓣
鍋子（2 層）：1 鍋子。場景那次的鍋子被畫大一圈、鍋口拉高，對不齊原圖，所以另外重拆。
疊法：背景 → 塵土（整片）→ 鍋子（整顆）→ 角色 → 鍋口前緣 → 塵土（擋在鍋前那截）→ 碎石 → 鍋蓋 → 金線 → 小元嬰 → 花瓣
鍋子先整顆墊在角色下面，再把原圖看得到的鍋口前緣疊回角色上面：腳在鍋口裡上下浮時，露出來的是鍋子內側，不是背景。
原圖只拿來判斷誰擋在誰前面，畫面像素不用原圖。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

sdir, cdir, pdir, orig_path, out = sys.argv[1:6]
os.makedirs(os.path.join(out, "檢查格_妖怪鍋_v5"), exist_ok=True)
orig_img = Image.open(orig_path).convert("RGB")
W, H = orig_img.size  # 元嬰定稿 1792x2240，座標都照這個量
orig = np.array(orig_img).astype(np.float32) / 255
FPS, LOOP = 24, 3.0  # 時間停住的感覺，動作慢、幅度小
N = int(FPS * LOOP)


def gem(d, i):
    p = os.path.join(d, f"layer_{i}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺 {p}")
    a = np.array(Image.open(p).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    # Gemini 圖層外圈有 1～2 像素很淡的半透明暗邊，疊上背景像一圈霧，收掉（金丹 2026-12-10 學到的）
    alpha = np.clip((a[..., 3:4] - 0.2) / 0.8, 0, 1)
    return np.dstack([a[..., :3] * alpha, alpha]).astype(np.float32)


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def soft(a, grow, blur):
    m = cv2.dilate((a > 0.05).astype(np.uint8), disk(grow)).astype(np.float32)
    return cv2.GaussianBlur(m, (0, 0), blur)


bg = gem(sdir, 0)[..., :3] * 255
dust, lid, mini, debris = gem(sdir, 1), gem(sdir, 3), gem(sdir, 4), gem(sdir, 5)
char, thread, petals = gem(cdir, 1), gem(cdir, 2), gem(cdir, 3)
pot = gem(pdir, 1)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def comp(layers):
    """靜止時（第 0 格）把幾層由下往上疊起來，給 visible_in_orig 當「底下那張」。"""
    base = bg / 255
    for L in layers:
        base = L[..., :3] + base * (1 - L[..., 3:4])
    return base


def visible_in_orig(layer, under, grow=3, min_area=1500):
    """layer 在原圖裡看得到的部分：原圖在這裡比較像 layer，不像底下那張。"""
    rgb = np.where(layer[..., 3:4] > 0, layer[..., :3] / np.maximum(layer[..., 3:4], 1e-3), 0)
    e_layer = np.abs(orig - rgb).sum(-1)
    e_under = np.abs(orig - under).sum(-1)
    m = ((layer[..., 3] > 0.5) & (e_layer < e_under)).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, disk(3))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, disk(6))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros_like(m)
    for k in range(1, n):
        if st[k, cv2.CC_STAT_AREA] > min_area:
            keep[lab == k] = 1
    a = cv2.GaussianBlur(cv2.dilate(keep, disk(grow)).astype(np.float32), (0, 0), 1.5)
    return layer * np.minimum(a, 1)[..., None]


# 鍋口前緣：原圖裡蓋在腳上面的那截鍋子
pot_front = visible_in_orig(pot, comp([dust, pot, char]))
# 擋在鍋子前面的塵土
dust_front = visible_in_orig(dust, comp([dust, pot, char, pot_front]))
print("鍋口前緣", int((pot_front[..., 3] > 0.5).sum()), "鍋前塵土", int((dust_front[..., 3] > 0.5).sum()))
# v4：前後關係照舊角色層算（原圖是藍袍），算完才換成紅衣層畫
char = gem(os.environ.get("CHAR_V4", "角色_v4紅衣"), 1)
import sys as _sys
_sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "妖怪鍋成品", "工具"))
import monster_fx as mfx

# ===== 妖怪鍋 v2：鍋子的小動畫 =====
def gem_file(p):
    a = np.array(Image.open(p).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    alpha = np.clip((a[..., 3:4] - 0.2) / 0.8, 0, 1)
    return np.dstack([a[..., :3] * alpha, alpha]).astype(np.float32)


pot_plain = gem_file(os.path.join(pdir, "pot_plain.png"))  # v5：舌頭補掉的新鍋身，舌頭動的時候墊在底下
lid = gem_file(os.path.join(pdir, "lid.png"))  # v5：照定稿的鍋蓋（蚊香眼、粗眉、上排牙），取代場景層的舊鍋蓋
front_ratio = np.clip(pot_front[..., 3] / np.maximum(pot[..., 3], 1e-3), 0, 1)[..., None]
LID_EYES = [((1219.5, 1294.5), 20.0), ((1335.0, 1356.5), 22.0)]  # v5：蚊香眼在鍋蓋上（圓心、半徑，1792x2240）
LID_SCALE = float(os.environ.get("LID_SCALE", "1.35"))  # Gemini 照位置畫的鍋蓋偏小，手機上眼睛看不清，放大一點
TONGUE_ROOT = (530.0, 1448.0)
_tm = mfx.soft_ellipse(H, W, (470.0, 1505.0), 120.0, 105.0, 6.0)
_rgb = np.where(pot[..., 3:4] > 0, pot[..., :3] / np.maximum(pot[..., 3:4], 1e-3), 0)
_pink = ((_rgb[..., 0] > 0.55) & (_rgb[..., 0] - _rgb[..., 1] > 0.15) & (_rgb[..., 2] > 0.3) & (_tm > 0.3)).astype(np.uint8)
_pink = cv2.morphologyEx(_pink, cv2.MORPH_CLOSE, disk(5))
_n, _lab, _st, _ = cv2.connectedComponentsWithStats(_pink)
_pink = (_lab == 1 + int(np.argmax(_st[1:, cv2.CC_STAT_AREA]))).astype(np.uint8) if _n > 1 else _pink
_cn, _ = cv2.findContours(_pink, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
_pink = np.zeros_like(_pink)
cv2.drawContours(_pink, _cn, -1, 1, -1)
tongue_m = cv2.GaussianBlur(cv2.dilate(_pink, disk(11)).astype(np.float32), (0, 0), 1.5)  # 舌頭（粉紅色那塊＋一圈描邊）
SQ_C = (659.0, 2070.0)  # 鍋底中間，壓扁時這裡不動
STOMP_T = 0.72  # 角色往下壓最低那下（fy 最大在 t=0.75）前一點


def pot_v2(t):
    p = pot
    d = (t - STOMP_T) % 1.0
    v = math.exp(-6 * d) * math.cos(6 * math.pi * d)  # 被踩一下、彈兩下
    tang = 6 * math.sin(2 * math.pi * 2 * t) + 10 * v  # 舌頭平常晃，被踩那下甩一大下
    moved = mfx.warp(p * tongue_m[..., None], TONGUE_ROOT, -tang)
    p = mfx.replace_region(p, pot_plain, tongue_m, moved)
    sx, sy = 1 + 0.035 * v, 1 - 0.06 * v
    return mfx.warp(p, SQ_C, 0, sx, sy), mfx.warp(p * front_ratio, SQ_C, 0, sx, sy)

# 角色整體浮動的軸（腰）。腳底要一直踩在鍋口上（元嬰是「一腳還踩著鍋、往上蹬」），
# 所以不整塊平移，改成連續變形：鍋口那截不動，越往上浮越多。
BODY_PIVOT = (840.0, 900.0)
FOOT_Y = 1420.0  # 腳插進鍋口的高度
float_w = np.clip((FOOT_Y - yy) / 380, 0, 1).astype(np.float32)
float_w = float_w * float_w * (3 - 2 * float_w)
FOREHEAD = (901.0, 445.0)  # 金線起點
# 芽：連續變形，頭（含頭頂黑線）不動，離頭越遠擺越多（金丹修過的做法）
HEAD_C, HEAD_FIXED = (920.0, 640.0), 215.0 + 25.0
STEM = (895.0, 435.0)
head_d = np.sqrt((xx - HEAD_C[0]) ** 2 + (yy - HEAD_C[1]) ** 2)
sprout_w = (np.clip((head_d - HEAD_FIXED) / 90, 0, 1) * np.clip((560 - yy) / 60, 0, 1)).astype(np.float32)
sprout_w = sprout_w * sprout_w * (3 - 2 * sprout_w)
# 袍子左邊飄起來那片：越往左越飄
robe_w = (np.clip((700 - xx) / 380, 0, 1) * np.clip((yy - 720) / 80, 0, 1) * np.clip((1330 - yy) / 80, 0, 1)).astype(np.float32)
robe_w = cv2.GaussianBlur(robe_w, (0, 0), 20)

LID_C = (1266.0, 1360.0)
MINI_C = (1510.0, 598.0)
THREAD_X0, THREAD_X1 = 901.0, 1450.0  # 金線從額頭到小元嬰
thread_s = np.clip((xx - THREAD_X0) / (THREAD_X1 - THREAD_X0), 0, 1).astype(np.float32)
dust_w = soft(dust[..., 3], 16, 10)


def pieces(layer, min_area=30, pad=24):
    """把碎石、花瓣拆成一塊一塊，各自小範圍動。"""
    n, lab, st, cen = cv2.connectedComponentsWithStats((layer[..., 3] > 0.2).astype(np.uint8))
    out_list = []
    rng = np.random.default_rng(7)  # 固定亂數，每次重跑一樣
    for k in range(1, n):
        x, y, w_, h_, area = st[k]
        if area < min_area:
            continue
        x0, y0 = max(0, x - pad), max(0, y - pad)
        x1, y1 = min(W, x + w_ + pad), min(H, y + h_ + pad)
        m = cv2.dilate((lab[y0:y1, x0:x1] == k).astype(np.uint8), disk(2)).astype(np.float32)[..., None]
        out_list.append(dict(box=(x0, y0, x1, y1), img=layer[y0:y1, x0:x1] * m, c=(cen[k][0] - x0, cen[k][1] - y0),
                             ph=rng.uniform(0, 2 * math.pi), ph2=rng.uniform(0, 2 * math.pi), sgn=rng.choice([-1, 1])))
    return out_list


rocks = pieces(debris)
petal_list = pieces(petals)
print("碎石", len(rocks), "花瓣", len(petal_list))


def remap(img, mx, my):
    return cv2.remap(img, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def affine(img, pivot, rot_deg, tx, ty, size=None):
    px, py = pivot
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    m = np.array([[c, -s, 0], [s, c, 0]], np.float32)
    m[:, 2] = [px + tx - (c * px - s * py), py + ty - (s * px + c * py)]
    w_, h_ = size if size else (W, H)
    return cv2.warpAffine(img, m, (w_, h_), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def over(dst, src):
    dst[...] = src[..., :3] * 255 + dst * (1 - src[..., 3:4])


def over_at(dst, src, box):
    x0, y0, x1, y1 = box
    d = dst[y0:y1, x0:x1]
    d[...] = src[..., :3] * 255 + d * (1 - src[..., 3:4])


# ───────────── 後製特效（2026-12-10）─────────────
# 原本會動的東西都沒改，這節只加四樣：落櫻、瀑布流水、蹬地塵土往外散、紅果閃一下。
# 全部是一輪（3 秒）的整數倍週期，最後一格接回第一格不跳。新版是水彩，柔邊可以，不畫風線。

def smoothstep(e0, e1, x):
    u = min(max((x - e0) / (e1 - e0), 0.0), 1.0)
    return u * u * (3 - 2 * u)


# 1. 瀑布：只在瀑布那一塊裡讓白色水紋往下捲。框外的背景一個像素都不動。
#    框是看背景圖量的（x0, y0, x1, y1），框裡再用「夠白」挑出水，岩石和草不會被染到。
WATERFALLS = [(148, 880, 222, 1090), (45, 882, 80, 990), (295, 765, 330, 875),
              (1495, 1325, 1605, 1495), (1365, 1165, 1415, 1315)]  # 下緣只到水沒入雲霧的地方，霧裡不畫水紋
WF_TILE = 240  # 水紋一塊的高度；一輪往下捲 2 塊（每秒 160 像素）
WF_K = 2
_rng = np.random.default_rng(11)
_nz = np.tile(_rng.normal(size=(WF_TILE, W)).astype(np.float32), (3, 1))
# 同一塊疊三次再模糊、取中間那塊，上下才接得起來（第一版疊的是三塊不同的亂數，捲到接縫會看到一條橫線）
_nz = cv2.GaussianBlur(_nz, (0, 0), sigmaX=2.2, sigmaY=13)[WF_TILE:2 * WF_TILE]
wf_noise = _nz / _nz.std()
bg_min = bg.min(-1)
wf_parts = []
for (x0, y0, x1, y1) in WATERFALLS:
    by_, bx_ = yy[y0:y1, x0:x1] - y0, xx[y0:y1, x0:x1] - x0
    h_, w_ = y1 - y0, x1 - x0
    box_w = (np.clip(by_ / 18, 0, 1) * np.clip((h_ - by_) / 60, 0, 1) *
             np.clip(bx_ / 10, 0, 1) * np.clip((w_ - bx_) / 10, 0, 1))  # 四邊柔掉，霧裡不會露出框線
    white = np.clip((bg_min[y0:y1, x0:x1] - 165) / 45, 0, 1)
    m = cv2.GaussianBlur((box_w * white).astype(np.float32), (0, 0), 1.5)
    wf_parts.append(((x0, y0, x1, y1), m[..., None]))


def waterfall(f, t):
    off = WF_TILE * WF_K * t
    o0 = int(math.floor(off))
    a = off - o0
    for (x0, y0, x1, y1), m in wf_parts:
        rows = np.arange(y0, y1)
        r0 = (rows - o0) % WF_TILE
        r1 = (rows - o0 - 1) % WF_TILE
        n = (wf_noise[r0, x0:x1] * (1 - a) + wf_noise[r1, x0:x1] * a)[..., None]
        d = f[y0:y1, x0:x1]
        lite = np.clip(n - 0.1, 0, None) * 0.7   # 白水紋（手機上瀑布只剩 10 像素寬，對比要夠）
        dark = np.clip(-n - 0.5, 0, None) * 0.15  # 水紋之間偏藍的縫（太深會變灰條，壓淡）
        d[...] = d + (255 - d) * np.clip(lite, 0, 1) * m
        d[...] = d * (1 - np.clip(dark, 0, 1) * m * np.array([1.0, 0.85, 0.55], np.float32))


# 2. 蹬地塵土往外散：從塵土層挖四團圓圓的土（邊緣柔掉），從鍋底兩側一團團往外滾出去、
#    慢慢變大變淡，一團散掉時同一個位置正長出下一團，看起來塵土一直往外散又補回來。
#    （第一版把整層塵土放大拉寬，疊在鍋身上變成一片半透明的糊，也像風線，改成這樣；
#     第二版土團畫在鍋子前面，起點在鍋耳和鍋底，剛長出來那幾格像一層霧罩在鍋上，改畫到鍋子後面）
def dust_sprite(cx, cy, r):
    x0, y0, n = int(cx - r * 1.6), int(cy - r * 1.6), int(r * 3.2)
    s = np.zeros((n, n, 4), np.float32)  # 靠畫面邊的那團，超出畫面的部分補透明
    sx0, sy0 = max(0, -x0), max(0, -y0)
    s[sy0:, sx0:] = dust[y0 + sy0:y0 + n, x0 + sx0:x0 + n]
    gy, gx = np.mgrid[0:s.shape[0], 0:s.shape[1]].astype(np.float32)
    fall = np.exp(-((gx - r * 1.6) ** 2 + (gy - r * 1.6) ** 2) / (2 * (r * 0.75) ** 2))
    return s * fall[..., None]


PUFF_SPR = [dust_sprite(200, 1370, 75), dust_sprite(1200, 1550, 60), dust_sprite(1280, 1830, 70), dust_sprite(80, 1830, 70)]
# (起點, 一輪走多遠, 用哪團土, 錯開多少)
PUFFS = [((300, 1930), (-240, -150), 3, 0 / 6), ((1100, 1915), (300, -110), 2, 1 / 6),
         ((200, 1690), (-200, -170), 0, 2 / 6), ((1230, 1600), (260, -140), 1, 3 / 6),
         ((360, 1940), (-280, -90), 0, 4 / 6), ((1060, 1930), (330, -60), 3, 5 / 6)]


def dust_puffs(f, t):
    for (sx0, sy0), (dx, dy), k, ph in PUFFS:
        p = (t + ph) % 1.0  # 一團土散一趟剛好一輪
        a = 0.95 * smoothstep(0.0, 0.12, p) * (1 - p) ** 1.2
        if a < 0.01:
            continue
        spr = PUFF_SPR[k]
        sc = 0.8 + 0.6 * p
        h_, w_ = spr.shape[:2]
        cx, cy = sx0 + dx * p, sy0 + dy * p
        B = int(max(h_, w_) * 1.4 / 2) + 2
        ix, iy = int(cx), int(cy)
        M = np.array([[sc, 0, cx - ix + B - sc * w_ / 2], [0, sc, cy - iy + B - sc * h_ / 2]], np.float32)
        img = cv2.warpAffine(spr, M, (2 * B, 2 * B), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))
        x0, y0, x1, y1 = ix - B, iy - B, ix + B, iy + B
        cx0, cy0 = max(0, -x0), max(0, -y0)
        cx1, cy1 = 2 * B - max(0, x1 - W), 2 * B - max(0, y1 - H)
        over_at(f, img[cy0:cy1, cx0:cx1] * a, (x0 + cx0, y0 + cy0, x0 + cx1, y0 + cy1))


# 3. 落櫻：從左上那棵櫻花樹的樹冠一片片落下、斜斜往右下飄，邊飄邊翻（橫向壓扁再撐開）、邊轉。
#    花瓣用程式畫：櫻花瓣尖端有個缺口，比原本 14 片細長的花瓣圓、粉、帶深一點的邊，兩種分得開。
def make_sakura(L=64, Wd=52, k=4):  # 第一版 50×40、顏色淡，手機上跟原本的花瓣一樣小，放大加深
    S = 96 * k
    s = np.linspace(0, 1, 60)
    h = Wd / 2 * (s ** 0.55) * (1 - 0.28 * s ** 3)
    left = [(s_ * L, -h_) for s_, h_ in zip(s, h)]
    notch = [(L * 0.86, 0.0)]
    right = [(s_ * L, h_) for s_, h_ in zip(s[::-1], h[::-1])]
    pts = np.array(left + notch + right, np.float32)
    pts[:, 0] -= L / 2
    pts = (pts * k + S / 2).astype(np.int32)
    mask = np.zeros((S, S), np.uint8)
    cv2.fillPoly(mask, [pts], 255, lineType=cv2.LINE_AA)
    m = mask.astype(np.float32) / 255
    u = np.clip((np.mgrid[0:S, 0:S][1].astype(np.float32) - (S / 2 - L * k / 2)) / (L * k), 0, 1)[..., None]
    base, tip, rim_c = np.array([230, 108, 148.]), np.array([250, 194, 212.]), np.array([192, 64, 108.])
    col = base * (1 - u) + tip * u
    rim = np.clip(m - cv2.erode(m, disk(3 * k // 2)), 0, 1)
    rim = cv2.GaussianBlur(rim, (0, 0), k * 0.8)[..., None]
    col = col * (1 - rim) + rim_c * rim
    vein = np.exp(-((np.mgrid[0:S, 0:S][0] - S / 2) ** 2) / (2 * (1.2 * k) ** 2))[..., None] * (1 - u) * 0.35
    col = col * (1 - vein) + rim_c * vein
    a = cv2.GaussianBlur(m, (0, 0), k * 0.6) * 0.95
    rgba = np.dstack([col / 255 * a[..., None], a]).astype(np.float32)
    return cv2.resize(rgba, (96, 96), interpolation=cv2.INTER_AREA)


sakura = make_sakura()
_rng = np.random.default_rng(23)
FALL = []
for j in range(9):
    if j % 3 == 2:  # 從樹冠下緣往右下橫飄過角色身前
        sx0, sy0, dx, dy = _rng.uniform(330, 430), _rng.uniform(560, 760), _rng.uniform(620, 760), _rng.uniform(420, 560)
    else:  # 沿著左邊斜斜落到地上
        sx0, sy0, dx, dy = _rng.uniform(60, 380), _rng.uniform(380, 760), _rng.uniform(300, 480), _rng.uniform(850, 1050)
    FALL.append(dict(p0=(sx0, sy0), d=(dx, dy), ph=j / 9 + _rng.uniform(-0.03, 0.03), sz=_rng.uniform(0.85, 1.15),
                     sway=_rng.uniform(40, 70), swn=int(_rng.integers(1, 3)), rot0=_rng.uniform(0, 360),
                     spin=float(_rng.choice([-1, 1])) * _rng.uniform(180, 360), flip=int(_rng.integers(2, 4)), fph=_rng.uniform(0, 6.28)))


def falling_petals(f, t):
    for P in FALL:
        p = (t + P["ph"]) % 1.0  # 一片花瓣落一趟剛好一輪
        a = smoothstep(0.0, 0.10, p) * (1 - smoothstep(0.78, 1.0, p))
        if a < 0.01:
            continue
        cx = P["p0"][0] + P["d"][0] * p + P["sway"] * math.sin(2 * math.pi * P["swn"] * p)
        cy = P["p0"][1] + P["d"][1] * p
        fl = math.cos(2 * math.pi * P["flip"] * p + P["fph"])
        fx = 0.22 + 0.78 * abs(fl)  # 翻面：橫向壓扁再撐開
        ang = math.radians(P["rot0"] + P["spin"] * p)
        c, s = math.cos(ang), math.sin(ang)
        sz = P["sz"]
        A = np.array([[c * fx * sz, -s * sz], [s * fx * sz, c * sz]], np.float32)
        B = 72  # 貼上去那塊的半邊
        ix, iy = int(cx), int(cy)
        ctr = np.array([cx - ix + B, cy - iy + B], np.float32)
        M = np.hstack([A, (ctr - A @ np.array([48, 48], np.float32))[:, None]])
        img = cv2.warpAffine(sakura, M, (2 * B, 2 * B), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))
        if fl < 0:  # 翻到背面暗一點
            img = img * np.array([0.88, 0.86, 0.9, 1.0], np.float32)
        x0, y0, x1, y1 = ix - B, iy - B, ix + B, iy + B
        if x1 <= 0 or y1 <= 0 or x0 >= W or y0 >= H:
            continue
        cx0, cy0 = max(0, -x0), max(0, -y0)
        cx1, cy1 = 2 * B - max(0, x1 - W), 2 * B - max(0, y1 - H)
        over_at(f, img[cy0:cy1, cx0:cx1] * a, (x0 + cx0, y0 + cy0, x0 + cx1, y0 + cy1))


# 4. 六境共用：動作空檔時頭上最上面那顆紅果閃一下（白色四芒星＋小光暈），一輪一次，跟著芽一起動。
BERRY = (815.0, 197.0)  # 最上面那顆紅果的反光點
SPARK_T, SPARK_W = 0.70, 0.045  # 閃的時間點（一輪的 70%，角色往下浮回來、芽擺到底那段空檔）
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
    L = 20 + 20 * e  # 第一版 10+12、芒寬 2.6，全尺寸只看得到一團白光，手機上更看不出是星芒，加長加粗
    arms = (np.exp(-np.abs(u) / L) * np.exp(-v ** 2 / (2 * 3.8 ** 2)) +
            np.exp(-np.abs(v) / L) * np.exp(-u ** 2 / (2 * 3.8 ** 2))) * 1.3
    arms *= np.exp(-(gx ** 2 + gy ** 2) / (2 * 55.0 ** 2))  # 芒尖收掉，貼上去那塊的方框邊不會露出來
    core = np.exp(-(gx ** 2 + gy ** 2) / (2 * 8.0 ** 2)) * 1.2
    halo = np.exp(-(gx ** 2 + gy ** 2) / (2 * 24.0 ** 2)) * 0.4
    I = np.clip((arms + core + halo) * e, 0, 1)[..., None]
    d = f[iy - 96:iy + 97, ix - 96:ix + 97]
    d[...] = d + (255 - d) * I * np.array([1.0, 0.97, 0.88], np.float32)


# ===== 妖怪鍋：眼冒金星（2026-12-12）=====
# 被踩暈的鍋子頭上（鍋口上方）繞著四顆金色小星星，一輪繞一圈。繞到後面那半圈畫在腳後面，前面那半圈畫在腳前面。
# 星星要有形狀（五角、深褐描邊），不畫成光點；手機大小約 7～9 像素。
DIZZY_C, DIZZY_RX, DIZZY_RY = (745.0, 1320.0), 330.0, 62.0
DIZZY_N, DIZZY_R = 3, 56.0


def _star_patch(R, rot):
    S = 4  # 先畫 4 倍再縮，邊比較順
    size = int(2 * R + 16)
    big = np.zeros((size * S, size * S), np.uint8)
    edge = np.zeros_like(big)
    c = size * S / 2
    pts = []
    for k in range(10):
        rr = (R if k % 2 == 0 else R * 0.45) * S
        a = math.radians(rot + k * 36 - 90)
        pts.append([c + rr * math.cos(a), c + rr * math.sin(a)])
    pts = np.array(pts, np.int32)
    cv2.fillPoly(edge, [pts], 255)
    edge = cv2.dilate(edge, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5 * S, 5 * S)))
    cv2.fillPoly(big, [pts], 255)
    a_out = cv2.resize(edge, (size, size), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    a_in = cv2.resize(big, (size, size), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    col = np.array([92, 52, 20], np.float32)[None, None, :] * (1 - a_in[..., None]) + np.array([255, 216, 64], np.float32)[None, None, :] * a_in[..., None]
    # 中間偏上一點高光
    yy_, xx_ = np.mgrid[0:size, 0:size].astype(np.float32)
    hl = np.exp(-((xx_ - size / 2 + R * 0.15) ** 2 + (yy_ - size / 2 + R * 0.2) ** 2) / (2 * (R * 0.28) ** 2)) * a_in
    col = col + (np.array([255, 250, 220], np.float32) - col) * (0.7 * hl[..., None])
    return col, a_out


def dizzy_stars(f, t, front):
    for k in range(DIZZY_N):
        ph = 2 * math.pi * (t + k / DIZZY_N)
        depth = math.sin(ph)  # >0 在前面
        if (depth > 0) != front:
            continue
        cx = DIZZY_C[0] + DIZZY_RX * math.cos(ph)
        cy = DIZZY_C[1] + DIZZY_RY * depth - 10 * math.sin(2 * ph + k)
        R = DIZZY_R * (0.8 + 0.25 * depth)
        col, a = _star_patch(R, math.degrees(ph) * 0.5 + k * 17)
        a = a * (0.75 + 0.25 * depth)
        h_, w_ = a.shape
        x0, y0 = int(cx - w_ / 2), int(cy - h_ / 2)
        x1, y1 = min(W, x0 + w_), min(H, y0 + h_)
        sx0, sy0 = max(0, -x0), max(0, -y0)
        x0, y0 = max(0, x0), max(0, y0)
        win = f[y0:y1, x0:x1]
        aa = a[sy0:sy0 + (y1 - y0), sx0:sx0 + (x1 - x0)][..., None]
        win[...] = win * (1 - aa) + col[sy0:sy0 + (y1 - y0), sx0:sx0 + (x1 - x0)] * aa


def frame_at(i):
    t, w = i / N, 2 * math.pi
    f = bg.copy()
    waterfall(f, t)  # 後製特效：瀑布
    falling_petals(f, t)  # 後製特效：落櫻（畫在背景上、塵土鍋子角色後面；第一版畫在最上面，疊在藍袍上像污點）
    # 塵土慢慢翻
    ddx = dust_w * (4 * np.sin(yy / 40 + w * t) + 2 * np.sin(xx / 60 - w * 2 * t))
    ddy = dust_w * (4 * np.sin(xx / 50 + w * t) + 2 * np.cos(yy / 35 + w * 2 * t))
    d_ch = remap(dust, xx + ddx, yy + ddy)
    over(f, d_ch)
    dust_puffs(f, t)  # 後製特效：塵土往外散（畫在鍋子後面，從鍋底後方滾出來，不會蓋在鍋身上）
    POT_T, POTF_T = pot_v2(t)
    over(f, POT_T)
    dizzy_stars(f, t, front=False)  # 妖怪鍋：繞到後面的星星，在腳後面
    # 角色：整個人上下浮、微微轉；芽晚半拍擺；袍子左邊飄
    fy = -7 * math.sin(w * t)
    rot = 0.6 * math.sin(w * t + 0.6)
    sa = math.radians(3 * math.sin(w * t - 1.0))
    rx, ry = xx - STEM[0], yy - STEM[1]
    sdx = ((math.cos(sa) - 1) * rx - math.sin(sa) * ry) * sprout_w
    sdy = (math.sin(sa) * rx + (math.cos(sa) - 1) * ry) * sprout_w
    rdx = robe_w * 6 * np.sin(yy / 45 - w * 2 * t)
    rdy = robe_w * 4 * np.sin(xx / 55 + w * 2 * t)
    cr, sr = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    bx, by = xx - BODY_PIVOT[0], yy - BODY_PIVOT[1]
    bdx = ((cr - 1) * bx - sr * by) * float_w
    bdy = (sr * bx + (cr - 1) * by + fy) * float_w
    over(f, remap(char, xx - sdx - rdx - bdx, yy - sdy - rdy - bdy))
    over(f, POTF_T)
    dizzy_stars(f, t, front=True)  # 妖怪鍋：繞到前面的星星
    df_ch = remap(dust_front, xx + ddx, yy + ddy)
    over(f, df_ch)
    # 碎石懸在空中，各自上下浮、慢慢轉
    for r in rocks:
        x0, y0, x1, y1 = r["box"]
        img = affine(r["img"], r["c"], r["sgn"] * 8 * math.sin(w * t + r["ph2"]), 0, 4 * math.sin(w * t + r["ph"]), (x1 - x0, y1 - y0))
        over_at(f, img, r["box"])
    # 鍋蓋在空中晃著轉、上下浮
    # v5：鍋蓋是妖怪鍋的頭，蚊香眼一輪轉兩圈，跟著鍋蓋一起晃
    lid_t = lid
    for c, r in LID_EYES:
        lid_t = mfx.rotate_in_circle(lid_t, c, r, -720 * t)
    over(f, mfx.warp(lid_t, LID_C, 9 * math.sin(w * t + 0.3), LID_SCALE, LID_SCALE, 0, -6 * math.sin(w * t + 1.2)))
    # 小元嬰上下浮，金線兩頭跟著角色和小元嬰走
    my_ = -9 * math.sin(w * t + 1.8)
    tdy = (1 - thread_s) * fy + thread_s * my_
    th = remap(thread, xx, yy - tdy)
    # Gemini 的金線比原圖細、淡，額頭那顆亮點也沒畫：加一圈金光、補亮點
    th_glow = cv2.GaussianBlur(th[..., 3], (0, 0), 6) * 0.9
    fh_x, fh_y = FOREHEAD[0], FOREHEAD[1] + fy * float(float_w[int(FOREHEAD[1]), int(FOREHEAD[0])])
    spark = np.exp(-((xx - fh_x) ** 2 + (yy - fh_y) ** 2) / (2 * 14.0 ** 2)) * (0.75 + 0.25 * math.sin(w * 3 * t))
    f[...] = f + (255 - f) * np.clip(th_glow + spark, 0, 1)[..., None] * np.array([1.0, 0.85, 0.4], np.float32)
    over(f, np.clip(th * 1.5, 0, 1))
    over(f, affine(mini, MINI_C, 0, 0, my_))
    # 小元嬰的金光一閃一閃（疊亮，不蓋東西）
    glow = np.exp(-((xx - MINI_C[0]) ** 2 + (yy - MINI_C[1] - my_) ** 2) / (2 * 110.0 ** 2)) * (0.10 + 0.22 * (0.5 + 0.5 * math.sin(w * 3 * t)))
    f[...] = f + (255 - f) * glow[..., None] * np.array([1.0, 0.88, 0.5], np.float32)
    # 花瓣：各自在小圈裡飄、翻轉
    for p in petal_list:
        x0, y0, x1, y1 = p["box"]
        img = affine(p["img"], p["c"], p["sgn"] * 18 * math.sin(w * t + p["ph2"]),
                     6 * math.cos(w * t + p["ph"]), 6 * math.sin(w * t + p["ph"]), (x1 - x0, y1 - y0))
        over_at(f, img, p["box"])
    # 後製特效：紅果閃一下
    bx_b, by_b = BERRY[0] - BODY_PIVOT[0], BERRY[1] - BODY_PIVOT[1]
    fw_b = float(float_w[int(BERRY[1]), int(BERRY[0])])
    sw_b = float(sprout_w[int(BERRY[1]), int(BERRY[0])])
    rx_b, ry_b = BERRY[0] - STEM[0], BERRY[1] - STEM[1]
    px_b = BERRY[0] + ((math.cos(sa) - 1) * rx_b - math.sin(sa) * ry_b) * sw_b + ((cr - 1) * bx_b - sr * by_b) * fw_b
    py_b = BERRY[1] + (math.sin(sa) * rx_b + (math.cos(sa) - 1) * ry_b) * sw_b + (sr * bx_b + (cr - 1) * by_b + fy) * fw_b
    sparkle(f, t, (px_b, py_b))
    return np.clip(f, 0, 255).astype(np.uint8)


# 加特效後的輸出另外取名，加特效前的 mp4、gif、檢查格不覆蓋
CHECK = (0, 12, 18, 36, 50, 54, 66)  # 50 是紅果閃最亮那格
if len(sys.argv) > 6 and sys.argv[6] == "快看":  # 只出檢查格，不出影片（調參數用）
    for i in CHECK:
        Image.fromarray(frame_at(i)).save(os.path.join(out, "檢查格_妖怪鍋_v5", f"_特效_第{i:02d}格.png"))
    raise SystemExit("快看 ok")

mp4 = os.path.join(out, "元嬰_待機預覽_特效_妖怪鍋_v5.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
frames = []
phone = []
prev, diffs = None, []
for i in range(N):
    fr = frame_at(i)
    frames.append(fr.tobytes())
    if prev is not None:
        diffs.append(float(np.abs(fr.astype(np.int16) - prev).mean()))
    prev = fr.astype(np.int16)
    if i == 0:
        first = prev
    if i in CHECK:
        Image.fromarray(fr).save(os.path.join(out, "檢查格_妖怪鍋_v5", f"_特效_第{i:02d}格.png"))
    if i in (0, 18, 36, 50):
        phone.append(Image.fromarray(fr).resize((336, 420), Image.LANCZOS))
# 無縫檢查：最後一格接第一格的差，要跟一般相鄰兩格差不多
seam = float(np.abs(first - prev).mean())
print(f"相鄰兩格平均差 {np.mean(diffs):.2f}（最大 {np.max(diffs):.2f}），最後一格接第一格 {seam:.2f}")
sheet = Image.new("RGB", (336 * 2 + 8, 420 * 2 + 8), "white")
for k, im in enumerate(phone):
    sheet.paste(im, ((k % 2) * 344, (k // 2) * 428))
sheet.save(os.path.join(out, "檢查格_妖怪鍋_v5", "_特效_手機大小四格.png"))
for _ in range(3):  # 一輪 3 秒，重複 3 輪共 9 秒
    for b in frames:
        proc.stdin.write(b)
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, "元嬰_待機預覽_特效_妖怪鍋_v5_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
# 前後對照：左邊 v4、右邊 v5
old_gif = os.path.join(out, "元嬰_待機預覽_特效_妖怪鍋_v4_336x420.gif")
if os.path.exists(old_gif):
    cmp_gif = os.path.join(out, "元嬰_前後對照_妖怪鍋_v5_336x420.gif")
    r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", old_gif, "-i", gif, "-filter_complex",
                        "[0:v][1:v]hstack=inputs=2,split[a][b];[a]palettegen=max_colors=220[p];[b][p]paletteuse=dither=sierra2_4a",
                        "-loop", "0", cmp_gif])
    if r.returncode != 0:
        raise SystemExit("前後對照 gif 失敗")
print("ok")
