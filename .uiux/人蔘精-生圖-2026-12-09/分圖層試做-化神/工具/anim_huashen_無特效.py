"""化神待機動畫：鍋蓋斗笠微微晃、半閉的眼睛偶爾眨一下。只用 Gemini 圖層的像素。
用法: python anim_huashen.py <場景圖層資料夾> <角色圖層資料夾> <原圖> <輸出資料夾>
場景（4 層）：0 背景、1 金色風帶、2 紫藤花串、3 飄在空中的花瓣
角色（5 層）：1 身體（臉上沒有眼睛）、2 鍋蓋斗笠、3 芽、4 眼睛
疊法：背景 → 紫藤 → 金色風帶（身後段）→ 身體 → 眼睛 → 斗笠 → 芽 → 提環前緣 → 金色風帶（身前段）→ 花瓣
眼睛另外拆一層，臉請 Gemini 畫成沒有眼睛，眨眼時把眼睛往下壓扁，底下露出來的是皮膚。
原圖只拿來判斷誰擋在誰前面，畫面像素不用原圖。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

sdir, cdir, orig_path, out = sys.argv[1:5]
os.makedirs(os.path.join(out, "檢查格"), exist_ok=True)
orig_img = Image.open(orig_path).convert("RGB")
W, H = orig_img.size  # 化神定稿 1122x1402
orig = np.array(orig_img).astype(np.float32) / 255
FPS, LOOP = 24, 4.0  # 得意厭世，慢
N = int(FPS * LOOP)


def gem(d, i):
    p = os.path.join(d, f"layer_{i}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺 {p}")
    a = np.array(Image.open(p).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    # Gemini 圖層外圈有很淡的半透明暗邊，收掉（金丹學到的）
    alpha = np.clip((a[..., 3:4] - 0.2) / 0.8, 0, 1)
    return np.dstack([a[..., :3] * alpha, alpha]).astype(np.float32)


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


bg = gem(sdir, 0)[..., :3] * 255
ribbon, wisteria, petals = gem(sdir, 1), gem(sdir, 2), gem(sdir, 3)
body, hat, sprout, eyes = gem(cdir, 1), gem(cdir, 2), gem(cdir, 3), gem(cdir, 4)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def comp(layers):
    base = bg / 255
    for L in layers:
        base = L[..., :3] + base * (1 - L[..., 3:4])
    return base


def visible_in_orig(layer, under, grow=2, min_area=60):
    """layer 在原圖裡看得到的部分：原圖在這裡比較像 layer，不像底下那張。"""
    rgb = np.where(layer[..., 3:4] > 0, layer[..., :3] / np.maximum(layer[..., 3:4], 1e-3), 0)
    e_layer = np.abs(orig - rgb).sum(-1)
    e_under = np.abs(orig - under).sum(-1)
    m = ((layer[..., 3] > 0.5) & (e_layer + 0.06 < e_under)).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, disk(2))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, disk(4))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros_like(m)
    for k in range(1, n):
        if st[k, cv2.CC_STAT_AREA] > min_area:
            keep[lab == k] = 1
    a = cv2.GaussianBlur(cv2.dilate(keep, disk(grow)).astype(np.float32), (0, 0), 1.2)
    return layer * np.minimum(a, 1)[..., None]


# Gemini 把紫藤畫得比原圖多一大片（左上的樹幹被蓋掉、右邊那叢變大），芽的莖也一路畫到斗笠下面蓋住「煮」字，
# 兩層都只留原圖看得到的部分
wisteria = visible_in_orig(wisteria, comp([]), min_area=200)
sprout = visible_in_orig(sprout, comp([wisteria, ribbon, body, eyes, hat]), min_area=200)
print("紫藤留下", int((wisteria[..., 3] > 0.5).sum()), "芽留下", int((sprout[..., 3] > 0.5).sum()))
# 金色風帶哪幾段在角色前面
ribbon_front = visible_in_orig(ribbon, comp([wisteria, ribbon, body, eyes, hat, sprout]))
ribbon_front_w = np.where(ribbon[..., 3:4] > 1e-3, ribbon_front[..., 3:4] / np.maximum(ribbon[..., 3:4], 1e-3), 0)
# 提環前緣：芽的莖從提環中間穿出來，提環前面那截要蓋在莖上。只看提環附近，免得葉子擺過去被斗笠蓋掉。
RING_BOX = (440, 340, 575, 425)
ring_zone = np.zeros((H, W), np.float32)
ring_zone[RING_BOX[1]:RING_BOX[3], RING_BOX[0]:RING_BOX[2]] = 1
ring_front = visible_in_orig(hat, comp([wisteria, ribbon, body, eyes, hat, sprout])) * ring_zone[..., None]
print("風帶在前面", int((ribbon_front[..., 3] > 0.5).sum()), "提環前緣", int((ring_front[..., 3] > 0.5).sum()))

FOOT = (522.0, 1252.0)        # 腳底中間，呼吸的軸
HAT_PIVOT = (520.0, 520.0)     # 斗笠壓在頭頂的地方
STEM = (502.0, 420.0)          # 芽從提環冒出來的地方
EYE_BOXES = [(466, 560, 95, 48), (611, 549, 57, 32)]  # 左眼、右眼（從眼睛層量的）
# 眼睛層拆成左右兩塊，各自以下緣為軸壓扁
eye_parts = []
for x, y, w_, h_ in EYE_BOXES:
    m = np.zeros((H, W), np.float32)
    m[y - 6:y + h_ + 6, x - 6:x + w_ + 6] = 1
    eye_parts.append((eyes * m[..., None], (x + w_ / 2, y + h_ + 2)))

# 披風左邊那大片：越往左越飄
cape_w = (np.clip((360 - xx) / 330, 0, 1) * np.clip((yy - 820) / 60, 0, 1) * np.clip((1160 - yy) / 60, 0, 1)).astype(np.float32)
cape_w = cv2.GaussianBlur(cape_w, (0, 0), 15)
# 紫藤：左上那叢從上面垂下來，越下面擺越多；右邊那叢小幅擺
wis_w = np.where(xx < 800, np.clip((yy - 40) / 450, 0, 1), 0.45 * np.clip((yy - 520) / 500, 0, 1)).astype(np.float32)
wis_w = cv2.GaussianBlur(wis_w, (0, 0), 10)
rib_w = cv2.GaussianBlur(cv2.dilate((ribbon[..., 3] > 0.05).astype(np.uint8), disk(10)).astype(np.float32), (0, 0), 6)


def pieces(layer, min_area=20, pad=16):
    n, lab, st, cen = cv2.connectedComponentsWithStats((layer[..., 3] > 0.2).astype(np.uint8))
    rng = np.random.default_rng(11)  # 固定亂數，每次重跑一樣
    res = []
    for k in range(1, n):
        x, y, w_, h_, area = st[k]
        if area < min_area:
            continue
        x0, y0 = max(0, x - pad), max(0, y - pad)
        x1, y1 = min(W, x + w_ + pad), min(H, y + h_ + pad)
        m = cv2.dilate((lab[y0:y1, x0:x1] == k).astype(np.uint8), disk(2)).astype(np.float32)[..., None]
        res.append(dict(box=(x0, y0, x1, y1), img=layer[y0:y1, x0:x1] * m, c=(cen[k][0] - x0, cen[k][1] - y0),
                        ph=rng.uniform(0, 2 * math.pi), ph2=rng.uniform(0, 2 * math.pi), sgn=rng.choice([-1, 1])))
    return res


petal_list = pieces(petals)
print("花瓣", len(petal_list))


def remap(img, mx, my):
    return cv2.remap(img, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def affine(img, pivot, rot_deg, sx, sy, tx, ty, size=None):
    px, py = pivot
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    m = np.array([[c * sx, -s * sy, 0], [s * sx, c * sy, 0]], np.float32)
    m[:, 2] = [px + tx - (m[0, 0] * px + m[0, 1] * py), py + ty - (m[1, 0] * px + m[1, 1] * py)]
    w_, h_ = size if size else (W, H)
    return cv2.warpAffine(img, m, (w_, h_), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def over(dst, src):
    dst[...] = src[..., :3] * 255 + dst * (1 - src[..., 3:4])


def over_at(dst, src, box):
    x0, y0, x1, y1 = box
    d = dst[y0:y1, x0:x1]
    d[...] = src[..., :3] * 255 + d * (1 - src[..., 3:4])


def blink_amount(t):
    """一輪眨一次：0.62 開始閉，0.66 全閉，0.72 睜開。回傳 0（睜）～1（閉）。"""
    if 0.62 <= t < 0.66:
        return (t - 0.62) / 0.04
    if 0.66 <= t < 0.72:
        return 1 - (t - 0.66) / 0.06
    return 0.0


def frame_at(i):
    t, w = i / N, 2 * math.pi
    f = bg.copy()
    # 紫藤跟著風擺
    wdx = wis_w * (7 * np.sin(w * t + yy / 160) + 2 * np.sin(w * 2 * t + xx / 90))
    over(f, remap(wisteria, xx - wdx, yy))
    # 金色風帶：原地輕輕扭，亮的那截沿著帶子往前跑
    gdx = rib_w * 3 * np.sin(yy / 30 + w * 2 * t)
    gdy = rib_w * 3 * np.sin(xx / 35 - w * 2 * t)
    wave = 0.5 + 0.5 * np.cos((xx * 0.011 + yy * 0.006) - w * 2 * t)
    rb = remap(ribbon * (0.7 + 0.3 * wave)[..., None], xx + gdx, yy + gdy)
    rbw = remap(np.ascontiguousarray(ribbon_front_w[..., 0]), xx + gdx, yy + gdy)[..., None]
    over(f, rb * (1 - rbw))
    # 身體：以腳底為軸呼吸，披風左邊飄
    br = math.sin(w * t)
    sx, sy = 1 + 0.003 * br, 1 + 0.006 * br
    cdx = cape_w * 7 * np.sin(yy / 40 - w * 2 * t)
    cdy = cape_w * 4 * np.sin(xx / 50 + w * 2 * t)
    over(f, affine(remap(body, xx - cdx, yy - cdy), FOOT, 0, sx, sy, 0, 0))
    head_dy = (HAT_PIVOT[1] - FOOT[1]) * (sy - 1)  # 頭頂跟著呼吸上下的量
    # 眼睛：一輪眨一次，往下緣壓扁
    k = blink_amount(t)
    for part, pivot in eye_parts:
        # 只壓扁的話會剩一條白縫夾兩條黑線，不像閉眼；閉的時候眼白、眼珠一起變成眼線的深褐色
        e = affine(part, pivot, 0, 1, 1 - 0.9 * k, 0, 0)
        if k > 0:
            e[..., :3] = e[..., :3] * (1 - k) + e[..., 3:4] * np.array([0.22, 0.15, 0.12], np.float32) * k
        over(f, affine(e, FOOT, 0, sx, sy, 0, 0))
    # 斗笠：在頭頂上左右晃，芽黏在提環上跟著走，自己再晚半拍擺
    hat_rot = 2.2 * math.sin(w * t + 0.4)
    over(f, affine(hat, HAT_PIVOT, hat_rot, 1, 1, 0, head_dy))
    sp = affine(sprout, STEM, 4 * math.sin(w * t - 0.8), 1, 1, 0, 0)
    over(f, affine(sp, HAT_PIVOT, hat_rot, 1, 1, 0, head_dy))
    over(f, affine(ring_front, HAT_PIVOT, hat_rot, 1, 1, 0, head_dy))
    over(f, rb * rbw)
    # 花瓣各自在小圈裡飄、翻
    for p in petal_list:
        img = affine(p["img"], p["c"], p["sgn"] * 20 * math.sin(w * t + p["ph2"]), 1, 1,
                     6 * math.cos(w * t + p["ph"]), 6 * math.sin(w * t + p["ph"]),
                     (p["box"][2] - p["box"][0], p["box"][3] - p["box"][1]))
        over_at(f, img, p["box"])
    return np.clip(f, 0, 255).astype(np.uint8)


mp4 = os.path.join(out, "化神_待機預覽.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
frames = []
for i in range(N):
    fr = frame_at(i)
    frames.append(fr.tobytes())
    if i in (0, N // 4, N // 2, int(N * 0.66), 3 * N // 4):
        Image.fromarray(fr).save(os.path.join(out, "檢查格", f"_檢查_第{i:02d}格.png"))
for _ in range(2):  # 一輪 4 秒，重複 2 輪
    for b in frames:
        proc.stdin.write(b)
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, "化神_待機預覽_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
print("ok")
