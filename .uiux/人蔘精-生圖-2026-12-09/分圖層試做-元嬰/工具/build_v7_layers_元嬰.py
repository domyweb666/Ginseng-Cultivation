"""元嬰 v7（2026-12-12）：從構圖 B 自己拆出人蔘精、鍋蓋、鍋身三層，不再花 Gemini 拆層。
做法：構圖 B 的背景跟 v6 拆好的乾淨背景（v6-下踹/拆層_場景/layer_0.png）幾乎一模一樣（相減中位數 4），
  所以用「已知背景」去背：差異大的地方是前景，alpha 照差異大小算，顏色再把背景扣掉（unmix）。
  鍋蓋、鍋身用「深色鐵」連通塊分開（中間有空隙），人蔘精是剩下連著頭的那塊。
  被根鬚擋住的鍋蓋、鍋身用 cv2.inpaint 補。
用法（在 分圖層試做-元嬰/ 跑）: python 工具/build_v7_layers_元嬰.py
輸出 v7/拆層/ 人蔘精.png、鍋蓋.png、鍋身.png（RGBA，原圖座標 1817x2272）、_量測.json、_拆層總覽.png
"""
import os, json
import numpy as np, cv2
from PIL import Image

SRC = "v7/構圖_B_居中俯衝/layer_0.png"
BG = "v6-下踹/拆層_場景/layer_0.png"
OUT = "v7/拆層"
os.makedirs(OUT, exist_ok=True)

b = np.array(Image.open(SRC).convert("RGB")).astype(np.float32)
g = np.array(Image.open(BG).convert("RGB")).astype(np.float32)
H, W = b.shape[:2]
d = np.abs(b - g).max(-1)


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def fill_holes(m):
    m = m.astype(np.uint8)
    ff = m.copy()
    mask = np.zeros((H + 2, W + 2), np.uint8)
    cv2.floodFill(ff, mask, (0, 0), 1)
    return m | (1 - ff)


def biggest(m, seed=None):
    n, lab, st, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8))
    if seed is not None:
        k = lab[seed[1], seed[0]]
        assert k > 0, "種子點不在前景"
    else:
        k = 1 + int(np.argmax(st[1:, 4]))
    return (lab == k).astype(np.uint8)


fg = (d > 40).astype(np.uint8)
fg = cv2.morphologyEx(fg, cv2.MORPH_CLOSE, disk(4))

# 鐵：深色
dark = ((b.max(-1) < 110) & (b.max(-1) - b.min(-1) < 45) & (fg > 0)).astype(np.uint8)  # 鐵是灰黑，袍子暗面偏紅不算
dark = cv2.morphologyEx(dark, cv2.MORPH_CLOSE, disk(3))
n, lab, st, _ = cv2.connectedComponentsWithStats(dark)
order = np.argsort(-st[1:, 4]) + 1
pot_k = lid_k = None
for k in order[:6]:
    x, y, w, h, a = st[k]
    if pot_k is None and y > 1300 and w > 600:
        pot_k = k
    elif lid_k is None and 900 < y < 1300 and w > 500:
        lid_k = k
pot_core = fill_holes(lab == pot_k)
lid_core = fill_holes(lab == lid_k)
print("鍋身", st[pot_k], "鍋蓋", st[lid_k])


def hull(m):
    pts = cv2.findNonZero(m)
    h = cv2.convexHull(pts)
    o = np.zeros((H, W), np.uint8)
    cv2.fillPoly(o, [h], 1)
    return o


# 鍋蓋：凸包裡的前景（眼白、下垂的牙），不含奶油色根鬚
rgb = b
cream = ((rgb[..., 0] > 170) & (rgb[..., 1] > 140) & (rgb[..., 2] < 175) & (rgb[..., 0] - rgb[..., 2] > 45)).astype(np.uint8)
lid_hull = cv2.dilate(hull(lid_core), disk(14))
pot_hull = hull(pot_core)
# 鍋口上排往上翹的牙：鍋身凸包往上長一條帶子
x, y, w, h, _ = st[pot_k]
rim_xs = np.nonzero(pot_core[y + 20])[0]
band = np.zeros((H, W), np.uint8)
band[y - 90:y + 30, rim_xs.min() + 20:rim_xs.max() - 20] = 1
_ph = pot_hull.copy()
_ph[1900:] = 0  # 腳中間的地面不要
pot_reg = (cv2.dilate(pot_core, disk(4)) | band | _ph).astype(np.uint8)

# 人蔘精：前景減掉鍋，連著頭的那塊；y 太低的（塵土）不要
hero_fg = fg.copy()
hero_fg[(lid_hull > 0) & (cream == 0)] = 0  # 鍋蓋範圍裡奶油色的是根鬚，留給人蔘精
hero_fg[(pot_reg > 0) & (cream == 0)] = 0
hero_fg[1560:] = 0
hero_fg = cv2.morphologyEx(hero_fg, cv2.MORPH_OPEN, disk(1))
# 小元嬰和金線不要：左上那一帶用大一點的 opening 把細金線斷開，再挖掉小元嬰
_ul = hero_fg[:720, :1000].copy()
hero_fg[:720, :1000] = cv2.morphologyEx(_ul, cv2.MORPH_OPEN, disk(5))
cv2.circle(hero_fg, (600, 500), 150, 0, -1)
hero = biggest(hero_fg, seed=(1083, 590))
hero = fill_holes(hero)
# 鍋蓋上那幾根根鬚：凸包裡奶油色、跟人蔘精連著的
hairs = (cream & lid_hull & cv2.dilate(hero, disk(30))).astype(np.uint8)
hero = biggest(hero | hairs, seed=(1083, 590))
hero = fill_holes(hero)

lid_m = ((lid_hull & fg) | lid_core).astype(np.uint8)
lid_m[hero > 0] = 0
lid_m = biggest(cv2.morphologyEx(lid_m, cv2.MORPH_OPEN, disk(2)))
lid_m = fill_holes(lid_m)
pot_m = ((pot_reg & fg) | pot_core).astype(np.uint8)
pot_m[pot_m.shape[0] - 1:] = 0
pot_m[hero > 0] = 0
pot_m[lid_m > 0] = 0
pot_m = biggest(cv2.morphologyEx(pot_m, cv2.MORPH_OPEN, disk(2)))
pot_m = fill_holes(pot_m)


def matte(m, soft=True):
    """已知背景去背：邊上 alpha 照差異算，裡面 1；顏色扣掉背景。輸出 premultiplied 前用的直色 RGBA。"""
    inner = cv2.erode(m, disk(2))
    edge = cv2.dilate(m, disk(2)) - inner
    a = inner.astype(np.float32)
    ae = np.clip((d - 12) / 60, 0, 1)
    a = np.where(edge > 0, ae, a)
    a = cv2.GaussianBlur(a, (0, 0), 0.6) * cv2.dilate(m, disk(3))
    a = np.clip(a, 0, 1)
    col = np.where(a[..., None] > 0.05, (b - (1 - a[..., None]) * g) / np.maximum(a[..., None], 0.05), b)
    col = np.clip(col, 0, 255)
    return np.dstack([col, a * 255]).astype(np.uint8)


def inpaint_hole(layer, m, hole):
    """把被別層擋住的地方（hole，在 m 的凸包裡）用周圍補起來。"""
    rgb_ = np.ascontiguousarray(layer[..., :3])
    h2 = (hole & (layer[..., 3] < 250)).astype(np.uint8)
    rgb2 = cv2.inpaint(rgb_, h2, 9, cv2.INPAINT_TELEA)
    out = layer.copy()
    out[..., :3] = np.where(h2[..., None] > 0, rgb2, layer[..., :3])
    out[..., 3] = np.where(h2 > 0, 255, layer[..., 3])
    return out


hero_l = matte(hero)
lid_l = matte(lid_m)
pot_l = matte(pot_m)
# 鍋蓋被根鬚擋住的地方：鍋蓋凸包（不放大）裡、被人蔘精蓋住的
lid_l = inpaint_hole(lid_l, lid_m, (hull(lid_m) & cv2.dilate(hero, disk(3))).astype(np.uint8))
# 鍋身：鍋口裡被垂下來的根鬚擋住的
pot_l = inpaint_hole(pot_l, pot_m, (hull(pot_m) & cv2.dilate(hero, disk(3))).astype(np.uint8))

# 臉頰腮紅收掉：頭的範圍裡偏粉紅的那兩團拉回奶油色
HEAD_C, HEAD_R = (1083, 590), 150
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
head = (np.hypot(xx - HEAD_C[0], yy - HEAD_C[1]) < HEAD_R).astype(np.float32)
hc = hero_l[..., :3].astype(np.float32)
pinkish = np.clip(((hc[..., 0] - hc[..., 1]) - 32) / 25, 0, 1) * (hc[..., 0] > 185) * (hc.max(-1) - hc.min(-1) < 120) * head
pinkish = cv2.GaussianBlur(pinkish.astype(np.float32), (0, 0), 3)
cream_c = np.array([246, 232, 200], np.float32)
# 只拉色相：保留明暗
lum = hc.mean(-1, keepdims=True)
target = cream_c * (lum / cream_c.mean())
hc = hc * (1 - pinkish[..., None]) + target * pinkish[..., None]
hero_l[..., :3] = np.clip(hc, 0, 255).astype(np.uint8)
print("腮紅像素", int((pinkish > 0.5).sum()))

for name, L in (("人蔘精", hero_l), ("鍋蓋", lid_l), ("鍋身", pot_l)):
    Image.fromarray(L, "RGBA").save(os.path.join(OUT, name + ".png"))


# 量測
def bbox(m):
    ys, xs = np.nonzero(m)
    return [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())]


# 鍋蓋上的眼睛：鍋蓋裡的白色大塊
white = ((b.min(-1) > 200) & (lid_m > 0)).astype(np.uint8)
n2, l2, s2, c2 = cv2.connectedComponentsWithStats(white)
eyes = []
for k in np.argsort(-s2[1:, 4])[:2] + 1:
    eyes.append([float(c2[k][0]), float(c2[k][1]), float(max(s2[k][2], s2[k][3]) / 2)])
# 舌頭：鍋身裡粉紅那塊
pk = ((b[..., 0] > 190) & (b[..., 0] - b[..., 1] > 60) & (b[..., 2] > 100) & (pot_m > 0)).astype(np.uint8)
n3, l3, s3, c3 = cv2.connectedComponentsWithStats(pk)
tk = 1 + int(np.argmax(s3[1:, 4]))
meas = dict(hero=bbox(hero), lid=bbox(lid_m), pot=bbox(pot_m), eyes=eyes, tongue=bbox(l3 == tk), head=[HEAD_C[0], HEAD_C[1], HEAD_R])
json.dump(meas, open(os.path.join(OUT, "_量測.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(meas)

# 總覽：三層各自放在棋盤格上
def checker(L):
    c = ((np.indices((H, W)).sum(0) // 32) % 2 * 40 + 200).astype(np.float32)[..., None].repeat(3, -1)
    a = L[..., 3:4].astype(np.float32) / 255
    return (L[..., :3] * a + c * (1 - a)).astype(np.uint8)


sheet = np.concatenate([checker(hero_l), checker(lid_l), checker(pot_l)], 1)
Image.fromarray(sheet).resize((W * 3 // 3, H // 3)).save(os.path.join(OUT, "_拆層總覽.png"))
