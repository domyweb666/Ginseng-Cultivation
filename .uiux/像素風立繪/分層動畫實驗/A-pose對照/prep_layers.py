"""兩條路拆出來的圖層 → 統一成 Rigby2D 要的十二層，並把地上的木桶搬到右手上。

用法：python prep_layers.py <圖層資料夾> <輸出資料夾> <設定.json>

- 閉眼如果是左右兩張（路 B），合成一張 eyes_closed。
- 木桶在 A-pose 圖上是放在地上的。搬到右手握的地方：提把最頂端對到 grip 往上 8 像素，讓提把穿過手心。
  骨架上木桶掛在手上，手擺回自然姿勢時桶會跟著過去（rig_apose.py 會把桶轉回直立）。
- 算出最後畫面上桶口和紅果在 168×210 格子上的位置，寫成 fx.json 給 fx.py 用。
"""
import json
import math
import os
import shutil
import sys

import numpy as np
from PIL import Image

LAYERS = ['roots_L', 'roots_R', 'legwear', 'head', 'eyes_closed', 'topwear', 'leaves',
          'hand_L', 'sleeve_L', 'objects', 'hand_R', 'sleeve_R']
CELL = 6          # 1008×1260 上一格 6 像素
HANDLE_DROP = 8   # 提把頂端比握點高多少


def main(src, dst, cfg_path):
    cfg = json.load(open(cfg_path, encoding='utf-8'))
    rig = cfg['rig']
    os.makedirs(dst, exist_ok=True)
    if not os.path.exists(os.path.join(src, 'eyes_closed.png')):
        a = np.asarray(Image.open(os.path.join(src, 'eyes_L.png')))
        b = np.asarray(Image.open(os.path.join(src, 'eyes_R.png')))
        Image.fromarray(np.where(b[..., 3:] > 0, b, a)).save(os.path.join(dst, 'eyes_closed.png'))
    for n in LAYERS:
        p = os.path.join(src, n + '.png')
        if n == 'objects' or not os.path.exists(p):
            continue
        shutil.copy(p, os.path.join(dst, n + '.png'))
    missing = [n for n in LAYERS if n != 'objects' and not os.path.exists(os.path.join(dst, n + '.png'))]
    if missing:
        raise SystemExit(f'少了圖層：{missing}')

    obj = np.asarray(Image.open(os.path.join(src, 'objects.png')).convert('RGBA'))
    m = obj[..., 3] > 0
    ys, xs = np.nonzero(m)
    top = ys.min()
    hx = int(np.nonzero(m[top + 4])[0].mean())          # 提把頂端那一列的中間
    gx, gy = rig['grip']
    dx, dy = gx - hx, gy - HANDLE_DROP - top
    H, W = m.shape
    moved = np.zeros_like(obj)
    y0, y1 = max(0, dy), min(H, H + dy)
    x0, x1 = max(0, dx), min(W, W + dx)
    moved[y0:y1, x0:x1] = obj[y0 - dy:y1 - dy, x0 - dx:x1 - dx]
    Image.fromarray(moved).save(os.path.join(dst, 'objects.png'))
    print(f'木桶搬了 ({dx}, {dy})')

    # 桶口：桶身變寬的那一列（提把以下第一列寬度超過桶寬八成）
    width = m.sum(1)
    rim_y = next(y for y in range(top, H) if width[y] > 0.8 * width.max())
    # 手擺回去以後握點在哪：繞右肩轉 rest_R 度（往身體收，圖上 x 變小）
    sx, sy = rig['shoulder_R']
    a = math.radians(rig['rest_R'])
    vx, vy = gx - sx, gy - sy
    fgx, fgy = sx + vx * math.cos(a) - vy * math.sin(a), sy + vx * math.sin(a) + vy * math.cos(a)
    rim = (fgx / CELL, (fgy + (rim_y + dy) - gy) / CELL)
    fx_cfg = {'RIM': [round(rim[0]), round(rim[1])], 'BERRY_TWINKLES': cfg['berry_twinkles']}
    json.dump(fx_cfg, open(os.path.join(dst, 'fx.json'), 'w'), indent=1)
    print('fx', fx_cfg)


if __name__ == '__main__':
    main(*sys.argv[1:4])
