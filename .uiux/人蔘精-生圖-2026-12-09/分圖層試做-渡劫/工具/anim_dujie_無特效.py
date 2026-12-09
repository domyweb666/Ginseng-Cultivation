"""渡劫待機動畫：懸在祭台上扛雷。只用 Gemini 圖層的像素。
用法: python anim_dujie.py <Gemini 圖層資料夾> <原圖> <輸出資料夾> [兩半鍋圖層資料夾]
兩半鍋圖層資料夾：2026-12-10 多米要「煮」紙一大一小，定稿另存 5渡劫_煮字修.png，只重拆兩半鍋（1 左半、2 右半）。
原圖要給修過的那張，判斷雷前後才對得上。
6 層：0 背景、1 雷（含祭台上那道光柱）、2 左半鍋、3 右半鍋、4 浮石、5 角色（雷蓋住的地方補好了）
疊法：背景 → 雷（身後段）→ 左右半鍋 → 浮石 → 角色 → 雷（身前段）
雷哪幾段在角色前面，拿原圖比對判斷；畫面像素不用原圖。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

gdir, orig_path, out = sys.argv[1:4]
pdir = sys.argv[4] if len(sys.argv) > 4 else None
os.makedirs(os.path.join(out, "檢查格"), exist_ok=True)
orig_img = Image.open(orig_path).convert("RGB")
W, H = orig_img.size  # 渡劫定稿 1122x1402
orig = np.array(orig_img).astype(np.float32) / 255
FPS, LOOP = 24, 3.0
N = int(FPS * LOOP)


def gem(i, d=None):
    p = os.path.join(d or gdir, f"layer_{i}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺 {p}")
    a = np.array(Image.open(p).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    # Gemini 圖層外圈有很淡的半透明暗邊，收掉（金丹學到的）
    alpha = np.clip((a[..., 3:4] - 0.2) / 0.8, 0, 1)
    return np.dstack([a[..., :3] * alpha, alpha]).astype(np.float32)


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


bg = gem(0)[..., :3] * 255
bolt, pot_l, pot_r, rocks_layer, char = gem(1), gem(2), gem(3), gem(4), gem(5)
if pdir:
    pot_l, pot_r = gem(1, pdir), gem(2, pdir)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def comp(layers):
    base = bg / 255
    for L in layers:
        base = L[..., :3] + base * (1 - L[..., 3:4])
    return base


# 雷在角色前面的那幾段：原圖在重疊處比較像「雷蓋角色」
overlap = (bolt[..., 3] > 0.08) & (char[..., 3] > 0.5)
as_front = (bolt[..., :3] + char[..., :3] * (1 - bolt[..., 3:4]))
err_f = np.abs(orig - as_front).sum(-1)
err_b = np.abs(orig - char[..., :3]).sum(-1)
front_m = (overlap & (err_f + 0.06 < err_b)).astype(np.uint8)
front_m = cv2.morphologyEx(front_m, cv2.MORPH_CLOSE, disk(4))
front_w = cv2.GaussianBlur(cv2.dilate(front_m, disk(3)).astype(np.float32), (0, 0), 2)
front_w = np.where(char[..., 3] > 0.05, front_w, 1.0)  # 角色外面的雷本來就在最上面，整條一起畫
front_w = front_w[..., None].astype(np.float32)
print("雷在角色前面", int((front_m > 0).sum()))

# 角色身上發光的裂紋：亮黃、偏白的像素，打雷時一起亮
rgb_c = np.where(char[..., 3:4] > 0, char[..., :3] / np.maximum(char[..., 3:4], 1e-3), 0)
# 身體本身就是淡黃色，用顏色會抓到整個身體；改抓「比周圍亮很多的細線」
lum = (rgb_c.mean(-1) * (char[..., 3] > 0.5)).astype(np.float32)
tophat = cv2.morphologyEx(lum, cv2.MORPH_TOPHAT, disk(6))
crack = ((tophat > 0.12) & (lum > 0.82) & (char[..., 3] > 0.5) & (rgb_c[..., 2] < rgb_c[..., 0] - 0.12)).astype(np.float32)
crack = cv2.GaussianBlur(cv2.dilate(crack.astype(np.uint8), disk(2)).astype(np.float32), (0, 0), 3)
print("裂紋像素", int((crack > 0.3).sum()))

BODY_C = (570.0, 600.0)
# 根鬚：身體中間不動，離身體越遠甩得越多，像被風吹
rad = np.sqrt((xx - BODY_C[0]) ** 2 + (yy - BODY_C[1]) ** 2)
ang = np.arctan2(yy - BODY_C[1], xx - BODY_C[0])
root_w = np.clip((rad - 210) / 260, 0, 1) * np.clip((yy - 470) / 80, 0, 1)
root_w = (root_w * root_w * (3 - 2 * root_w)).astype(np.float32)
# 芽：頭不動，離頭越遠擺越多（金丹修過的做法）
HEAD_C, HEAD_FIXED = (570.0, 540.0), 170.0 + 25.0
STEM = (568.0, 360.0)
head_d = np.sqrt((xx - HEAD_C[0]) ** 2 + (yy - HEAD_C[1]) ** 2)
sprout_w = (np.clip((head_d - HEAD_FIXED) / 70, 0, 1) * np.clip((420 - yy) / 40, 0, 1)).astype(np.float32)
sprout_w = sprout_w * sprout_w * (3 - 2 * sprout_w)


def center_of(layer):
    ys, xs = np.where(layer[..., 3] > 0.5)
    return float(xs.mean()), float(ys.mean())


PL_C, PR_C = center_of(pot_l), center_of(pot_r)


def pieces(layer, min_area=20, pad=20):
    n, lab, st, cen = cv2.connectedComponentsWithStats((layer[..., 3] > 0.2).astype(np.uint8))
    rng = np.random.default_rng(5)  # 固定亂數，每次重跑一樣
    res = []
    for k in range(1, n):
        x, y, w_, h_, area = st[k]
        if area < min_area:
            continue
        x0, y0 = max(0, x - pad), max(0, y - pad)
        x1, y1 = min(W, x + w_ + pad), min(H, y + h_ + pad)
        m = cv2.dilate((lab[y0:y1, x0:x1] == k).astype(np.uint8), disk(2)).astype(np.float32)[..., None]
        res.append(dict(box=(x0, y0, x1, y1), img=layer[y0:y1, x0:x1] * m, c=(cen[k][0] - x0, cen[k][1] - y0),
                        ph=rng.uniform(0, 2 * math.pi), sgn=rng.choice([-1, 1]), big=area > 800))
    return res


rocks = pieces(rocks_layer)
print("浮石", len(rocks))


def remap(img, mx, my):
    return cv2.remap(img, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def affine(img, pivot, rot_deg, tx, ty, size=None):
    px, py = pivot
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    m = np.array([[c, -s, 0], [s, c, 0]], np.float32)
    m[:, 2] = [px + tx - (c * px - s * py), py + ty - (s * px + c * py)]
    w_, h_ = size if size else (W, H)
    return cv2.warpAffine(img, m, (w_, h_), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def over(dst, src):
    dst[...] = src[..., :3] * 255 + dst * (1 - src[..., 3:4])


def over_at(dst, src, box):
    x0, y0, x1, y1 = box
    d = dst[y0:y1, x0:x1]
    d[...] = src[..., :3] * 255 + d * (1 - src[..., 3:4])


STRIKES = (0.18, 0.64)  # 一輪打兩次雷


def strike(t):
    """打雷那一下：瞬間最亮，0.12 輪內退掉。"""
    v = 0.0
    for s in STRIKES:
        d = (t - s) % 1.0
        if d < 0.12:
            v = max(v, (1 - d / 0.12) ** 2)
    return v


def frame_at(i):
    t, w = i / N, 2 * math.pi
    f = bg.copy()
    k = strike(t)
    # 雷：平常暗一點、細細閃，打雷那下全亮
    shimmer = 0.5 + 0.5 * np.sin(xx / 90 + yy / 140 + w * 6 * t)
    # 原圖的雷是整張最亮的東西：平常就接近全亮，外面一圈光暈，打雷那下光暈加大
    bolt_a = (0.82 + 0.18 * shimmer)[..., None]
    b = np.clip(bolt * bolt_a, 0, 1)
    halo = cv2.GaussianBlur(b[..., 3], (0, 0), 7) * (0.55 + 0.6 * k)
    f[...] = f + (255 - f) * np.clip(halo * (1 - front_w[..., 0]), 0, 1)[..., None] * np.array([0.85, 0.75, 1.0], np.float32)
    over(f, b * (1 - front_w))
    # 裂成兩半的鍋：往左右慢慢飄開再回來
    s = 0.5 - 0.5 * math.cos(w * t)
    over(f, affine(pot_l, PL_C, -3 * s, -12 * s, 5 * s))
    over(f, affine(pot_r, PR_C, 3 * s, 12 * s, 5 * s))
    # 浮石各自懸著上下浮、慢慢轉；大塊的動得慢
    for r in rocks:
        amp = 5 if r["big"] else 7
        img = affine(r["img"], r["c"], r["sgn"] * (6 if r["big"] else 15) * math.sin(w * t + r["ph"]), 0,
                     amp * math.sin(w * t + r["ph"] + 1), (r["box"][2] - r["box"][0], r["box"][3] - r["box"][1]))
        over_at(f, img, r["box"])
    # 角色：整個人上下浮；根鬚往外一波一波甩；芽擺
    fy = -6 * math.sin(w * t)
    da = 0.05 * root_w * np.sin(rad / 70 - w * 2 * t)
    rdx = (np.cos(ang + da) - np.cos(ang)) * rad
    rdy = (np.sin(ang + da) - np.sin(ang)) * rad + root_w * 4 * np.sin(rad / 50 - w * 2 * t)
    sa = math.radians(3 * math.sin(w * t - 0.9))
    rx, ry = xx - STEM[0], yy - STEM[1]
    sdx = ((math.cos(sa) - 1) * rx - math.sin(sa) * ry) * sprout_w
    sdy = (math.sin(sa) * rx + (math.cos(sa) - 1) * ry) * sprout_w
    mx, my = xx - rdx - sdx, yy - rdy - sdy - fy
    c = remap(char, mx, my)
    over(f, c)
    # 裂紋：平常微微亮，打雷那下最亮
    cr = remap(crack, mx, my) * (0.15 + 0.12 * math.sin(w * 2 * t) + 0.55 * k)
    f[...] = f + (255 - f) * cr[..., None] * np.array([1.0, 0.9, 0.55], np.float32)
    f[...] = f + (255 - f) * np.clip(halo * front_w[..., 0] * (char[..., 3] > 0.05), 0, 1)[..., None] * np.array([0.95, 0.85, 0.7], np.float32)
    over(f, b * front_w)
    # 打雷那下整個畫面閃一下
    f[...] = f + (255 - f) * 0.16 * k
    return np.clip(f, 0, 255).astype(np.uint8)


mp4 = os.path.join(out, "渡劫_待機預覽.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
frames = []
for i in range(N):
    fr = frame_at(i)
    frames.append(fr.tobytes())
    if i in (0, int(N * 0.18), N // 2, 3 * N // 4):
        Image.fromarray(fr).save(os.path.join(out, "檢查格", f"_檢查_第{i:02d}格.png"))
for _ in range(3):  # 一輪 3 秒，重複 3 輪
    for b_ in frames:
        proc.stdin.write(b_)
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, "渡劫_待機預覽_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
print("ok")
