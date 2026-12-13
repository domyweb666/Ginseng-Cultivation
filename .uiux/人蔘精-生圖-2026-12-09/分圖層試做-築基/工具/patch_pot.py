"""用 Gemini 拆出來的完整鍋子，補上「鍋子與火」被角色擋住的那塊。
用法: python patch_pot.py <原圖> <圖層資料夾> <Gemini 鍋子層.png> <輸出.png> [Gemini 火層.png]
原圖看得到的地方一律留原圖像素（靜止時跟原圖一樣），只有被角色蓋住的鍋身換成 Gemini 畫的。
"""
import sys, os
import numpy as np, cv2
from PIL import Image
from scipy.ndimage import binary_fill_holes

src, ldir, gem_path, out = sys.argv[1:5]
fire_gem_path = sys.argv[5] if len(sys.argv) > 5 else None
for p in (src, gem_path) + ((fire_gem_path,) if fire_gem_path else ()):
    if not os.path.exists(p):
        raise SystemExit(f"缺檔 {p}")
rgb = np.array(Image.open(src).convert("RGB")).astype(np.float32)
H, W = rgb.shape[:2]


def alpha(name):
    p = os.path.join(ldir, f"{name}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺圖層 {p}")
    return np.array(Image.open(p))[..., 3].astype(np.float32) / 255


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


pot_a, fire_a = alpha("鍋子"), alpha("火")
char_a = np.maximum.reduce([alpha("角色_身體"), alpha("角色_芽"), alpha("角色_驚嘆號")])

# 原本的「鍋子與火」形狀（跟 anim.py 一樣的做法）
pf = ((pot_a > 0.3) | (fire_a > 0.3)).astype(np.uint8)
pf = cv2.morphologyEx(pf, cv2.MORPH_CLOSE, disk(18))
pf = binary_fill_holes(pf).astype(np.float32)

gem = np.array(Image.open(gem_path).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32)
gem_a = gem[..., 3] / 255

# 角色身後（含貼紙白邊、抖動線）那一圈，原圖像素其實是角色的白邊，不是鍋子，
# 所以這一圈一律換成 Gemini 的鍋身；Gemini 鍋子外的部分直接挖空。
behind_char = cv2.dilate((char_a > 0.02).astype(np.uint8), disk(10)).astype(bool)
fill = (gem_a > 0.5) & behind_char
fill = cv2.morphologyEx(fill.astype(np.uint8), cv2.MORPH_OPEN, disk(2)).astype(bool)
cut = behind_char & ~fill
print("補上像素", int(fill.sum()), "挖掉像素", int((cut & (pf > 0.5)).sum()))

# 接縫柔化：補的那塊往外多吃 3 像素、邊緣糊 2 像素
w_fill = cv2.GaussianBlur(cv2.dilate(fill.astype(np.uint8), disk(3)).astype(np.float32), (0, 0), 2) * (gem_a > 0.5)
w_fill = np.where(fill, 1.0, w_fill)[..., None]

# Gemini 畫的鍋身右下偏暗，照旁邊原圖鍋身（補洞處外圍 50 像素內、看得到的鍋子）調亮度與色調
gem_rgb = gem[..., :3].copy()
near = cv2.dilate(fill.astype(np.uint8), disk(50)).astype(bool) & ~behind_char & (pot_a > 0.5)
if near.sum() < 500:
    raise SystemExit("補洞旁邊看得到的鍋身太少，沒辦法對色")
lab_o = cv2.cvtColor(rgb.astype(np.uint8), cv2.COLOR_RGB2LAB).astype(np.float32)
lab_g = cv2.cvtColor(gem_rgb.astype(np.uint8), cv2.COLOR_RGB2LAB).astype(np.float32)
src_px = lab_g[fill]
for c in range(3):
    m_s, s_s = src_px[:, c].mean(), src_px[:, c].std() + 1e-3
    m_t, s_t = lab_o[near][:, c].mean(), lab_o[near][:, c].std() + 1e-3
    lab_g[..., c] = np.where(fill | (w_fill[..., 0] > 0), (lab_g[..., c] - m_s) * (s_t / s_s) + m_t, lab_g[..., c])
gem_rgb = cv2.cvtColor(np.clip(lab_g, 0, 255).astype(np.uint8), cv2.COLOR_LAB2RGB).astype(np.float32)

# 火：原圖的火在鍋底前面，角色身後那段被一起換成鍋身了，用 Gemini 的火層接回去
if fire_gem_path:
    fg = np.array(Image.open(fire_gem_path).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32)
    fa = (fg[..., 3:4] / 255) * fill[..., None]
    gem_rgb = gem_rgb * (1 - fa) + fg[..., :3] * fa

out_rgb = rgb * (1 - w_fill) + gem_rgb * w_fill
out_a = np.where(cut, 0.0, np.maximum(pf, fill.astype(np.float32)))
out_a = np.clip(cv2.GaussianBlur(out_a, (0, 0), 1.2) * 1.15, 0, 1)
res = np.dstack([out_rgb, out_a * 255]).astype(np.uint8)
res[res[..., 3] == 0, :3] = 0
Image.fromarray(res).save(out, optimize=True)
print("存好", out)
