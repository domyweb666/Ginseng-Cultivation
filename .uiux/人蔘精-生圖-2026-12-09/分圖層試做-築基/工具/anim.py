"""築基待機動畫預覽：角色跑跳晃、芽晚半拍擺、驚嘆號跳、火閃、蒸氣翻、鍋子抖。
用法: python anim.py <原圖> <圖層資料夾> <big-lama.pt> <輸出資料夾> [乾淨背景.png]
給了乾淨背景（角色、鍋子、火、蒸氣都拿掉的那張）：鍋子、火、蒸氣改成浮在背景上的圖層，可以大動作。
沒給：只拿掉角色，鍋子、火、蒸氣留在背景上原地微動。
一輪 2 秒、24 fps，所有週期都整除 2 秒，頭尾接得起來。
"""
import sys, os, math, subprocess
import numpy as np, torch, cv2
from scipy.ndimage import binary_fill_holes
from PIL import Image

src, ldir, lama_path, out = sys.argv[1:5]
clean_path = sys.argv[5] if len(sys.argv) > 5 else None
os.makedirs(out, exist_ok=True)
FPS, LOOP = 24, 2.0
N = int(FPS * LOOP)
rgb = np.array(Image.open(src).convert("RGB")).astype(np.float32)
H, W = rgb.shape[:2]


def layer(name):
    p = os.path.join(ldir, f"{name}.png")
    if not os.path.exists(p):
        raise SystemExit(f"缺圖層 {p}")
    a = np.array(Image.open(p)).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:4]  # 預乘，變形時邊緣才不會出白邊
    return a


def disk(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


body, sprout, bang = layer("角色_身體"), layer("角色_芽"), layer("角色_驚嘆號")
pot, fire, steam = layer("鍋子"), layer("火"), layer("蒸氣")

def build_clean_base():
    # 洞外用原圖像素，洞裡用乾淨背景，邊界柔化
    if not os.path.exists(clean_path):
        raise SystemExit(f"缺乾淨背景 {clean_path}")
    clean = np.array(Image.open(clean_path).convert("RGB").resize((W, H), Image.LANCZOS)).astype(np.float32)
    allfg = np.maximum.reduce([l[..., 3] for l in (body, sprout, bang, pot, fire, steam)])
    m = cv2.dilate((allfg > 0.02).astype(np.uint8), disk(10)).astype(np.float32)
    m = cv2.GaussianBlur(m, (0, 0), 3)[..., None]
    return rgb * (1 - m) + clean * m


CLEAN = clean_path is not None
if CLEAN:
    base = build_clean_base()
    # 鍋子和火併成一層，補上 SAM 漏掉的鍋身（右下角、鍋子和火之間的縫）
    full_path = os.path.join(ldir, "鍋子與火_完整.png")
    if os.path.exists(full_path):
        # patch_pot.py 做的：被角色擋住的鍋身已用 Gemini 補完整，角色移開時鍋子不會缺一塊
        unit = layer("鍋子與火_完整")
        pf = unit[..., 3]
    else:
        pf = ((pot[..., 3] > 0.3) | (fire[..., 3] > 0.3)).astype(np.uint8)
        pf = cv2.morphologyEx(pf, cv2.MORPH_CLOSE, disk(18))
        pf = binary_fill_holes(pf).astype(np.float32)
        pf = np.clip(cv2.GaussianBlur(pf, (0, 0), 1.2) * 1.15, 0, 1)
        unit = np.dstack([rgb / 255 * pf[..., None], pf]).astype(np.float32)
        Image.fromarray(np.dstack([rgb, pf * 255]).astype(np.uint8)).save(os.path.join(out, "鍋子與火.png"))
    ys = np.where(pf.max(1) > 0.5)[0]
    POT_BOTTOM = float(ys.max())
    _yy = np.arange(H, dtype=np.float32)[:, None]
    # 越往上權重越大；鍋底那一截（火）幾乎不動
    pot_up = np.clip((640 - _yy) / 260, 0, 1) * (pot[..., 3] > 0.05)
    pot_up = cv2.GaussianBlur(pot_up.astype(np.float32), (0, 0), 6)
    # 湯面：鍋口那一帶的金黃色（只認顏色，鍋耳、鍋緣不跟著冒泡）
    r_, g_, b_ = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    soup = ((_yy < 520) & (pot[..., 3] > 0.05) & (r_ > 170) & (g_ > 130) & (r_ - b_ > 60)).astype(np.uint8)
    soup = cv2.morphologyEx(soup, cv2.MORPH_OPEN, disk(2))
    soup = cv2.GaussianBlur(soup.astype(np.float32), (0, 0), 4)
    Image.fromarray(base.astype(np.uint8)).save(os.path.join(out, "背景_乾淨_合成.png"))

# 動畫用背景：只拿掉角色（鍋子、火、蒸氣留著原地微動），補洞的糊邊永遠在角色身後
char_a = np.maximum.reduce([body[..., 3], sprout[..., 3], bang[..., 3]])
hole = cv2.dilate((char_a > 0.02).astype(np.uint8), disk(12)).astype(bool)
if not CLEAN:
    model = torch.jit.load(lama_path, map_location="cuda").eval()
    ph, pw = (8 - H % 8) % 8, (8 - W % 8) % 8
    u8 = rgb.astype(np.uint8)
    img_t = torch.from_numpy(np.pad(u8, ((0, ph), (0, pw), (0, 0)), mode="reflect")).permute(2, 0, 1)[None].float().cuda() / 255
    msk_t = torch.from_numpy(np.pad(hole, ((0, ph), (0, pw)))).float()[None, None].cuda()
    with torch.no_grad():
        res = model(img_t, msk_t)[0].permute(1, 2, 0).clamp(0, 1).cpu().numpy()[:H, :W] * 255
    base = rgb.copy()
    base[hole] = res[hole]
    Image.fromarray(base.astype(np.uint8)).save(os.path.join(out, "背景_只拿掉角色.png"))

yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def soft(a, grow, blur):
    m = cv2.dilate((a > 0.05).astype(np.uint8), disk(grow)).astype(np.float32)
    return cv2.GaussianBlur(m, (0, 0), blur)


steam_w, fire_w = soft(steam[..., 3], 24, 14), soft(fire[..., 3], 10, 6)


def affine(img, pivot, rot_deg, sx, sy, tx, ty):
    px, py = pivot
    c, s = math.cos(math.radians(rot_deg)), math.sin(math.radians(rot_deg))
    # 以 pivot 為中心：縮放 → 旋轉 → 平移
    m = np.array([[c * sx, -s * sy, 0], [s * sx, c * sy, 0]], np.float32)
    m[:, 2] = [px + tx - (m[0, 0] * px + m[0, 1] * py), py + ty - (m[1, 0] * px + m[1, 1] * py)]
    return cv2.warpAffine(img, m, (W, H), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))


def over(dst, src_premul):
    a = src_premul[..., 3:4]
    dst[...] = src_premul[..., :3] * 255 + dst * (1 - a)


frames = []
FOOT = (780.0, 1330.0)
STEM = (745.0, 700.0)
for i in range(N):
    t = i / N  # 0..1
    w = 2 * math.pi
    # --- 蒸氣往上翻、火閃（位移場，週期整除一輪）；蒸氣和火分開算，才不會互相拉扯
    sdx = steam_w * (5 * np.sin(yy / 38 + w * 2 * t) + 3 * np.sin(xx / 55 - w * 1 * t))
    sdy = steam_w * (6 * np.sin(xx / 47 + yy / 60 + w * 2 * t) + 4 * np.sin(yy / 30 + w * 3 * t))
    fdx = fire_w * (4 * np.sin(yy / 9 + w * 6 * t) + 2 * np.sin(xx / 13 + w * 8 * t))
    fdy = fire_w * (5 * np.sin(xx / 11 - w * 6 * t) + 3 * np.cos(yy / 7 + w * 10 * t))
    if not CLEAN:
        frame = cv2.remap(base, (xx + sdx + fdx).astype(np.float32), (yy + sdy + fdy).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
        # --- 鍋子：滾到一直抖（一輪 8 下，1.5 像素）
        rattle = 1.5 * math.sin(w * 8 * t)
        over(frame, affine(pot, (330, 600), 0.4 * math.sin(w * 8 * t + 1), 1, 1, rattle, -abs(rattle) * 0.6))
    else:
        frame = base.copy()
        # 鍋子＋火是同一層：原圖的火畫在鍋底前面，鍋底本來就不存在，所以鍋子不能離地。
        # 鍋底釘住，往上越高動得越多：左右抖、往上鼓（一輪 8 下），湯面再自己冒泡。
        beat = math.sin(w * 8 * t)
        kick = max(0.0, math.sin(w * 8 * t + 0.6)) ** 2
        pdx = pot_up * 2.2 * beat + soup * 2.5 * np.sin(xx / 21 + w * 6 * t)
        pdy = -pot_up * (POT_BOTTOM - yy) * 0.022 * kick + soup * 3.0 * np.sin(xx / 17 - w * 8 * t)
        ux = (xx - pdx + fdx).astype(np.float32)
        uy = (yy - pdy + fdy).astype(np.float32)
        over(frame, cv2.remap(unit, ux, uy, cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)))
        # 蒸氣：自己翻，再跟著鍋口鼓一下
        over(frame, cv2.remap(steam, (xx + sdx).astype(np.float32), (yy + sdy + 4 * kick).astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)))

    # --- 角色：一輪跑 4 步，每步彈一下、落地壓扁
    ph = (t * 4) % 1.0
    hop = abs(math.sin(math.pi * ph))  # 0 落地、1 最高
    lift = -14 * hop
    squash = 1 - hop  # 落地時 1
    sx, sy = 1 + 0.035 * squash ** 3, 1 - 0.04 * squash ** 3 + 0.015 * hop
    tilt = 2.2 * math.sin(w * 2 * t)
    b = affine(body, FOOT, tilt, sx, sy, 0, lift)
    # 尾巴根鬚甩：越往下甩越大
    tail_w = np.clip((yy - 1000) / 300, 0, 1) ** 1.5
    tdx = (tail_w * 10 * math.sin(w * 4 * t - 0.8)).astype(np.float32)
    b = cv2.remap(b, xx - tdx, yy, cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))

    # 芽跟著身體走，再晚半拍多擺一點
    sway = 6 * math.sin(w * 4 * t - 1.6)
    s1 = affine(sprout, STEM, sway, 1, 1, 0, 0)
    s1 = affine(s1, FOOT, tilt, sx, sy, 0, lift)

    # 驚嘆號：每步跳一下
    pop = 1 + 0.12 * max(0.0, math.sin(w * 4 * t))
    bg_ = affine(bang, (930, 600), 0, pop, pop, 0, lift * 0.6)

    over(frame, b)
    over(frame, s1)
    over(frame, bg_)
    frames.append(np.clip(frame, 0, 255).astype(np.uint8))

# 輸出：1008×1260（境界頁立繪框 336×420 pt 的 3 倍）
tag = "_乾淨背景" if CLEAN else ""
mp4 = os.path.join(out, f"築基_待機預覽{tag}.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
for _ in range(4):  # 重複 4 輪，影片 8 秒
    for f in frames:
        proc.stdin.write(f.tobytes())
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, f"築基_待機預覽{tag}_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-stream_loop", "0", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a",
                    "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
print("ok", mp4, gif)
