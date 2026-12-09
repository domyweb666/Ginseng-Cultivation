"""人蔘精：角色去背、背景縮圖、疊合成預覽。
用法：python -I compose.py <gen 資料夾>
讀 out/bg_N.png、out/char_N.png，寫 final/ 與 preview/。
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

GEN = Path(sys.argv[1])
OUT = GEN / "out"
FINAL = GEN / "final"
PREVIEW = GEN / "preview"
FINAL.mkdir(exist_ok=True)
PREVIEW.mkdir(exist_ok=True)

FRAME = (1008, 1260)  # 336x420 pt @3x，境界頁立繪框
# 角色群（含鍋）佔框高的比例：築基有巨鍋、飛升有光環，所以比較大
HEIGHT_RATIO = {1: 0.62, 2: 0.52, 3: 0.58, 4: 0.56, 5: 0.62, 6: 0.68}
FOOT_Y = 0.93  # 腳底在框高 93% 處
ALPHA_FLOOR = 16  # Nano Banana 文件建議：alpha 小於 16 當空白，gpt 圖也一樣處理


def key_out(im: Image.Image) -> Image.Image:
    """有真透明就用；沒有就拿四邊的顏色當底色摳掉。"""
    im = im.convert("RGBA")
    a = im.getchannel("A")
    if a.getextrema()[0] < 200:
        return im
    w, h = im.size
    px = im.load()
    border = [px[x, 0] for x in range(0, w, 8)] + [px[x, h - 1] for x in range(0, w, 8)]
    border += [px[0, y] for y in range(0, h, 8)] + [px[w - 1, y] for y in range(0, h, 8)]
    br = sorted(p[0] for p in border)[len(border) // 2]
    bgc = sorted(p[1] for p in border)[len(border) // 2]
    bb = sorted(p[2] for p in border)[len(border) // 2]
    out = Image.new("RGBA", im.size)
    op = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, _ = px[x, y]
            d = ((r - br) ** 2 + (g - bgc) ** 2 + (b - bb) ** 2) ** 0.5
            if d < 60:
                alpha = 0
            elif d < 140:
                alpha = int((d - 60) / 80 * 255)
            else:
                alpha = 255
            # 去掉邊緣滲進來的底色：底色最強的通道壓回其他通道的上限
            if 0 < alpha < 255:
                if bgc > 200 and bb > 200 and br < 80:  # 青色底
                    cap = max(r, min(g, b) - 60)
                    g, b = min(g, cap + 40), min(b, cap + 40)
                elif br > 200 and bb > 200 and bgc < 80:  # 洋紅底
                    cap = max(g, min(r, b) - 60)
                    r, b = min(r, cap + 40), min(b, cap + 40)
            op[x, y] = (r, g, b, alpha)
    return out


def clean(im: Image.Image) -> Image.Image:
    r, g, b, a = im.split()
    a = a.point(lambda v: 0 if v < ALPHA_FLOOR else v)
    im = Image.merge("RGBA", (r, g, b, a))
    box = a.getbbox()
    if box is None:
        raise SystemExit("去背後整張是空的")
    return im.crop(box)


def compose(n: int) -> Image.Image | None:
    bg_path, ch_path = OUT / f"bg_{n}.png", OUT / f"char_{n}.png"
    bg = ch = None
    if bg_path.exists():
        bg = Image.open(bg_path).convert("RGB")
        bw, bh = bg.size
        target = FRAME[0] / FRAME[1]
        if bw / bh > target:
            nw = int(bh * target)
            bg = bg.crop(((bw - nw) // 2, 0, (bw - nw) // 2 + nw, bh))
        else:
            nh = int(bw / target)
            bg = bg.crop((0, (bh - nh) // 2, bw, (bh - nh) // 2 + nh))
        bg = bg.resize(FRAME, Image.LANCZOS)
        bg.save(FINAL / f"bg_{n}@3x.png")
        bg.resize((672, 840), Image.LANCZOS).save(FINAL / f"bg_{n}@2x.png")
    if ch_path.exists():
        ch = clean(key_out(Image.open(ch_path)))
        ch.save(FINAL / f"char_{n}.png")
    if bg is None or ch is None:
        return None
    canvas = bg.convert("RGBA")
    th = int(FRAME[1] * HEIGHT_RATIO[n])
    tw = int(ch.width * th / ch.height)
    if tw > FRAME[0] * 0.94:
        tw = int(FRAME[0] * 0.94)
        th = int(ch.height * tw / ch.width)
    chs = ch.resize((tw, th), Image.LANCZOS)
    x = (FRAME[0] - tw) // 2
    y = int(FRAME[1] * FOOT_Y) - th
    # app 會畫的橢圓影子（飛升浮在空中就淡一點）
    sh = Image.new("RGBA", FRAME, (0, 0, 0, 0))
    d = ImageDraw.Draw(sh)
    sw = int(tw * 0.7)
    cy = int(FRAME[1] * FOOT_Y)
    d.ellipse((FRAME[0] // 2 - sw // 2, cy - 18, FRAME[0] // 2 + sw // 2, cy + 18),
              fill=(60, 40, 20, 50 if n == 6 else 90))
    canvas = Image.alpha_composite(canvas, sh.filter(ImageFilter.GaussianBlur(10)))
    canvas.alpha_composite(chs, (x, y))
    out = canvas.convert("RGB")
    out.save(PREVIEW / f"compose_{n}.png")
    return out


done = [(n, compose(n)) for n in range(1, 7)]
shots = [(n, im) for n, im in done if im is not None]
if shots:
    tw, th = 336, 420
    sheet = Image.new("RGB", (tw * 3 + 40, th * 2 + 30), "white")
    for i, (n, im) in enumerate(shots):
        sheet.paste(im.resize((tw, th), Image.LANCZOS), (10 + (i % 3) * (tw + 10), 10 + (i // 3) * (th + 10)))
    sheet.save(PREVIEW / "sheet.png")
print("composed:", [n for n, _ in shots])
print("final:", sorted(p.name for p in FINAL.iterdir()))
