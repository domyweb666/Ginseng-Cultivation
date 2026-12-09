"""把 SAM 遮罩整理成透明圖層，背景用 LaMa 補洞。
用法: python layers.py <原圖> <遮罩資料夾> <big-lama.pt> <輸出資料夾>
"""
import sys, os
import numpy as np, torch, cv2
from PIL import Image
from scipy.ndimage import binary_fill_holes

src, mdir, lama_path, out = sys.argv[1:5]
os.makedirs(out, exist_ok=True)
rgb = np.array(Image.open(src).convert("RGB"))
H, W = rgb.shape[:2]


def load(name):
    p = os.path.join(mdir, f"mask_{name}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺遮罩 {p}")
    return np.array(Image.open(p)) > 127


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def clean(m, close=0, dilate=0):
    m = m.astype(np.uint8)
    if close:
        m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, disk(close))
    m = binary_fill_holes(m).astype(np.uint8)
    # 只留最大的幾塊，去掉零星雜點
    n, lab, stats, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros_like(m)
    for i in range(1, n):
        if stats[i, cv2.CC_STAT_AREA] > 400:
            keep[lab == i] = 1
    if dilate:
        keep = cv2.dilate(keep, disk(dilate))
    return keep.astype(bool)


def save_layer(name, m, feather=1.2):
    a = cv2.GaussianBlur(m.astype(np.float32), (0, 0), feather)
    a = np.clip(a * 1.15, 0, 1)
    rgba = np.dstack([rgb, (a * 255).astype(np.uint8)])
    Image.fromarray(rgba).save(os.path.join(out, f"{name}.png"))
    return a


sprout = clean(load("芽"), close=5, dilate=3)
body = clean(load("角色") | load("芽"), close=7, dilate=4)
body_only = body & ~sprout
bang = clean(load("驚嘆號"), close=3, dilate=3)
pot = clean(load("鍋子"), close=11, dilate=3)
fire = clean(load("火"), close=5, dilate=2) & ~pot
steam = clean(load("蒸氣"), close=5, dilate=2) & ~pot & ~body

layers = {
    "角色_身體": body_only, "角色_芽": sprout, "角色_驚嘆號": bang,
    "鍋子": pot, "火": fire, "蒸氣": steam,
}
for k, m in layers.items():
    save_layer(k, m)
    print(k, int(m.sum()))

# 背景補洞：所有前景聯集再外擴，讓邊上的白邊、黑線一起補掉
hole = np.zeros((H, W), bool)
for m in layers.values():
    hole |= m
hole = cv2.dilate(hole.astype(np.uint8), disk(10)).astype(bool)
Image.fromarray((hole * 255).astype(np.uint8)).save(os.path.join(out, "_補洞範圍.png"))

model = torch.jit.load(lama_path, map_location="cuda").eval()
ph, pw = (8 - H % 8) % 8, (8 - W % 8) % 8
img_t = torch.from_numpy(np.pad(rgb, ((0, ph), (0, pw), (0, 0)), mode="reflect")).permute(2, 0, 1)[None].float().cuda() / 255
msk_t = torch.from_numpy(np.pad(hole, ((0, ph), (0, pw)))).float()[None, None].cuda()
with torch.no_grad():
    res = model(img_t, msk_t)[0].permute(1, 2, 0).clamp(0, 1).cpu().numpy()
res = (res[:H, :W] * 255).astype(np.uint8)
bg = rgb.copy()
bg[hole] = res[hole]
Image.fromarray(bg).save(os.path.join(out, "背景_補洞後.png"))
print("背景補洞像素", int(hole.sum()))
