# 渡劫 v8（2026-12-12，多米：兩半改一大一小）：從 anim_dujie_妖怪鍋_v6_渡劫.py 複製，只換成 build_v8_halves_渡劫.py 切的那組（鍋子圖層_v8），其他動畫照 v6。
#   用法: python 工具/anim_dujie_v8_渡劫.py gemini分層 ../第二輪-修改後/5渡劫_煮字修.png . 妖怪鍋/鍋子圖層_v8
# 妖怪鍋 v6 渡劫（2026-12-12，多米：斷口加燒焦痕跡）：兩半鍋換成 build_v6_halves_渡劫.py 畫了燒焦斷口的那組（鍋子圖層_v6）。
#   動畫多兩樣：斷口的餘燼細線一明一暗（各段錯開，像炭火在呼吸）、斷口上三個點冒細黑煙縷往上飄。小閃電改從餘燼線冒。其他照 v5。
#   用法: python 工具/anim_dujie_妖怪鍋_v6_渡劫.py gemini分層 ../第二輪-修改後/5渡劫_煮字修.png . 妖怪鍋/鍋子圖層_v6
# 妖怪鍋 v5 渡劫（2026-12-12，照妖怪鍋定稿 11）：兩半鍋換成 build_v5_halves_渡劫.py 切的「完整定稿鍋劈兩半」（鍋蓋＝上顎一起劈開），閉嘴格換鍋蓋蓋下來那張；淚從鍋蓋上的眼尾噴。其他（人蔘精、雷、背景、後製特效、動法）跟 v4 一樣。
# 妖怪鍋 v4（2026-12-12 夜，多米第四輪回饋）：兩半是程式把同一張完整哭臉沿斷口切開貼上的（build_v4_halves.py），同一排牙真的被切斷；淚統一用原畫那種水彩淚。
# 妖怪鍋 v3（2026-12-12 晚，多米第三輪回饋）：兩半是同一張臉被劈開（鏡像同表情、各半張嘴），兩半哭嘴同步一開一合。
# 妖怪鍋 v2（make_v2_scripts.py 產生）：在上一輪妖怪鍋版上加鍋子的小動畫，輸出名加 _v2。
# 妖怪鍋版（2026-12-12，make_monster_scripts.py 產生）：只換鍋子圖層、輸出名加「_妖怪鍋」，其他照原腳本。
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
os.makedirs(os.path.join(out, "檢查格_v8"), exist_ok=True)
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
import sys as _sys
_sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "妖怪鍋成品", "工具"))
import monster_fx as mfx

# ===== 妖怪鍋 v2：鍋子的小動畫 =====
_cd = os.path.join("妖怪鍋", "鍋子圖層_v8閉嘴")  # 同一張完整臉的閉嘴格，用同樣的切法切開貼上；兩張只有嘴不同
pl_closed, pr_closed = gem(1, _cd), gem(2, _cd)
import json as _json
_v4 = _json.load(open(os.path.join(pdir, "v8_參數.json"), encoding="utf-8"))
_k = W / 1817.0  # 參數是 Gemini 圖層的 1817 寬座標，動畫是 1122 寬


def _mouth_mask(a, b):
    d = (np.abs(a - b).sum(-1) > 0.06).astype(np.uint8)
    d = cv2.dilate(cv2.morphologyEx(d, cv2.MORPH_OPEN, disk(1)), disk(6)).astype(np.float32)
    return np.clip(cv2.GaussianBlur(d, (0, 0), 3) * 1.5, 0, 1)[..., None]


MOUTH_L, MOUTH_R = _mouth_mask(pot_l, pl_closed), _mouth_mask(pot_r, pr_closed)
# 眼尾（淚從這裡噴）：鍋蓋張開、蓋下來時眼睛位置不同，各存一組
EYE_O = {s: tuple(v * _k for v in _v4["halves"][str(s + 1)]["eye_張嘴"]) for s in (0, 1)}
EYE_C = {s: tuple(v * _k for v in _v4["halves"][str(s + 1)]["eye_閉嘴"]) for s in (0, 1)}
print("眼尾", EYE_O, EYE_C)
SOBS = 3  # 一輪哭三聲


def sob(t, ph):
    # 0 = 嘴閉、1 = 嘴張最大；張的時間長、閉一下就又張
    # 開合只用一兩格換過去（第一版慢慢淡化，半開半閉時兩張嘴疊在一起像殘影）
    return mfx.smooth01((0.5 + 0.5 * math.cos(2 * math.pi * (SOBS * t + ph)) - 0.3) / 0.07)


def _jit(t, k, ph, amp):
    return amp * math.sin(2 * math.pi * k * t + ph)


def halves_v2(t, s):
    out = []
    for side, (p, pc, M, piv, ph, k) in enumerate(((pot_l, pl_closed, MOUTH_L, PL_C, 0.0, 17), (pot_r, pr_closed, MOUTH_R, PR_C, 0.0, 19))):
        o = sob(t, ph)
        lay = p * (1 - M * (1 - o)) + pc * M * (1 - o)
        sg = -1 if side == 0 else 1
        rot = sg * 3 * s + _jit(t, k, ph * 6, 2.2 * (0.35 + 0.65 * o))
        tx = sg * 12 * s + _jit(t, k + 2, ph * 6 + 1, 7 * (0.35 + 0.65 * o))
        ty = 5 * s + _jit(t, k - 3, ph * 6 + 2, 4 * (0.35 + 0.65 * o))
        out.append((lay, piv, rot, tx, ty, o, ph))
    return out


def _pt(p, piv, rot, tx, ty):
    c, sn = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    dx, dy = p[0] - piv[0], p[1] - piv[1]
    return piv[0] + c * dx - sn * dy + tx, piv[1] + sn * dx + c * dy + ty


def draw_sob_tears(f, t, halves):
    for side, (lay, piv, rot, tx, ty, o, ph) in enumerate(halves):
        sg = -1 if side == 0 else 1
        for n in range(SOBS * 3):  # 每哭一聲噴三顆
            t0 = (n // 3 - ph) / SOBS + (n % 3) * 0.035
            o0 = sob(t0, ph)  # 噴出去那一下鍋蓋在哪，淚就從那裡的眼尾出發
            eye = tuple(EYE_C[side][q] + (EYE_O[side][q] - EYE_C[side][q]) * o0 for q in (0, 1))
            u = (t - t0) % 1.0
            if u > 0.22:
                continue
            v = u / 0.22
            spd = 150 + 40 * (n % 3)
            # v5：眼睛在畫面外側邊邊，淚少往外、多往上噴，才不會一噴就出框
            vx, vy = sg * spd * (0.55 - 0.12 * (n % 3)), -190 + 40 * (n % 3)
            x, y = eye[0] + vx * v, eye[1] + vy * v + 260 * v * v
            mx, my = vx, vy + 520 * v
            a = (1 - v ** 2)
            X, Y = _pt((x, y), piv, rot, tx, ty)
            # 淚滴統一用原畫那種（奶白、灰藍陰影、深褐細描邊），跟臉上眼角那滴同一種
            mfx.teardrop_painted(f, X, Y, 30 - 6 * (n % 3), a, 1.0 + 0.35 * v, seed=side * 10 + n)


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


# ===================== 後製特效（2026-12-10） =====================
# 上面原本會動的東西都沒改，這節只加：雷雲漩渦轉、打雷時噴電火花、祭台光柱一陣一陣亮、紅果星芒。
# 全部用程式畫或拿背景圖層的像素去動，不另外生圖。所有週期都是一輪（3 秒）的整數倍，最後一格接第一格不會跳。
# 手機上立繪只有 336 寬，是原圖（1122 寬）的 0.3 倍，火花、星芒都畫得比全尺寸看起來該有的大。
fx_rng = np.random.default_rng(1210)


def bump(t, t0, half):
    """t0 前後 half 之內從 0 升到 1 再降回 0；跨一輪邊界也算得對"""
    d = (t - t0 + 0.5) % 1 - 0.5
    return math.cos(math.pi / 2 * d / half) ** 2 if abs(d) < half else 0.0


def paint(f, cx, cy, a, rgb):
    """把以 (cx, cy) 為中心的透明度小圖 a 用顏色 rgb 蓋上去，超出畫面的裁掉"""
    h, w_ = a.shape
    x0, y0 = int(round(cx)) - w_ // 2, int(round(cy)) - h // 2
    X0, Y0, X1, Y1 = max(x0, 0), max(y0, 0), min(x0 + w_, W), min(y0 + h, H)
    if X0 >= X1 or Y0 >= Y1:
        return
    aa = a[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0, None]
    f[Y0:Y1, X0:X1] = f[Y0:Y1, X0:X1] * (1 - aa) + np.asarray(rgb, np.float32) * aa


_blobs = {}


def blob(sigma):
    key = round(sigma * 4) / 4  # 火花大小會一直變，四捨五入到 0.25 重複用
    if key not in _blobs:
        r = int(key * 3) + 2
        py, px = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
        _blobs[key] = np.exp(-(px ** 2 + py ** 2) / (2 * key ** 2))
    return _blobs[key]


def star(arm, width, core):
    """四芒星（上下左右長、斜的短），柔邊；arm 是單邊長度"""
    r = int(arm) + 2
    py, px = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)

    def one(a, b, L, wd):
        k_ = np.clip(1 - np.abs(a) / L, 0, 1)
        return k_ ** 1.5 * np.exp(-(b / (wd * k_ + 0.8)) ** 2)

    d1, d2 = (px + py) / math.sqrt(2), (px - py) / math.sqrt(2)
    s = np.maximum.reduce([one(py, px, arm, width), one(px, py, arm, width),
                           one(d1, d2, arm * 0.42, width * 0.7), one(d2, d1, arm * 0.42, width * 0.7)])
    return np.clip(s + np.exp(-(px ** 2 + py ** 2) / (2 * core ** 2)), 0, 1)


# 1. 頭頂的雷雲漩渦：漩渦是扁的橢圓（中心 VX_C，半寬 VX_A、半高 VX_B），先把橢圓拉成正圓再轉。
#    越靠中心轉越多，到橢圓外圈（rho 0.75～1.3）轉的角度慢慢降到 0，外面的背景完全不動，所以沒有接縫。
#    一輪 3 秒轉不了一圈，用兩層錯開半輪交叉淡化：每層從 -VX_ROT/2 轉到 +VX_ROT/2，轉到頭時那層剛好淡到 0 再跳回去。
#    第 0 格、第 36 格只剩一層、角度 0，跟原背景一模一樣。雷是另一層，不跟著轉。
VX_C, VX_A, VX_B = (572.0, 100.0), 450.0, 150.0
VX_ROT = 9.0  # 每層一輪轉幾度（外圈的值，中心再多 60%）
VX_DIR = -1   # -1：畫面上逆時針轉；改 1 就順時針
VY1 = 330     # 漩渦影響到的最下面一列
_vx, _vy = (xx[:VY1] - VX_C[0]) / VX_A, (yy[:VY1] - VX_C[1]) / VX_B
vx_rho = np.sqrt(_vx ** 2 + _vy ** 2)
vx_th = np.arctan2(_vy, _vx)
_fall = np.clip((1.3 - vx_rho) / 0.55, 0, 1)
vx_gain = (_fall * _fall * (3 - 2 * _fall) * (1 + 0.6 * (1 - np.clip(vx_rho, 0, 1)))).astype(np.float32)
_bg_top = bg[:VY1 + 200].astype(np.float32)  # 往下多留一點，往外取樣時取得到


def vortex_layer(frac):
    a = VX_DIR * math.radians(VX_ROT) * (frac - 0.5) * vx_gain
    th = vx_th - a
    mx = VX_C[0] + np.cos(th) * vx_rho * VX_A
    my = VX_C[1] + np.sin(th) * vx_rho * VX_B
    return cv2.remap(_bg_top, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)


# 2. 小閃電：打雷那一下（STRIKES）從兩半鍋的裂口和祭台頂竄出幾道短閃電（多米說要閃電，第一版的紫色小點電火花拿掉了）。
#    裂口＝鍋子圖層裡發亮的黃白色那圈（左半鍋右邊、右半鍋左邊）；祭台頂那條金邊 y 約 1052。
#    畫法照畫裡原本的雷：白色細芯（主幹 3、分支 2 像素）＋淡紫內圈＋飽和紫色外圈光暈。
#    鋸齒折線、主幹 1 條＋分支 1～2 條，長 60～160 像素；每道只亮 2～4 格就換形狀或熄掉。形狀用固定亂數種子。
def _crack_pts(layer, keep):
    a = layer
    m = (a[..., 3] > 0.5) & (a[..., 0] > 0.85 * a[..., 3]) & (a[..., 1] > 0.6 * a[..., 3]) & (a[..., 2] < 0.6 * a[..., 3]) & keep
    ys, xs = np.where(m)
    return np.stack([xs, ys], 1).astype(np.float32)


# v6：火光邊拿掉了，小閃電從餘燼線冒
def _ember(d, i):
    return np.array(Image.open(os.path.join(d, f"ember_{i}.png")).convert("L").resize((W, H), Image.LANCZOS)).astype(np.float32) / 255


EM_O = [_ember(pdir, 1), _ember(pdir, 2)]
EM_C = [_ember(_cd, 1), _ember(_cd, 2)]
_pl_pts = np.stack(np.where(EM_O[0] > 0.5)[::-1], 1).astype(np.float32)
_pr_pts = np.stack(np.where(EM_O[1] > 0.5)[::-1], 1).astype(np.float32)
print("裂口亮點", len(_pl_pts), len(_pr_pts))
ALTAR_Y, ALTAR_X0, ALTAR_X1, ALTAR_MID = 1052.0, 380.0, 730.0, 556.0


def pot_point(p, side, s):
    """點跟著兩半鍋一起飄（跟上面 affine 的算法一樣）"""
    piv, rot, tx = (PL_C, -3 * s, -12 * s) if side < 0 else (PR_C, 3 * s, 12 * s)
    c, sn = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    dx, dy = p[0] - piv[0], p[1] - piv[1]
    return piv[0] + c * dx - sn * dy + tx, piv[1] + sn * dx + c * dy + 5 * s


ZAP_R = 190  # 每道小閃電畫在以起點為中心、邊長 2*ZAP_R 的小畫布上


def _zap_path(rng, x0, y0, ang, length, nseg):
    """鋸齒折線：每一節的方向在主方向左右亂偏，但不累積，所以會一路往同一邊竄"""
    pts, x, y = [(x0, y0)], x0, y0
    step = length / nseg
    for _ in range(nseg):
        a = ang + rng.normal(0, 0.6)
        x, y = x + math.cos(a) * step * rng.uniform(0.7, 1.3), y + math.sin(a) * step * rng.uniform(0.7, 1.3)
        pts.append((x, y))
    return pts


def make_zap(rng, ang, length):
    """一道小閃電（原點在畫布中心）：主幹 1 條＋1～2 條細分支。回傳 (白芯, 內圈淡紫, 外圈紫光暈) 三張透明度圖"""
    S = 4  # 先放大 4 倍畫再縮回來，線比較順
    size = 2 * ZAP_R
    core = np.zeros((size * S, size * S), np.uint8)
    thick = np.zeros_like(core)
    main = _zap_path(rng, ZAP_R, ZAP_R, ang, length, int(rng.integers(7, 11)))
    lines = [(main, 3, 13)]
    for _ in range(int(rng.integers(1, 3))):
        j = int(rng.integers(2, len(main) - 2))
        side = rng.choice([-1, 1])
        br = _zap_path(rng, *main[j], ang + side * rng.uniform(0.5, 1.0), length * rng.uniform(0.3, 0.5), int(rng.integers(3, 6)))
        lines.append((br, 2, 9))
    for pts, w_core, w_glow in lines:
        p = (np.array(pts) * S).astype(np.int32).reshape(-1, 1, 2)
        cv2.polylines(core, [p], False, 255, w_core * S, cv2.LINE_AA)
        cv2.polylines(thick, [p], False, 255, w_glow * S, cv2.LINE_AA)
    core = cv2.resize(core, (size, size), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    thick = cv2.resize(thick, (size, size), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    inner = np.clip(cv2.GaussianBlur(thick, (0, 0), 2.5) * 1.6, 0, 1)
    outer = np.clip(cv2.GaussianBlur(thick, (0, 0), 7) * 2.2, 0, 1)
    return np.clip(core * 1.3, 0, 1), inner, outer


# 每下雷：三個地方（左半鍋、右半鍋、祭台）各 3～4 道，每道在同一個起點閃 2～3 次、每次換形狀，一次只亮 2～4 格
zaps = []
zap_rng = np.random.default_rng(1211)


def _zap_origin(src):
    if src == "A":
        x0_ = zap_rng.uniform(ALTAR_X0, ALTAR_X1)
        return (x0_, ALTAR_Y + zap_rng.uniform(-6, 4)), -math.pi / 2 + (x0_ - ALTAR_MID) / 175 * 0.8
    pts, piv = (_pl_pts, PL_C) if src == "L" else (_pr_pts, PR_C)
    p0 = tuple(pts[zap_rng.integers(len(pts))])
    dx, dy = p0[0] - piv[0], p0[1] - piv[1]
    n = math.hypot(dx, dy)
    return p0, math.atan2(dy / n - 0.7, dx / n)  # 往外，再往上偏


for s0 in STRIKES:
    f_strike = int(math.ceil(s0 * N))
    for src in ("L", "R", "A"):
        for _ in range(int(zap_rng.integers(3, 5))):
            p0, base = _zap_origin(src)
            fcur = f_strike + int(zap_rng.integers(0, 3))
            for _ in range(int(zap_rng.integers(2, 4))):
                dur = int(zap_rng.integers(2, 5))
                ang_ = base + zap_rng.uniform(-0.5, 0.5)
                zaps.append(dict(src=src, p=p0, f0=fcur % N, dur=dur, img=make_zap(zap_rng, ang_, zap_rng.uniform(60, 160))))
                fcur += dur + int(zap_rng.integers(0, 3))
# 平常：裂口偶爾冒一條很小的電弧（一輪 3 條，每條亮 2 格），挑沒打雷、紅果沒閃的時候
for f_idle, src in ((4, "R"), (40, "L"), (63, "R")):
    p0, base = _zap_origin(src)
    zaps.append(dict(src=src, p=p0, f0=f_idle, dur=2, img=make_zap(zap_rng, base + zap_rng.uniform(-0.4, 0.4), zap_rng.uniform(35, 55)), idle=True))
print("小閃電", len(zaps))
ZAP_CORE, ZAP_INNER, ZAP_OUTER = (255, 255, 255), (215, 175, 255), (120, 40, 230)


# ===== v6：斷口餘燼一明一暗、冒細黑煙縷 =====
# 餘燼：各段的明暗錯開（雜訊相位），一輪亮暗兩次；打雷那下全部再亮一截
_pr = np.random.default_rng(4242)
_ph_small = _pr.random((H // 60 + 3, W // 60 + 3)).astype(np.float32)
EMB_PH = (cv2.resize(_ph_small, ((W // 60 + 3) * 60, (H // 60 + 3) * 60), interpolation=cv2.INTER_CUBIC)[:H, :W] * 2 * math.pi * 1.6).astype(np.float32)
SMK_O = {s: [tuple(v * _k for v in p) for p in _v4["halves"][str(s + 1)]["smoke_張嘴"]] for s in (0, 1)}
SMK_C = {s: [tuple(v * _k for v in p) for p in _v4["halves"][str(s + 1)]["smoke_閉嘴"]] for s in (0, 1)}
print("冒煙點", SMK_O)


def draw_embers(f, t, k, HV):
    for side, (lay, piv, rot, tx, ty, o, ph) in enumerate(HV):
        Mk = (MOUTH_L if side == 0 else MOUTH_R)[..., 0]
        em = EM_O[side] * (1 - Mk * (1 - o)) + EM_C[side] * Mk * (1 - o)
        br = 0.3 + 0.7 * (0.5 + 0.5 * np.sin(2 * math.pi * 2 * t + EMB_PH))
        br = np.clip(br + 0.5 * k, 0, 1.3)
        g = affine((em * br).astype(np.float32), piv, rot, tx, ty)
        halo = cv2.GaussianBlur(g, (0, 0), 8) * 2.0
        f[...] = f + (255 - f) * np.clip(halo * 0.85, 0, 1)[..., None] * np.array([1.0, 0.42, 0.10], np.float32)
        c = np.clip(g * 1.1, 0, 1)[..., None] * 0.85
        f[...] = f * (1 - c) + np.array([255, 120, 35], np.float32) * c
        hot = np.clip((g - 0.6) / 0.4, 0, 1)[..., None] * 0.7
        f[...] = f * (1 - hot) + np.array([255, 215, 120], np.float32) * hot


SMK_E, SMK_L = 0.55, 0.45   # 一縷煙：前 0.55 輪在冒，每一截煙活 0.45 輪；一輪結束時整縷剛好散光，接頭無縫


def _smoke_strand(canvas, ox, oy, u, sg, seed):
    """一縷煙畫在 canvas（局部小畫布）上，(ox, oy) 是冒煙點在小畫布的位置"""
    rs = np.random.default_rng(seed)
    sph, amp, drift, rise = rs.uniform(0, 2 * math.pi), rs.uniform(14, 26), rs.uniform(25, 55), rs.uniform(560, 700)
    t0, t1 = max(0.0, u - SMK_L), min(u, SMK_E)
    if t1 <= t0:
        return
    taus = np.linspace(t0, t1, 30)
    pts = []
    for tau in taus:
        age = u - tau
        x = ox + sg * drift * age + amp * min(1.0, age * 5) * math.sin(2 * math.pi * (2.2 * age - 1.3 * tau) + sph)
        y = oy - rise * age ** 0.85
        pts.append((x, y, age))
    for (x0, y0, a0), (x1, y1, a1) in zip(pts[:-1], pts[1:]):
        age = 0.5 * (a0 + a1)
        r = age / SMK_L
        wd = int(round(6 + 24 * r))
        al = 0.9 * (1 - r) ** 1.2 * min(1.0, age / 0.03)
        cv2.line(canvas, (int(round(x0 * 2)), int(round(y0 * 2))), (int(round(x1 * 2)), int(round(y1 * 2))), float(al), wd * 2, cv2.LINE_AA)


SMK_BOX = (260, 420, 60)  # 小畫布：冒煙點左右各 260、往上 420、往下 60


def draw_smoke(f, t, HV):
    bw, bu, bd = SMK_BOX
    for side, (lay, piv, rot, tx, ty, o, ph) in enumerate(HV):
        sg = -1 if side == 0 else 1
        for j in range(3):
            p = tuple(SMK_C[side][j][q] + (SMK_O[side][j][q] - SMK_C[side][j][q]) * o for q in (0, 1))
            X, Y = _pt(p, piv, rot, tx, ty)
            canvas = np.zeros(((bu + bd) * 2, bw * 4), np.float32)
            for n in range(2):  # 每個點兩縷，錯開半輪，一直有煙
                u = (t + n * 0.5 + j * 0.31 + side * 0.17) % 1.0
                _smoke_strand(canvas, bw, bu, u, sg, seed=900 + side * 100 + j * 10 + n)
            canvas = cv2.resize(canvas, (bw * 2, bu + bd), interpolation=cv2.INTER_AREA)
            x0, y0 = int(round(X)) - bw, int(round(Y)) - bu
            X0, Y0, X1, Y1 = max(x0, 0), max(y0, 0), min(x0 + 2 * bw, W), min(y0 + bu + bd, H)
            if X0 >= X1 or Y0 >= Y1:
                continue
            cv = canvas[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]
            soft = np.clip(cv2.GaussianBlur(cv, (0, 0), 6) * 0.6, 0, 1)[..., None]
            core = np.clip(cv2.GaussianBlur(cv, (0, 0), 1.8), 0, 1)[..., None] * 0.85
            d = f[Y0:Y1, X0:X1]
            d[...] = d * (1 - soft) + np.array([80, 68, 78], np.float32) * soft
            d[...] = d * (1 - core) + np.array([30, 24, 28], np.float32) * core


# 3. 祭台光柱：雷圖層裡那道直的光（x 約 545～578），外面加一圈暖白光；祭台頂再泛一團金光。
#    跟打雷對拍：一輪亮兩次（最亮對準兩下雷），打雷那下再多亮一截，中間退回原本的樣子。
_band = ((xx > 538) & (xx < 586)).astype(np.float32)
_col = np.clip((bolt[..., 3] - 0.5) / 0.5, 0, 1) * _band * (yy < ALTAR_Y + 10)
col_glow = (0.85 * cv2.GaussianBlur(_col, (0, 0), 9) / max(cv2.GaussianBlur(_col, (0, 0), 9).max(), 1e-3)
            + 0.7 * cv2.GaussianBlur(_col, (0, 0), 26) / max(cv2.GaussianBlur(_col, (0, 0), 26).max(), 1e-3)).astype(np.float32)
col_glow = np.clip(col_glow, 0, 1)[..., None]
COL_WARM = np.array([1.0, 0.93, 0.78], np.float32)
_ay, _ax = np.mgrid[-90:91, -280:281].astype(np.float32)
altar_glow = np.exp(-((_ax / 190) ** 2 + (_ay / 45) ** 2)).astype(np.float32)


def column_pulse(t, k):
    slow = 0.5 + 0.5 * math.cos(2 * math.pi * 2 * (t - STRIKES[0]))
    return 0.55 * slow + 0.7 * k


# 4. 紅果星芒（六境共用）：前面那顆紅果原本的白色高光上出一個白星芒，跟著芽擺、跟著整個人浮。
#    最上面那顆後面剛好是白色光柱，星芒的直芒會被吃掉，改挑前面那顆（四周是紅果和葉子，白芒看得清楚）。
#    座標是第 0 格量的 (565, 255)，第 0 格芽已經偏了一點，換回不擺時的位置。
_b0 = (565.0, 255.0)
_sa0 = math.radians(3 * math.sin(-0.9))
_c0, _s0 = math.cos(-_sa0), math.sin(-_sa0)
BERRY = (STEM[0] + _c0 * (_b0[0] - STEM[0]) - _s0 * (_b0[1] - STEM[1]),
         STEM[1] + _s0 * (_b0[0] - STEM[0]) + _c0 * (_b0[1] - STEM[1]))
FX_BERRY_T = 32 / N  # 兩下雷中間的空檔


def fx_vortex(f, t):
    """漩渦：兩層錯開半輪交叉淡化，在角色、雷疊上去之前畫"""
    wa = math.sin(math.pi * t) ** 2
    la, lb = vortex_layer(t % 1), vortex_layer((t + 0.5) % 1)
    f[:VY1] = la * wa + lb * (1 - wa)


def fx_front(f, t, k, char_a, fy, sa):
    """光柱、火花、紅果星芒，所有東西疊完再畫"""
    # 光柱：角色擋住的地方不亮（雷在角色前面那幾段照亮）
    cp = column_pulse(t, k)
    vis = (1 - char_a * (1 - front_w[..., 0]))[..., None]
    f[...] = f + (255 - f) * np.clip(col_glow * vis * cp, 0, 1) * COL_WARM
    paint(f, ALTAR_MID, ALTAR_Y - 6, altar_glow * min(0.7, 0.6 * cp), (255, 185, 60))
    # 小閃電：只在亮的那幾格畫，第一格最亮，之後略暗；鍋上的跟著兩半鍋一起飄
    s = 0.5 - 0.5 * math.cos(2 * math.pi * t)
    fi = int(round(t * N)) % N
    for z in zaps:
        age = (fi - z["f0"]) % N
        if age >= z["dur"]:
            continue
        x0_, y0_ = pot_point(z["p"], -1 if z["src"] == "L" else 1, s) if z["src"] != "A" else z["p"]
        a = (1.0 if age == 0 else 0.8) * (0.75 if z.get("idle") else 1.0)
        core, inner, outer = z["img"]
        paint(f, x0_, y0_, outer * (0.85 * a), ZAP_OUTER)
        paint(f, x0_, y0_, inner * (0.9 * a), ZAP_INNER)
        paint(f, x0_, y0_, core * a, ZAP_CORE)
    # 紅果星芒
    e = bump(t, FX_BERRY_T, 0.08)
    if e > 0:
        c, sn = math.cos(sa), math.sin(sa)
        rx, ry = BERRY[0] - STEM[0], BERRY[1] - STEM[1]
        px, py = STEM[0] + c * rx - sn * ry, STEM[1] + sn * rx + c * ry + fy
        paint(f, px, py, blob(19.0) * (0.6 * e), (255, 240, 235))
        paint(f, px, py, star(100 * (0.45 + 0.55 * e), 9, 9) * e, (255, 255, 255))


def frame_at(i):
    t, w = i / N, 2 * math.pi
    f = bg.copy()
    fx_vortex(f, t)  # 後製特效
    k = strike(t)
    # 雷：平常暗一點、細細閃，打雷那下全亮
    shimmer = 0.5 + 0.5 * np.sin(xx / 90 + yy / 140 + w * 6 * t)
    # 原圖的雷是整張最亮的東西：平常就接近全亮，外面一圈光暈，打雷那下光暈加大
    bolt_a = (0.82 + 0.18 * shimmer)[..., None]
    b = np.clip(bolt * bolt_a, 0, 1)
    halo = cv2.GaussianBlur(b[..., 3], (0, 0), 7) * (0.55 + 0.6 * k)
    f[...] = f + (255 - f) * np.clip(halo * (1 - front_w[..., 0]), 0, 1)[..., None] * np.array([0.85, 0.75, 1.0], np.float32)
    over(f, b * (1 - front_w))
    # 浮石各自懸著上下浮、慢慢轉；大塊的動得慢
    for r in rocks:
        amp = 5 if r["big"] else 7
        img = affine(r["img"], r["c"], r["sgn"] * (6 if r["big"] else 15) * math.sin(w * t + r["ph"]), 0,
                     amp * math.sin(w * t + r["ph"] + 1), (r["box"][2] - r["box"][0], r["box"][3] - r["box"][1]))
        over_at(f, img, r["box"])
    # 裂成兩半的鍋（v5 改畫在浮石上面，鍋變大後浮石會蓋到鍋蓋）：往左右慢慢飄開再回來
    s = 0.5 - 0.5 * math.cos(w * t)
    HV = halves_v2(t, s)
    for lay, piv, rot, tx, ty, o, ph in HV:
        over(f, affine(lay, piv, rot, tx, ty))
    draw_embers(f, t, k, HV)
    draw_sob_tears(f, t, HV)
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
    draw_smoke(f, t, HV)  # v6：煙縷畫在人蔘精前面，鍋蓋頂冒的煙會飄過根鬚，畫在後面會被擋掉
    # 裂紋：平常微微亮，打雷那下最亮
    cr = remap(crack, mx, my) * (0.15 + 0.12 * math.sin(w * 2 * t) + 0.55 * k)
    f[...] = f + (255 - f) * cr[..., None] * np.array([1.0, 0.9, 0.55], np.float32)
    f[...] = f + (255 - f) * np.clip(halo * front_w[..., 0] * (char[..., 3] > 0.05), 0, 1)[..., None] * np.array([0.95, 0.85, 0.7], np.float32)
    over(f, b * front_w)
    # 打雷那下整個畫面閃一下
    f[...] = f + (255 - f) * 0.16 * k
    fx_front(f, t, k, c[..., 3], fy, sa)  # 後製特效
    return np.clip(f, 0, 255).astype(np.uint8)


# 特效檢查格：第 0 格、第一下雷的小閃電（13、15）、漩渦兩層各半（18）、紅果閃（32）、第二下雷的小閃電（47、49）
CHECK = (0, 13, 15, 18, 32, 47, 49)
if os.environ.get("V4_CHECK"):  # 調整用：指定要出哪幾格檢查格
    CHECK = tuple(int(x) for x in os.environ["V4_CHECK"].split(","))
SHEET = (13, 15, 47, 49)  # 手機四格放打雷那幾格


def save_checks(get):
    smalls = []
    for i in CHECK:
        fr = get(i)
        Image.fromarray(fr).save(os.path.join(out, "檢查格_v8", f"特效_第{i:02d}格.png"))
        if i in SHEET:
            smalls.append(Image.fromarray(fr).resize((336, 420), Image.LANCZOS))
    # 手機大小的四格總覽（兩下雷各兩格）
    sheet = Image.new("RGB", (336 * 4 + 30, 420), (255, 255, 255))
    for k_, im in enumerate(smalls):
        sheet.paste(im, (k_ * 346, 0))
    sheet.save(os.path.join(out, "檢查格_v8", "特效_手機大小四格.png"))
    # 接縫檢查：一輪最後一格之後的那格要跟第 0 格一樣
    diff = np.abs(get(N).astype(int) - get(0).astype(int)).max()
    print("第 N 格跟第 0 格最大差", diff)


if sys.argv[-1] == "--check":  # 只出檢查格，不出影片（調特效用）
    save_checks(frame_at)
    raise SystemExit(0)

mp4 = os.path.join(out, "渡劫_待機預覽_v8.mp4")
proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                         "-vf", "scale=1008:1260:flags=lanczos", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", mp4], stdin=subprocess.PIPE)
frames = []
for i in range(N):
    fr = frame_at(i)
    frames.append(fr.tobytes())


def stored(i):  # 第 N 格另外算一次，拿來比接縫
    return frame_at(N) if i == N else np.frombuffer(frames[i], np.uint8).reshape(H, W, 3)


save_checks(stored)
for _ in range(3):  # 一輪 3 秒，重複 3 輪
    for b_ in frames:
        proc.stdin.write(b_)
proc.stdin.close()
if proc.wait() != 0:
    raise SystemExit("ffmpeg 失敗")
gif = os.path.join(out, "渡劫_待機預覽_v8_336x420.gif")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", mp4, "-t", str(LOOP),
                    "-vf", "fps=24,scale=336:420:flags=lanczos,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a", "-loop", "0", gif])
if r.returncode != 0:
    raise SystemExit("gif 失敗")
# 前後對照：左 v6、右 v8，手機大小
old_gif = os.path.join(out, "渡劫_待機預覽_v6_336x420.gif")
if os.path.exists(old_gif):
    r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", old_gif, "-i", gif, "-filter_complex",
                        "[0:v][1:v]hstack=inputs=2,split[a][b];[a]palettegen=max_colors=200[p];[b][p]paletteuse=dither=sierra2_4a",
                        "-loop", "0", os.path.join(out, "渡劫_前後對照_v6_v8_336x420.gif")])
    if r.returncode != 0:
        raise SystemExit("前後對照 gif 失敗")
print("ok")
