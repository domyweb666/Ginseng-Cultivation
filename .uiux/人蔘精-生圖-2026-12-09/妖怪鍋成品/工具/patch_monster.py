"""把 Gemini 改好的「妖怪鍋整張圖」裡變了的那塊（眼睛、舌頭、嘴），貼回原本的鍋子圖層。
用法: python patch_monster.py <原圖> <改圖> <輸出資料夾> <鍋子圖層1> [鍋子圖層2 ...] [--grow 40] [--thr 38]

做法：
1. 改圖縮成原圖大小，先用相位相關量整張圖有沒有整體偏移，有就對回來。
2. 只在「舊鍋子範圍外擴 grow 像素」裡找改圖跟原圖差很多的地方（眼睛、舌頭、淚、嘴），收成一張柔邊遮罩。
3. 每個鍋子圖層：遮罩裡換成改圖的像素，遮罩外照舊（被擋住、看不到的鍋身還是 Gemini 原本補好的那塊）。
   超出舊鍋子輪廓的部分（像舌頭垂出鍋外）也一起放進圖層。兩半鍋這種多層的，變的地方分給離它最近的那層。
4. 另外存一張「原圖_妖怪鍋.png」＝原圖只把遮罩那塊換成改圖，給動畫程式的 visible_in_orig 比對用，
   這樣「哪截鍋子在誰前面」的判斷跟舊版一樣。
輸出圖層跟輸入的鍋子圖層同尺寸（Gemini 的 1817x2272），檔名同名。
"""
import sys, os
import numpy as np, cv2
from PIL import Image

args = sys.argv[1:]
opt = {"--grow": 40, "--thr": 38}
for k in list(opt):
    if k in args:
        i = args.index(k)
        opt[k] = int(args[i + 1])
        del args[i:i + 2]
orig_p, edit_p, out = args[:3]
pots = args[3:]
os.makedirs(out, exist_ok=True)

orig = np.array(Image.open(orig_p).convert("RGB")).astype(np.float32)
H, W = orig.shape[:2]
edit = np.array(Image.open(edit_p).convert("RGB").resize((W, H), Image.LANCZOS)).astype(np.float32)

layers = []
for p in pots:
    im = Image.open(p).convert("RGBA")
    a = np.array(im.resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    layers.append((p, im.size, a))
pot_a = np.max([a[..., 3] for _, _, a in layers], axis=0)
disk = lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
zone = cv2.dilate((pot_a > 0.3).astype(np.uint8), disk(opt["--grow"])).astype(bool)

# 1. 整體偏移（只看鍋子以外的地方）
g1 = cv2.cvtColor(orig.astype(np.uint8), cv2.COLOR_RGB2GRAY).astype(np.float32)
g2 = cv2.cvtColor(edit.astype(np.uint8), cv2.COLOR_RGB2GRAY).astype(np.float32)
win = (~cv2.dilate(zone.astype(np.uint8), disk(30)).astype(bool)).astype(np.float32)
(sx, sy), resp = cv2.phaseCorrelate(g1 * win, g2 * win)
print(f"改圖整體偏移 dx={sx:.2f} dy={sy:.2f}（{resp:.2f}）")
if abs(sx) > 0.7 or abs(sy) > 0.7:
    m = np.float32([[1, 0, -sx], [0, 1, -sy]])
    edit = cv2.warpAffine(edit, m, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    print("已對齊")

# 2. 變了的地方
d = np.sqrt(((cv2.GaussianBlur(edit, (0, 0), 2) - cv2.GaussianBlur(orig, (0, 0), 2)) ** 2).sum(-1))
outside_diff = float(np.median(d[~zone]))
ch = ((d > opt["--thr"]) & zone).astype(np.uint8)
ch = cv2.morphologyEx(ch, cv2.MORPH_OPEN, disk(2))
ch = cv2.morphologyEx(ch, cv2.MORPH_CLOSE, disk(9))
n, lab, st, _ = cv2.connectedComponentsWithStats(ch)
keep = np.zeros_like(ch)
for k in range(1, n):
    if st[k, cv2.CC_STAT_AREA] >= 400:
        keep[lab == k] = 1
# 把洞補起來（眼白、舌頭中間跟原圖可能剛好接近）
cnts, _ = cv2.findContours(keep, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
fill = np.zeros_like(keep)
cv2.drawContours(fill, cnts, -1, 1, -1)
fill = cv2.dilate(fill, disk(5))
mask = cv2.GaussianBlur(fill.astype(np.float32), (0, 0), 2.5)
mask = np.clip(mask * 1.15, 0, 1)
print(f"變了的面積 {int(fill.sum())} 像素，鍋子外面平均差 {outside_diff:.1f}")
Image.fromarray((mask * 255).astype(np.uint8)).save(os.path.join(out, "_遮罩.png"))

comp = orig * (1 - mask[..., None]) + edit * mask[..., None]
Image.fromarray(np.clip(comp, 0, 255).astype(np.uint8)).save(os.path.join(out, "原圖_妖怪鍋.png"))

# 3. 分給各層：每個變了的像素給離它最近的那層
if len(layers) > 1:
    dist = [cv2.distanceTransform((a[..., 3] < 0.3).astype(np.uint8), cv2.DIST_L2, 5) for _, _, a in layers]
    owner = np.argmin(np.stack(dist), axis=0)
else:
    owner = np.zeros((H, W), int)
for j, (p, size, a) in enumerate(layers):
    # 在圖層原本的解析度（Gemini 1817x2272）上換，沒變的地方一個像素都不動
    lw, lh = size
    full = np.array(Image.open(p).convert("RGBA")).astype(np.float32) / 255
    mj = cv2.resize((mask * (owner == j)).astype(np.float32), (lw, lh), interpolation=cv2.INTER_LINEAR)
    ed = cv2.resize(edit, (lw, lh), interpolation=cv2.INTER_LANCZOS4) / 255
    rgb = full[..., :3] * (1 - mj[..., None]) + ed * mj[..., None]
    na = np.maximum(full[..., 3], mj)
    rgba = (np.clip(np.dstack([rgb, na]), 0, 1) * 255 + 0.5).astype(np.uint8)
    dst = os.path.join(out, os.path.basename(p))
    Image.fromarray(rgba, "RGBA").save(dst)
    print("存", dst)
