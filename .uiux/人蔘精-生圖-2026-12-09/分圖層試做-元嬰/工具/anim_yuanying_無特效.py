"""元嬰待機動畫：蹬起來那一瞬間停住。只用 Gemini 圖層的像素。
用法: python anim_yuanying.py <場景圖層資料夾> <角色圖層資料夾> <鍋子圖層資料夾> <原圖> <輸出資料夾>
場景（6 層）：0 背景、1 塵土、2 鍋子（沒對齊，不用）、3 鍋蓋、4 小元嬰（含蓮花、光圈、金點）、5 碎石
角色（4 層）：1 角色（腳畫完整、插進鍋裡那截也有）、2 金線、3 飄在空中的花瓣
鍋子（2 層）：1 鍋子。場景那次的鍋子被畫大一圈、鍋口拉高，對不齊原圖，所以另外重拆。
疊法：背景 → 塵土（整片）→ 鍋子（整顆）→ 角色 → 鍋口前緣 → 塵土（擋在鍋前那截）→ 碎石 → 鍋蓋 → 金線 → 小元嬰 → 花瓣
鍋子先整顆墊在角色下面，再把原圖看得到的鍋口前緣疊回角色上面：腳在鍋口裡上下浮時，露出來的是鍋子內側，不是背景。
原圖只拿來判斷誰擋在誰前面，畫面像素不用原圖。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

sdir, cdir, pdir, orig_path, out = sys.argv[1:6]
os.makedirs(os.path.join(out, "檢查格"), exist_ok=True)
orig_img = Image.open(orig_path).convert("RGB")
W, H = orig_img.size  # 元嬰定稿 1792x2240，座標都照這個量
orig = np.array(orig_img).astype(np.float32) / 255
FPS, LOOP = 24, 3.0  # 時間停住的感覺，動作慢、幅度小
N = int(FPS * LOOP)


def gem(d, i):
    p = os.path.join(d, f"layer_{i}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺 {p}")
    a = np.array(Image.open(p).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    # Gemini 圖層外圈有 1～2 像素很淡的半透明暗邊，疊上背景像一圈霧，收掉（金丹 2026-12-10 學到的）
    alpha = np.clip((a[..., 3:4] - 0.2) / 0.8, 0, 1)
    return np.dstack([a[..., :3] * alpha, alpha]).astype(np.float32)


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def soft(a, grow, blur):
    m = cv2.dilate((a > 0.05).astype(np.uint8), disk(grow)).astype(np.float32)
    return cv2.GaussianBlur(m, (0, 0), blur)


bg = gem(sdir, 0)[..., :3] * 255
dust, lid, mini, debris = gem(sdir, 1), gem(sdir, 3), gem(sdir, 4), gem(sdir, 5)
char, thread, petals = gem(cdir, 1), gem(cdir, 2), gem(cdir, 3)
pot = gem(pdir, 1)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def comp(layers):
    """靜止時（第 0 格）把幾層由下往上疊起來，給 visible_in_orig 當「底下那張」。"""
    base = bg / 255
    for L in layers:
        base = L[..., :3] + base * (1 - L[..., 3:4])
    return base


def visible_in_orig(layer, under, grow=3, min_area=1500):
    """layer 在原圖裡看得到的部分：原圖在這裡比較像 layer，不像底下那張。"""
    rgb = np.where(layer[..., 3:4] > 0, layer[..., :3] / np.maximum(layer[..., 3:4], 1e-3), 0)
    e_layer = np.abs(orig - rgb).sum(-1)
    e_under = np.abs(orig - under).sum(-1)
    m = ((layer[..., 3] > 0.5) & (e_layer < e_under)).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, disk(3))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, disk(6))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros_like(m)
    for k in range(1, n):
        if st[k, cv2.CC_STAT_AREA] > min_area:
            keep[lab == k] = 1
    a = cv2.GaussianBlur(cv2.dilate(keep, disk(grow)).astype(np.float32), (0, 0), 1.5)
    return layer * np.minimum(a, 1)[..., None]


# 鍋口前緣：原圖裡蓋在腳上面的那截鍋子
pot_front = visible_in_orig(pot, comp([dust, pot, char]))
# 擋在鍋子前面的塵土
dust_front = visible_in_orig(dust, comp([dust, pot, char, pot_front]))
print("鍋口前緣", int((pot_front[..., 3] > 0.5).sum()), "鍋前塵土", int((dust_front[..., 3] > 0.5).sum()))

# 角色整體浮動的軸（腰）。腳底要一直踩在鍋口上（元嬰是「一腳還踩著鍋、往上蹬」），
# 所以不整塊平移，改成連續變形：鍋口那截不動，越往上浮越多。
BODY_PIVOT = (840.0, 900.0)
FOOT_Y = 1420.0  # 腳插進鍋口的高度
float_w = np.clip((FOOT_Y - yy) / 380, 0, 1).astype(np.float32)
float_w = float_w * float_w * (3 - 2 * float_w)
FOREHEAD = (901.0, 445.0)  # 金線起點
# 芽：連續變形，頭（含頭頂黑線）不動，離頭越遠擺越多（金丹修過的做法）
HEAD_C, HEAD_FIXED = (920.0, 640.0), 215.0 + 25.0
STEM = (895.0, 435.0)
head_d = np.sqrt((xx - HEAD_C[0]) ** 2 + (yy - HEAD_C[1]) ** 2)
sprout_w = (np.clip((head_d - HEAD_FIXED) / 90, 0, 1) * np.clip((560 - yy) / 60, 0, 1)).astype(np.float32)
sprout_w = sprout_w * sprout_w * (3 - 2 * sprout_w)
# 袍子左邊飄起來那片：越往左越飄
robe_w = (np.clip((700 - xx) / 380, 0, 1) * np.clip((yy - 720) / 80, 0, 1) * np.clip((1330 - yy) / 80, 0, 1)).astype(np.float32)
robe_w = cv2.GaussianBlur(robe_w, (0, 0), 20)

LID_C = (1258.0, 1352.0)
MINI_C = (1510.0, 598.0)
THREAD_X0, THREAD_X1 = 901.0, 1450.0  # 金線從額頭到小元嬰
thread_s = np.clip((xx - THREAD_X0) / (THREAD_X1 - THREAD_X0), 0, 1).astype(np.float32)
dust_w = soft(dust[..., 3], 16, 10)


def pieces(layer, min_area=30, pad=24):
    """把碎石、花瓣拆成一塊一塊，各自小範圍動。"""
    n, lab, st, cen = cv2.connectedComponentsWithStats((layer[..., 3] > 0.2).astype(np.uint8))
    out_list = []
    rng = np.random.default_rng(7)  # 固定亂數，每次重跑一樣
    for k in range(1, n):
        x, y, w_, h_, area = st[k]
        if area < min_area:
            continue
        x0, y0 = max(0, x - pad), max(0, y - pad)
        x1, y1 = min(W, x + w_ + pad), min(H, y + h_ + pad)
        m = cv2.dilate((lab[y0:y1, x0:x1] == k).astype(np.uint8), disk(2)).astype(np.float32)[..., None]
        out_list.append(dict(box=(x0, y0, x1, y1), img=layer[y0:y1, x0:x1] * m, c=(cen[k][0] - x0, cen[k][1] - y0),
                             ph=rng.uniform(0, 2 * math.pi), ph2=rng.uniform(0, 2 * math.pi), sgn=rng.choice([-1, 1])))
    return out_list


rocks = pieces(debris)
petal_list = pieces(petals)
print("碎石", len(rocks), "花瓣", len(petal_list))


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


def frame_at(i):
    t, w = i / N, 2 * math.pi
    f = bg.copy()
    # 塵土慢慢翻
    ddx = dust_w * (4 * np.sin(yy / 40 + w * t) + 2 * np.sin(xx / 60 - w * 2 * t))
    ddy = dust_w * (4 * np.sin(xx / 50 + w * t) + 2 * np.cos(yy / 35 + w * 2 * t))
    over(f, remap(dust, xx + ddx, yy + ddy))
    over(f, pot)
    # 角色：整個人上下浮、微微轉；芽晚半拍擺；袍子左邊飄
    fy = -7 * math.sin(w * t)
    rot = 0.6 * math.sin(w * t + 0.6)
    sa = math.radians(3 * math.sin(w * t - 1.0))
    rx, ry = xx - STEM[0], yy - STEM[1]
    sdx = ((math.cos(sa) - 1) * rx - math.sin(sa) * ry) * sprout_w
    sdy = (math.sin(sa) * rx + (math.cos(sa) - 1) * ry) * sprout_w
    rdx = robe_w * 6 * np.sin(yy / 45 - w * 2 * t)
    rdy = robe_w * 4 * np.sin(xx / 55 + w * 2 * t)
    cr, sr = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    bx, by = xx - BODY_PIVOT[0], yy - BODY_PIVOT[1]
    bdx = ((cr - 1) * bx - sr * by) * float_w
    bdy = (sr * bx + (cr - 1) * by + fy) * float_w
    over(f, remap(char, xx - sdx - rdx - bdx, yy - sdy - rdy - bdy))
    over(f, pot_front)
    over(f, remap(dust_front, xx + ddx, yy + ddy))
    # 碎石懸在空中，各自上下浮、慢慢轉
    for r in rocks:
        x0, y0, x1, y1 = r["box"]
        img = affine(r["img"], r["c"], r["sgn"] * 8 * math.sin(w * t + r["ph2"]), 0, 4 * math.sin(w * t + r["ph"]), (x1 - x0, y1 - y0))
        over_at(f, img, r["box"])
    # 鍋蓋在空中晃著轉、上下浮
    over(f, affine(lid, LID_C, 9 * math.sin(w * t + 0.3), 0, -6 * math.sin(w * t + 1.2)))
    # 小元嬰上下浮，金線兩頭跟著角色和小元嬰走
    my_ = -9 * math.sin(w * t + 1.8)
    tdy = (1 - thread_s) * fy + thread_s * my_
    th = remap(thread, xx, yy - tdy)
    # Gemini 的金線比原圖細、淡，額頭那顆亮點也沒畫：加一圈金光、補亮點
    th_glow = cv2.GaussianBlur(th[..., 3], (0, 0), 6) * 0.9
    fh_x, fh_y = FOREHEAD[0], FOREHEAD[1] + fy * float(float_w[int(FOREHEAD[1]), int(FOREHEAD[0])])
    spark = np.exp(-((xx - fh_x) ** 2 + (yy - fh_y) ** 2) / (2 * 14.0 ** 2)) * (0.75 + 0.25 * math.sin(w * 3 * t))
    f[...] = f + (255 - f) * np.clip(th_glow + spark, 0, 1)[..., None] * np.array([1.0, 0.85, 0.4], np.float32)
    over(f, np.clip(th * 1.5, 0, 1))
    over(f, affine(mini, MINI_C, 0, 0, my_))
    # 小元嬰的金光一閃一閃（疊亮，不蓋東西）
    glow = np.exp(-((xx - MINI_C[0]) ** 2 + (yy - MINI_C[1] - my_) ** 2) / (2 * 110.0 ** 2)) * (0.10 + 0.22 * (0.5 + 0.5 * math.sin(w * 3 * t)))
    f[...] = f + (255 - f) * glow[..., None] * np.array([1.0, 0.88, 0.5], np.float32)
    # 花瓣：各自在小圈裡飄、翻轉
    for p in petal_list:
        x0, y0, x1, y1 = p["box"]
        img = affine(p["img"], p["c"], p["sgn"] * 18 * math.sin(w * t + p["ph2"]),
                     6 * math.cos(w * t + p["ph"]), 6 * math.sin(w * t + p["ph"]), (x1 - x0, y1 - y0))
        over_at(f, img, p["box"])
    return np.clip(f, 0, 255).astype(np.uint8)


mp4 = os.path.join(out, "元嬰_待機預覽.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
frames = []
for i in range(N):
    fr = frame_at(i)
    frames.append(fr.tobytes())
    if i in (0, N // 4, N // 2, 3 * N // 4):
        Image.fromarray(fr).save(os.path.join(out, "檢查格", f"_檢查_第{i:02d}格.png"))
for _ in range(3):  # 一輪 3 秒，重複 3 輪共 9 秒
    for b in frames:
        proc.stdin.write(b)
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, "元嬰_待機預覽_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
print("ok")
