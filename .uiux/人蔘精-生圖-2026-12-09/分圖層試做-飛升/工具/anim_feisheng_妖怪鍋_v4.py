# 妖怪鍋 v4（2026-12-12 深夜，多米第四輪回饋）：鍋子跟著一起成仙——閉目微笑、頭上一圈細金光環、在雲裡安詳地浮；拿掉翅膀。
#   鍋子圖層、嘴、光環由 工具/patch_v4.py 從 Gemini 改圖拆好，放在 MONSTER_DIR（妖怪鍋/鍋子圖層_v4）。
# 妖怪鍋 v3（2026-12-12 晚，多米第三輪回饋）：鍋子變成載他飛升的坐騎——抬頭看人蔘精、吐舌笑、雲翅膀拍、鍋身上下浮；拿掉 Z。
# 妖怪鍋 v2（make_v2_scripts.py 產生）：在上一輪妖怪鍋版上加鍋子的小動畫，輸出名加 _v2。
# 妖怪鍋版（2026-12-12，make_monster_scripts.py 產生）：只換鍋子圖層、輸出名加「_妖怪鍋」，其他照原腳本。
"""飛升待機動畫：坐在鍋裡的金雲上，絲帶繞身飄、背後光圈一明一暗、「煮」紙冒金光往上散。只用 Gemini 圖層的像素。
用法: python anim_feisheng.py <Gemini 圖層資料夾> <角色圖層資料夾> <原圖> <輸出資料夾>
6 層（第一次拆）：0 背景、1 光圈、2 絲帶、3 鍋子、4 金雲、5 角色
第一次拆的角色被畫大約 1.5 倍，只重拆角色（角色圖層資料夾的 layer_1），第一次的 layer_5 不用。
角色、金雲、鍋子一起上下飄，三者相對位置不變，所以誰擋誰在開頭拿原圖比對一次，合成一張「本體」就好。
絲帶哪幾段在本體前面也拿原圖比對；畫面像素不用原圖。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

gdir, cdir, orig_path, out = sys.argv[1:5]
os.makedirs(os.path.join(out, "檢查格_妖怪鍋_v4"), exist_ok=True)
orig_img = Image.open(orig_path).convert("RGB")
W, H = orig_img.size  # 飛升定稿 1122x1402
orig = np.array(orig_img).astype(np.float32) / 255
FPS, LOOP = 24, 3.0
N = int(FPS * LOOP)


def gem(i, d=None):
    p = os.path.join(d or gdir, f"layer_{i}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺 {p}")
    a = np.array(Image.open(p).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    # Gemini 圖層外圈有很淡的半透明暗邊，收掉（金丹學到的）
    alpha = np.clip((a[..., 3:4] - 0.2) / 0.8, 0, 1)
    return np.dstack([a[..., :3] * alpha, alpha]).astype(np.float32)


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def stack(*layers):
    """預乘 alpha 的圖層由下往上疊成一張。"""
    res = np.zeros((H, W, 4), np.float32)
    for L in layers:
        res = L + res * (1 - L[..., 3:4])
    return res


bg = gem(0)[..., :3] * 255
halo, ribbon, pot, cloud = gem(1), gem(2), gem(3), gem(4)
MDIR = os.environ.get("MONSTER_DIR", os.path.join("妖怪鍋", "鍋子圖層"))  # 妖怪鍋：鍋子圖層換這裡的
pot = gem(3, MDIR)
char = gem(1, cdir)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def front_weight(top, under, name):
    """top 跟 under 重疊的地方，原圖比較像「top 蓋在 under 上」的那幾塊，權重 1；under 外面整塊算 1。"""
    overlap = (top[..., 3] > 0.08) & (under[..., 3] > 0.5)
    under_rgb = under[..., :3] + (bg / 255) * (1 - under[..., 3:4])
    as_front = top[..., :3] + under_rgb * (1 - top[..., 3:4])
    err_f = np.abs(orig - as_front).sum(-1)
    err_b = np.abs(orig - under_rgb).sum(-1)
    m = (overlap & (err_f + 0.06 < err_b)).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, disk(4))
    print(name, "在前面", int(m.sum()))
    w = cv2.GaussianBlur(cv2.dilate(m, disk(2)).astype(np.float32), (0, 0), 1.5)
    w = np.where(under[..., 3] > 0.05, w, 1.0)
    return w[..., None].astype(np.float32)


# 本體：鍋 → 金雲 → 角色，誰擋誰照原圖
# 鍋口前緣蓋在金雲上。拿原圖比對抓不到（原圖鍋緣被金雲照亮，跟 Gemini 的鍋顏色差太多），
# 改用鍋口內圈橢圓：內圈下緣以下（前緣與鍋身）在金雲前面，其他（鍋裡、後緣）被金雲蓋住
MOUTH_C, MOUTH_A, MOUTH_B = (534.0, 898.0), 291.0, 47.0  # 量 gemini分層/layer_3.png 的鍋口內圈
mdx = np.clip(np.abs(xx - MOUTH_C[0]) / MOUTH_A, 0, 1)
front_edge = MOUTH_C[1] + (MOUTH_B - 2) * np.sqrt(1 - mdx ** 2)
w_pot = np.where(np.abs(xx - MOUTH_C[0]) < MOUTH_A, yy > front_edge, yy > MOUTH_C[1]).astype(np.float32)
w_pot = cv2.GaussianBlur(w_pot, (0, 0), 1.2)[..., None]
pot_cloud = stack(pot * (1 - w_pot), cloud, pot * w_pot)
w_pc = front_weight(pot_cloud, char, "金雲／鍋在角色前")
body = stack(pot_cloud * (1 - w_pc), char, pot_cloud * w_pc)
import sys as _sys
_sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "妖怪鍋成品", "工具"))
import monster_fx as mfx

# ===== 妖怪鍋 v4：成仙的鍋，安詳地浮、偶爾微笑加深、光環發亮緩轉 =====
def _load(name, trim=False):
    """讀鍋子圖層資料夾裡的透明圖，轉成預乘 alpha。trim：照 gem() 收掉 Gemini 圖層外圈的淡暗邊（鍋身用）；嘴、光環不收。"""
    a = np.array(Image.open(os.path.join(MDIR, name)).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    al = np.clip((a[..., 3:4] - 0.2) / 0.8, 0, 1) if trim else a[..., 3:4]
    return np.dstack([a[..., :3] * al, al]).astype(np.float32)


pot_nomouth = _load("_無嘴鍋.png", trim=True)  # 鍋子圖層把嘴那塊換回舊鍋
mouth = _load("_嘴.png")
phalo = _load("_光環.png")
# 「煮」紙蓋在嘴中間，嘴角翹起來時也不能爬到紙上
_pm = np.array(Image.open(os.path.join(MDIR, "_煮紙.png")).convert("L").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
not_paper = (1 - _pm)[..., None]  # patch_v4.py 從原圖量的紅色菱形
with open(os.path.join(MDIR, "_光環橢圓.txt"), encoding="utf-8") as _fp:
    HCX, HCY, HA, HB, _ = [float(v) for v in _fp.read().split()]
# 光環上每個點在橢圓上的角度（0＝正前方最低點），給「一道光沿著環轉」用
h_ang = np.arctan2((xx - HCX) / HA, (yy - HCY) / HB).astype(np.float32)
_ys, _xs = np.where(mouth[..., 3] > 0.3)
MOUTH_CX, MOUTH_HW = float(_xs.mean()), float(_xs.max() - _xs.min()) / 2
MOUTH_Y0, MOUTH_Y1 = float(_ys.min()), float(_ys.max())
print("嘴", MOUTH_CX, MOUTH_HW, MOUTH_Y0, MOUTH_Y1, "光環", HCX, HCY, HA, HB)
BOB = 5.0  # 鍋子相對金雲慢慢上下浮的像素，一輪一次（安詳的呼吸）
SMILE_AT, SMILE_LEN, SMILE_UP = 0.62, 0.5, 9.0  # 一輪微笑加深一次：從 0.37 到 0.87 慢慢翹起再放回，嘴角最多往上 9 像素


def pot_bob(t):
    return -BOB * math.sin(2 * math.pi * t - 1.9)  # 跟整個本體的飄錯開，看得出鍋子在雲裡自己浮


def smile_amt(t):
    u = (t - (SMILE_AT - SMILE_LEN / 2)) % 1.0
    if u > SMILE_LEN:
        return 0.0
    return 0.5 - 0.5 * math.cos(2 * math.pi * u / SMILE_LEN)


def mouth_at(t):
    s = smile_amt(t)
    if s <= 0:
        return mouth
    # 嘴角往上翹：離嘴中間越遠翹越多（二次方），中間被「煮」紙蓋著
    k = np.clip(np.abs(xx - MOUTH_CX) / MOUTH_HW, 0, 1.2) ** 2
    dy = -SMILE_UP * s * k
    return cv2.remap(mouth, xx, (yy - dy).astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)) * not_paper


def body_v4(t):
    ty = pot_bob(t)
    pt = mfx.warp(stack(pot_nomouth, mouth_at(t)), (0, 0), 0, ty=ty)
    pc = stack(pt * (1 - w_pot), cloud, pt * w_pot)
    return stack(pc * (1 - w_pc), char, pc * w_pc)


# 絲帶：繞著身體，有幾段在本體前面
w_rib = front_weight(ribbon, body, "絲帶在本體前")

# 「煮」紙：鍋子圖層裡的紅色菱形
pot_rgb = np.where(pot[..., 3:4] > 0, pot[..., :3] / np.maximum(pot[..., 3:4], 1e-3), 0)
red = ((pot_rgb[..., 0] > 0.6) & (pot_rgb[..., 1] < 0.35) & (pot_rgb[..., 2] < 0.3) & (pot[..., 3] > 0.5)).astype(np.uint8)
n, lab, st, _ = cv2.connectedComponentsWithStats(red)
if n < 2:
    raise SystemExit("找不到「煮」紙")
k = 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))
px, py, pw, ph = st[k, :4]
print("煮紙", px, py, pw, ph)
paper = (lab == k).astype(np.uint8)
paper = cv2.morphologyEx(paper, cv2.MORPH_CLOSE, disk(6))
paper_glow = cv2.GaussianBlur(cv2.dilate(paper, disk(10)).astype(np.float32), (0, 0), 14)

BODY_C = (535.0, 640.0)
rad = np.sqrt((xx - BODY_C[0]) ** 2 + (yy - BODY_C[1]) ** 2)
# 絲帶：跟著身體飄，離身體越遠飄得越多
rib_w = np.clip((rad - 250) / 280, 0, 1)
rib_w = (rib_w * rib_w * (3 - 2 * rib_w)).astype(np.float32)
# 芽（兩片葉子＋紅果）：頭不動，離頭越遠擺越多（金丹修過的做法，不用圓切開）
HEAD_C, HEAD_FIXED = (535.0, 600.0), 200.0
STEM = (536.0, 410.0)
head_d = np.sqrt((xx - HEAD_C[0]) ** 2 + (yy - HEAD_C[1]) ** 2)
sprout_w = (np.clip((head_d - HEAD_FIXED) / 70, 0, 1) * np.clip((470 - yy) / 60, 0, 1)).astype(np.float32)
sprout_w = sprout_w * sprout_w * (3 - 2 * sprout_w)

# 金光點：從「煮」紙冒出來往上散。每顆一輪跑整數圈，接頭才不會跳
rng = np.random.default_rng(7)  # 固定亂數，每次重跑一樣
SPARKS = [dict(x=px + rng.uniform(0.15, 0.85) * pw, y=py + rng.uniform(0.2, 0.8) * ph, ph=rng.uniform(0, 1),
               cyc=int(rng.choice([1, 2])), rise=rng.uniform(260, 480), sway=rng.uniform(6, 14), drift=rng.uniform(-130, 130),
               sph=rng.uniform(0, 2 * math.pi), r=rng.uniform(5.0, 9.0)) for _ in range(36)]


def remap(img, mx, my):
    return cv2.remap(img, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def over(dst, src):
    dst[...] = src[..., :3] * 255 + dst * (1 - src[..., 3:4])


def add_light(dst, amount, color):
    dst[...] = dst + (255 - dst) * np.clip(amount, 0, 1)[..., None] * np.array(color, np.float32)


# ── 後製特效（2026-12-10，照 ../後製特效提案.md 飛升那列）──────────────────────
# 雲海往右流、瀑布往下流：一輪 3 秒走不完一段距離，用兩份錯開半輪的位移交叉淡入淡出（flow map 的做法），
# 接頭無縫；雲和水的紋路都是軟的，交叉時看不出重影。
bg_hsv = cv2.cvtColor(np.clip(bg, 0, 255).astype(np.uint8), cv2.COLOR_RGB2HSV).astype(np.float32)
bg_sat, bg_val = bg_hsv[..., 1] / 255, bg_hsv[..., 2] / 255
# 雲海：畫面下半、亮而淡的地方；浮島（綠、褐、粉）不動
cloud_m = ((bg_sat < 0.28) & (bg_val > 0.78)).astype(np.float32) * np.clip((yy - 680) / 120, 0, 1)
cloud_m = cv2.GaussianBlur(cv2.erode(cloud_m, disk(3)), (0, 0), 6)
CLOUD_FLOW = 34.0 * (0.55 + 0.45 * np.clip((yy - 700) / 700, 0, 1))  # 越下面越近，流得越多
# 瀑布：量 gemini分層/layer_0.png，框內只動白色水流
FALLS = [(950, 430, 1015, 705), (865, 300, 915, 460), (110, 605, 165, 705), (835, 1105, 910, 1255), (160, 1285, 210, 1395)]
fall_m = np.zeros((H, W), np.float32)
for x0, y0, x1, y1 in FALLS:
    box = np.zeros((H, W), np.float32)
    box[y0:y1, x0:x1] = 1
    fall_m = np.maximum(fall_m, box * ((bg_val > 0.72) & (bg_sat < 0.35)))
fall_m = cv2.GaussianBlur(fall_m, (0, 0), 2.5)
fall_box = np.zeros((H, W), np.float32)
for x0, y0, x1, y1 in FALLS:
    fall_box[y0:y1, x0:x1] = 1
cloud_m = cloud_m * (1 - cv2.GaussianBlur(cv2.dilate(fall_box, disk(12)), (0, 0), 6))
FALL_FLOW = 46.0
# 天宮的光芒：右上那團暖亮的光
sun_d = np.sqrt((xx - 975) ** 2 + (yy - 120) ** 2)
sun_m = (np.clip(1 - sun_d / 520, 0, 1) ** 2 * ((bg_val > 0.8) & (bg_hsv[..., 0] < 40))).astype(np.float32)
sun_m = cv2.GaussianBlur(sun_m, (0, 0), 10)


def flowed(img, dx, dy):
    return cv2.remap(img, (xx - dx).astype(np.float32), (yy - dy).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)


def background_at(t):
    """雲海往右、瀑布往下：兩份錯開半輪，三角權重交叉。"""
    res = bg.copy()
    for ph in (0.0, 0.5):
        u = (t + ph) % 1.0
        wgt = 1 - abs(2 * u - 1)  # u=0.5 最重、u=0 或 1 時權重 0，換位那下看不到
        c = flowed(bg, CLOUD_FLOW * (u - 0.5), 0)
        fl = flowed(bg, 0, FALL_FLOW * (u - 0.5))
        layer = bg * (1 - cloud_m[..., None] - fall_m[..., None]).clip(0, 1) + c * cloud_m[..., None] + fl * fall_m[..., None]
        res = layer * wgt if ph == 0.0 else res + layer * wgt
    # 兩份權重加起來恆為 1
    pulse = 0.5 + 0.5 * math.sin(2 * math.pi * t - 1.2)
    res = res + (255 - res) * (sun_m * (0.12 + 0.28 * pulse))[..., None] * np.array([1.0, 0.95, 0.75], np.float32)
    return res


# 櫻花瓣：從左上的櫻花枝落下，邊飄邊翻。程式畫的水彩花瓣，帶一點深粉邊才看得到
def petal_sprite(length):
    h_, w_ = int(length * 0.62) | 1, int(length) | 1
    sp = np.zeros((h_ * 3, w_ * 3, 4), np.float32)
    cy, cx = sp.shape[0] / 2, sp.shape[1] / 2
    py_, px_ = np.mgrid[0:sp.shape[0], 0:sp.shape[1]].astype(np.float32)
    e = ((px_ - cx) / (w_ / 2)) ** 2 + ((py_ - cy) / (h_ / 2)) ** 2
    a = np.clip((1 - e) * 4, 0, 1)
    edge = np.clip(e * 1.4, 0, 1)
    col = np.array([250, 196, 208], np.float32) * (1 - edge[..., None]) + np.array([226, 120, 148], np.float32) * edge[..., None]
    sp[..., :3] = col / 255 * a[..., None]
    sp[..., 3] = a * 0.95
    return sp


rng_p = np.random.default_rng(11)  # 固定亂數，每次重跑一樣
PETALS = [dict(x=rng_p.uniform(30, 380), y=rng_p.uniform(60, 200), ph=k / 9 + rng_p.uniform(0, 0.05),
               fall=rng_p.uniform(520, 760), drift=rng_p.uniform(60, 170), sway=rng_p.uniform(14, 30),
               spin=int(rng_p.choice([1, 2])), sph=rng_p.uniform(0, 2 * math.pi),
               img=petal_sprite(rng_p.uniform(28, 36))) for k in range(9)]


def draw_petals(f, t):
    for p in PETALS:
        u = (t + p["ph"]) % 1.0
        x = p["x"] + p["drift"] * u + p["sway"] * math.sin(2 * math.pi * u * 2 + p["sph"])
        y = p["y"] + p["fall"] * u
        fade = min(1.0, u / 0.12, (1 - u) / 0.18)
        flip = 0.35 + 0.65 * abs(math.cos(2 * math.pi * p["spin"] * u + p["sph"]))
        ang = 40 * math.sin(2 * math.pi * u + p["sph"])
        img = p["img"]
        hh, ww = img.shape[:2]
        m = cv2.getRotationMatrix2D((ww / 2, hh / 2), ang, 1.0)
        m[1] *= 1.0
        sc = np.float32([[1, 0, 0], [0, flip, (1 - flip) * hh / 2]])
        im2 = cv2.warpAffine(cv2.warpAffine(img, sc, (ww, hh)), m, (ww, hh)) * fade
        x0, y0 = int(x - ww / 2), int(y - hh / 2)
        if x0 < 0 or y0 < 0 or x0 + ww > W or y0 + hh > H:
            continue
        d = f[y0:y0 + hh, x0:x0 + ww]
        d[...] = im2[..., :3] * 255 + d * (1 - im2[..., 3:4])


# 紅果閃一下（六境共用）：右上那顆紅果的高光冒一個白色星芒，挑光點不多、身體浮到最高的空檔
red_c = ((rgb_char := np.where(char[..., 3:4] > 0, char[..., :3] / np.maximum(char[..., 3:4], 1e-3), 0))[..., 0] > 0.6) \
    & (rgb_char[..., 1] < 0.35) & (char[..., 3] > 0.5) & (yy < 340)
ys_r, xs_r = np.where(red_c)
k_r = int(np.argmax(xs_r * 0.7 - ys_r))
GLINT_P = (float(xs_r[k_r]) - 14, float(ys_r[k_r]) + 12)  # 果子右上邊再往裡一點，落在果面上
GLINT_AT, GLINT_LEN = 0.68, 0.2
print("紅果高光", GLINT_P)


def draw_glint(f, t, fy, sa):
    u = (t - GLINT_AT) % 1.0
    if u > GLINT_LEN:
        return
    s = math.sin(math.pi * u / GLINT_LEN)
    gx, gy = GLINT_P
    rx, ry = gx - STEM[0], gy - STEM[1]
    wgt = float(sprout_w[int(gy), int(gx)])
    gx += ((math.cos(sa) - 1) * rx - math.sin(sa) * ry) * wgt
    gy += (math.sin(sa) * rx + (math.cos(sa) - 1) * ry) * wgt + fy
    m = np.zeros((H, W), np.float32)
    c = (int(round(gx)), int(round(gy)))
    L = int(10 + 24 * s)
    cv2.ellipse(m, c, (L, 2), 0, 0, 360, 1.0, -1, cv2.LINE_AA)
    cv2.ellipse(m, c, (2, L), 0, 0, 360, 1.0, -1, cv2.LINE_AA)
    cv2.circle(m, c, int(3 + 4 * s), 1.0, -1, cv2.LINE_AA)
    glow = cv2.GaussianBlur(m, (0, 0), 6) * 0.9 * s
    add_light(f, glow, (1.0, 0.95, 0.85))
    core = np.clip(cv2.GaussianBlur(m, (0, 0), 1.0) * s * 1.2, 0, 1)[..., None]
    f[...] = f * (1 - core) + np.array([255, 253, 245], np.float32) * core


def frame_at(i):
    t, w = i / N, 2 * math.pi
    f = background_at(t)
    fy = -6 * math.sin(w * t)
    # 光圈：一明一暗，外面一圈光暈跟著呼吸
    # 第一版暗的時候只剩 7 成，整圈淡掉，原圖的光圈是很亮的金圈（渡劫的雷也是同一個教訓）：平常全亮，靠光暈呼吸
    pulse = 0.5 + 0.5 * math.sin(w * t)
    hg = cv2.GaussianBlur(halo[..., 3], (0, 0), 9) * (0.35 + 0.45 * pulse)
    add_light(f, hg, (1.0, 0.92, 0.6))
    over(f, halo)
    add_light(f, halo[..., 3] * 0.25 * pulse, (1.0, 0.95, 0.75))
    # 絲帶：整條跟身體上下飄，兩端一波一波往外甩
    wave = np.sin(rad / 85 - w * t)
    rdx = rib_w * 6 * np.cos(rad / 95 - w * t)
    rdy = rib_w * 11 * wave
    mx, my = xx - rdx, yy - rdy - fy
    rib = remap(ribbon, mx, my)
    rw = remap(w_rib, mx, my)[..., None]
    over(f, rib * (1 - rw))
    # 本體：鍋＋金雲＋角色一起上下飄；芽擺
    sa = math.radians(3 * math.sin(w * t - 0.9))
    sx, sy = xx - STEM[0], yy - STEM[1]
    sdx = ((math.cos(sa) - 1) * sx - math.sin(sa) * sy) * sprout_w
    sdy = (math.sin(sa) * sx + (math.cos(sa) - 1) * sy) * sprout_w
    over(f, remap(body_v4(t), xx - sdx, yy - sdy - fy))
    # 鍋子的光環：跟著鍋子浮；整圈一明一暗（一輪兩下），再一道光沿著環慢慢轉一圈（轉到後面那半圈被金雲擋住、看不到）
    hty = fy + pot_bob(t)
    hl = mfx.warp(phalo, (0, 0), 0, ty=hty)
    hp = 0.5 + 0.5 * math.sin(2 * w * t - 0.4)
    add_light(f, cv2.GaussianBlur(hl[..., 3], (0, 0), 7) * (0.25 + 0.4 * hp), (1.0, 0.9, 0.55))
    over(f, hl)
    ga = cv2.warpAffine(h_ang, np.float32([[1, 0, 0], [0, 1, hty]]), (W, H), borderMode=cv2.BORDER_REPLICATE)
    da = np.angle(np.exp(1j * (ga - (w * t - math.pi)))).astype(np.float32)  # 第 0 格光在正後方，半輪後轉到正前方
    run_ = np.exp(-(da / 0.35) ** 2) * hl[..., 3]
    add_light(f, cv2.GaussianBlur(run_, (0, 0), 3) * 0.9 + hl[..., 3] * 0.15 * hp, (1.0, 0.97, 0.8))
    # 「煮」紙微微發光
    pg = cv2.warpAffine(paper_glow, np.float32([[1, 0, 0], [0, 1, fy + pot_bob(t)]]), (W, H))
    add_light(f, pg * (0.18 + 0.12 * math.sin(w * 2 * t)), (1.0, 0.85, 0.45))
    over(f, rib * rw)
    # 金光點往上散：越往上越淡，左右輕輕晃
    sp = np.zeros((H, W), np.float32)
    core = np.zeros((H, W), np.float32)
    for s in SPARKS:
        life = (t * s["cyc"] + s["ph"]) % 1.0
        x = s["x"] + s["drift"] * life + s["sway"] * math.sin(w * life * 1.5 + s["sph"])
        y = s["y"] + fy - s["rise"] * life
        a = math.sin(math.pi * min(life / 0.85, 1.0)) * (1 - 0.3 * life)
        r = s["r"] * (1 - 0.4 * life)
        cv2.circle(sp, (int(round(x)), int(round(y))), max(1, int(round(r))), float(a), -1, cv2.LINE_AA)
        cv2.circle(core, (int(round(x)), int(round(y))), max(1, int(round(r * 0.5))), float(a), -1, cv2.LINE_AA)
    # 光點只用「疊亮」的話，在淺色的金雲、身體上看不到（亮加亮）。改成實心金點蓋上去、中間白芯、外圈再加一點光暈；
    # 半徑 2～4 像素縮到手機大小也看不到，放大到 5～9
    add_light(f, cv2.GaussianBlur(sp, (0, 0), 9) * 1.5, (1.0, 0.8, 0.35))
    dot = np.clip(cv2.GaussianBlur(sp, (0, 0), 1.2) * 1.3, 0, 1)[..., None]
    f[...] = f * (1 - dot) + np.array([245, 170, 40], np.float32) * dot
    c = np.clip(cv2.GaussianBlur(core, (0, 0), 0.8) * 1.3, 0, 1)[..., None]
    f[...] = f * (1 - c) + np.array([255, 250, 225], np.float32) * c
    draw_petals(f, t)
    draw_glint(f, t, fy, sa)
    return np.clip(f, 0, 255).astype(np.uint8)


mp4 = os.path.join(out, "飛升_待機預覽_特效_妖怪鍋_v4.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
frames = []
for i in range(N):
    fr = frame_at(i)
    frames.append(fr.tobytes())
    if i in (0, N // 4, N // 2, 3 * N // 4):
        Image.fromarray(fr).save(os.path.join(out, "檢查格_妖怪鍋_v4", f"特效_第{i:02d}格.png"))
for _ in range(3):  # 一輪 3 秒，重複 3 輪
    for b_ in frames:
        proc.stdin.write(b_)
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, "飛升_待機預覽_特效_妖怪鍋_v4_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
# 前後對照：左邊 v3、右邊 v4
before = os.path.join(out, "飛升_待機預覽_特效_妖怪鍋_v3_336x420.gif")
if os.path.exists(before):
    r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", before, "-i", gif, "-filter_complex",
                        "[0][1]hstack=inputs=2,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a",
                        "-loop", "0", os.path.join(out, "飛升_前後對照_妖怪鍋_v4_336x420.gif")])
    if r.returncode != 0:
        raise SystemExit("前後對照失敗")
print("ok")
