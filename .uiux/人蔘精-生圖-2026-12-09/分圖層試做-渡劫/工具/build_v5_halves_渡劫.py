"""v5 渡劫（2026-12-12，照妖怪鍋定稿 11「劈成兩半哭嚎」重做兩半鍋）。
做法：Gemini 先畫一顆完整、沒裂開、哭嚎張嘴的定稿妖怪鍋（鍋蓋＝上顎抬起、＞＜眼噴淚、粗眉、上下兩排牙、
鍋身「煮」紙、環耳、三隻短腳、提把），再畫同一顆的閉嘴格（只有鍋蓋往下蓋，鍋身逐像素對齊）。
程式沿正中間一條鋸齒斷口（提把中間、兩眼中間、嘴正中、「煮」紙正中）把整顆鍋劈成兩半，
鍋蓋也一起劈開；斷口外貼上原畫兩半鍋的焦黑火光邊（從 gemini分層_鍋子 的斷口那條帶子逐列搬過來），
兩半各自往外傾斜，放在祭台左右下角。

在 分圖層試做-渡劫/ 底下跑：PYTHONIOENCODING=utf-8 python 工具/build_v5_halves_渡劫.py
輸入：
  妖怪鍋/v5_完整鍋_1/layer_0.png     Gemini 完整鍋（張嘴，1817x2272 白底）
  妖怪鍋/v5_閉嘴_1/layer_0.png       同一顆的閉嘴格
  gemini分層_鍋子/layer_1.png、layer_2.png   原畫兩半鍋（只拿斷口外的焦黑火光邊）
輸出（都是 1817x2272，跟動畫用的圖層同一組座標）：
  妖怪鍋/鍋子圖層_v5/layer_1.png、layer_2.png、fire_1.png、fire_2.png、v5_參數.json   張嘴
  妖怪鍋/鍋子圖層_v5閉嘴/layer_1.png、layer_2.png                                    閉嘴
  妖怪鍋/v5_檢查/拼回檢查.png、兩半原尺寸.png
"""
import os, json, math
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
P = lambda *a: os.path.join(HERE, "..", *a)
OUT_O, OUT_C, CHK = P("妖怪鍋", "鍋子圖層_v5"), P("妖怪鍋", "鍋子圖層_v5閉嘴"), P("妖怪鍋", "v5_檢查")
for d in (OUT_O, OUT_C, CHK):
    os.makedirs(d, exist_ok=True)

LW, LH = 1817, 2272            # 圖層座標（動畫會縮成 1122x1402）
K = LW / 1122.0                # 畫面 1 像素 = 圖層 K 像素


def rgb(p):
    return np.array(Image.open(p).convert("RGB")).astype(np.float32) / 255


def rgba(p):
    return np.array(Image.open(p).convert("RGBA")).astype(np.float32) / 255


img_o = rgb(P("妖怪鍋", "v5_完整鍋_1", "layer_0.png"))
img_c = rgb(P("妖怪鍋", "v5_閉嘴_1", "layer_0.png"))
IH, IW = img_o.shape[:2]
yy, xx = np.mgrid[0:IH, 0:IW].astype(np.float32)

# ---------- 完整鍋的量測（Gemini 圖座標）----------
CX = 907.5          # 鍋身左右對稱中線（1300、1500、1700 三列左右邊界中點都是 907～907.5）
TOP = {"張嘴": 204, "閉嘴": 414}   # 提把頂（閉嘴時鍋蓋往下 210）
LID_H = 446         # 提把頂到鍋蓋下緣（上排牙根）
RIM_Y = 1000        # 鍋口上緣附近，這以下是鍋身（兩張逐像素一樣）
BOT = 2089          # 腳底
POT_W = 1524        # 含環耳的寬
EYE = {"張嘴": {1: (590.0, 560.0), 2: (1225.0, 560.0)}}   # 眼尾（淚從這裡噴）
EYE["閉嘴"] = {k: (x, y + 210) for k, (x, y) in EYE["張嘴"].items()}

# 閉嘴格的鍋身用張嘴格（兩張只差鍋蓋與嘴；鍋身量過只差 0.5 像素，換格時不閃）
wb = np.clip((yy - 1100) / 30, 0, 1)[..., None]
img_c = img_c * (1 - wb) + img_o * wb


def pot_alpha(img):
    """白底從四角灌水，加上提把孔、兩個環耳孔，剩下的是鍋"""
    w = (img.min(-1) > 0.86).astype(np.uint8)
    ff = np.zeros((IH + 2, IW + 2), np.uint8)
    fill = w.copy()
    for sx, sy in ((0, 0), (IW - 1, 0), (0, IH - 1), (IW - 1, IH - 1)):
        if fill[sy, sx] == 1:
            cv2.floodFill(fill, ff, (sx, sy), 2)
    bgm = (fill == 2)
    n, lab, st, _ = cv2.connectedComponentsWithStats((img.min(-1) > 0.86).astype(np.uint8))
    for k in range(1, n):
        x, y, w_, h_, area = st[k]
        if area > 5000 and h_ < 120:                                    # 提把孔
            bgm |= lab == k
        if 300 < area < 900 and 1190 < y < 1270 and (x < 320 or x > 1480):  # 環耳孔
            bgm |= lab == k
    m = (~bgm).astype(np.uint8)
    m = cv2.erode(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))  # 收掉白邊
    return cv2.GaussianBlur(m.astype(np.float32), (0, 0), 0.8)


# ---------- 斷口：正中間一條鋸齒線 ----------
# 鍋蓋那段跟著鍋蓋走（相對提把頂），鍋身那段固定（絕對座標），中間嘴那段直接連起來
LID_KN = [(0, 0), (60, 0), (120, -34), (185, 38), (250, -42), (320, 34), (390, -36), (446, 12)]
BODY_KN = [(RIM_Y, 16), (1090, -46), (1190, 50), (1290, -40), (1390, 46), (1480, -36), (1580, 50),
           (1690, -44), (1800, 40), (1910, -34), (2010, 24), (2120, 0)]


def crack_x(state):
    t = TOP[state]
    ky = [t + a for a, _ in LID_KN] + [t + LID_H + (RIM_Y - t - LID_H) * 0.5] + [a for a, _ in BODY_KN]
    kx = [b for _, b in LID_KN] + [-22] + [b for _, b in BODY_KN]
    ys = np.arange(IH, dtype=np.float32)
    return CX + np.interp(ys, ky, kx).astype(np.float32)


# ---------- 原畫的焦黑火光邊（斷口外那條帶子）----------
# 斷口線照 v4（build_v4_halves.py）描的火光邊內緣。每一列從斷口往外取 STRIP_W 像素，左半鍋往右、右半鍋往左（左右翻成同方向）。
OLD_CUT = {
    1: [(352, 1700), (366, 1860), (378, 1895), (377, 1925), (392, 1955), (400, 1980), (404, 2000), (396, 2030),
        (399, 2060), (383, 2090), (358, 2118), (342, 2150), (322, 2190), (300, 2272)],
    2: [(1560, 1700), (1540, 1850), (1508, 1880), (1500, 1905), (1505, 1930), (1500, 1955), (1490, 1975), (1472, 2000),
        (1462, 2030), (1447, 2060), (1432, 2080), (1420, 2100), (1412, 2125), (1402, 2155), (1398, 2190), (1395, 2272)],
}
IN_W, STRIP_W = 6, 72   # 往鍋身內取 6（原畫斷口內緣那圈焦黑），往外 72（再寬會變成一大塊碎鐵蓋住臉）


def old_strip(side, y0, y1):
    L = rgba(P("gemini分層_鍋子", f"layer_{side}.png"))
    pts = np.array(OLD_CUT[side], np.float32)
    rows = []
    for y in range(y0, y1):
        cx = float(np.interp(y, pts[:, 1], pts[:, 0]))
        if side == 1:
            xs = cx - IN_W + np.arange(IN_W + STRIP_W)
        else:
            xs = cx + IN_W - np.arange(IN_W + STRIP_W)
        mx = xs.astype(np.float32)[None, :]
        my = np.full_like(mx, y)
        rows.append(cv2.remap(L, mx, my, cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))[0])
    return np.stack(rows)


# 上段（鍋蓋、嘴）用右半鍋的帶子、下段（鍋身）用左半鍋的帶子
STRIP_TOP, STRIP_BOT = old_strip(2, 1850, 2200), old_strip(1, 1860, 2210)


# ---------- 兩半的位置（圖層座標）----------
WP = 420.0            # 整顆鍋（含環耳）在畫面上的寬，畫面像素
S = WP * K / POT_W    # Gemini 圖 → 圖層的縮放
TILT = 16.0           # 兩半往外倒的角度（左半逆時針、右半順時針）
EDGE_OUT, EDGE_BOT = 6.0, 1416.0   # 畫面座標：左半最左邊、兩半最下面（腳可以稍微出框）


def make_M(side):
    ang = TILT if side == 1 else -TILT
    R = cv2.getRotationMatrix2D((CX, 1150.0), ang, S)
    return R


def half_mask(side, state):
    cx = crack_x(state)[:, None]
    m = (xx < cx) if side == 1 else (xx >= cx)
    return cv2.GaussianBlur(m.astype(np.float32), (0, 0), 0.7)


def fire_layer(side, state, alpha):
    """把原畫火光邊逐列搬到新斷口外。斷口在 Gemini 圖座標，帶子是圖層座標，先縮成 Gemini 圖的比例。"""
    cx = crack_x(state)
    t = TOP[state]
    out = np.zeros((IH, IW, 4), np.float32)
    sw = int(round((IN_W + STRIP_W) / S))
    inw = IN_W / S
    st_top = cv2.resize(STRIP_TOP, (sw, int(round((RIM_Y - t) / 1.0))), interpolation=cv2.INTER_LINEAR)
    st_bot = cv2.resize(STRIP_BOT, (sw, BOT + 30 - RIM_Y), interpolation=cv2.INTER_LINEAR)
    strip = np.concatenate([st_top, st_bot], 0)   # 第 0 列對齊提把頂
    # 只在斷口那裡鍋有東西的列才有火光邊（提把孔那幾列沒有）
    a_at = np.array([alpha[y, int(np.clip(cx[y] + (-6 if side == 1 else 6), 0, IW - 1))] for y in range(IH)], np.float32)
    a_at = np.convolve(a_at, np.ones(15) / 15, "same")
    for y in range(t, min(IH, t + strip.shape[0])):
        row = strip[y - t] * a_at[y]
        if side == 1:
            x0 = int(round(cx[y] - inw))
            seg = row
        else:
            x0 = int(round(cx[y] + inw)) - sw + 1
            seg = row[::-1]
        a, b = max(0, x0), min(IW, x0 + sw)
        if a < b:
            out[y, a:b] = seg[a - x0:b - x0]
    return out


# 鍋身鐵色對到原畫兩半鍋（偏紫灰、被雷照）：只移暗的鐵，牙、紙、淚、高光不動
def iron_mean(img, m):
    sel = (m > 0.5) & (img.max(-1) < 0.5) & (img.max(-1) - img.min(-1) < 0.16)
    return img[sel].mean(0)


_old = rgba(P("gemini分層_鍋子", "layer_1.png"))
_oun = _old[..., :3] / np.maximum(_old[..., 3:4], 1e-3)
MH = iron_mean(_oun, _old[..., 3] * (np.mgrid[0:LH, 0:LW][1] < 320))
alpha_o = pot_alpha(img_o)
MF = iron_mean(img_o, alpha_o)
print("鐵色 原畫", MH.round(3), "新鍋", MF.round(3))


def tone(x):
    shift = (MH - MF) * 0.8
    lum = x.mean(-1, keepdims=True)
    k = np.clip((0.6 - lum) / 0.3, 0, 1)
    out = x + shift * k
    g = out.mean(-1, keepdims=True)
    sat = np.clip((out.max(-1, keepdims=True) - out.min(-1, keepdims=True) - 0.12) / 0.15, 0, 1)
    out = g + (out - g) * (1 + 0.25 * sat)
    return np.clip(out, 0, 1)


def warp(img, M):
    return cv2.warpAffine(img, M, (LW, LH), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_CONSTANT, borderValue=0)


# 先算一次位置：轉好以後把左半貼到畫面左下角、右半貼右下角
def place(side, M, alpha):
    m = half_mask(side, "張嘴") * alpha
    w = warp(m, M)
    ys, xs = np.where(w > 0.5)
    if side == 1:
        dx = EDGE_OUT * K - xs.min()
    else:
        dx = (1122 - EDGE_OUT) * K - xs.max()
    dy = EDGE_BOT * K - ys.max()
    M = M.copy()
    M[:, 2] += (dx, dy)
    return M


params = {"S": S, "TILT": TILT, "WP": WP, "CX": CX, "halves": {}}
layers, body_only = {}, {}
alpha_c = pot_alpha(img_c)
for side in (1, 2):
    M = place(side, make_M(side), alpha_o)
    params["halves"][str(side)] = {"M": M.tolist()}
    for state, img, alpha, dst in (("張嘴", img_o, alpha_o, OUT_O), ("閉嘴", img_c, alpha_c, OUT_C)):
        hm = half_mask(side, state)
        a = alpha * hm
        col = tone(img)
        # 斷口內緣烤焦：離斷口 0～14 像素壓暗帶暖色
        cxv = crack_x(state)[:, None]
        dist = np.abs(xx - cxv)
        char = np.clip(1 - dist / 14.0, 0, 1)[..., None]
        col = col * (1 - 0.5 * char) + np.array([0.6, 0.25, 0.05], np.float32) * 0.3 * char
        pot = np.dstack([col, a])
        fire = fire_layer(side, state, alpha)
        # 火光邊疊在鍋上（直的 alpha 合成）
        fa = fire[..., 3:4]
        out_a = fa + a[..., None] * (1 - fa)
        out_c = (fire[..., :3] * fa + col * a[..., None] * (1 - fa)) / np.maximum(out_a, 1e-4)
        full = np.dstack([out_c, out_a])
        Lw = warp(full, M)
        Lw[..., 3] = np.clip(Lw[..., 3], 0, 1)
        Lw[..., :3] = np.clip(Lw[..., :3], 0, 1)
        layers[(side, state)] = Lw
        body_only[(side, state)] = pot
        Image.fromarray((Lw * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(dst, f"layer_{side}.png"))
        if state == "張嘴":
            fw = warp(fire, M)
            Image.fromarray((np.clip(fw, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT_O, f"fire_{side}.png"))
        e = M @ np.array([*EYE[state][side], 1.0])
        params["halves"][str(side)]["eye_" + state] = e.tolist()
    print(f"半鍋 {side}: 眼尾 {params['halves'][str(side)]['eye_張嘴']}")
json.dump(params, open(os.path.join(OUT_O, "v5_參數.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# ---------- 拼回檢查：兩半（只拿鍋，不拿火光邊）移回原位，要是一張完整的臉 ----------
panels = []
for state in ("張嘴", "閉嘴"):
    canvas = np.ones((IH, IW, 3), np.float32) * 0.93
    for side in (1, 2):
        Pp = body_only[(side, state)]
        canvas = Pp[..., :3] * Pp[..., 3:4] + canvas * (1 - Pp[..., 3:4])
    panels.append(canvas)
# 第三格：兩半拉開一點（看得出是從正中間劈開）
spread = np.ones((IH, IW, 3), np.float32) * 0.93
for side in (1, 2):
    Pp = body_only[(side, "張嘴")]
    Mt = np.float32([[1, 0, -70 if side == 1 else 70], [0, 1, 0]])
    Pw = cv2.warpAffine(Pp, Mt, (IW, IH))
    spread = Pw[..., :3] * Pw[..., 3:4] + spread * (1 - Pw[..., 3:4])
ref = img_o
row = np.concatenate([ref, np.ones((IH, 30, 3)), panels[0], np.ones((IH, 30, 3)), panels[1], np.ones((IH, 30, 3)), spread], 1)
im = Image.fromarray((np.clip(row, 0, 1) * 255).astype(np.uint8)).resize(((IW * 4 + 90) // 4, IH // 4), Image.LANCZOS)
fp = "C:/Windows/Fonts/msjh.ttc"
font = ImageFont.truetype(fp, 26) if os.path.exists(fp) else ImageFont.load_default()
top = Image.new("RGB", (im.width, im.height + 44), (255, 255, 255))
top.paste(im, (0, 44))
dr = ImageDraw.Draw(top)
for k, t in enumerate(("Gemini 畫的完整鍋", "兩半拼回（張嘴）", "兩半拼回（閉嘴）", "兩半拉開 140 像素")):
    dr.text((k * (IW + 30) // 4 + IW // 8, 22), t, fill=(60, 40, 30), font=font, anchor="mm")
top.save(os.path.join(CHK, "拼回檢查.png"))

# 兩半原尺寸（圖層上的樣子，紫底）
tiles = []
for state in ("張嘴", "閉嘴"):
    for side in (1, 2):
        L = layers[(side, state)]
        ys, xs = np.where(L[..., 3] > 0.05)
        crop = L[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        bgc = np.ones(crop.shape[:2] + (3,), np.float32) * np.array([0.42, 0.36, 0.6], np.float32)
        tiles.append(crop[..., :3] * crop[..., 3:4] + bgc * (1 - crop[..., 3:4]))
hmax = max(t.shape[0] for t in tiles)
pad = lambda t: np.concatenate([t, np.ones((hmax - t.shape[0], t.shape[1], 3))], 0)
rowi = np.concatenate([pad(tiles[0]), np.ones((hmax, 20, 3)), pad(tiles[1]), np.ones((hmax, 60, 3)),
                       pad(tiles[2]), np.ones((hmax, 20, 3)), pad(tiles[3])], 1)
Image.fromarray((np.clip(rowi, 0, 1) * 255).astype(np.uint8)).save(os.path.join(CHK, "兩半原尺寸.png"))
print("ok")
