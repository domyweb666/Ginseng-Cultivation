"""妖怪鍋 v4 飛升（2026-12-12 深夜，多米第四輪回饋：鍋子跟著一起成仙）。
把 Gemini 改圖（妖怪鍋/v4_成仙_1/layer_0.png：原圖只多了閉目微笑的臉和一圈細金光環）拆成三樣，存到 妖怪鍋/鍋子圖層_v4/：
  layer_3.png      鍋子圖層＝沒臉的舊鍋（gemini分層/layer_3.png）＋兩隻閉眼＋嘴（嘴經過「煮」紙的那段不貼，紙照舊蓋在上面）
  _嘴.png          嘴單獨一層（RGBA，給動畫做「微笑加深」），layer_3.png 裡也有同一張嘴
  _無嘴鍋.png      layer_3.png 但嘴那塊換回舊鍋（嘴變形時墊底用）
  _光環.png        光環單獨一層（RGBA），動畫畫在本體上面，跟著鍋子浮
  _煮紙.png        「煮」紙範圍（定稿大小 1122x1402 的灰階遮罩）
  _光環橢圓.txt    光環橢圓中心、半軸、角度（給動畫算「光沿著環轉」）
  原圖_妖怪鍋.png  原圖只換臉和光環，給動畫判斷誰擋誰
全部存成 Gemini 圖層的解析度（1817x2272），動畫程式讀進來會縮成定稿大小。
用法: python 工具/patch_v4.py   （在 分圖層試做-飛升/ 裡跑）
"""
import os
import numpy as np, cv2
from PIL import Image

EDIT = os.path.join("妖怪鍋", "v4_成仙_1", "layer_0.png")
OUT = os.path.join("妖怪鍋", "鍋子圖層_v4")
os.makedirs(OUT, exist_ok=True)
orig_im = Image.open(os.path.join("..", "第二輪-修改後", "6飛升.png")).convert("RGB")
W, H = orig_im.size
orig = np.array(orig_im).astype(np.float32)
edit = np.array(Image.open(EDIT).convert("RGB").resize((W, H), Image.LANCZOS)).astype(np.float32)
old_full = Image.open(os.path.join("gemini分層", "layer_3.png")).convert("RGBA")
GW, GH = old_full.size
old_a = np.array(old_full.resize((W, H), Image.LANCZOS))[..., 3].astype(np.float32) / 255
disk = lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))

d = np.sqrt(((cv2.GaussianBlur(edit, (0, 0), 1.5) - cv2.GaussianBlur(orig, (0, 0), 1.5)) ** 2).sum(-1))
n, lab, st, _ = cv2.connectedComponentsWithStats((d > 38).astype(np.uint8))
halo = np.zeros((H, W), np.uint8)
eyes = np.zeros((H, W), np.uint8)
mouth = np.zeros((H, W), np.uint8)
for k in range(1, n):
    x, y, w, h, area = st[k]
    if area < 150:
        continue
    if w > 500:
        halo[lab == k] = 1
    elif y > 1080:
        mouth[lab == k] = 1
    elif 980 < y < 1060:
        eyes[lab == k] = 1
    print("區塊", x, y, w, h, area, "光環" if w > 500 else ("嘴" if y > 1080 else "眼"))


def soft(m, grow, blur):
    cnts, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    f = np.zeros_like(m)
    cv2.drawContours(f, cnts, -1, 1, -1)
    return np.clip(cv2.GaussianBlur(cv2.dilate(f, disk(grow)).astype(np.float32), (0, 0), blur) * 1.15, 0, 1)


# 「煮」紙（原圖的紅色菱形），嘴經過紙的那段不貼
hsv = cv2.cvtColor(orig.astype(np.uint8), cv2.COLOR_RGB2HSV)
red = (((hsv[..., 0] < 12) | (hsv[..., 0] > 170)) & (hsv[..., 1] > 120) & (hsv[..., 2] > 120)).astype(np.uint8)
red[: int(H * 0.66)] = 0
red[int(H * 0.84):] = 0
n2, lab2, st2, _ = cv2.connectedComponentsWithStats(red)
kp = 1 + int(np.argmax(st2[1:, cv2.CC_STAT_AREA]))
paper = (lab2 == kp).astype(np.uint8)
cnts, _ = cv2.findContours(cv2.morphologyEx(paper, cv2.MORPH_CLOSE, disk(8)), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
paper = np.zeros_like(paper)
cv2.drawContours(paper, [cv2.convexHull(max(cnts, key=cv2.contourArea))], -1, 1, -1)
paper_s = cv2.GaussianBlur(paper.astype(np.float32), (0, 0), 1.0)
print("煮紙", cv2.boundingRect(paper))
Image.fromarray((paper_s * 255).astype(np.uint8)).save(os.path.join(OUT, "_煮紙.png"))  # 動畫裡嘴角翹起來也不能爬到紙上

m_eyes = soft(eyes, 4, 1.5)
m_mouth = soft(mouth, 4, 1.5) * (1 - paper_s)
m_halo = soft(halo, 3, 1.2)
m_face = np.maximum(m_eyes, m_mouth)

# 光環橢圓（只看得到前半圈，用看得到的點擬合）
ys, xs = np.where(halo > 0)
(ecx, ecy), (ea, eb), eang = cv2.fitEllipse(np.stack([xs, ys], 1).astype(np.float32))
with open(os.path.join(OUT, "_光環橢圓.txt"), "w", encoding="utf-8") as fp:
    fp.write(f"{ecx:.1f} {ecy:.1f} {max(ea, eb) / 2:.1f} {min(ea, eb) / 2:.1f} {eang:.2f}\n")  # 橫半軸、直半軸（光環是扁的、幾乎水平）
print("光環橢圓", ecx, ecy, ea / 2, eb / 2, eang)

up = lambda m: cv2.resize(m, (GW, GH), interpolation=cv2.INTER_LINEAR)
edit_g = np.array(Image.open(EDIT).convert("RGB").resize((GW, GH), Image.LANCZOS)).astype(np.float32)
old = np.array(old_full).astype(np.float32)


def put(base, m):
    mg = up(m)[..., None]
    res = base.copy()
    res[..., :3] = base[..., :3] * (1 - mg) + edit_g * mg
    res[..., 3] = np.maximum(base[..., 3], mg[..., 0] * 255)
    return res


def save(a, name):
    Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name))


save(put(old, m_face), "layer_3.png")
save(put(old, m_eyes), "_無嘴鍋.png")
z = np.zeros((GH, GW, 4), np.float32)
save(put(z, m_mouth), "_嘴.png")
save(put(z, m_halo), "_光環.png")
mm = np.maximum(m_face, m_halo)
comp = orig * (1 - mm[..., None]) + edit * mm[..., None]
Image.fromarray(np.clip(comp, 0, 255).astype(np.uint8)).save(os.path.join(OUT, "原圖_妖怪鍋.png"))
Image.fromarray((mm * 255).astype(np.uint8)).save(os.path.join(OUT, "_遮罩.png"))
print("ok")
