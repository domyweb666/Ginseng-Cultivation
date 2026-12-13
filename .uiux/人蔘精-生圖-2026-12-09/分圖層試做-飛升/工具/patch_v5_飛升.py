"""妖怪鍋 v5 飛升（2026-12-12，照妖怪鍋定稿重做）：鍋蓋被金雲頂開、斜靠在金雲右後方，臉畫在鍋蓋上；鍋身沒臉、補三隻短腳。
Gemini 改圖：妖怪鍋/v5_飛升_1/layer_0.png（指令 妖怪鍋/v5_飛升鍋蓋.txt，參考 定稿單張 12、04）。
拆成（存在 妖怪鍋/鍋子圖層_v5/，定稿大小 1122x1402）：
  _鍋蓋.png     鍋蓋（含臉、尖牙），被角色和金雲擋住的邊往裡補 12 像素（動畫晃的時候不露縫）
  _光環.png     鍋蓋上那圈小光環
  _光環橢圓.txt 光環中心、半軸
  _鍋腳.png     三隻短腳（Gemini 多畫的地面影子不要）
  _眼.txt       兩眼中心與半寬（給動畫「微笑加深」）
  _鍋蓋支點.txt 鍋蓋靠在金雲上的點（晃動的轉軸）
  原圖_妖怪鍋.png  原圖換上鍋蓋、光環、鍋腳，給動畫判斷誰擋誰
  _檢查_遮罩.png   三樣的範圍疊在改圖上（人看的）
用法: python 工具/patch_v5_飛升.py   （在 分圖層試做-飛升/ 裡跑）
"""
import os
import numpy as np, cv2
from PIL import Image

EDIT = os.path.join("妖怪鍋", "v5_飛升_1", "layer_0.png")
OUT = os.path.join("妖怪鍋", "鍋子圖層_v5")
os.makedirs(OUT, exist_ok=True)
orig_im = Image.open(os.path.join("..", "第二輪-修改後", "6飛升.png")).convert("RGB")
W, H = orig_im.size
orig = np.array(orig_im).astype(np.float32)
edit = np.array(Image.open(EDIT).convert("RGB").resize((W, H), Image.LANCZOS)).astype(np.float32)
EYES = [(797.0, 588.0, 34.0), (917.0, 622.0, 36.0)]  # 看 _檢查_遮罩.png 白圈對不對
disk = lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
yy, xx = np.mgrid[0:H, 0:W]


def alpha_of(p):
    a = np.array(Image.open(p).convert("RGBA").resize((W, H), Image.LANCZOS))[..., 3].astype(np.float32) / 255
    return np.clip((a - 0.2) / 0.8, 0, 1)


char_a = alpha_of(os.path.join("gemini分層_角色", "layer_1.png"))
cloud_a = alpha_of(os.path.join("gemini分層", "layer_4.png"))
rib_a = alpha_of(os.path.join("gemini分層", "layer_2.png"))
pot_a = alpha_of(os.path.join("gemini分層", "layer_3.png"))

d = np.sqrt(((cv2.GaussianBlur(edit, (0, 0), 1.5) - cv2.GaussianBlur(orig, (0, 0), 1.5)) ** 2).sum(-1))
changed = (d > 38).astype(np.uint8)
lum = edit.mean(-1)
sat = edit.max(-1) - edit.min(-1)


def fill_small_holes(m, max_hole):
    cnts, hier = cv2.findContours(m, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
    f = m.copy()
    for i, c in enumerate(cnts):
        if hier[0][i][3] >= 0 and cv2.contourArea(c) < max_hole:
            cv2.drawContours(f, [c], -1, 1, -1)
    return f


def largest(m):
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    if n < 2:
        raise SystemExit("找不到區塊")
    k = 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))
    return (lab == k).astype(np.uint8)


# ── 鍋蓋：右上那塊改過的區域（原圖那裡是天空和絲帶，畫上鍋蓋後整塊都變）；角色、金雲沒變所以不會進來 ──
box = (xx > W * 0.60) & (xx < W * 0.93) & (yy > H * 0.33) & (yy < H * 0.56)
lid = ((d > 30) & box & (lum < 150)).astype(np.uint8)  # 只要鐵（暗）；被拿掉的絲帶尾巴是亮的
lid = largest(cv2.morphologyEx(lid, cv2.MORPH_CLOSE, disk(2)))
# 洞全部補起來，只留提把中間透出的天空（在鍋蓋上段、亮的那個洞）
_cnts, _ = cv2.findContours(lid, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
_full = np.zeros_like(lid)
cv2.drawContours(_full, _cnts, -1, 1, -1)
_ty = np.where(_full)[0]
_top, _hh = _ty.min(), _ty.max() - _ty.min()
n, lab, st, cen = cv2.connectedComponentsWithStats((_full - lid).astype(np.uint8))
lid = _full.copy()
HANDLE_HOLE = (900, 512)  # 量改圖：提把中間透出天空的地方（定稿大小座標）
i = int(lab[HANDLE_HOLE[1], HANDLE_HOLE[0]])
if i > 0:
    lid[lab == i] = 0
    print("提把洞", st[i])
else:
    print("提把洞沒找到，看 _檢查_遮罩.png")
lid = cv2.morphologyEx(lid, cv2.MORPH_OPEN, disk(2))
x, y, w, h = cv2.boundingRect(lid)
print("鍋蓋", x, y, w, h, "佔寬", round(w / W, 3), "像素", int(lid.sum()))
lid_s = cv2.GaussianBlur(lid.astype(np.float32), (0, 0), 0.8)
# 被角色、金雲擋住的邊往裡補：動畫晃時不露縫。用 inpaint 把鍋蓋顏色往外延
ext = (cv2.dilate(lid, disk(12)) > 0) & ((char_a > 0.35) | (cloud_a > 0.35))
ext = ext.astype(np.uint8) * (1 - lid)
lid_rgb = edit.copy()
lid_rgb[lid == 0] = 0
fill = cv2.inpaint(np.clip(lid_rgb, 0, 255).astype(np.uint8), (1 - lid).astype(np.uint8), 5, cv2.INPAINT_TELEA).astype(np.float32)
lid_alpha = np.maximum(lid_s, ext.astype(np.float32))
lid_col = np.where(lid[..., None] > 0, edit, fill)

# 支點：鍋蓋碰到角色／金雲那一圈裡最低的點（靠在雲上）
PIV = (x + w * 0.5, y + h * 0.9)  # 鍋蓋下緣中間，坐在金雲上
print("支點", PIV)

# ── 眼睛：自動抓會抓到眉毛，直接量改圖（定稿大小座標）：中心 x、y、半寬 ──
eyes = EYES
print("眼", eyes)

# ── 光環：鍋蓋上方改過、偏亮偏黃的地方 ──
hbox = (xx > W * 0.70) & (xx < W * 0.95) & (yy > H * 0.27) & (yy < H * 0.37)
gold = hbox & (changed > 0) & (edit[..., 0] > 180) & (edit[..., 0] - edit[..., 2] > 45)
hal = largest(cv2.morphologyEx(gold.astype(np.uint8), cv2.MORPH_CLOSE, disk(3)))
hys, hxs = np.where(hal > 0)
(ecx, ecy), (ea, eb), eang = cv2.fitEllipse(np.stack([hxs, hys], 1).astype(np.float32))
print("光環", ecx, ecy, ea / 2, eb / 2, eang)
# 只留橢圓那一圈（環中間透出的瀑布、樹不要）
ring = np.zeros((H, W), np.uint8)
cv2.ellipse(ring, ((ecx, ecy), (ea, eb), eang), 1, 12)
hal = hal * ring * (edit[..., 0] > edit[..., 1] + 8)  # 偏綠的樹葉不要
hal_s = np.clip(cv2.GaussianBlur(cv2.dilate(hal, disk(2)).astype(np.float32), (0, 0), 1.5) * 1.2, 0, 1)
hal_s = hal_s * np.clip((lum - 115) / 40, 0, 1)  # 邊上透出的樹葉、瀑布比較暗，淡掉（環外緣的金色要留著）

# ── 鍋腳：鍋底下改過、暗的鐵；地面影子（亮的灰紫）不要 ──
# 腳的灰跟地面影子一樣亮，但腳是暖灰（紅比藍多）、影子和天空偏藍：用這個分。框是量改圖的鍋底到腳底
warm = (edit[..., 0] - edit[..., 2] > 6) & (lum < 175)
fbox = (yy > 1160) & (yy < 1256) & (xx > 360) & (xx < 735)
# 再限制在每隻腳深色描邊的凸包裡（腳下那團雲的影子也偏暖，會混進來）
FEET_BOX = [(368, 1165, 452, 1256), (440, 1165, 590, 1225), (628, 1165, 735, 1256)]  # 左腳、後面那隻、右腳
hull = np.zeros((H, W), np.uint8)
for x0, y0, x1, y1 in FEET_BOX:
    dk = np.zeros((H, W), np.uint8)
    dk[y0:y1, x0:x1] = ((lum[y0:y1, x0:x1] < 85) & (pot_a[y0:y1, x0:x1] < 0.5) & (rib_a[y0:y1, x0:x1] < 0.5))
    pts = cv2.findNonZero(dk)
    if pts is not None:
        cv2.drawContours(hull, [cv2.convexHull(pts)], -1, 1, -1)
feet = (fbox & (warm | (lum < 80)) & (pot_a < 0.5) & (rib_a < 0.5) & (hull > 0)).astype(np.uint8)
feet = cv2.morphologyEx(feet, cv2.MORPH_CLOSE, disk(3))
n, lab, st, _ = cv2.connectedComponentsWithStats(feet)
keep = np.zeros_like(feet)
for i in range(1, n):
    if st[i][4] > 150:
        keep[lab == i] = 1
        print("腳", st[i])
feet = fill_small_holes(keep, 3000)
feet = cv2.morphologyEx(feet, cv2.MORPH_OPEN, disk(4))  # 鍋底細細的幾條碎線不要
feet_s = cv2.GaussianBlur(feet.astype(np.float32), (0, 0), 0.8)
# 腳頂端往鍋身裡補一點（鍋子圖層蓋在上面），免得接縫透光
feet_ext = ((cv2.dilate(feet, disk(10)) > 0) & (pot_a > 0.5) & (yy < (np.where(feet)[0].min() + 20))).astype(np.float32)
feet_alpha = np.maximum(feet_s, feet_ext)
feet_col = cv2.inpaint(np.clip(np.where(feet[..., None] > 0, edit, 0), 0, 255).astype(np.uint8), (1 - feet).astype(np.uint8), 5,
                       cv2.INPAINT_TELEA).astype(np.float32)


def save_rgba(col, a, name):
    rgba = np.dstack([np.clip(col, 0, 255), np.clip(a, 0, 1) * 255]).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, name))


save_rgba(lid_col, lid_alpha, "_鍋蓋.png")
# 改圖的環中間幾乎是白的，縮到手機大小只剩一圈白線：整圈往金色推
hal_col = edit * np.array([1.0, 0.86, 0.52], np.float32)
save_rgba(hal_col, hal_s, "_光環.png")
save_rgba(feet_col, feet_alpha, "_鍋腳.png")
with open(os.path.join(OUT, "_光環橢圓.txt"), "w", encoding="utf-8") as fp:
    fp.write(f"{ecx:.1f} {ecy:.1f} {max(ea, eb) / 2:.1f} {min(ea, eb) / 2:.1f} {eang:.2f}\n")
with open(os.path.join(OUT, "_眼.txt"), "w", encoding="utf-8") as fp:
    fp.write("\n".join(f"{a:.1f} {b:.1f} {c:.1f}" for a, b, c in eyes) + "\n")
with open(os.path.join(OUT, "_鍋蓋支點.txt"), "w", encoding="utf-8") as fp:
    fp.write(f"{PIV[0]:.1f} {PIV[1]:.1f}\n")
# 給動畫判斷誰擋誰的「原圖」：原圖換上三樣（以改圖為準）
mm = np.clip(np.maximum.reduce([lid_s, hal_s, feet_s]) , 0, 1)
# 鍋蓋那一帶連絲帶被擋掉的樣子也照改圖
area = cv2.GaussianBlur((cv2.dilate(lid, disk(4)) > 0).astype(np.float32), (0, 0), 2)
mm = np.maximum(mm, area * (char_a < 0.35) * (cloud_a < 0.35))
comp = orig * (1 - mm[..., None]) + edit * mm[..., None]
Image.fromarray(np.clip(comp, 0, 255).astype(np.uint8)).save(os.path.join(OUT, "原圖_妖怪鍋.png"))
vis = edit * 0.5
vis[..., 0] += 127 * lid_alpha
vis[..., 1] += 127 * hal_s
vis[..., 2] += 127 * feet_alpha
for ex, ey, ew in eyes:
    cv2.circle(vis, (int(ex), int(ey)), int(ew), (255, 255, 255), 2)
cv2.circle(vis, (int(PIV[0]), int(PIV[1])), 8, (0, 255, 255), -1)
Image.fromarray(np.clip(vis, 0, 255).astype(np.uint8)).save(os.path.join(OUT, "_檢查_遮罩.png"))
print("ok")
