"""金丹待機動畫：只用 Gemini 圖層的像素。
用法: python anim_jindan.py <場景圖層資料夾> <角色圖層資料夾> <原圖> <輸出資料夾> <石灶圖層資料夾>
場景（6 層）：0 背景、1 金光、2 鍋子（含湯、沒杓子）、3 灶口的火、4 石灶、5 蒸氣
角色（4 層）：1 角色（沒杓子、沒汗滴）、2 木杓、3 汗滴
石灶（3 層）：1 灶口的火、2 石灶。場景那次拆的石灶畫高一截、灶口也變大，對不齊原圖，所以火和石灶另外重拆一次
疊法：背景 → 金光（身後段）→ 角色 → 汗滴 → 金光（身前段）→ 鍋子 → 火 → 石灶 → 蒸氣 → 木杓 → 握杓的手
原圖只拿來判斷金光哪幾段在角色前面，畫面像素不用原圖。
"""
import sys, os, math, subprocess
import numpy as np, cv2
from PIL import Image

sdir, cdir, orig_path, out, kdir = sys.argv[1:6]
os.makedirs(out, exist_ok=True)
orig_img = Image.open(orig_path).convert("RGB")
W, H = orig_img.size  # 金丹定稿 1792x2240，座標都照這個量
orig = np.array(orig_img).astype(np.float32) / 255
FPS, LOOP = 24, 4.0  # 金丹是強裝鎮定，比築基（2 秒）慢一倍
N = int(FPS * LOOP)


def gem(d, i):
    p = os.path.join(d, f"layer_{i}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺 {p}")
    a = np.array(Image.open(p).convert("RGBA").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:4]
    return a


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def soft(a, grow, blur):
    m = cv2.dilate((a > 0.05).astype(np.uint8), disk(grow)).astype(np.float32)
    return cv2.GaussianBlur(m, (0, 0), blur)


bg = gem(sdir, 0)[..., :3] * 255
swirl, pot, steam = gem(sdir, 1), gem(sdir, 2), gem(sdir, 5)
fire, stove = gem(kdir, 1), gem(kdir, 2)
char, ladle, drop = gem(cdir, 1), gem(cdir, 2), gem(cdir, 3)
# Gemini 角色層外圈有 1～2 像素半透明的暗邊，疊上背景像一圈霧，把很淡的那截收掉
char_a = np.clip((char[..., 3:4] - 0.2) / 0.8, 0, 1)
char = np.dstack([char[..., :3] / np.maximum(char[..., 3:4], 1e-3) * char_a, char_a]).astype(np.float32)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def over(dst, src):
    dst[...] = src[..., :3] * 255 + dst * (1 - src[..., 3:4])


def premul_over(top, base):
    return top + base * (1 - top[..., 3:4])


# 金光哪幾段在角色前面：看原圖在重疊處比較像「金光蓋角色」還是「角色蓋金光」
overlap = (swirl[..., 3] > 0.08) & (char[..., 3] > 0.5)
as_front = premul_over(swirl, char)[..., :3]
as_back = char[..., :3]
err_f = np.abs(orig - as_front).sum(-1)
err_b = np.abs(orig - as_back).sum(-1)
# Gemini 的角色層跟原圖有些微差，要明顯比較像金光才算前面，不然胸口會多一條
front_m = (overlap & (swirl[..., 3] > 0.25) & (err_f + 0.06 < err_b)).astype(np.uint8)
front_m = cv2.morphologyEx(front_m, cv2.MORPH_OPEN, disk(3))
front_m = cv2.morphologyEx(front_m, cv2.MORPH_CLOSE, disk(8))
front_w = cv2.GaussianBlur(cv2.dilate(front_m, disk(4)).astype(np.float32), (0, 0), 3)[..., None]
print("金光在前面的像素", int((front_w[..., 0] > 0.5).sum()))


def visible_in_orig(layer, under, grow=3):
    """layer 在原圖裡看得到的部分：原圖在這裡比較像 layer，不像底下那張。
    Gemini 會把被擋住的部分也補畫完整（石灶畫高一截、杓碗整個畫出湯面），疊上去會蓋掉別人，所以只留原圖看得到的。"""
    rgb = np.where(layer[..., 3:4] > 0, layer[..., :3] / np.maximum(layer[..., 3:4], 1e-3), 0)
    e_layer = np.abs(orig - rgb).sum(-1)
    e_under = np.abs(orig - under).sum(-1)
    m = ((layer[..., 3] > 0.5) & (e_layer < e_under)).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, disk(3))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, disk(6))
    # 只留大塊，零星雜點不要
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros_like(m)
    for k in range(1, n):
        if st[k, cv2.CC_STAT_AREA] > 1500:
            keep[lab == k] = 1
    a = cv2.GaussianBlur(cv2.dilate(keep, disk(grow)).astype(np.float32), (0, 0), 1.5)
    return layer * np.minimum(a, 1)[..., None]


# 靜止時（第 0 格不算呼吸）石灶、木杓底下是什麼
base = bg / 255
for L in (swirl * (1 - front_w), char, drop, swirl * front_w, pot, fire):
    base = L[..., :3] + base * (1 - L[..., 3:4])
stove = visible_in_orig(stove, base)
base = stove[..., :3] + base * (1 - stove[..., 3:4])
base = steam[..., :3] + base * (1 - steam[..., 3:4])
ladle = visible_in_orig(ladle, base)
print("石灶留下", int((stove[..., 3] > 0.5).sum()), "木杓留下", int((ladle[..., 3] > 0.5).sum()))

# 金光沿著圈流動：照繞角色的角度，亮的一截往前跑
SW_C, SW_A, SW_B = (640.0, 1200.0), 640.0, 230.0
theta = np.arctan2((yy - SW_C[1]) / SW_B, (xx - SW_C[0]) / SW_A).astype(np.float32)

# 握杓的手：從角色層切出來，疊在木杓上面
GRIP = (1190.0, 1130.0)
hand_r = ((xx - GRIP[0]) ** 2 + (yy - GRIP[1]) ** 2 < 82 ** 2).astype(np.float32)
hand_r = cv2.GaussianBlur(hand_r, (0, 0), 2)[..., None]
hand = char * hand_r

# 芽：不切開，改成連續變形。頭（含頭頂那圈黑線）完全不動，離頭越遠擺越多。
# 2026-12-10 第一版用一個圓把芽和頭切開分別動，圓比頭小一點，頭頂黑線跟著芽晃，多出第二條線，接縫還透出背景。
# 頭的圓是從角色層的膚色量出來的（膚色上緣半徑 339），外加 35 像素蓋住黑線。
HEAD_C, HEAD_FIXED = (693.0, 981.0), 339.0 + 35.0
head_d = np.sqrt((xx - HEAD_C[0]) ** 2 + (yy - HEAD_C[1]) ** 2)
sprout_w = (np.clip((head_d - HEAD_FIXED) / 110, 0, 1) * np.clip((800 - yy) / 60, 0, 1)).astype(np.float32)
sprout_w = sprout_w * sprout_w * (3 - 2 * sprout_w)  # 平滑起步，不會在交界折一下
STEM, FOOT = (628.0, 650.0), (640.0, 1974.0)

# 湯面：鍋口裡的橢圓，攪的時候湯和茶葉一起轉
SOUP_C, SOUP_A, SOUP_B = (1340.0, 1395.0), 330.0, 50.0
su, sv = (xx - SOUP_C[0]) / SOUP_A, (yy - SOUP_C[1]) / SOUP_B
soup_r2 = (su ** 2 + sv ** 2).astype(np.float32)
soup_in = cv2.GaussianBlur((soup_r2 < 0.92).astype(np.float32), (0, 0), 4)
soup_ang = np.arctan2(sv, su).astype(np.float32)
soup_rad = np.sqrt(soup_r2).astype(np.float32)

fire_rgb = np.where(fire[..., 3:4] > 0, fire[..., :3] / np.maximum(fire[..., 3:4], 1e-3), 0)
flame = (fire[..., 3] > 0.5) & (fire_rgb[..., 0] > 0.75) & (fire_rgb[..., 1] > 0.35)
fire_w = soft(flame.astype(np.float32), 6, 5)
steam_w = soft(steam[..., 3], 24, 14)
PENDANT = (545.0, 1485.0)
DROP_C = (454.0, 905.0)


def affine(img, pivot, rot_deg, sx, sy, tx, ty):
    px, py = pivot
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    m = np.array([[c * sx, -s * sy, 0], [s * sx, c * sy, 0]], np.float32)
    m[:, 2] = [px + tx - (m[0, 0] * px + m[0, 1] * py), py + ty - (m[1, 0] * px + m[1, 1] * py)]
    return cv2.warpAffine(img, m, (W, H), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)), m


def remap(img, mx, my):
    return cv2.remap(img, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def frame_at(i):
    t, w = i / N, 2 * math.pi
    f = bg.copy()
    # 呼吸：以腳底為軸，上下撐一點點
    br = math.sin(w * t)
    sx, sy = 1 + 0.003 * br, 1 + 0.006 * br

    def bodymove(img):
        return affine(img, FOOT, 0, sx, sy, 0, 0)[0]

    def bodypt(p):
        return FOOT[0] + (p[0] - FOOT[0]) * sx, FOOT[1] + (p[1] - FOOT[1]) * sy

    # 金光：亮的兩截沿圈跑一圈，整體再輕輕閃
    wave = 0.5 + 0.5 * np.cos(2 * theta - w * 2 * t)
    # 只調透明度、不調顏色，金光才不會變淡發白；暗的那截也留七成
    gain = (0.7 + 0.3 * wave * (0.9 + 0.1 * math.sin(w * 4 * t)))[..., None]
    sw = swirl * gain
    over(f, sw * (1 - front_w))
    # 角色＋芽晚半拍擺
    sa = math.radians(2.5 * math.sin(w * 2 * t - 1.2))
    rx, ry = xx - STEM[0], yy - STEM[1]
    sdx = ((math.cos(sa) - 1) * rx - math.sin(sa) * ry) * sprout_w
    sdy = (math.sin(sa) * rx + (math.cos(sa) - 1) * ry) * sprout_w
    over(f, bodymove(remap(char, xx - sdx, yy - sdy)))
    # 汗滴：一輪裡滑下來一次，滑到底淡掉，再在原位淡入
    ph = t
    if ph < 0.45:
        dy, da = 0.0, 1.0
    elif ph < 0.75:
        k = (ph - 0.45) / 0.3
        dy, da = 34 * k * k, 1.0 - max(0.0, (k - 0.6) / 0.4)
    elif ph < 0.85:
        dy, da = 34.0, 0.0
    else:
        dy, da = 0.0, (ph - 0.85) / 0.15
    d = affine(drop, DROP_C, 0, 1 - 0.06 * min(dy / 34, 1), 1 + 0.12 * min(dy / 34, 1), 0, dy)[0] * da
    over(f, bodymove(d))
    over(f, bodymove(sw * front_w))
    # 墜子發光一明一暗（疊亮，不蓋東西）
    px, py = bodypt(PENDANT)
    glow = np.exp(-((xx - px) ** 2 + (yy - py) ** 2) / (2 * 38.0 ** 2)) * (0.18 + 0.22 * (0.5 + 0.5 * math.sin(w * 2 * t + 0.5)))
    f[...] = f + (255 - f) * glow[..., None] * np.array([1.0, 0.85, 0.45], np.float32)
    # 鍋子：湯面跟著杓子來回轉，越靠中間轉越多
    stir = math.sin(w * 2 * t)
    twist = 0.22 * stir * (1 - np.clip(soup_rad, 0, 1)) ** 1.5 * soup_in
    ang = soup_ang - twist
    mx = np.where(soup_in > 0, SOUP_C[0] + np.cos(ang) * soup_rad * SOUP_A, xx)
    my = np.where(soup_in > 0, SOUP_C[1] + np.sin(ang) * soup_rad * SOUP_B, yy)
    rip = soup_in * 1.6 * np.sin(soup_rad * 18 - w * 3 * t)
    over(f, remap(pot, mx + rip, my))
    # 火在灶口裡扭，石灶擋在前面
    fdx = fire_w * (3 * np.sin(yy / 9 + w * 6 * t) + 1.5 * np.sin(xx / 13 + w * 8 * t))
    fdy = fire_w * (4 * np.sin(xx / 11 - w * 6 * t) + 2.5 * np.cos(yy / 7 + w * 10 * t))
    over(f, remap(fire, xx + fdx, yy + fdy))
    over(f, stove)
    # 蒸氣慢慢翻
    sdx = steam_w * (5 * np.sin(yy / 38 + w * 2 * t) + 3 * np.sin(xx / 55 - w * 1 * t))
    sdy = steam_w * (6 * np.sin(xx / 47 + yy / 60 + w * 2 * t) + 4 * np.sin(yy / 30 + w * 3 * t) - 3)
    over(f, remap(steam, xx + sdx, yy + sdy))
    # 木杓：以握的地方為軸來回擺，杓碗在湯裡劃，再疊回握杓的手
    gx, gy = bodypt(GRIP)
    lad = affine(ladle, GRIP, -3.2 * stir, 1, 1, gx - GRIP[0], gy - GRIP[1])[0]
    over(f, lad)
    over(f, bodymove(hand))
    return np.clip(f, 0, 255).astype(np.uint8)


mp4 = os.path.join(out, "金丹_待機預覽.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
frames = []
for i in range(N):
    fr = frame_at(i)
    frames.append(fr.tobytes())
    if i in (0, N // 4, N // 2, 3 * N // 4, int(N * 0.65)):
        os.makedirs(os.path.join(out, "檢查格"), exist_ok=True)
        Image.fromarray(fr).save(os.path.join(out, "檢查格", f"_檢查_第{i:02d}格.png"))
for _ in range(2):  # 一輪 4 秒，重複 2 輪共 8 秒
    for b in frames:
        proc.stdin.write(b)
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, "金丹_待機預覽_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
print("ok")
