"""妖怪鍋定稿：把 Gemini 的四張橫幅切成單格、拼總表、畫比例標註。
在 妖怪鍋定稿/ 底下跑：PYTHONIOENCODING=utf-8 python 工具/build_sheet.py
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

BG = (246, 239, 221)
INK = (60, 40, 30)
ACCENT = (190, 60, 40)
FONT = "C:/Windows/Fonts/msjh.ttc"
FONTB = "C:/Windows/Fonts/msjhbd.ttc"


def font(sz, bold=False):
    return ImageFont.truetype(FONTB if bold else FONT, sz)


def bboxes(path, splits=None, thr=110):
    im = np.array(Image.open(path).convert("RGB")).astype(int)
    bg = np.median(im[:40, :40].reshape(-1, 3), 0)
    m = np.abs(im - bg).sum(2) > thr
    W = m.shape[1]
    if splits is None:
        col = m.sum(0) > 3
        runs, inside = [], False
        for x, v in enumerate(col):
            if v and not inside:
                s, inside = x, True
            if not v and inside:
                runs.append([s, x]); inside = False
        if inside:
            runs.append([s, W])
        merged = []
        for a in runs:
            if merged and a[0] - merged[-1][1] < 30:
                merged[-1][1] = a[1]
            else:
                merged.append(a)
    else:
        edges = [0] + splits + [W]
        merged = []
        for a, b in zip(edges[:-1], edges[1:]):
            xs = np.nonzero(m[:, a:b].sum(0) > 3)[0]
            merged.append([a + xs.min(), a + xs.max()])
    out = []
    for a, b in merged:
        rows = np.nonzero(m[:, a:b].sum(1) > 2)[0]
        out.append((a, int(rows.min()), b, int(rows.max())))
    return Image.open(path).convert("RGB"), out


G = "生圖"
# (來源, 第幾格, 檔名, 標題, 縮放)
S0 = 0.66
SE = S0 * 816 / 1039  # E 那張畫得比較大，縮回同尺寸
srcA = bboxes(f"{G}/A_1/layer_0.png")
srcB = bboxes(f"{G}/B_嘴型_1/layer_0.png", splits=[975, 1805])
srcC = bboxes(f"{G}/C_表情上_1/layer_0.png")
srcD = bboxes(f"{G}/D_表情下_1/layer_0.png")
srcE = bboxes(f"{G}/E_1/layer_0.png")

CELLS = {
    "轉面": [(srcA, 0, "01_轉面_正面", "正面", S0),
           (srcA, 1, "02_轉面_四分之三側", "四分之三側", S0),
           (srcA, 2, "03_轉面_側面", "側面", S0)],
    "嘴型": [(srcB, 0, "04_嘴型_閉嘴", "閉嘴", S0),
           (srcB, 1, "05_嘴型_半開", "半開（上顎抬約 20°）", S0),
           (srcB, 2, "06_嘴型_大張", "大張（上顎抬約 45°）", S0)],
    "表情": [(srcC, 0, "07_表情_築基_兇猛撲咬", "① 築基｜兇猛撲咬", S0),
           (srcE, 0, "08_表情_金丹_咬崩牙痛哭", "② 金丹｜咬崩牙痛哭", SE),
           (srcC, 2, "09_表情_元嬰_被踩暈", "③ 元嬰｜被踩暈（蚊香眼）", S0),
           (srcE, 1, "10_表情_化神_只剩鍋蓋", "④ 化神｜只剩鍋蓋、不甘心", SE),
           (srcD, 1, "11_表情_渡劫_劈成兩半", "⑤ 渡劫｜劈成兩半哭嚎", S0),
           (srcD, 2, "12_表情_飛升_成仙安詳", "⑥ 飛升｜成仙安詳", S0)],
}

CW, CH = 780, 800  # 單格大小
os.makedirs("單張", exist_ok=True)


def paper_mask(c):
    """紙底換成統一底色：跟該圖四角紙色差很多的才保留，邊緣柔化。"""
    from PIL import ImageFilter
    a = np.array(c).astype(int)
    corners = np.concatenate([a[:12, :12].reshape(-1, 3), a[:12, -12:].reshape(-1, 3), a[-12:, :12].reshape(-1, 3), a[-12:, -12:].reshape(-1, 3)])
    paper = np.median(corners, 0)
    diff = np.abs(a - paper).sum(2)
    m = np.clip((diff - 22) * 10, 0, 255).astype(np.uint8)
    return Image.fromarray(m).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(3))


def make_cell(src, i, name, title, scale):
    img, bbs = src
    x0, y0, x1, y1 = bbs[i]
    pad = 24
    crop = img.crop((max(0, x0 - pad), max(0, y0 - pad), min(img.width, x1 + pad), min(img.height, y1 + pad)))
    # 單張：原解析度、加白邊
    single = Image.new("RGB", (crop.width + 80, crop.height + 140), BG)
    single.paste(crop, (40, 100))
    ImageDraw.Draw(single).text((40, 30), title, font=font(48, True), fill=INK)
    single.save(f"單張/{name}.png")
    # 總表格子
    w, h = int(crop.width * scale), int(crop.height * scale)
    room_w, room_h = CW - 40, CH - 110
    if w > room_w or h > room_h:
        k = min(room_w / w, room_h / h)
        w, h = int(w * k), int(h * k)
    c = crop.resize((w, h), Image.LANCZOS)
    cell = Image.new("RGB", (CW, CH), BG)
    cell.paste(c, ((CW - w) // 2, CH - 30 - h), paper_mask(c))
    d = ImageDraw.Draw(cell)
    f = font(44, True)
    tw = d.textlength(title, font=f)
    d.text(((CW - tw) / 2, 18), title, font=f, fill=INK)
    return cell


def spec_panel():
    """比例標註：拿嘴型『閉嘴』那格原圖來畫線。座標是 B 圖原始像素（2720 寬）。"""
    img = Image.open(f"{G}/B_嘴型_1/layer_0.png").convert("RGB")
    x0, y0, x1, y1 = 60, 300, 972, 1290
    crop = img.crop((x0, y0, x1, y1))
    k = 0.95
    crop = crop.resize((int(crop.width * k), int(crop.height * k)), Image.LANCZOS)
    W, H = 2400, 1180
    pan = Image.new("RGB", (W, H), BG)
    ox, oy = 60, 120
    pan.paste(crop, (ox, oy), paper_mask(crop))
    d = ImageDraw.Draw(pan)
    T = lambda x, y: (ox + (x - x0) * k, oy + (y - y0) * k)
    top, rim, body_bot, foot = 330, 680, 1160, 1258
    body_l, body_r = 174, 876
    eye_y, eye_l, eye_r = 538, 375, 644
    tal = (322, 771, 713, 1146)
    ring_y = 744
    f = font(34)
    fb = font(38, True)

    def hline(y, label, col=ACCENT):
        xa, ya = T(80, y)
        xb, _ = T(1000, y)
        for xx in range(int(xa), int(xb), 26):
            d.line([(xx, ya), (xx + 14, ya)], fill=col, width=4)

    for y in (top, rim, body_bot, foot):
        hline(y, "")
    # 右側括號：三段高度
    bx = T(1000, 0)[0] + 20
    segs = [(top, rim, "上顎＝鍋蓋 38%"),
            (rim, body_bot, "鍋身 52%"),
            (body_bot, foot, "鍋腳 10%")]
    for a, b, lab in segs:
        ya, yb = T(0, a)[1], T(0, b)[1]
        d.line([(bx, ya + 4), (bx, yb - 4)], fill=ACCENT, width=5)
        d.line([(bx, ya + 4), (bx + 16, ya + 4)], fill=ACCENT, width=5)
        d.line([(bx, yb - 4), (bx + 16, yb - 4)], fill=ACCENT, width=5)
        d.text((bx + 30, (ya + yb) / 2 - 22), lab, font=fb, fill=INK)
    # 眼睛
    for ex in (eye_l, eye_r):
        cx, cy = T(ex, eye_y)
        d.ellipse([cx - 56, cy - 50, cx + 56, cy + 50], outline=(40, 110, 170), width=5)
    # 煮紙
    a, b = T(tal[0], tal[1]), T(tal[2], tal[3])
    d.rectangle([a, b], outline=(40, 140, 80), width=5)
    # 環耳
    for rx in (112, 935):
        cx, cy = T(rx, 840)
        d.ellipse([cx - 60, cy - 110, cx + 60, cy + 110], outline=(150, 90, 180), width=5)
    # 右邊說明文字
    tx = 1480
    lines = [
        ("藍圈 眼睛", "長在上顎（鍋蓋）前緣，眼中心在全高 22%；兩眼距約鍋身寬 38%；粗眉在眼上、長在鍋蓋上。鍋身上不准有臉。"),
        ("綠框 煮紙", "紅色菱形、細金邊、黑色毛筆「煮」。寬約鍋身寬 56%，中心在鍋身左右正中、全高 68%。永遠露出來。"),
        ("紫圈 環耳", "兩個鐵環，掛在鍋口下方的左右兩側，上緣約全高 45%。"),
        ("牙齒", "閉嘴只露兩顆獠牙尖；大張時上排 12–14 顆、下排 10–12 顆，大小交錯，兩側犬齒最長。"),
        ("提把", "鍋蓋頂一個拱形小提把，約全高 9%。"),
    ]
    y = 130
    for head, body in lines:
        d.text((tx, y), head, font=fb, fill=INK)
        y += 50
        # 斷行
        line, maxw = "", W - tx - 40
        for ch in body:
            if d.textlength(line + ch, font=f) > maxw:
                d.text((tx, y), line, font=f, fill=INK); y += 44; line = ""
            line += ch
        d.text((tx, y), line, font=f, fill=INK); y += 62
    d.text((60, 30), "比例規格（以閉嘴正面為準；虛線由上到下：提把頂、嘴縫＝鍋蓋下緣、鍋身底、腳底）", font=fb, fill=INK)
    return pan


PALETTE = [
    ("鐵身", "#3D3532"), ("鐵亮面", "#887D78"), ("鏽斑", "#954932"), ("描邊", "#231B14"),
    ("眉毛", "#4D4540"), ("眼白", "#FDF4DA"), ("牙齒", "#F9F3E5"), ("口腔", "#692D2B"),
    ("舌頭", "#ED8C77"), ("煮紙紅", "#DE462E"), ("煮紙金邊", "#F89F50"), ("煮字黑", "#301910"),
    ("紙底", "#F6EFDD"),
]


def palette_panel():
    W, H = 2400, 420
    pan = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(pan)
    d.text((60, 20), "配色（從定稿圖取色，中位數）", font=font(44, True), fill=INK)
    sw, gap = 160, 24
    for i, (n, hx) in enumerate(PALETTE):
        r, c = divmod(i, 7)
        x = 60 + c * (sw + 170)
        y = 100 + r * 160
        rgb = tuple(int(hx[j:j + 2], 16) for j in (1, 3, 5))
        d.rounded_rectangle([x, y, x + 120, y + 120], 14, fill=rgb, outline=INK, width=3)
        d.text((x + 132, y + 18), n, font=font(34, True), fill=INK)
        d.text((x + 132, y + 64), hx, font=font(30), fill=INK)
    return pan


def rules_panel():
    W = 2400
    rules = [
        "固定不能改：① 上顎＝鍋蓋，眼睛眉毛長在鍋蓋上，張嘴時跟著鍋蓋抬起 ② 嘴是鍋蓋下緣跟鍋口之間那條縫（寶箱怪），不在鍋身上開嘴 ③ 鍋身正面紅菱形「煮」紙 ④ 黑鐵圓肚、兩個環耳、三隻短腳、鍋蓋頂拱形提把 ⑤ 兩道粗濃亂翹的眉 ⑥ 水彩繪本畫風、深色描邊",
        "可以隨境界變：表情、嘴張多大、眼睛畫法（蚊香眼、＞＜眼、閉眼線）、眼淚口水、凹痕裂痕、光環金光、「煮」紙破損或發光",
    ]
    f = font(36)
    tmp = Image.new("RGB", (W, 10))
    d = ImageDraw.Draw(tmp)
    out_lines = []
    for r in rules:
        line = ""
        for ch in r:
            if d.textlength(line + ch, font=f) > W - 120:
                out_lines.append(line); line = ""
            line += ch
        out_lines.append(line)
        out_lines.append("")
    H = 100 + 50 * len(out_lines)
    pan = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(pan)
    d.text((60, 20), "規則", font=font(44, True), fill=INK)
    y = 90
    for l in out_lines:
        d.text((60, y), l, font=f, fill=INK if not l.startswith("固定") else ACCENT)
        y += 50
    return pan


def section_title(text, W=2400):
    p = Image.new("RGB", (W, 90), BG)
    d = ImageDraw.Draw(p)
    d.rectangle([60, 70, W - 60, 74], fill=ACCENT)
    d.text((60, 10), text, font=font(50, True), fill=ACCENT)
    return p


def grid(cells):
    W = 2400
    rows = [cells[i:i + 3] for i in range(0, len(cells), 3)]
    out = Image.new("RGB", (W, CH * len(rows)), BG)
    for r, row in enumerate(rows):
        for c, cell in enumerate(row):
            out.paste(cell, (30 + c * CW, r * CH))
    return out


parts = []
head = Image.new("RGB", (2400, 200), BG)
d = ImageDraw.Draw(head)
d.text((60, 30), "妖怪鍋 定稿圖（model sheet）", font=font(80, True), fill=INK)
d.text((60, 130), "人蔘修煉 IP 反派｜2026-12-12｜標準：築基 v2 第 0 格、金丹 v4 第 0 格", font=font(40), fill=INK)
parts.append(head)
titles = {"轉面": "1  轉面（閉嘴）", "嘴型": "2  嘴型（上顎＝鍋蓋，眼睛眉毛跟著上顎抬起來）", "表情": "3  六境表情"}
for key in ("轉面", "嘴型", "表情"):
    parts.append(section_title(titles[key]))
    parts.append(grid([make_cell(*c) for c in CELLS[key]]))
parts.append(section_title("4  比例、配色、規則"))
sp = spec_panel(); sp.save("單張/13_比例標註.png"); parts.append(sp)
pp = palette_panel(); pp.save("單張/14_配色.png"); parts.append(pp)
parts.append(rules_panel())
H = sum(p.height for p in parts) + 60
sheet = Image.new("RGB", (2400, H), BG)
y = 0
for p in parts:
    sheet.paste(p, (0, y)); y += p.height
sheet.save("妖怪鍋定稿總表.png", optimize=True)
sheet.resize((1200, H // 2), Image.LANCZOS).save("妖怪鍋定稿總表_手機預覽.jpg", quality=88)
print("總表", sheet.size)
