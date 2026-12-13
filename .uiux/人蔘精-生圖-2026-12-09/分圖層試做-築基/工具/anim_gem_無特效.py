"""用 Gemini 分圖層做待機動畫。
用法: python anim_gem.py <Gemini 圖層資料夾> <本機圖層資料夾> <輸出資料夾> [原圖]
6 層（有 layer_5）：背景 → 鍋子 → 火 → 火堆石頭 → 蒸氣 → 角色，全部用 Gemini 像素。
5 層（舊）：背景 → 鍋子 → 原圖的前景火堆（火＋石頭）→ 蒸氣 → 角色。
角色層再切成身體、芽、驚嘆號。
本機圖層只拿來當「芽」「驚嘆號」的位置範圍，像素全部是 Gemini 的。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

gdir, ldir, out = sys.argv[1:4]
# 第 4 個參數：原圖。2026-12-09 改成兩耳版後要指給新檔；沒給就用舊定稿。
orig_path = sys.argv[4] if len(sys.argv) > 4 else os.path.join(ldir, "..", "..", "第二輪-修改後", "1築基.png")
# 6 層版多拆一層「擋在鍋底前面的火堆石頭」，就不用再借原圖像素做前景。
SIX = os.path.exists(os.path.join(gdir, "layer_5.png"))
os.makedirs(out, exist_ok=True)
FPS, LOOP = 24, 2.0
N = int(FPS * LOOP)
W, H = 1122, 1402  # 跟原圖一樣，所有座標沿用


def gem(i):
    p = os.path.join(gdir, f"layer_{i}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺 {p}")
    a = np.array(Image.open(p).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:4]
    return a


def local_alpha(name):
    p = os.path.join(ldir, f"{name}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺 {p}")
    return np.array(Image.open(p))[..., 3].astype(np.float32) / 255


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


bg = gem(0)[..., :3] * 255
if SIX:
    pot, fire, stones, steam, char = gem(1), gem(2), gem(3), gem(4), gem(5)
else:
    pot, fire, steam, char = gem(1), gem(2), gem(3), gem(4)

# 角色切三塊：芽、驚嘆號用本機範圍（外擴一點）去裁 Gemini 的角色層
def region(name, grow):
    m = cv2.dilate((local_alpha(name) > 0.05).astype(np.uint8), disk(grow)).astype(np.float32)
    return cv2.GaussianBlur(m, (0, 0), 1.5)[..., None]

sprout_r = region("角色_芽", 8)
bang_r = region("角色_驚嘆號", 10)
sprout = char * sprout_r
bang = char * bang_r * (1 - sprout_r)
body = char * (1 - sprout_r) * (1 - bang_r)

yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def soft(a, grow, blur):
    m = cv2.dilate((a > 0.05).astype(np.uint8), disk(grow)).astype(np.float32)
    return cv2.GaussianBlur(m, (0, 0), blur)


if SIX:
    # 6 層版：火、石頭都是 Gemini 拆好的層，照原圖前後疊：鍋子 → 火 → 石頭。
    fire_w = soft(fire[..., 3], 10, 6)
else:
    # 前景：原圖裡擋在鍋底前面的火和火堆石頭。Gemini 把石頭放進背景、火只剩一條，
    # 鍋底整個露出來很怪，所以這片改用原圖像素疊在鍋子上面（角色身後那圈不拿，避免挖洞痕跡）。
    orig = np.array(Image.open(orig_path).convert("RGB")).astype(np.float32) / 255
    if orig.shape[:2] != (H, W):
        raise SystemExit("原圖尺寸不是 1122x1402")
    local_pot = local_alpha("鍋子") > 0.5
    local_fire = local_alpha("火") > 0.3
    char_zone = cv2.dilate((local_alpha("角色_身體") + local_alpha("角色_芽") > 0.02).astype(np.uint8), disk(12)).astype(bool)
    front_m = (((pot[..., 3] > 0.5) & ~local_pot & (yy > 560)) | local_fire) & ~char_zone
    front_m = cv2.morphologyEx(front_m.astype(np.uint8), cv2.MORPH_OPEN, disk(2))
    front_a = np.clip(cv2.GaussianBlur(front_m.astype(np.float32), (0, 0), 1.5) * 1.2, 0, 1)[..., None]
    front = np.dstack([orig * front_a, front_a]).astype(np.float32)
    fire_w = soft(local_fire.astype(np.float32), 10, 6)
steam_w = soft(steam[..., 3], 24, 14)
pot_ys = np.where(pot[..., 3].max(1) > 0.5)[0]
POT_BOTTOM = float(pot_ys.max())
pot_up = np.clip((POT_BOTTOM - yy) / (POT_BOTTOM - pot_ys.min()), 0, 1).astype(np.float32)
rgb_p = np.where(pot[..., 3:4] > 0, pot[..., :3] / np.maximum(pot[..., 3:4], 1e-3), 0) * 255
soup = ((yy < 520) & (pot[..., 3] > 0.5) & (rgb_p[..., 0] > 170) & (rgb_p[..., 1] > 130) & (rgb_p[..., 0] - rgb_p[..., 2] > 60)).astype(np.uint8)
# 6 層版：Gemini 把湯後面的蒸氣補完整，蒸氣層又疊在鍋子上，金黃色的湯會被蓋掉。
# 原圖是湯在前、蒸氣在後，所以湯這塊在蒸氣之後再疊一次。
soup_front = pot * cv2.GaussianBlur(cv2.dilate(cv2.morphologyEx(soup, cv2.MORPH_OPEN, disk(2)), disk(3)).astype(np.float32), (0, 0), 1.5)[..., None]
soup = cv2.GaussianBlur(cv2.morphologyEx(soup, cv2.MORPH_OPEN, disk(2)).astype(np.float32), (0, 0), 4)


def affine(img, pivot, rot_deg, sx, sy, tx, ty):
    px, py = pivot
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    m = np.array([[c * sx, -s * sy, 0], [s * sx, c * sy, 0]], np.float32)
    m[:, 2] = [px + tx - (m[0, 0] * px + m[0, 1] * py), py + ty - (m[1, 0] * px + m[1, 1] * py)]
    return cv2.warpAffine(img, m, (W, H), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def remap(img, dx, dy):
    return cv2.remap(img, (xx + dx).astype(np.float32), (yy + dy).astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def over(dst, src):
    dst[...] = src[..., :3] * 255 + dst * (1 - src[..., 3:4])


FOOT, STEM = (780.0, 1330.0), (745.0, 700.0)
frames = []
for i in range(N):
    t, w = i / N, 2 * math.pi
    frame = bg.copy()
    # 鍋子：鍋底不動，越往上抖得越多、往上鼓，湯面冒泡
    beat = math.sin(w * 8 * t)
    kick = max(0.0, math.sin(w * 8 * t + 0.6)) ** 2
    pdx = pot_up * 2.2 * beat + soup * 2.5 * np.sin(xx / 21 + w * 6 * t)
    pdy = -pot_up * (POT_BOTTOM - yy) * 0.022 * kick + soup * 3.0 * np.sin(xx / 17 - w * 8 * t)
    over(frame, remap(pot, -pdx, -pdy))
    # 火原地扭；石頭擋在鍋底和火前面不動（5 層版改用原圖的火＋石頭當前景）
    fdx = fire_w * (4 * np.sin(yy / 9 + w * 6 * t) + 2 * np.sin(xx / 13 + w * 8 * t))
    fdy = fire_w * (5 * np.sin(xx / 11 - w * 6 * t) + 3 * np.cos(yy / 7 + w * 10 * t))
    if SIX:
        over(frame, remap(fire, fdx, fdy))
        over(frame, stones)
    else:
        over(frame, remap(front, fdx, fdy))
    # 蒸氣：自己翻，跟著鍋口鼓一下
    sdx = steam_w * (5 * np.sin(yy / 38 + w * 2 * t) + 3 * np.sin(xx / 55 - w * 1 * t))
    sdy = steam_w * (6 * np.sin(xx / 47 + yy / 60 + w * 2 * t) + 4 * np.sin(yy / 30 + w * 3 * t)) + 4 * kick
    over(frame, remap(steam, sdx, sdy))
    if SIX:
        over(frame, remap(soup_front, -pdx, -pdy))
    # 角色：一輪跑 4 步，彈起、落地壓扁、尾巴甩、芽晚半拍擺、驚嘆號跳
    hop = abs(math.sin(math.pi * ((t * 4) % 1.0)))
    lift, squash = -14 * hop, 1 - hop
    sx, sy = 1 + 0.035 * squash ** 3, 1 - 0.04 * squash ** 3 + 0.015 * hop
    tilt = 2.2 * math.sin(w * 2 * t)
    b = affine(body, FOOT, tilt, sx, sy, 0, lift)
    tail = (np.clip((yy - 1000) / 300, 0, 1) ** 1.5 * 10 * math.sin(w * 4 * t - 0.8)).astype(np.float32)
    b = remap(b, -tail, 0)
    s1 = affine(affine(sprout, STEM, 6 * math.sin(w * 4 * t - 1.6), 1, 1, 0, 0), FOOT, tilt, sx, sy, 0, lift)
    pop = 1 + 0.12 * max(0.0, math.sin(w * 4 * t))
    over(frame, b)
    over(frame, s1)
    over(frame, affine(bang, (930, 600), 0, pop, pop, 0, lift * 0.6))
    frames.append(np.clip(frame, 0, 255).astype(np.uint8))

mp4 = os.path.join(out, "築基_待機預覽_Gemini圖層.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
for _ in range(4):
    for f in frames:
        proc.stdin.write(f.tobytes())
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, "築基_待機預覽_Gemini圖層_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
print("ok")
