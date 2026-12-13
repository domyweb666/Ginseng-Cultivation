"""三欄對照：app 現在的待機動畫｜路 A（see-through 拆）｜路 B（ChatGPT 畫部件）。

用法：python compare_ab.py <路A_格子圖.png> <路B_格子圖.png> <app 的格子圖.png> <背景.png> <輸出資料夾>
新的一輪 64 格、app 的 96 格，都是一格 0.15 秒；做 192 格，三欄剛好都播完整數輪。
另外存一張重點格放大圖：靜止、起風、手提起來、桶盪。
"""
import sys

import numpy as np
from PIL import Image, ImageDraw

GW, GH = 168, 210
S = 2
FRAME_MS = 150
KEY = [(0, 'still'), (17, 'wind'), (41, 'lift'), (47, 'swing')]


def frames(sheet_path):
    im = Image.open(sheet_path).convert('RGBA')
    cols, rows = im.width // GW, im.height // GH
    return [im.crop((c * GW, r * GH, (c + 1) * GW, (r + 1) * GH)) for r in range(rows) for c in range(cols)]


def main(a_path, b_path, app_path, bg_path, out):
    A, B, P = frames(a_path), frames(b_path), frames(app_path)
    bg = Image.open(bg_path).convert('RGBA').resize((GW, GH), Image.LANCZOS)
    P = [Image.alpha_composite(bg, p) for p in P]
    labels = ['now in app', 'A: see-through', 'B: ChatGPT parts']
    out_frames = []
    for i in range(192):
        canvas = Image.new('RGB', (GW * S * 3 + 24, GH * S + 28), (24, 28, 34))
        for k, src in enumerate([P, A, B]):
            canvas.paste(src[i % len(src)].convert('RGB').resize((GW * S, GH * S), Image.NEAREST), (k * (GW * S + 12), 28))
            ImageDraw.Draw(canvas).text((k * (GW * S + 12) + 6, 8), labels[k], fill=(246, 207, 90) if k else (230, 230, 230))
        out_frames.append(canvas)
    out_frames[0].save(f'{out}/煉氣男_A-pose_對照_現在vs路A vs路B.gif', save_all=True, append_images=out_frames[1:], duration=FRAME_MS, loop=0)

    z = 4
    canvas = Image.new('RGB', (GW * z * len(KEY) + 12 * (len(KEY) - 1), (GH * z + 28) * 2), (24, 28, 34))
    d = ImageDraw.Draw(canvas)
    for row, (src, name) in enumerate([(A, 'A'), (B, 'B')]):
        for k, (f, what) in enumerate(KEY):
            x, y = k * (GW * z + 12), row * (GH * z + 28)
            canvas.paste(src[f].convert('RGB').resize((GW * z, GH * z), Image.NEAREST), (x, y + 28))
            d.text((x + 6, y + 8), f'{name}  frame {f}  {what}', fill=(246, 207, 90))
    canvas.save(f'{out}/煉氣男_A-pose_重點格_路A與路B.png')


if __name__ == '__main__':
    main(*sys.argv[1:6])
