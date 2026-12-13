# -*- coding: utf-8 -*-
"""人蔘修煉商店展示圖合成（從茄記 E:\茄記\qieji-1.1\.aso\tools\store_shots.py 複製改的）：
截圖（1206×2622，Limrun 模擬器拍的，.vibe/tools/limrun_store.mjs）＋大標＋描述句 → 6.3 吋與 6.9 吋兩種尺寸。

跑法（在專案根目錄）：
    python .vibe/tools/store_shots.py
要換圖或換字，改下面 SHOTS 就好。
版型（多米 2026-11-15 定）：整組同一個茄色漸層底；每張一句大標、一句描述；第一張是主視覺大字。
plate()、mask() 另外給預覽影片的 preview_cut.py 用。
"""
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

# name 檔名｜raw 真機截圖｜title 大標（兩行，第二行金色）｜sub 描述句｜badge 小標｜top 手機上緣（1206 寬時的 y）
# 2026-11-27 多米說太醜、重點不凸顯（參考茄記、蒜日子、豆鍵）。第二輪他說不用每張都浮，必要的就好：
# 只留第 3、4 張（標題講的就是那個數字）。第 1 張手機縮小露出境界名那行字；第 2 張兩側畫震動波浪
# phone 手機畫面多寬（1206 寬時，預設 1000）｜shake 手機兩側畫震動波浪，值是波浪中心的 y（1206 寬時）
# pop_center 放大那一塊改放到哪個高度（1206 寬時的 y），原位置在畫面外時用
# pop 把截圖裡的一塊放大、跳出手機外：(x0, y0, x1, y1, 倍率, 圓角)，座標是真機截圖上的像素｜ring 圈出一顆鈕 (x, y, 半徑)
# 2026-12-13 第二版八張（docs/上架文稿.md 第五節）。原圖 ios/ci/store/raw/ 是 Limrun 拍的（.vibe/tools/limrun_store.mjs）。
# 第 4 張健康 app 來源列在測試模式拍不到，改拍手動輸入體組成表單，字跟著改成講「沒有體脂秤也能手打」。
SHOTS = [
    dict(name="01-realm", raw="01-realm.png", hero=True, title=["練到哪一境", "打開就知道"],
         sub="重訓和體組成換算成修仙境界", pills=["不用註冊", "男女各一套標準", "健康 app 自動帶入"], phone=860),
    dict(name="02-celebration", raw="02-celebration.png", title=["突破那一刻", "手機會震一下"],
         sub="升一期、跨大境界、功法升級，都有全螢幕慶祝", phone=880, shake=1150),
    dict(name="03-log", raw="03-log.png", title=["練完記三格", "馬上算等級"],
         sub="重量、次數、組數，記完就估 1RM 算等級", pop=(61, 1922, 1145, 2105, 1.2, 40)),
    dict(name="04-measure", raw="04-measure.png", title=["體脂秤量完", "填兩格就算好"],
         sub="健康 app 有同步就自動帶入，沒有也能手打", pop=(61, 402, 1145, 911, 1.15, 40)),
    dict(name="05-home", raw="05-home.png", title=["十九門功法", "在家也能練"],
         sub="腿、推、拉、居家四排，雷達圖一次看一排", pop=(61, 1848, 1145, 2375, 1.15, 40), pop_center=2345),
    dict(name="06-achievements", raw="06-achievements.png", title=["三十張貼紙", "練越久收越多"],
         sub="累計天數、功法化境、體脂進門檻，還有三張秘密的", pop=(61, 911, 585, 1535, 1.3, 50)),
    dict(name="07-ladder", raw="07-ladder.png", title=["六個境界", "從築基到飛升"],
         sub="築基「還是小菜雞」，飛升「練到天花板了」", pop=(84, 1375, 1126, 1512, 1.2, 40)),
    dict(name="08-widget", raw="08-widget.png", title=["不開 app", "也看得到境界"],
         sub="主畫面看境界，鎖定畫面看這週練了幾天", pop=(80, 270, 1129, 764, 1.25, 110)),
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
            phone=1000, shake=None, pop_center=None):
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
        piece = shot.crop((x0, y0, x1, y1))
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
