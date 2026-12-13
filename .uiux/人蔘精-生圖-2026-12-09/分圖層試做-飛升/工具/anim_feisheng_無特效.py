"""飛升待機動畫：坐在鍋裡的金雲上，絲帶繞身飄、背後光圈一明一暗、「煮」紙冒金光往上散。只用 Gemini 圖層的像素。
用法: python anim_feisheng.py <Gemini 圖層資料夾> <角色圖層資料夾> <原圖> <輸出資料夾>
6 層（第一次拆）：0 背景、1 光圈、2 絲帶、3 鍋子、4 金雲、5 角色
第一次拆的角色被畫大約 1.5 倍，只重拆角色（角色圖層資料夾的 layer_1），第一次的 layer_5 不用。
角色、金雲、鍋子一起上下飄，三者相對位置不變，所以誰擋誰在開頭拿原圖比對一次，合成一張「本體」就好。
絲帶哪幾段在本體前面也拿原圖比對；畫面像素不用原圖。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

gdir, cdir, orig_path, out = sys.argv[1:5]
os.makedirs(os.path.join(out, "檢查格"), exist_ok=True)
orig_img = Image.open(orig_path).convert("RGB")
W, H = orig_img.size  # 飛升定稿 1122x1402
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


def stack(*layers):
    """預乘 alpha 的圖層由下往上疊成一張。"""
    res = np.zeros((H, W, 4), np.float32)
    for L in layers:
        res = L + res * (1 - L[..., 3:4])
    return res


bg = gem(0)[..., :3] * 255
halo, ribbon, pot, cloud = gem(1), gem(2), gem(3), gem(4)
char = gem(1, cdir)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def front_weight(top, under, name):
    """top 跟 under 重疊的地方，原圖比較像「top 蓋在 under 上」的那幾塊，權重 1；under 外面整塊算 1。"""
    overlap = (top[..., 3] > 0.08) & (under[..., 3] > 0.5)
    under_rgb = under[..., :3] + (bg / 255) * (1 - under[..., 3:4])
    as_front = top[..., :3] + under_rgb * (1 - top[..., 3:4])
    err_f = np.abs(orig - as_front).sum(-1)
    err_b = np.abs(orig - under_rgb).sum(-1)
    m = (overlap & (err_f + 0.06 < err_b)).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, disk(4))
    print(name, "在前面", int(m.sum()))
    w = cv2.GaussianBlur(cv2.dilate(m, disk(2)).astype(np.float32), (0, 0), 1.5)
    w = np.where(under[..., 3] > 0.05, w, 1.0)
    return w[..., None].astype(np.float32)


# 本體：鍋 → 金雲 → 角色，誰擋誰照原圖
# 鍋口前緣蓋在金雲上。拿原圖比對抓不到（原圖鍋緣被金雲照亮，跟 Gemini 的鍋顏色差太多），
# 改用鍋口內圈橢圓：內圈下緣以下（前緣與鍋身）在金雲前面，其他（鍋裡、後緣）被金雲蓋住
MOUTH_C, MOUTH_A, MOUTH_B = (534.0, 898.0), 291.0, 47.0  # 量 gemini分層/layer_3.png 的鍋口內圈
mdx = np.clip(np.abs(xx - MOUTH_C[0]) / MOUTH_A, 0, 1)
front_edge = MOUTH_C[1] + (MOUTH_B - 2) * np.sqrt(1 - mdx ** 2)
w_pot = np.where(np.abs(xx - MOUTH_C[0]) < MOUTH_A, yy > front_edge, yy > MOUTH_C[1]).astype(np.float32)
w_pot = cv2.GaussianBlur(w_pot, (0, 0), 1.2)[..., None]
pot_cloud = stack(pot * (1 - w_pot), cloud, pot * w_pot)
w_pc = front_weight(pot_cloud, char, "金雲／鍋在角色前")
body = stack(pot_cloud * (1 - w_pc), char, pot_cloud * w_pc)
# 絲帶：繞著身體，有幾段在本體前面
w_rib = front_weight(ribbon, body, "絲帶在本體前")

# 「煮」紙：鍋子圖層裡的紅色菱形
pot_rgb = np.where(pot[..., 3:4] > 0, pot[..., :3] / np.maximum(pot[..., 3:4], 1e-3), 0)
red = ((pot_rgb[..., 0] > 0.6) & (pot_rgb[..., 1] < 0.35) & (pot_rgb[..., 2] < 0.3) & (pot[..., 3] > 0.5)).astype(np.uint8)
n, lab, st, _ = cv2.connectedComponentsWithStats(red)
if n < 2:
    raise SystemExit("找不到「煮」紙")
k = 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))
px, py, pw, ph = st[k, :4]
print("煮紙", px, py, pw, ph)
paper = (lab == k).astype(np.uint8)
paper = cv2.morphologyEx(paper, cv2.MORPH_CLOSE, disk(6))
paper_glow = cv2.GaussianBlur(cv2.dilate(paper, disk(10)).astype(np.float32), (0, 0), 14)

BODY_C = (535.0, 640.0)
rad = np.sqrt((xx - BODY_C[0]) ** 2 + (yy - BODY_C[1]) ** 2)
# 絲帶：跟著身體飄，離身體越遠飄得越多
rib_w = np.clip((rad - 250) / 280, 0, 1)
rib_w = (rib_w * rib_w * (3 - 2 * rib_w)).astype(np.float32)
# 芽（兩片葉子＋紅果）：頭不動，離頭越遠擺越多（金丹修過的做法，不用圓切開）
HEAD_C, HEAD_FIXED = (535.0, 600.0), 200.0
STEM = (536.0, 410.0)
head_d = np.sqrt((xx - HEAD_C[0]) ** 2 + (yy - HEAD_C[1]) ** 2)
sprout_w = (np.clip((head_d - HEAD_FIXED) / 70, 0, 1) * np.clip((470 - yy) / 60, 0, 1)).astype(np.float32)
sprout_w = sprout_w * sprout_w * (3 - 2 * sprout_w)

# 金光點：從「煮」紙冒出來往上散。每顆一輪跑整數圈，接頭才不會跳
rng = np.random.default_rng(7)  # 固定亂數，每次重跑一樣
SPARKS = [dict(x=px + rng.uniform(0.15, 0.85) * pw, y=py + rng.uniform(0.2, 0.8) * ph, ph=rng.uniform(0, 1),
               cyc=int(rng.choice([1, 2])), rise=rng.uniform(260, 480), sway=rng.uniform(6, 14), drift=rng.uniform(-130, 130),
               sph=rng.uniform(0, 2 * math.pi), r=rng.uniform(5.0, 9.0)) for _ in range(36)]


def remap(img, mx, my):
    return cv2.remap(img, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def over(dst, src):
    dst[...] = src[..., :3] * 255 + dst * (1 - src[..., 3:4])


def add_light(dst, amount, color):
    dst[...] = dst + (255 - dst) * np.clip(amount, 0, 1)[..., None] * np.array(color, np.float32)


def frame_at(i):
    t, w = i / N, 2 * math.pi
    f = bg.copy()
    fy = -6 * math.sin(w * t)
    # 光圈：一明一暗，外面一圈光暈跟著呼吸
    # 第一版暗的時候只剩 7 成，整圈淡掉，原圖的光圈是很亮的金圈（渡劫的雷也是同一個教訓）：平常全亮，靠光暈呼吸
    pulse = 0.5 + 0.5 * math.sin(w * t)
    hg = cv2.GaussianBlur(halo[..., 3], (0, 0), 9) * (0.35 + 0.45 * pulse)
    add_light(f, hg, (1.0, 0.92, 0.6))
    over(f, halo)
    add_light(f, halo[..., 3] * 0.25 * pulse, (1.0, 0.95, 0.75))
    # 絲帶：整條跟身體上下飄，兩端一波一波往外甩
    wave = np.sin(rad / 85 - w * t)
    rdx = rib_w * 6 * np.cos(rad / 95 - w * t)
    rdy = rib_w * 11 * wave
    mx, my = xx - rdx, yy - rdy - fy
    rib = remap(ribbon, mx, my)
    rw = remap(w_rib, mx, my)[..., None]
    over(f, rib * (1 - rw))
    # 本體：鍋＋金雲＋角色一起上下飄；芽擺
    sa = math.radians(3 * math.sin(w * t - 0.9))
    sx, sy = xx - STEM[0], yy - STEM[1]
    sdx = ((math.cos(sa) - 1) * sx - math.sin(sa) * sy) * sprout_w
    sdy = (math.sin(sa) * sx + (math.cos(sa) - 1) * sy) * sprout_w
    over(f, remap(body, xx - sdx, yy - sdy - fy))
    # 「煮」紙微微發光
    pg = cv2.warpAffine(paper_glow, np.float32([[1, 0, 0], [0, 1, fy]]), (W, H))
    add_light(f, pg * (0.18 + 0.12 * math.sin(w * 2 * t)), (1.0, 0.85, 0.45))
    over(f, rib * rw)
    # 金光點往上散：越往上越淡，左右輕輕晃
    sp = np.zeros((H, W), np.float32)
    core = np.zeros((H, W), np.float32)
    for s in SPARKS:
        life = (t * s["cyc"] + s["ph"]) % 1.0
        x = s["x"] + s["drift"] * life + s["sway"] * math.sin(w * life * 1.5 + s["sph"])
        y = s["y"] + fy - s["rise"] * life
        a = math.sin(math.pi * min(life / 0.85, 1.0)) * (1 - 0.3 * life)
        r = s["r"] * (1 - 0.4 * life)
        cv2.circle(sp, (int(round(x)), int(round(y))), max(1, int(round(r))), float(a), -1, cv2.LINE_AA)
        cv2.circle(core, (int(round(x)), int(round(y))), max(1, int(round(r * 0.5))), float(a), -1, cv2.LINE_AA)
    # 光點只用「疊亮」的話，在淺色的金雲、身體上看不到（亮加亮）。改成實心金點蓋上去、中間白芯、外圈再加一點光暈；
    # 半徑 2～4 像素縮到手機大小也看不到，放大到 5～9
    add_light(f, cv2.GaussianBlur(sp, (0, 0), 9) * 1.5, (1.0, 0.8, 0.35))
    dot = np.clip(cv2.GaussianBlur(sp, (0, 0), 1.2) * 1.3, 0, 1)[..., None]
    f[...] = f * (1 - dot) + np.array([245, 170, 40], np.float32) * dot
    c = np.clip(cv2.GaussianBlur(core, (0, 0), 0.8) * 1.3, 0, 1)[..., None]
    f[...] = f * (1 - c) + np.array([255, 250, 225], np.float32) * c
    return np.clip(f, 0, 255).astype(np.uint8)


mp4 = os.path.join(out, "飛升_待機預覽.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
frames = []
for i in range(N):
    fr = frame_at(i)
    frames.append(fr.tobytes())
    if i in (0, N // 4, N // 2, 3 * N // 4):
        Image.fromarray(fr).save(os.path.join(out, "檢查格", f"_檢查_第{i:02d}格.png"))
for _ in range(3):  # 一輪 3 秒，重複 3 輪
    for b_ in frames:
        proc.stdin.write(b_)
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, "飛升_待機預覽_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
print("ok")
