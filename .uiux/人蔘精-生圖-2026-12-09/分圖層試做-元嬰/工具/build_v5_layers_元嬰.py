"""元嬰妖怪鍋 v5：把 Gemini 的綠底拆層圖切成「鍋身」「鍋蓋」兩層，並做動畫用的比對原圖。
用法（在 分圖層試做-元嬰/ 跑）: python 工具/build_v5_layers_元嬰.py
輸入：妖怪鍋/鍋子圖層/原圖_妖怪鍋.png（舊原圖，1792x2240）、妖怪鍋v5/改圖_1/layer_0.png（Gemini 改好的整張）、
      妖怪鍋v5/拆層_1/layer_0.png（Gemini 只留鍋身與鍋蓋、綠底）
輸出 妖怪鍋v5/鍋子圖層/：layer_1.png 鍋身、lid.png 鍋蓋、pot_plain.png 鍋身舌頭補掉、原圖_v5.png、_檢查.png
"""
import os
import numpy as np, cv2
from PIL import Image

OUT = "妖怪鍋v5/鍋子圖層"
os.makedirs(OUT, exist_ok=True)
orig = np.array(Image.open("妖怪鍋/鍋子圖層/原圖_妖怪鍋.png").convert("RGB")).astype(np.float32)
H, W = orig.shape[:2]
load = lambda p: np.array(Image.open(p).convert("RGB").resize((W, H), Image.LANCZOS)).astype(np.float32)
edit = load("妖怪鍋v5/改圖_1/layer_0.png")
sep = load("妖怪鍋v5/拆層_1/layer_0.png")
disk = lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
gray = lambda a: cv2.cvtColor(np.clip(a, 0, 255).astype(np.uint8), cv2.COLOR_RGB2GRAY).astype(np.float32)


def shift(img, sx, sy):
    return cv2.warpAffine(img, np.float32([[1, 0, -sx], [0, 1, -sy]]), (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)


# 1. 綠底去背
r, g, b = sep[..., 0], sep[..., 1], sep[..., 2]
gd = g - np.maximum(r, b)
alpha = np.clip(1 - (gd - 25) / 70, 0, 1)
m = (alpha > 0.5).astype(np.uint8)
n, lab, st, cen = cv2.connectedComponentsWithStats(m)
big = [k for k in range(1, n) if st[k, cv2.CC_STAT_AREA] > 3000]
pot_ids = [k for k in big if cen[k][0] < 1000]
lid_ids = [k for k in big if cen[k][0] >= 1000]
print("元件", [(int(cen[k][0]), int(cen[k][1]), int(st[k, cv2.CC_STAT_AREA])) for k in big])
keep = np.isin(lab, big).astype(np.uint8)
keep = cv2.morphologyEx(keep, cv2.MORPH_CLOSE, disk(4))
# 洞補起來（鍋耳中間的洞是綠的，不補）：只補完全被包住、而且不是綠的
alpha = alpha * cv2.dilate(keep, disk(2)).astype(np.float32)
rgb = sep.copy()
rgb[..., 1] = np.minimum(g, np.maximum(r, b) + 12)  # 去綠邊

# 2. 對齊：拆層圖對改圖（只看鍋子範圍），改圖對舊原圖（只看鍋子以外）
mask = cv2.dilate((alpha > 0.5).astype(np.uint8), disk(10)).astype(np.float32)
(sx, sy), resp = cv2.phaseCorrelate(gray(edit) * mask, gray(rgb * (alpha[..., None] > 0.5)) * mask)
print(f"拆層對改圖 dx={sx:.2f} dy={sy:.2f} ({resp:.2f})")
win = 1 - cv2.dilate((alpha > 0.1).astype(np.uint8), disk(120)).astype(np.float32)
win[1300:] = 0  # 下半部（鍋子、塵土）不看
(ex, ey), resp2 = cv2.phaseCorrelate(gray(orig) * win, gray(edit) * win)
print(f"改圖對舊原圖 dx={ex:.2f} dy={ey:.2f} ({resp2:.2f})")
# 圖層要放在舊原圖的座標：拆層→改圖→原圖
tx, ty = sx + ex, sy + ey
if abs(tx) > 0.7 or abs(ty) > 0.7:
    rgb = shift(rgb, tx, ty)
    alpha = cv2.warpAffine(alpha, np.float32([[1, 0, -tx], [0, 1, -ty]]), (W, H), flags=cv2.INTER_LINEAR)
    lab = cv2.warpAffine(lab.astype(np.float32), np.float32([[1, 0, -tx], [0, 1, -ty]]), (W, H), flags=cv2.INTER_NEAREST).astype(np.int32)
if abs(ex) > 0.7 or abs(ey) > 0.7:
    edit = shift(edit, ex, ey)

lid_m = np.isin(lab, lid_ids).astype(np.uint8)
lid_m = cv2.dilate(lid_m, disk(4)).astype(np.float32)
pot_a = alpha * (1 - lid_m)
lid_a = alpha * lid_m


def save(a, name, src=rgb):
    rgba = np.dstack([np.clip(src, 0, 255), np.clip(a * 255, 0, 255)]).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, name))


save(pot_a, "layer_1.png")
save(lid_a, "lid.png")
for nm, a in (("鍋身", pot_a), ("鍋蓋", lid_a)):
    ys, xs = np.nonzero(a > 0.5)
    print(nm, "x", xs.min(), xs.max(), "y", ys.min(), ys.max(), "中心", int(xs.mean()), int(ys.mean()))

# 3. 舌頭補掉的鍋身（舌頭晃的時候墊在底下）：粉紅那塊連描邊挖掉、用周圍補
pink = ((rgb[..., 0] > 140) & (rgb[..., 0] - rgb[..., 1] > 40) & (rgb[..., 2] > 80) & (pot_a > 0.5)).astype(np.uint8)
pink[:, 700:] = 0
pink[:1400] = 0
pink = cv2.morphologyEx(pink, cv2.MORPH_CLOSE, disk(5))
n2, lab2, st2, _ = cv2.connectedComponentsWithStats(pink)
pink = (lab2 == 1 + int(np.argmax(st2[1:, cv2.CC_STAT_AREA]))).astype(np.uint8)
ys, xs = np.nonzero(pink)
print("舌頭 x", xs.min(), xs.max(), "y", ys.min(), ys.max())
hole = cv2.dilate(pink, disk(9))
plain = cv2.inpaint(np.clip(rgb, 0, 255).astype(np.uint8), hole, 15, cv2.INPAINT_TELEA).astype(np.float32)
# 舌頭垂到鍋外那截（鍋身輪廓外）在沒舌頭的鍋上是透明的
body = cv2.morphologyEx((pot_a > 0.5).astype(np.uint8) * (1 - hole), cv2.MORPH_CLOSE, disk(25))
plain_a = np.where(hole > 0, body.astype(np.float32), pot_a)
save(plain_a, "pot_plain.png", plain)
Image.fromarray(pink * 255).save(os.path.join(OUT, "_舌頭.png"))

# 4. 動畫比對用的原圖：舊原圖，鍋子新舊範圍內換成改圖（判斷鍋口前緣蓋在腳上、塵土蓋在鍋前）
old_pot = np.array(Image.open("妖怪鍋/鍋子圖層/layer_1.png").convert("RGBA").resize((W, H)))[..., 3] > 128
zone = cv2.dilate(((pot_a > 0.3) | old_pot).astype(np.uint8), disk(30)).astype(np.float32)
zone = cv2.GaussianBlur(zone, (0, 0), 6)[..., None]
o5 = orig * (1 - zone) + edit * zone
Image.fromarray(np.clip(o5, 0, 255).astype(np.uint8)).save(os.path.join(OUT, "原圖_v5.png"))

# 檢查圖：新圖層疊在改圖上（半透明）
chk = edit * 0.5 + np.dstack([pot_a * 255, lid_a * 255, np.zeros_like(pot_a)]) * 0.5
Image.fromarray(np.clip(chk, 0, 255).astype(np.uint8)).resize((896, 1120)).save(os.path.join(OUT, "_檢查.png"))
print("ok")
