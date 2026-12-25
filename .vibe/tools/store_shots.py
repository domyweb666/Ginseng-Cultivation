# -*- coding: utf-8 -*-
"""人蔘修煉商店展示圖合成（從茄記 E:\茄記\qieji-1.1\.aso\tools\store_shots.py 複製改的）：
截圖（1206×2622，Limrun 模擬器拍的，.vibe/tools/limrun_store.mjs）＋大標＋描述句 → 6.9 吋（1320×2868，6.3 吋 Apple 會自己縮）。

跑法（在專案根目錄）：
    python .vibe/tools/store_shots.py
要換圖或換字，改下面 SHOTS 就好。
版型（多米 2026-11-15 定）：整組同一個茄色漸層底；每張一句大標、一句描述；第一張是主視覺大字。
plate()、mask() 另外給預覽影片的 preview_cut.py 用。
"""
import json
import os
import shutil
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

sys.stdout.reconfigure(encoding="utf-8")
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # 專案根目錄
FONT = r"C:\Windows\Fonts\NotoSansTC-VF.ttf"
INK = (43, 35, 48)

# 跟 App 圖示的底同一個色相（深炭灰帶一點紫），上深下淺；強調色用金丹金
BG_TOP, BG_BOTTOM = (20, 19, 25), (78, 70, 72)
CREAM = (255, 246, 226)      # 大標
LILAC = (232, 222, 206)      # 描述句
GOLD = (235, 195, 96)        # 第二行大標
BEZEL = (10, 9, 13)          # 手機邊框

RAW = "ios/ci/store/raw/"
OUT = "ios/ci/store"
# 2026-12-13 第二版只出 6.9 吋，6.3 吋 Apple 會用 6.9 那組縮
SIZES = {"6.9": (1320, 2868)}

# name 檔名｜raw 真機截圖｜title 大標（兩行，第二行金色）｜sub 描述句｜top 手機上緣（1206 寬時的 y）
# 2026-11-27 多米說太醜、重點不凸顯（參考茄記、蒜日子、豆鍵）。第二輪他說不用每張都浮，必要的就好。
# phone 手機畫面多寬（1206 寬時，預設 1000）｜shake 手機兩側畫震動波浪，值是波浪中心的 y（1206 寬時）
# pop_center 放大那一塊改放到哪個高度（1206 寬時的 y），原位置在畫面外時用
# pop 把截圖裡的一塊放大、跳出手機外：(x0, y0, x1, y1, 倍率, 圓角)，座標是真機截圖上的像素｜ring 圈出一顆鈕 (x, y, 半徑)
# 2026-12-25 新介面八張（docs/上架文稿.md 第五節）。原圖 ios/ci/store/raw/ 是 Limrun 拍的（.vibe/tools/limrun_store.mjs），
# 建置 1.2（63）。要放大的那一塊不再手量：limrun_store.mjs 把元件位置記在 raw/frames.json，這裡用 box() 換成像素。
# 放大只留三張（第 2 張預估 1RM、第 3 張四顆大招鈕、第 7 張下週一件事），其他整支手機就是主角。
# 第 4 張是早上 8 點、土裡那隻可以拔的畫面；院子裡站著拔過的那些只有還不能拔的時候才看得到，兩個不會同時出現。
# 第 5 張從 5-celebration.mp4（原尺寸錄影）取煙火散開的那一格，截圖趕不上 1.9 秒的煙火。
with open(os.path.join(ROOT, RAW, "frames.json"), encoding="utf-8") as handle:
    FRAMES = json.load(handle)
PX = 1206 / FRAMES["screen"]["width"]  # 點換像素（402 點寬的機器是 3）


def box(shot, ids, zoom, radius, pad=(0, 0), full_width=None):
    """frames.json 裡幾個元件合起來的外框，換成截圖像素，四邊各加 pad 點；full_width 給左右留白（點）時橫向改用整個螢幕寬。"""
    rects = [FRAMES["frames"][shot][key] for key in ids]
    x0 = min(r["x"] for r in rects) - pad[0]
    y0 = min(r["y"] for r in rects) - pad[1]
    x1 = max(r["x"] + r["width"] for r in rects) + pad[0]
    y1 = max(r["y"] + r["height"] for r in rects) + pad[1]
    if full_width is not None:
        x0, x1 = full_width, FRAMES["screen"]["width"] - full_width
    return (int(x0 * PX), int(y0 * PX), int(x1 * PX), int(y1 * PX), zoom, radius)


SHOTS = [
    dict(name="01-realm", raw="01-realm.png", hero=True, title=["練到哪一境", "打開就知道"],
         sub="重訓和體組成換算成修仙境界", pills=["不用註冊", "男女各一套標準", "健康 app 自動帶入"], phone=860),
    dict(name="02-log", raw="02-log.png", title=["練完記三格", "馬上算等級"],
         sub="重量、次數、組數，記完就估 1RM 算等級", phone=900,
         pop=box("2-log-full", ["lift-preview"], 1.2, 48), pop_raw="02-log-full.png", pop_center=2360),
    dict(name="03-tower", raw="03-tower.png", title=["練幾組", "就有幾發大招"],
         sub="記完直接去打關主，打中牠怕的部位一發抵兩發", phone=900,
         pop=box("3-tower", ["tower-slot-腿", "tower-slot-推", "tower-slot-拉", "tower-slot-居家"], 1.12, 60, pad=(10, 8)), pop_center=2256),
    dict(name="04-garden", raw="04-garden.png", title=["練完種下一隻", "隔天早上來拔"],
         sub="練腿長大腿蔘，練推長胸肌蔘，破紀錄那天長金的", phone=900),
    dict(name="05-celebration", raw="05-celebration.png", title=["突破那一刻", "手機會震一下"],
         sub="升一期、跨大境界、功法升級，都有全螢幕慶祝", phone=880, shake=1150),
    dict(name="06-analysis", raw="06-analysis.png", title=["練得怎麼樣", "四張卡講完"],
         sub="功法練到哪、境界走了幾成、這週練幾天、成就拿幾張", phone=900),
    dict(name="07-weekly", raw="07-weekly.png", title=["每週一份週報", "下週練什麼先講好"],
         sub="每週一出，寫上一週練了幾天、哪一門破了紀錄", phone=900,
         pop=box("7-weekly", ["nextTitle", "nextBody"], 1.12, 60, pad=(0, 18), full_width=20)),
    dict(name="08-sources", raw="08-sources.png", title=["每個數字", "都查得到出處"],
         sub="FFMI、1RM 怎麼算，出處一條一條列出來", phone=900),
]


def font(size, weight=900):
    f = ImageFont.truetype(FONT, int(size))
    f.set_variation_by_axes([weight])
    return f


def fit(d, text, size, max_w, weight=900):
    """字太長就縮到放得下。"""
    f = font(size, weight)
    while d.textlength(text, font=f) > max_w:
        size -= 2
        f = font(size, weight)
    return f


def center(d, w, y, text, f, fill):
    d.text(((w - d.textlength(text, font=f)) / 2, y), text, font=f, fill=fill)


def gradient(size):
    w, h = size
    col = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / (h - 1)
        col.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip(BG_TOP, BG_BOTTOM)))
    return col.resize(size)


def mask(size, radius):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius, fill=255)
    return m


def plate(size, bg, lines, text_top=0.047, font_ratio=0.098, gap=1.28):
    """純色底＋置中兩行字（預覽影片用的舊版型）。"""
    w, h = size
    im = Image.new("RGB", size, bg)
    d = ImageDraw.Draw(im)
    f = font(int(w * font_ratio))
    y = int(h * text_top)
    for line in lines:
        center(d, w, y, line, f, INK)
        y += int(f.size * gap)
    return im


def pill(d, x, y, text, f, k, fill=None, outline=None, ink=CREAM):
    tw = d.textlength(text, font=f)
    pw, ph = tw + 56 * k, f.size * 1.9
    d.rounded_rectangle([x, y, x + pw, y + ph], ph / 2, fill=fill, outline=outline, width=max(2, int(3 * k)))
    d.text((x + 28 * k, y + (ph - f.size * 1.45) / 2), text, font=f, fill=ink)
    return pw


def pill_row(d, w, y, texts, f, k, gap=22, **kw):
    widths = [d.textlength(t, font=f) + 56 * k for t in texts]
    x = (w - sum(widths) - gap * k * (len(texts) - 1)) / 2
    for t in texts:
        x += pill(d, x, y, t, f, k, **kw) + gap * k


LAST_RECT = []


def shadow(im, box, radius, blur, alpha=130, dy=18):
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
    x0, y0, x1, y1 = box
    ImageDraw.Draw(sh).rounded_rectangle([x0, y0 + dy, x1, y1 + dy], radius, fill=(10, 0, 30, alpha))
    return Image.alpha_composite(im.convert("RGBA"), sh.filter(ImageFilter.GaussianBlur(blur))).convert("RGB")


def waves(im, w, left, right, cy, k):
    """手機兩側各三條直的波浪線，代表在震（多米給的參考是頸掛風扇兩側的藍色波浪）。內側那條最長。"""
    import math
    d = ImageDraw.Draw(im)
    gap = (left - 0) / 4
    for i, length in enumerate((300, 240, 180)):
        for side in (-1, 1):
            cx = left - gap * (i + 1) if side < 0 else right + gap * (i + 1)
            pts = []
            for j in range(61):
                t = j / 60
                yy = cy - length * k / 2 + t * length * k
                xx = cx + 13 * k * math.sin(t * 2 * math.pi * length / 120)
                pts.append((xx, yy))
            d.line(pts, fill=GOLD, width=int(10 * k), joint="curve")
            for px, py in (pts[0], pts[-1]):
                rr = 5 * k
                d.ellipse([px - rr, py - rr, px + rr, py + rr], fill=GOLD)


def compose(size, raw, title, sub, badge=None, top=None, ring=None, pop=None, hero=False, pills=None, name=None,
            phone=1000, shake=None, pop_center=None, pop_raw=None):
    w, h = size
    k = w / 1206
    im = gradient(size)
    d = ImageDraw.Draw(im)
    if hero:
        # 主視覺：圖示＋名字、特大字、描述句、三顆小標
        icon = Image.open(os.path.join(ROOT, "ios/Rencan/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png")).convert("RGB").resize((int(112 * k),) * 2, Image.LANCZOS)
        fn = font(64 * k, 800)
        tw = d.textlength("人蔘修煉", font=fn)
        x0 = (w - (icon.width + 24 * k + tw)) / 2
        y0 = int(120 * k)
        im.paste(icon, (int(x0), y0), mask(icon.size, int(26 * k)))
        d.text((x0 + icon.width + 24 * k, y0 + (icon.height - fn.size * 1.45) / 2), "人蔘修煉", font=fn, fill=CREAM)
        # 2026-12-13 第二版：大標兩行（第二行金色），描述句一行，三顆小標
        center(d, w, 250 * k, title[0], fit(d, title[0], 200 * k, w * 0.9), CREAM)
        center(d, w, 500 * k, title[1], fit(d, title[1], 150 * k, w * 0.9), GOLD)
        center(d, w, 705 * k, sub, fit(d, sub, 60 * k, w * 0.9, 600), LILAC)
        pill_row(d, w, 820 * k, pills, font(44 * k, 700), k, outline=LILAC, ink=CREAM)
        top = top or 1000
    else:
        # 兩行大標（第二行金色）、一句描述、要的話一顆小標
        size_t = min(fit(d, t, 138 * k, w * 0.9).size for t in title)
        ft = font(size_t)
        y = 96 * k
        for i, t in enumerate(title):
            center(d, w, y, t, ft, GOLD if i == len(title) - 1 and len(title) > 1 else CREAM)
            y += size_t * 1.2
        y += 44 * k
        center(d, w, y, sub, fit(d, sub, 56 * k, w * 0.9, 500), LILAC)
        y += 110 * k
        if badge:
            pill_row(d, w, y, [badge], font(42 * k, 800), k, fill=GOLD, ink=INK)
            y += 120 * k
        top = top or (y / k + 40)
    shot = Image.open(os.path.join(ROOT, RAW, raw)).convert("RGB")
    sc = phone * k / shot.width           # 手機畫面放大到 phone 寬（預設 1000），底部出血
    pw, ph = int(shot.width * sc), int(shot.height * sc)
    x, y = (w - pw) // 2, int(top * k)
    r, b = int(92 * k), int(18 * k)
    im = shadow(im, (x - b, y - b, x + pw + b, y + ph + b), r + b, int(w * 0.025))
    ImageDraw.Draw(im).rounded_rectangle([x - b, y - b, x + pw + b, y + ph + b], r + b, fill=BEZEL)
    im.paste(shot.resize((pw, ph), Image.LANCZOS), (x, y), mask((pw, ph), r))
    LAST_RECT[:] = [x, y, pw, ph, r, sc]  # 給預覽影片用：手機畫面的位置
    if shake:
        waves(im, w, x - b, x + pw + b, shake * k, k)
    if pop:
        # 把重點那一塊放大，疊在原位置上，超出手機邊框
        x0, y0, x1, y1, zoom, rad = pop
        # pop_raw：放大的那一塊從另一張原圖裁（同一頁捲到底的那張），手機裡放沒捲到底的
        source = Image.open(os.path.join(ROOT, RAW, pop_raw)).convert("RGB") if pop_raw else shot
        piece = source.crop((x0, y0, x1, y1))
        if ring:
            rx, ry, rr = ring
            ImageDraw.Draw(piece).ellipse([rx - x0 - rr, ry - y0 - rr, rx - x0 + rr, ry - y0 + rr], outline=GOLD, width=10)
        qw, qh = int(piece.width * sc * zoom), int(piece.height * sc * zoom)
        cx, cy = x + (x0 + x1) / 2 * sc, y + (y0 + y1) / 2 * sc
        if pop_center:
            # 那一塊在截圖很下面、手機框外看不到時，改放到指定高度（1206 寬時的 y）
            cy = pop_center * k
        qx = int(min(max(cx - qw / 2, 14 * k), w - qw - 14 * k))
        qy = int(cy - qh / 2)
        qr = int(rad * sc * zoom)
        im = shadow(im, (qx, qy, qx + qw, qy + qh), qr, int(w * 0.022), alpha=150, dy=24)
        im.paste(piece.resize((qw, qh), Image.LANCZOS), (qx, qy), mask((qw, qh), qr))
    elif ring:
        rx, ry, rr = ring
        ImageDraw.Draw(im).ellipse([x + (rx - rr) * sc, y + (ry - rr) * sc, x + (rx + rr) * sc, y + (ry + rr) * sc], outline=GOLD, width=int(14 * k))
    return im


if __name__ == "__main__":
    for label, size in SIZES.items():
        out_dir = os.path.join(ROOT, OUT, label)
        shutil.rmtree(out_dir, ignore_errors=True)
        os.makedirs(out_dir)
        for s in SHOTS:
            compose(size, **s).save(os.path.join(out_dir, s["name"] + ".jpg"), quality=93)
    # 總覽：兩排各四張，給人看（取代舊的預覽總覽-a、-b）
    W = 400
    H = int(W * 2868 / 1320)
    names = [s["name"] for s in SHOTS]
    gap = 12
    sheet = Image.new("RGB", (W * 4 + gap * 3, H * 2 + gap), (245, 245, 245))
    for i, n in enumerate(names):
        tile = Image.open(os.path.join(ROOT, OUT, "6.9", n + ".jpg")).resize((W, H), Image.LANCZOS)
        sheet.paste(tile, ((i % 4) * (W + gap), (i // 4) * (H + gap)))
    sheet.save(os.path.join(ROOT, OUT, "預覽總覽.jpg"), quality=90)
    print("done", len(SHOTS), "張 ×", len(SIZES))
