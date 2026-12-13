"""v4 渡劫（2026-12-12 夜，多米第四輪回饋「還是沒有對半的感覺，尤其是牙齒」）。
做法：先請 Gemini 畫一顆完整、沒裂開的妖怪鍋哭臉（一張臉、一張嘴、上下各一排牙），
再用程式把這張臉沿兩半鍋原畫的斷口切開，左半貼左半鍋、右半貼右半鍋。
同一排牙真的被切斷：左半鍋只有左半排、右半鍋只有右半排，斷口那顆牙只剩半顆，斷口外照舊是原畫的焦黑火光邊。

在 分圖層試做-渡劫/ 底下跑：python 工具/build_v4_halves.py
輸入：
  gemini分層_鍋子/layer_1.png、layer_2.png   沒有臉的兩半鍋（1817x2272，跟動畫用的圖層同一組）
  妖怪鍋/v4_完整臉_1/layer_0.png             Gemini 畫的完整哭臉（2048x2048，正面、白底）
  妖怪鍋/v4_閉嘴_1/layer_0.png               同一張臉的閉嘴關鍵格（只有嘴不同）
輸出：
  妖怪鍋/鍋子圖層_v4/layer_1.png、layer_2.png        張嘴
  妖怪鍋/鍋子圖層_v4閉嘴/layer_1.png、layer_2.png    閉嘴
  妖怪鍋/鍋子圖層_v4/v4_參數.json                     兩半的對齊矩陣、眼角（淚從這裡噴）、嘴的範圍
  妖怪鍋/v4_檢查/拼回檢查.png                         兩半「移回去拼起來」：要拼成一張完整的臉、牙對得上
  妖怪鍋/v4_檢查/兩半原尺寸.png                       兩半鍋原尺寸（張嘴、閉嘴）
"""
import os, json, math
import numpy as np, cv2
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
P = lambda *a: os.path.join(ROOT, *a)

OUT_O = P("妖怪鍋", "鍋子圖層_v4")
OUT_C = P("妖怪鍋", "鍋子圖層_v4閉嘴")
CHK = P("妖怪鍋", "v4_檢查")
for d in (OUT_O, OUT_C, CHK):
    os.makedirs(d, exist_ok=True)


def rgba(p):
    return np.array(Image.open(p).convert("RGBA")).astype(np.float32) / 255


def rgb(p):
    return np.array(Image.open(p).convert("RGB")).astype(np.float32) / 255


half = {1: rgba(P("gemini分層_鍋子", "layer_1.png")), 2: rgba(P("gemini分層_鍋子", "layer_2.png"))}
HH, HW = half[1].shape[:2]
face_o = rgb(P("妖怪鍋", "v4_完整臉_1", "layer_0.png"))
face_c = rgb(P("妖怪鍋", "v4_閉嘴_1", "layer_0.png"))
FH, FW = face_o.shape[:2]

# ---------- 完整臉的量測（2048x2048 座標）----------
CX = 1023.5        # 鍋子左右對稱的中線（每列鍋子左右邊界的中點，五列都是 1023～1024）
CUT_X = 1085.0     # 斷口在臉上的位置：中線右邊 60 像素，剛好穿過上下排中間偏右那顆牙的正中，那顆牙會被劈成兩半；
                   # 「煮」紙也從這裡劈開，左半拿到大半個「煮」（原畫本來就是左大右小）
ANCHOR_Y = 1180.0  # 臉的中心高度（「煮」紙頂 715、嘴底 1640）
EYES = {1: (469.0, 1040.0), 2: (1578.0, 1040.0)}   # 眼角那滴淚的位置（淚從這裡噴）
# 臉要搬過去的範圍：涵蓋眉、眼、淚、「煮」紙、整張嘴
FACE_ELL = ((CX, 1185.0), 665.0, 530.0)
# 閉嘴格跟張嘴格只差在嘴（Gemini 改圖量過位移 < 0.03 像素），嘴的範圍外一律用張嘴格，避免兩張圖其他地方的細微差異一閃一閃
_d = np.abs(face_o - face_c).sum(-1)
_m = cv2.GaussianBlur((_d > 0.25).astype(np.float32), (0, 0), 4) > 0.3
_m = cv2.dilate(_m.astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (41, 41)))
ys, xs = np.where(_m[900:1800, 300:1750])
MOUTH_BOX = (xs.min() + 300, ys.min() + 900, xs.max() + 300, ys.max() + 900)
mouth_m = np.zeros((FH, FW), np.float32)
mouth_m[MOUTH_BOX[1]:MOUTH_BOX[3], MOUTH_BOX[0]:MOUTH_BOX[2]] = 1
mouth_m = cv2.GaussianBlur(mouth_m, (0, 0), 12)[..., None]
face_c = face_o * (1 - mouth_m) + face_c * mouth_m
print("嘴的範圍（完整臉座標）", MOUTH_BOX)

# 鍋身（非白底）：搬過去的範圍要在鍋身裡，鍋子的外框黑線不能搬
# 白底從四邊灌水找出來，剩下的就是鍋身（牙齒雖然是白的，但被嘴包住，不會被當成白底）
_bgw = (face_o.min(-1) > 0.86).astype(np.uint8)
_ff = np.zeros((FH + 2, FW + 2), np.uint8)
_fill = _bgw.copy()
for sx_, sy_ in ((0, 0), (FW - 1, 0), (0, FH - 1), (FW - 1, FH - 1)):
    if _fill[sy_, sx_] == 1:
        cv2.floodFill(_fill, _ff, (sx_, sy_), 2)
pot_in = (_fill != 2).astype(np.uint8)
pot_in = cv2.erode(pot_in, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (61, 61))).astype(np.float32)

fy, fx = np.mgrid[0:FH, 0:FW].astype(np.float32)
(ecx, ecy), erx, ery = FACE_ELL
_e = np.sqrt(((fx - ecx) / erx) ** 2 + ((fy - ecy) / ery) ** 2)
face_reg = np.clip((1.0 - _e) / 0.08, 0, 1) * pot_in

# ---------- 兩半鍋的斷口（1817x2272 座標，照原畫火光邊的內緣描的，鋸齒照原畫）----------
# 斷口線以「鍋身那側」為臉、以外是原畫的焦黑火光邊與碎塊，不動
CUT = {
    1: [(352, 1700), (366, 1860), (378, 1895), (377, 1925), (392, 1955), (400, 1980), (404, 2000), (396, 2030),
        (399, 2060), (383, 2090), (358, 2118), (342, 2150), (322, 2190), (300, 2272)],
    2: [(1560, 1700), (1540, 1850), (1508, 1880), (1500, 1905), (1505, 1930), (1500, 1955), (1490, 1975), (1472, 2000),
        (1462, 2030), (1447, 2060), (1432, 2080), (1420, 2100), (1412, 2125), (1402, 2155), (1398, 2190), (1395, 2272)],
}
# 每半臉的縮放：橫 SX、直 SY（兩半鍋本來就畫得扁，臉跟著壓扁一點才放得進鍋身）、臉中心落在斷口線上哪個高度
SX, SY = 0.42, 0.32
ANCHOR_HALF_Y = {1: 2030.0, 2: 2030.0}


def axis_of(pts):
    """斷口的主方向：拿火光邊那段（1880～2190）擬合一條直線 x = a + b*y"""
    q = np.array([p for p in pts if 1880 <= p[1] <= 2190], np.float32)
    b, a = np.polyfit(q[:, 1], q[:, 0], 1)
    return a, b


def make_affine(side):
    """完整臉座標 → 半鍋座標。臉的「往下」對齊斷口往下的方向，臉的斷口線（CUT_X）落在斷口直線上。"""
    a, b = axis_of(CUT[side])
    ey = np.array([b, 1.0]); ey /= np.linalg.norm(ey)          # 斷口往下
    ex = np.array([ey[1], -ey[0]])                               # 臉的右手邊（保持是旋轉、不是鏡像）
    yh = ANCHOR_HALF_Y[side]
    pa = np.array([a + b * yh, yh])
    A = np.stack([ex * SX, ey * SY], 1)                          # 2x2
    t = pa - A @ np.array([CUT_X, ANCHOR_Y])
    M = np.hstack([A, t[:, None]]).astype(np.float32)
    rot = math.degrees(math.atan2(ex[1], ex[0]))
    return M, rot


def body_side_mask(side):
    pts = CUT[side]
    far = -50 if side == 1 else HW + 50
    poly = [(far, pts[0][1])] + pts + [(far, pts[-1][1])]
    m = np.zeros((HH, HW), np.uint8)
    cv2.fillPoly(m, [np.array(poly, np.int32)], 1)
    return m.astype(np.float32)


def warp(img, M):
    return cv2.warpAffine(img, M, (HW, HH), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_CONSTANT, borderValue=0)


def iron_stats(img, m):
    sel = m > 0.5
    px = img[sel]
    return px.mean(0), px.std(0)


params = {"SX": SX, "SY": SY, "CUT_X": CUT_X, "CX": CX, "ANCHOR_Y": ANCHOR_Y, "halves": {}}
out_layers = {}
body_masks = {}
for side in (1, 2):
    H0 = half[side]
    M, rot = make_affine(side)
    w_o, w_c = warp(face_o, M), warp(face_c, M)
    reg = warp(face_reg, M)
    # 臉這一側：完整臉在斷口線（CUT_X）的哪一邊。左半鍋拿 X < CUT_X，右半鍋拿 X > CUT_X
    side_face = ((fx < CUT_X) if side == 1 else (fx >= CUT_X)).astype(np.float32)
    side_face = warp(side_face, M)
    body = body_side_mask(side)
    alpha_in = cv2.erode((H0[..., 3] > 0.9).astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13))).astype(np.float32)
    hard = reg * body * alpha_in * side_face
    # 斷口那側硬切（是裂開的），其他三邊柔邊接回原本的鐵
    soft_reg = cv2.GaussianBlur(reg * alpha_in, (0, 0), 6)
    cut_edge = body * side_face
    wmask = np.clip(soft_reg, 0, 1) * cut_edge
    wmask = cv2.GaussianBlur(wmask, (0, 0), 1.2) * cut_edge  # 斷口側只留 1 像素反鋸齒
    # 色調：完整臉是白底正面光，搬過去前把鐵的顏色對到原本半鍋的鐵（只拿暗灰鐵的像素算，紙、牙、嘴不算）
    unprem = H0[..., :3] / np.maximum(H0[..., 3:4], 1e-3)
    iron_h = ((H0[..., 3] > 0.95) & (unprem.max(-1) < 0.55) & (unprem.max(-1) - unprem.min(-1) < 0.18)).astype(np.float32) * (wmask > 0.5)
    iron_f = ((w_o.max(-1) < 0.55) & (w_o.max(-1) - w_o.min(-1) < 0.15)).astype(np.float32) * (wmask > 0.5)
    mh, sh = iron_stats(unprem, iron_h)
    mf, sf = iron_stats(w_o, iron_f)
    gain = sh / np.maximum(sf, 1e-3)

    def tone(x):
        # 鐵（暗）只移平均色、不壓縮明暗（第一版連標準差一起對，黑線被拉淡，手機大小臉變糊）；
        # 亮的（牙、淚、高光）不換，免得牙變灰
        y = x - mf + mh
        lum = x.mean(-1, keepdims=True)
        k = np.clip((0.78 - lum) / 0.3, 0, 1)
        out = x + (y - x) * k
        # 手機大小要看得出來：嘴裡、舌頭、「煮」紙這些有顏色的地方飽和度拉高 35%，黑線再壓深一點
        g = out.mean(-1, keepdims=True)
        sat = np.clip((out.max(-1, keepdims=True) - out.min(-1, keepdims=True) - 0.12) / 0.15, 0, 1)
        out = g + (out - g) * (1 + 0.35 * sat)
        dark = np.clip((0.22 - g) / 0.12, 0, 1)
        out = out * (1 - 0.35 * dark)
        return np.clip(out, 0, 1)

    # 斷口內緣烤焦：離斷口 0～10 像素的臉壓暗、帶一點暖色（接原畫的火光邊）
    dist = cv2.distanceTransform((cut_edge > 0.5).astype(np.uint8), cv2.DIST_L2, 5)
    char = np.clip(1 - dist / 10.0, 0, 1)[..., None]
    for name, w_img, dst in (("張嘴", w_o, OUT_O), ("閉嘴", w_c, OUT_C)):
        col = tone(w_img)
        col = col * (1 - 0.55 * char) + np.array([0.55, 0.22, 0.06], np.float32) * 0.25 * char
        L = H0.copy()
        a = wmask[..., None] * H0[..., 3:4]
        L[..., :3] = H0[..., :3] * (1 - wmask[..., None]) + col * wmask[..., None]  # 直的 alpha（不是預乘）
        out_layers[(side, name)] = L
        body_masks[side] = cut_edge
        Image.fromarray((np.clip(L, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(dst, f"layer_{side}.png"))
    eye = M @ np.array([*EYES[side], 1.0])
    mb = np.array([[MOUTH_BOX[0], MOUTH_BOX[1], 1], [MOUTH_BOX[2], MOUTH_BOX[1], 1], [MOUTH_BOX[0], MOUTH_BOX[3], 1], [MOUTH_BOX[2], MOUTH_BOX[3], 1]], np.float32)
    mbh = (M @ mb.T).T
    params["halves"][str(side)] = {"M": M.tolist(), "rot_deg": rot, "eye": eye.tolist(),
                                   "mouth_quad": mbh.tolist(), "tone_gain": gain.tolist()}
    print(f"半鍋 {side}: 臉轉 {rot:.1f} 度，眼角 {eye.round(1).tolist()}，鐵色 原 {mh.round(3).tolist()} 臉 {mf.round(3).tolist()}")

json.dump(params, open(os.path.join(OUT_O, "v4_參數.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# ---------- 驗證：兩半移回去拼起來 ----------
# 把兩半鍋（貼好臉的成品圖層）用各自矩陣的反矩陣搬回完整臉的座標，疊在白底上。
# 臉要拼成一張完整的臉、上下兩排牙在斷口兩邊對得上；斷口中間那條是原畫的火光邊。
def back(L, M):
    Mi = cv2.invertAffineTransform(M)
    return cv2.warpAffine(L, Mi, (FW, FH), flags=cv2.INTER_CUBIC, borderValue=0)


panels = []
for name in ("張嘴", "閉嘴"):
    canvas = np.ones((FH, FW, 3), np.float32) * 0.93
    for side in (1, 2):
        M = np.array(params["halves"][str(side)]["M"], np.float32)
        L = out_layers[(side, name)].copy()
        # 只拿斷口線「鍋身那側」：兩塊的火光邊、碎塊是各自畫的，拼回去會互相蓋到臉，檢查時先拿掉
        L[..., 3] *= body_masks[side]
        L = back(L, M)
        a = L[..., 3:4]
        canvas = L[..., :3] * a + canvas * (1 - a)
    crop = canvas[600:1800, 280:1770]
    panels.append(crop)
ref = (face_o[600:1800, 280:1770])
row = np.concatenate([ref, np.ones((1200, 20, 3), np.float32), panels[0], np.ones((1200, 20, 3), np.float32), panels[1]], 1)
im = Image.fromarray((np.clip(row, 0, 1) * 255).astype(np.uint8))
im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
from PIL import ImageDraw, ImageFont
fp = "C:/Windows/Fonts/msjh.ttc"
font = ImageFont.truetype(fp, 30) if os.path.exists(fp) else ImageFont.load_default()
top = Image.new("RGB", (im.width, im.height + 50), (255, 255, 255))
top.paste(im, (0, 50))
dr = ImageDraw.Draw(top)
for k, t in enumerate(("Gemini 畫的完整臉", "兩半移回去拼起來（張嘴）", "兩半移回去拼起來（閉嘴）")):
    dr.text((k * (745 + 10) + 372, 25), t, fill=(60, 40, 30), font=font, anchor="mm")
top.save(os.path.join(CHK, "拼回檢查.png"))

# 兩半鍋原尺寸
tiles = []
for name in ("張嘴", "閉嘴"):
    for side, box in ((1, (0, 1680, 520, 2230)), (2, (1270, 1680, 1817, 2230))):
        L = out_layers[(side, name)][box[1]:box[3], box[0]:box[2]]
        bgc = np.ones(L.shape[:2] + (3,), np.float32) * np.array([0.55, 0.5, 0.65], np.float32)
        tiles.append(L[..., :3] + bgc * (1 - L[..., 3:4]))
r1 = np.concatenate([tiles[0], np.ones((550, 20, 3)), tiles[1]], 1)
r2 = np.concatenate([tiles[2], np.ones((550, 20, 3)), tiles[3]], 1)
Image.fromarray((np.clip(np.concatenate([r1, np.ones((20, r1.shape[1], 3)), r2], 0), 0, 1) * 255).astype(np.uint8)).save(os.path.join(CHK, "兩半原尺寸.png"))
print("ok")
