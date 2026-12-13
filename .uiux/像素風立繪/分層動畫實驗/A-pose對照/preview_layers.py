"""圖層疊回去跟全身圖並排，看對位對得怎樣。用法：python preview_layers.py <全身圖.png> <圖層資料夾> <輸出.png>"""
import os
import sys

import numpy as np
from PIL import Image

ORDER = ['roots_L', 'roots_R', 'legwear', 'head', 'topwear', 'leaves', 'hand_L', 'sleeve_L', 'objects', 'hand_R', 'sleeve_R']
BG = (40, 60, 90, 255)


def stack(folder, names):
    out = None
    for n in names:
        p = os.path.join(folder, n + '.png')
        if not os.path.exists(p):
            continue
        im = Image.open(p).convert('RGBA')
        if out is None:
            out = Image.new('RGBA', im.size, BG)
        out.alpha_composite(im)
    return out


def main(full, folder, dst):
    a = Image.open(full).convert('RGBA')
    ref = Image.new('RGBA', a.size, BG); ref.alpha_composite(a)
    st = stack(folder, ORDER)
    # 第三張：全身圖有、圖層疊起來沒有的標紅；圖層有、全身圖沒有的標黃
    A = np.asarray(a)[..., 3] > 0
    B = np.asarray(st)[..., 3] > 0
    S = np.asarray(st.convert('RGB')).copy()
    stm = np.zeros(A.shape, bool)
    for n in ORDER:
        p = os.path.join(folder, n + '.png')
        if os.path.exists(p):
            stm |= np.asarray(Image.open(p))[..., 3] > 0
    diff = np.asarray(ref.convert('RGB')).copy()
    diff[A & ~stm] = (230, 40, 40)
    diff[stm & ~A] = (250, 210, 40)
    W, H = a.size
    canvas = Image.new('RGB', (W * 3, H), BG[:3])
    canvas.paste(ref.convert('RGB'), (0, 0)); canvas.paste(st.convert('RGB'), (W, 0)); canvas.paste(Image.fromarray(diff), (W * 2, 0))
    canvas.resize((W * 3 // 2, H // 2), Image.LANCZOS).save(dst)
    print('全身圖有、圖層沒有：', int((A & ~stm).sum()), '　圖層多出來：', int((stm & ~A).sum()))


if __name__ == '__main__':
    main(*sys.argv[1:4])
