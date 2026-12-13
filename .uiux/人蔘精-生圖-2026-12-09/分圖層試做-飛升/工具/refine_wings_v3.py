"""妖怪鍋 v3 飛升：patch_monster 貼完之後收邊（2026-12-12）。
patch_monster 用 --grow 70 才抓得到伸出鍋外的雲翅膀，但 Gemini 改圖也順手把鍋底下那段絲帶擦掉了，
遮罩一路擴到鍋底下 70 像素，貼好的鍋子圖層會多一圈天空。這支把圖層收回：
  圖層 alpha ＝ 舊鍋子 alpha ∪ 兩片翅膀（改圖跟原圖差很多、又在舊鍋外面的那兩塊）
  原圖_妖怪鍋.png 也只在這個範圍裡換成改圖（絲帶照原圖）
另存 _翅膀左.png、_翅膀右.png（定稿 1122x1402 大小）與 _翅膀根.txt 給動畫程式拍翅膀用。
用法: python 工具/refine_wings_v3.py   （在 分圖層試做-飛升/ 裡跑）
"""
import os
import numpy as np, cv2
from PIL import Image

D = os.path.join("妖怪鍋", "鍋子圖層_v3")
orig_im = Image.open(os.path.join("..", "第二輪-修改後", "6飛升.png")).convert("RGB")
W, H = orig_im.size
orig = np.array(orig_im).astype(np.float32)
edit = np.array(Image.open(os.path.join("妖怪鍋", "v3_坐騎_1", "layer_0.png")).convert("RGB").resize((W, H), Image.LANCZOS)).astype(np.float32)
old_full = Image.open(os.path.join("gemini分層", "layer_3.png")).convert("RGBA")
GW, GH = old_full.size
old = np.array(old_full.resize((W, H), Image.LANCZOS))[..., 3].astype(np.float32) / 255
disk = lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))

d = np.sqrt(((cv2.GaussianBlur(edit, (0, 0), 1.2) - cv2.GaussianBlur(orig, (0, 0), 1.2)) ** 2).sum(-1))
ys, xs = np.where(old > 0.3)
px0, px1 = xs.min(), xs.max()
wings = {}
for side, (x0, x1) in (("左", (0, px0 + 40)), ("右", (px1 - 40, W))):
    m = np.zeros((H, W), np.uint8)
    box = (d > 40) & (old < 0.5)
    m[860:1100, x0:x1] = box[860:1100, x0:x1]
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, disk(2))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, disk(6))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    k = 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))
    m = (lab == k).astype(np.uint8)
    cnts, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    m = np.zeros_like(m)
    cv2.drawContours(m, cnts, -1, 1, -1)
    m = cv2.dilate(m, disk(1))
    soft = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 0.8)
    soft = soft * (old < 0.5)  # 鍋子本體（含環）不算翅膀
    # 翅膀根：貼著鍋子那一圈的中心
    near = (cv2.dilate((old > 0.5).astype(np.uint8), disk(14)) > 0) & (m > 0)
    yy, xx = np.where(near)
    root = (float(xx.mean()), float(yy.mean()))
    bx, by, bw, bh = cv2.boundingRect(m)
    print(f"翅膀{side} 面積 {int(m.sum())} 框 {bx},{by},{bw},{bh} 根 {root[0]:.0f},{root[1]:.0f}")
    wings[side] = (soft, root)
    Image.fromarray((soft * 255).astype(np.uint8)).save(os.path.join(D, f"_翅膀{side}.png"))
with open(os.path.join(D, "_翅膀根.txt"), "w", encoding="utf-8") as fp:
    for side, (_, r) in wings.items():
        fp.write(f"{side} {r[0]:.1f} {r[1]:.1f}\n")

wing_all = np.maximum(wings["左"][0], wings["右"][0])
# 鍋底：Gemini 把鍋肚畫深了約 60 像素（舌頭也吐到舊鍋底外）。照改圖收：舊鍋底下面、暗的（鍋身）且連著舊鍋的那塊，
# 再把整顆鍋的外輪廓填滿（舌頭被鍋身包住，填滿就進來）。天空、雲、絲帶都亮，排除。
gray = cv2.cvtColor(edit.astype(np.uint8), cv2.COLOR_RGB2GRAY)
belly = np.zeros((H, W), np.uint8)
yb0 = int(ys.max()) - 120
yt = int(ys.min()) + 110  # 鍋口（被金雲蓋住）以下才找，鍋身兩側也比舊鍋寬一點
belly[yt:int(ys.max()) + 110, px0 - 30:px1 + 31] = (gray[yt:int(ys.max()) + 110, px0 - 30:px1 + 31] < 120)
belly = cv2.morphologyEx(belly, cv2.MORPH_OPEN, disk(1))
touch = cv2.dilate((old > 0.5).astype(np.uint8), disk(3))
n, lab, st, _ = cv2.connectedComponentsWithStats(belly)
keep_b = np.zeros_like(belly)
for k in range(1, n):
    if (touch[lab == k]).any() and st[k, cv2.CC_STAT_AREA] > 200:
        keep_b[lab == k] = 1
allpot = ((old > 0.5) | (keep_b > 0)).astype(np.uint8)
allpot = cv2.morphologyEx(allpot, cv2.MORPH_CLOSE, disk(3))
cnts, _ = cv2.findContours(allpot, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
filled = np.zeros_like(allpot)
cv2.drawContours(filled, cnts, -1, 1, -1)
tongue = (filled > 0) & (old < 0.5)
tongue[:yt] = False
tongue = tongue.astype(np.uint8)
ys2, _ = np.where(filled > 0)
print("鍋底往下多", int(ys2.max() - ys.max()), "像素，新增", int(tongue.sum()), "像素")
tongue = cv2.GaussianBlur(tongue.astype(np.float32), (0, 0), 0.8)
extra = np.maximum(wing_all, tongue)
keep = np.maximum(old, extra)  # 圖層要留的範圍

# 圖層：在 Gemini 解析度上改 alpha
lay_p = os.path.join(D, "layer_3.png")
lay = np.array(Image.open(lay_p).convert("RGBA")).astype(np.float32)
old_g = np.array(old_full)[..., 3].astype(np.float32)
wing_g = cv2.resize(extra, (GW, GH), interpolation=cv2.INTER_LINEAR) * 255
edit_g = np.array(Image.open(os.path.join("妖怪鍋", "v3_坐騎_1", "layer_0.png")).convert("RGB").resize((GW, GH), Image.LANCZOS)).astype(np.float32)
# 鍋底那截（yb0 以下）整塊換成改圖、alpha 用改圖的鍋外輪廓，舊鍋的半透明邊才不會在鍋肚上留一條線；往上 30 像素漸變接回
ramp = np.clip((np.arange(H, dtype=np.float32) - yb0) / 30.0, 0, 1)[:, None] * np.ones((1, W), np.float32)
low = ramp * cv2.GaussianBlur(cv2.dilate(filled, disk(1)).astype(np.float32), (0, 0), 0.8)
low_g = cv2.resize(low, (GW, GH), interpolation=cv2.INTER_LINEAR)
ramp_g = cv2.resize(ramp, (GW, GH), interpolation=cv2.INTER_LINEAR)
side_g = cv2.resize(tongue * (1 - ramp), (GW, GH), interpolation=cv2.INTER_LINEAR)  # yb0 以上、舊鍋外的鍋身兩側
use_edit = np.maximum(np.maximum(wing_g / 255, side_g) * (old_g < 128), low_g)[..., None]  # 鍋外多出來的（翅膀、鍋底）顏色直接用改圖
lay[..., :3] = lay[..., :3] * (1 - use_edit) + edit_g * use_edit
a_top = np.maximum(old_g, wing_g) * (1 - ramp_g)
lay[..., 3] = np.clip(np.maximum(a_top + low_g * 255, np.maximum(cv2.resize(wing_all, (GW, GH)), side_g) * 255), 0, 255)
Image.fromarray(np.clip(lay + 0.5, 0, 255).astype(np.uint8), "RGBA").save(lay_p)

# 原圖_妖怪鍋：只在鍋子＋翅膀範圍換成改圖
mask = np.array(Image.open(os.path.join(D, "_遮罩.png"))).astype(np.float32) / 255
m2 = mask * np.clip(cv2.GaussianBlur(cv2.dilate((keep > 0.3).astype(np.uint8), disk(2)).astype(np.float32), (0, 0), 1.5), 0, 1)
comp = orig * (1 - m2[..., None]) + edit * m2[..., None]
Image.fromarray(np.clip(comp, 0, 255).astype(np.uint8)).save(os.path.join(D, "原圖_妖怪鍋.png"))
Image.fromarray((m2 * 255).astype(np.uint8)).save(os.path.join(D, "_遮罩.png"))
print("ok")
