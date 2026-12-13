"""路 A：see-through 拆 A-pose → 跟路 B 一樣的十二層。

用法：python split_A.py <A-pose 透明底.png> <see-through 輸出資料夾> <圖層輸出資料夾> <設定.json>

see-through 對 A-pose 拆得到：上衣（不含袖子，肩膀補完整）、裙子、兩隻手連袖子、雙腿、木桶。頭、臉還是一團灰，
葉子、根鬚認不出來，所以跟原圖版一樣從原圖切（做法照 ../split_layers.py）。
- 身體各層：看得到的地方換回原圖像素，被擋住的地方才用 see-through 補畫的。
- 上衣和裙子都不動，合成一層 topwear。
- 雙手那層照左右分開，再照顏色分成袖子（灰、米色）和手（膚色）。
- 閉眼照設定裡的眼睛框手畫。

設定.json 的 split_A 欄位：neck_y、leaf_side_y、head_x、roots_split_x、legs_y、eyes、mid_x（左右手分界）
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from split_layers import grow, save, save_eyes, shrink  # noqa: E402

BODY = ['topwear', 'bottomwear', 'handwear', 'legwear', 'objects']
SAME_COLOR = 90


def main(char_path, st_dir, out_dir, cfg_path):
    cfg = json.load(open(cfg_path, encoding='utf-8'))['split_A']
    os.makedirs(out_dir, exist_ok=True)
    o = np.asarray(Image.open(char_path).convert('RGBA')).astype(int)
    H, W = o.shape[:2]
    oa = o[..., 3] > 0
    Y, X = np.mgrid[0:H, 0:W]
    S = max(W, H); px, py = (S - W) // 2, (S - H) // 2
    r, g, b = o[..., 0], o[..., 1], o[..., 2]
    root_color = (r > 170) & (g > 100) & (b < 150) & (r - b > 100)

    def back(n):
        im = Image.open(os.path.join(st_dir, n + '.png')).convert('RGBA').resize((S, S), Image.LANCZOS)
        return np.asarray(im.crop((px, py, px + W, py + H))).astype(int)

    layers, seen, visible = {}, {}, np.zeros((H, W), bool)
    for n in BODY:
        l = back(n); a = l[..., 3] > 128
        same = oa & a & (np.abs(o[..., :3] - l[..., :3]).sum(-1) < SAME_COLOR)
        layers[n] = [np.where(same[..., None], o[..., :3], l[..., :3]), a]
        seen[n] = same
        visible |= same
        print(f'{n}: 面積 {a.mean() * 100:.1f}%，其中 {same.sum() / max(1, a.sum()) * 100:.0f}% 用原圖像素')

    rest = oa & ~grow(visible, 3)
    # 手邊沒被認走的零碎像素歸手，不然會被當成根鬚。根鬚最低只到 roots_bottom_y，再往下的黃色是手
    near_arm = rest & grow(layers['handwear'][1], 9) & (Y > cfg['neck_y'] + 300) & (~root_color | (Y > cfg['roots_bottom_y']))
    layers['handwear'][1] |= near_arm
    layers['handwear'][0] = np.where(near_arm[..., None], o[..., :3], layers['handwear'][0])
    rest &= ~near_arm

    greenish = (g > r - 15) | ((r > 150) & (g < 110) & (Y < cfg['neck_y']))
    hx0, hx1 = cfg['head_x']
    leaf = rest & ((Y < cfg['neck_y']) | ((Y < cfg['leaf_side_y']) & ((X < hx0) | (X > hx1)) & greenish))
    leaf |= rest & shrink(grow(leaf, 11), 11)
    head_edge = leaf & (Y >= cfg['neck_y'] - 15) & ~greenish
    leaf &= ~head_edge

    low = rest & ~leaf & (Y > cfg['legs_y'])
    layers['legwear'][1] |= low
    layers['legwear'][0] = np.where(low[..., None], o[..., :3], layers['legwear'][0])

    head_all = rest & ~leaf & ~low
    head = grow(shrink(head_all, 31), 31) & head_all
    head = grow(head, 5) & head_all
    hair = head_all & ~head
    scraps = hair & ~root_color
    hair &= root_color
    cx = cfg['roots_split_x']

    # 上衣＋裙子：都不動，合成一層；補畫的部分不准蓋到頭、腿在原圖上看得到的像素
    top_rgb = np.where(layers['bottomwear'][1][..., None], layers['bottomwear'][0], layers['topwear'][0])
    top_a = layers['topwear'][1] | layers['bottomwear'][1] | scraps
    top_rgb = np.where(scraps[..., None], o[..., :3], top_rgb)
    for n in ['topwear', 'bottomwear']:
        top_rgb = np.where(seen[n][..., None], o[..., :3], top_rgb)
    # 手、桶、葉子會動，它們後面的補畫留著；頭、腿不動，補畫不准蓋到它們在原圖上看得到的像素
    painted = top_a & ~(seen['topwear'] | seen['bottomwear'] | scraps)
    top_a &= ~(painted & (head | seen['legwear'] | low))

    # 雙手 → 左右 × 袖子、手
    hw_rgb, hw_a = layers['handwear']
    hw_a = hw_a & ~(head | low)
    skin = (hw_rgb[..., 0] > 190) & (hw_rgb[..., 1] > 130) & (hw_rgb[..., 2] < 140) & (hw_rgb[..., 0] - hw_rgb[..., 2] > 90)
    out = {}
    for side, sel in [('L', X < cfg['mid_x']), ('R', X >= cfg['mid_x'])]:
        part = hw_a & sel
        sk = part & skin
        lab, n = ndimage.label(sk)
        if n == 0:
            raise SystemExit(f'找不到 {side} 手的膚色')
        sizes = ndimage.sum(sk, lab, range(1, n + 1))
        hand = lab == (1 + int(np.argmax(sizes)))
        # 手的深色輪廓線不是膚色，會被留在袖子那層：手附近不是布（灰、米色）的都算手
        rr, gg, bb = hw_rgb[..., 0], hw_rgb[..., 1], hw_rgb[..., 2]
        cloth = ((np.abs(rr - gg) < 40) & (np.abs(gg - bb) < 45)) | (bb > 140)
        hand = shrink(grow(hand, 5), 5) & part
        hand |= part & grow(hand, 11) & ~cloth
        out['hand_' + side] = [hw_rgb, hand]
        out['sleeve_' + side] = [hw_rgb, part & ~hand]
        print(f'{side} 手：{int(hand.sum())} 像素，袖子：{int((part & ~hand).sum())} 像素')

    parts = {'leaves': [o[..., :3], leaf], 'head': [o[..., :3], head],
             'roots_L': [o[..., :3], hair & (X < cx)], 'roots_R': [o[..., :3], hair & (X >= cx)],
             'topwear': [top_rgb, top_a], 'legwear': layers['legwear'], 'objects': layers['objects'], **out}
    # see-through 的層會零星吃到葉子、根鬚上的像素（顏色剛好像），留著的話起風時會變成留在原地的碎點。
    # 小於 800 像素的零碎區塊拿掉，連同原圖有、哪層都沒有的洞，一起分給離它最近的那層
    for n in ['topwear', 'legwear', 'objects', 'sleeve_L', 'sleeve_R', 'hand_L', 'hand_R']:
        m = parts[n][1]
        lab, k = ndimage.label(m)
        sizes = ndimage.sum(m, lab, range(1, k + 1))
        small = np.isin(lab, 1 + np.nonzero(sizes < 800)[0])
        parts[n][1] = m & ~small
    covered = np.zeros((H, W), bool)
    for _, m in parts.values():
        covered |= m
    holes = oa & ~covered
    names = list(parts)
    dist = np.stack([ndimage.distance_transform_edt(~parts[n][1]) for n in names])
    nearest = np.argmin(dist, axis=0)
    for i, n in enumerate(names):
        add = holes & (nearest == i)
        parts[n][1] = parts[n][1] | add
        parts[n][0] = np.where(add[..., None], o[..., :3], parts[n][0])
    print(f'碎點和洞分回最近的層：{int(holes.sum())} 像素')
    for n, (rgb, m) in parts.items():
        save(rgb, m, os.path.join(out_dir, n + '.png'))
    save_eyes(o, cfg['eyes'], W, os.path.join(out_dir, 'eyes_closed.png'))


if __name__ == '__main__':
    main(*sys.argv[1:5])
